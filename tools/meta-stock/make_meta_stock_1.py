#!/usr/bin/env python3
"""Build "meta-stock-1": a Lineage test38 system image with Meta's stock framework.

Replaces the draft make-meta-stock-1.sh. Run with e2fsprogs (debugfs, e2fsck) on a COPY of
the base image; the stock image is only read. Meta files are dumped to a scratch dir and
stay on the PC; nothing here goes into the repo.

  make_meta_stock_1.py STOCK_SYSTEM_IMG BASE_COPY_IMG LIST_DIR [WORKDIR]

LIST_DIR holds docs/meta-stock/stage1-framework-replace.txt, -framework-add.txt, -etc-add.txt.
BASE_COPY_IMG is edited IN PLACE (make the copy first). Lessons from the 12-16 run:
 * Run the write step in the foreground and let it finish. A debugfs -w killed midway left
   in-use inodes with dtime set and blocks claimed twice (e2fsck -fy repaired it, then the
   writes were redone from scratch).
 * Symlinks must be created with `symlink`, not `write` (the draft turned the 24 stock
   symlinks into regular files). Modes and types come from the stock inode.
 * debugfs `write` loses the SELinux xattr; the stock label is copied back with ea_set -f.
 * Keep /init.environ.rc mode 0750 gid 2000 and its rootfs label.
"""
import os, re, subprocess, sys

def sh(args, **kw):
    return subprocess.run(args, text=True, capture_output=True, **kw)

def debugfs(img, cmds, write=False, path="debugfs.cmds"):
    open(path, "w").write("\n".join(cmds) + "\n")
    r = sh(["debugfs"] + (["-w"] if write else []) + ["-f", path, img])
    return r.stdout, r.stderr

def main():
    stock, base, lists = sys.argv[1:4]
    work = os.path.abspath(sys.argv[4] if len(sys.argv) > 4 else "meta-stock-work")
    os.makedirs(work, exist_ok=True)
    os.chdir(work)
    paths = []
    for n in ("framework-replace", "framework-add", "etc-add"):
        paths += [l.strip() for l in open(os.path.join(lists, "stage1-%s.txt" % n)) if l.strip()]
    # 1. what each stock path is: regular file (mode) or symlink (target), and its SELinux label
    out, _ = debugfs(stock, ["stat " + p for p in paths])
    info = {}
    for blk in out.split("debugfs: stat ")[1:]:
        p = blk.split("\n", 1)[0].strip()
        if "Type: symlink" in blk:
            info[p] = ("l", re.search(r'Fast link dest: "(.*)"', blk).group(1), 0o120777)
        else:
            info[p] = ("f", None, 0o100000 | int(re.search(r"Mode:\s+(\d+)", blk).group(1), 8))
    assert len(info) == len(paths), "stat missed some paths"
    out, _ = debugfs(stock, ["ea_list " + p for p in paths])
    labels = {}
    for blk in out.split("debugfs: ea_list ")[1:]:
        m = re.search(r'security\.selinux \(\d+\) = "(.*)"', blk)
        if m:
            labels[blk.split("\n", 1)[0].strip()] = m.group(1).replace("\\000", "")
    # 2. dump regular files from the stock image (read only)
    dump = []
    for p in paths:
        if info[p][0] == "f":
            os.makedirs("stock" + os.path.dirname(p), exist_ok=True)
            dump.append("dump -p %s stock%s" % (p, p))
    debugfs(stock, dump)
    miss = [p for p in paths if info[p][0] == "f" and not os.path.exists("stock" + p)]
    assert not miss, miss[:5]
    # 3. write them into the base copy: rm, mkdir, write/symlink, mode, owner (foreground, complete)
    w = ["rm " + p for p in paths]
    w += ["mkdir " + d for d in sorted({os.path.dirname(p) for p in paths})]
    for p in paths:
        kind, target, mode = info[p]
        if kind == "f":
            w += ["write %s/stock%s %s" % (work, p, p), "sif %s mode 0%o" % (p, mode)]
        else:
            w.append("symlink %s %s" % (p, target))
        w += ["sif %s uid 0" % p, "sif %s gid 0" % p]
    debugfs(base, w, write=True, path="write.cmds")
    # 4. SELinux labels (NUL terminated) from stock
    os.makedirs("lab", exist_ok=True)
    ea = []
    for i, p in enumerate(paths):
        if p in labels:
            open("lab/%d" % i, "wb").write(labels[p].encode() + b"\0")
            ea.append("ea_set -f %s/lab/%d %s security.selinux" % (work, i, p))
    # 5. classpath: the three export lines from stock's /init.environ.rc, rest of base's file kept
    sh(["debugfs", "-R", "dump -p /init.environ.rc env.stock", stock])
    sh(["debugfs", "-R", "dump -p /init.environ.rc env.base", base])
    st = open("env.stock").read().splitlines(); bs = open("env.base").read().splitlines()
    new = {}
    for k in ("BOOTCLASSPATH", "DEX2OATBOOTCLASSPATH", "SYSTEMSERVERCLASSPATH"):
        new[k] = next(l for l in st if re.match(r"\s*export\s+%s\s" % k, l))
    res = []
    for l in bs:
        m = re.match(r"\s*export\s+(\w+)\s", l)
        res.append(new[m.group(1)] if m and m.group(1) in new else l)
    open("env.new", "w").write("\n".join(res) + "\n")
    open("lab/env", "wb").write(b"u:object_r:rootfs:s0\0")
    debugfs(base, ["rm /init.environ.rc", "write %s/env.new /init.environ.rc" % work,
                   "sif /init.environ.rc mode 0100750", "sif /init.environ.rc uid 0",
                   "sif /init.environ.rc gid 2000"] + ea +
            ["ea_set -f %s/lab/env /init.environ.rc security.selinux" % work],
            write=True, path="env.cmds")
    # 6. verify every regular file against stock, then fsck
    chk = []
    for p in paths:
        if info[p][0] == "f":
            os.makedirs("chk" + os.path.dirname(p), exist_ok=True)
            chk.append("dump -p %s chk%s" % (p, p))
    debugfs(base, chk, path="chk.cmds")
    bad = [p for p in paths if info[p][0] == "f" and open("stock" + p, "rb").read() != open("chk" + p, "rb").read()]
    print("content mismatches:", len(bad))
    r = sh(["e2fsck", "-fn", base])
    print(r.stdout.strip().splitlines()[-1], "(e2fsck rc %d)" % r.returncode)
    print("next: sha256sum", base)
    sys.exit(1 if bad or r.returncode else 0)

main()
