#!/bin/sh
# DRAFT, UNTESTED. Build "meta-stock-1": a Lineage test38 system image with Meta's stock
# framework (docs/meta-stock/stage1-*.txt). Runs on the PC's Linux VM/WSL with e2fsprogs.
# Never run against the flashed image: work on a COPY, e2fsck it, then hand the path + sha256
# to the bring-up thread. Meta files stay on the PC; nothing here goes into the repo.
set -eu
STOCK=${1:?stock system.img (extracted_lineage/system.img)}
BASE=${2:?base Lineage image, e.g. images/test38-system.img}
OUT=${3:?output image, e.g. images/meta-stock-1-system.img}
WORK=$(mktemp -d)
cp "$BASE" "$OUT"
# 1. pull stock files out of the stock image (read-only)
: > "$WORK/dump.cmds"
for f in $(cat docs/meta-stock/stage1-framework-replace.txt docs/meta-stock/stage1-framework-add.txt docs/meta-stock/stage1-etc-add.txt); do
  mkdir -p "$WORK/stock$(dirname "$f")"
  echo "dump -p $f $WORK/stock$f" >> "$WORK/dump.cmds"
done
debugfs -f "$WORK/dump.cmds" "$STOCK" >/dev/null
# 2. write them into the copy (rm then write; modes copied by "write" are 0644 root: fix below)
: > "$WORK/write.cmds"
for f in $(cat docs/meta-stock/stage1-framework-replace.txt); do echo "rm $f" >> "$WORK/write.cmds"; done
for f in $(cat docs/meta-stock/stage1-framework-replace.txt docs/meta-stock/stage1-framework-add.txt docs/meta-stock/stage1-etc-add.txt); do
  d=$(dirname "$f")
  echo "mkdir $d" >> "$WORK/write.cmds"
  echo "write $WORK/stock$f $f" >> "$WORK/write.cmds"
  echo "sif $f mode 0100644" >> "$WORK/write.cmds"
done
debugfs -w -f "$WORK/write.cmds" "$OUT" >/dev/null
# 3. classpath: take the three export lines from STOCK's /init.environ.rc, keep the rest of the base's file
debugfs -R "dump -p /init.environ.rc $WORK/env.stock" "$STOCK" >/dev/null
debugfs -R "dump -p /init.environ.rc $WORK/env.base" "$OUT" >/dev/null
python3 - "$WORK/env.stock" "$WORK/env.base" "$WORK/env.new" <<'PY'
import re,sys
stock=open(sys.argv[1]).read().splitlines(); base=open(sys.argv[2]).read().splitlines()
keys=("BOOTCLASSPATH","DEX2OATBOOTCLASSPATH","SYSTEMSERVERCLASSPATH")
def pick(k):
    for l in stock:
        if re.match(r"\s*export\s+%s\s"%k,l): return l
    sys.exit("missing "+k+" in stock")
new={k:pick(k) for k in keys}
out=[]
for l in base:
    m=re.match(r"\s*export\s+(\w+)\s",l)
    out.append(new[m.group(1)] if m and m.group(1) in new else l)
open(sys.argv[3],"w").write("\n".join(out)+"\n")
PY
debugfs -w -R "rm /init.environ.rc" "$OUT" >/dev/null
debugfs -w -R "write $WORK/env.new /init.environ.rc" "$OUT" >/dev/null
debugfs -w -R "sif /init.environ.rc mode 0100750" "$OUT" >/dev/null
e2fsck -fn "$OUT" || true
sha256sum "$OUT"
