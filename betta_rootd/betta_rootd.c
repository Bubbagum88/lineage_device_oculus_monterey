/*
 * SPDX-FileCopyrightText: 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 *
 * betta_rootd: root for Betta (io.github.bubbagum88.betta) and nothing else.
 *
 * Lineage 17.1 has no su. Betta, the system shell on this build, needs root
 * for its Home helper (launch apps on its virtual displays, inject input)
 * and for Settings (fan, LED, backlight). Betta is signed with its own key,
 * not the platform key, so it stays updatable from GitHub releases.
 *
 * This daemon runs as root (init, betta_rootd.rc) and listens on an
 * abstract unix socket. /system/bin/su (su.c) forwards its arguments here.
 * The only command it ever runs is Betta's root helper:
 *
 *   -c "CLASSPATH=<APK> app_process /system/bin <HELPER_CLASS> <UID> <NAME>"
 *
 * and only when ALL of these hold:
 *   - the caller's uid (SO_PEERCRED) is the uid packages.list gives the
 *     package named in betta_rootd.conf;
 *   - that package's signing certificate (packages.xml) has a SHA-256 the
 *     conf lists;
 *   - APK is that package's installed APK, HELPER_CLASS is the conf's class,
 *     UID is the caller's uid, NAME is [A-Za-z0-9_-]{8,80};
 * The helper is started with execve (no shell) as root, in its own session.
 * The daemon writes no files.
 */
#define _GNU_SOURCE
#include <ctype.h>
#include <limits.h>
#include <stddef.h>
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/uio.h>
#include <sys/wait.h>
#include <sys/stat.h>
#include <sys/un.h>
#include <unistd.h>

#include "common.h"

#ifndef BETTA_ROOTD_CONF
#define BETTA_ROOTD_CONF "/system/etc/betta_rootd.conf"
#endif
#ifndef PACKAGES_DIR
#define PACKAGES_DIR "/data/system"
#endif

#ifndef SHELL_PATH
#define SHELL_PATH "/system/bin/sh"
#endif
#ifndef APP_PROCESS
#define APP_PROCESS "/system/bin/app_process"
#endif

#define MAX_CERTS 8

struct conf {
    char package[128];
    char helper_class[256];
    uint8_t certs[MAX_CERTS][32];
    int cert_count;
    int bringup_shell;   /* adb shell (uid 2000) may run `su -c CMD` as root */
};

/* ---- logging: kernel log, readable with dmesg/logcat -b kernel ---- */

static void logf_(const char *fmt, ...) {
    char buf[512];
    int n = snprintf(buf, sizeof(buf), "betta_rootd: ");
    va_list ap;
    va_start(ap, fmt);
    vsnprintf(buf + n, sizeof(buf) - n, fmt, ap);
    va_end(ap);
    size_t len = strlen(buf);
    if (len + 1 < sizeof(buf)) { buf[len++] = '\n'; buf[len] = 0; }
    int fd = open("/dev/kmsg", O_WRONLY | O_CLOEXEC);
    if (fd >= 0) { (void)!write(fd, buf, len); close(fd); }
    else fputs(buf, stderr);
}

/* ---- SHA-256 (FIPS 180-4), small and self-contained ---- */

static const uint32_t K[64] = {
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2};

#define ROR(x, n) (((x) >> (n)) | ((x) << (32 - (n))))

static void sha256_block(uint32_t h[8], const uint8_t *p) {
    uint32_t w[64];
    for (int i = 0; i < 16; i++)
        w[i] = (uint32_t)p[4 * i] << 24 | (uint32_t)p[4 * i + 1] << 16 | (uint32_t)p[4 * i + 2] << 8 | p[4 * i + 3];
    for (int i = 16; i < 64; i++) {
        uint32_t s0 = ROR(w[i - 15], 7) ^ ROR(w[i - 15], 18) ^ (w[i - 15] >> 3);
        uint32_t s1 = ROR(w[i - 2], 17) ^ ROR(w[i - 2], 19) ^ (w[i - 2] >> 10);
        w[i] = w[i - 16] + s0 + w[i - 7] + s1;
    }
    uint32_t a = h[0], b = h[1], c = h[2], d = h[3], e = h[4], f = h[5], g = h[6], hh = h[7];
    for (int i = 0; i < 64; i++) {
        uint32_t t1 = hh + (ROR(e, 6) ^ ROR(e, 11) ^ ROR(e, 25)) + ((e & f) ^ (~e & g)) + K[i] + w[i];
        uint32_t t2 = (ROR(a, 2) ^ ROR(a, 13) ^ ROR(a, 22)) + ((a & b) ^ (a & c) ^ (b & c));
        hh = g; g = f; f = e; e = d + t1; d = c; c = b; b = a; a = t1 + t2;
    }
    h[0] += a; h[1] += b; h[2] += c; h[3] += d; h[4] += e; h[5] += f; h[6] += g; h[7] += hh;
}

static void sha256(const uint8_t *data, size_t len, uint8_t out[32]) {
    uint32_t h[8] = {0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
                     0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19};
    size_t i = 0;
    for (; i + 64 <= len; i += 64) sha256_block(h, data + i);
    uint8_t tail[128] = {0};
    size_t rest = len - i;
    memcpy(tail, data + i, rest);
    tail[rest] = 0x80;
    size_t tlen = rest + 1 + 8 <= 64 ? 64 : 128;
    uint64_t bits = (uint64_t)len * 8;
    for (int j = 0; j < 8; j++) tail[tlen - 1 - j] = (uint8_t)(bits >> (8 * j));
    sha256_block(h, tail);
    if (tlen == 128) sha256_block(h, tail + 64);
    for (int j = 0; j < 8; j++) {
        out[4 * j] = h[j] >> 24; out[4 * j + 1] = h[j] >> 16;
        out[4 * j + 2] = h[j] >> 8; out[4 * j + 3] = h[j];
    }
}

/* ---- helpers ---- */

static int hexval(int c) {
    if (c >= '0' && c <= '9') return c - '0';
    c = tolower(c);
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    return -1;
}

/* Hex (colons allowed) to bytes; returns byte count or -1. */
static long unhex(const char *s, size_t slen, uint8_t *out, size_t cap) {
    size_t n = 0;
    for (size_t i = 0; i < slen;) {
        if (s[i] == ':') { i++; continue; }
        if (i + 1 >= slen) return -1;
        int hi = hexval(s[i]), lo = hexval(s[i + 1]);
        if (hi < 0 || lo < 0 || n >= cap) return -1;
        out[n++] = (uint8_t)(hi << 4 | lo);
        i += 2;
    }
    return (long)n;
}

static char *read_file(const char *path, size_t *len_out) {
    int fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return NULL;
    struct stat st;
    if (fstat(fd, &st) < 0 || st.st_size <= 0 || st.st_size > (64 << 20)) { close(fd); return NULL; }
    char *buf = malloc((size_t)st.st_size + 1);
    if (!buf) { close(fd); return NULL; }
    size_t got = 0;
    while (got < (size_t)st.st_size) {
        ssize_t n = read(fd, buf + got, (size_t)st.st_size - got);
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) break;
        got += (size_t)n;
    }
    close(fd);
    buf[got] = 0;
    if (len_out) *len_out = got;
    return buf;
}

/* ---- conf: "package NAME", "helper CLASS", "cert SHA256" (repeatable) ---- */

static int load_conf(struct conf *c) {
    memset(c, 0, sizeof(*c));
    char *text = read_file(BETTA_ROOTD_CONF, NULL);
    if (!text) { logf_("can't read %s", BETTA_ROOTD_CONF); return -1; }
    char *save = NULL;
    for (char *line = strtok_r(text, "\n", &save); line; line = strtok_r(NULL, "\n", &save)) {
        while (*line == ' ' || *line == '\t') line++;
        if (*line == '#' || *line == 0) continue;
        char key[16], val[256];
        if (sscanf(line, "%15s %255s", key, val) != 2) continue;
        if (!strcmp(key, "package")) snprintf(c->package, sizeof(c->package), "%s", val);
        else if (!strcmp(key, "bringup_shell")) c->bringup_shell = !strcmp(val, "yes");
        else if (!strcmp(key, "helper")) snprintf(c->helper_class, sizeof(c->helper_class), "%s", val);
        else if (!strcmp(key, "cert") && c->cert_count < MAX_CERTS) {
            if (unhex(val, strlen(val), c->certs[c->cert_count], 32) == 32) c->cert_count++;
            else logf_("bad cert line in conf: %s", val);
        }
    }
    free(text);
    if (!c->package[0] || !c->helper_class[0] || c->cert_count == 0) {
        logf_("conf needs package, helper and at least one cert");
        return -1;
    }
    return 0;
}

/* packages.list: "NAME UID DEBUGGABLE DATADIR ..." Returns the app uid or -1. */
static long package_uid(const char *package) {
    char *text = read_file(PACKAGES_DIR "/packages.list", NULL);
    if (!text) return -1;
    long uid = -1;
    size_t plen = strlen(package);
    for (char *line = text; line && *line;) {
        char *next = strchr(line, '\n');
        if (next) *next++ = 0;
        if (!strncmp(line, package, plen) && line[plen] == ' ') {
            char *end;
            long v = strtol(line + plen + 1, &end, 10);
            if (end != line + plen + 1 && v >= 10000) uid = v;
            break;
        }
        line = next;
    }
    free(text);
    return uid;
}

/* Value of attribute NAME="..." inside [tag, tag_end); malloc'd or NULL. */
static char *attr(const char *tag, const char *tag_end, const char *name) {
    size_t nlen = strlen(name);
    for (const char *p = tag; p + nlen + 2 < tag_end; p++) {
        if ((p == tag || isspace((unsigned char)p[-1])) && !strncmp(p, name, nlen) && p[nlen] == '=' && p[nlen + 1] == '"') {
            const char *v = p + nlen + 2;
            const char *q = memchr(v, '"', (size_t)(tag_end - v));
            if (!q) return NULL;
            return strndup(v, (size_t)(q - v));
        }
    }
    return NULL;
}

struct pkginfo {
    char *code_path;     /* directory or APK, as packages.xml has it */
    uint8_t cert_sha[32];
    int have_cert;
};

/*
 * Android 10 packages.xml is text XML. The package's element:
 *   <package name="P" codePath="/data/app/P-xxx==" ... userId="10123" ...>
 *     <sigs count="1" schemeVersion="2"><cert index="7" key="3082..." /></sigs>
 * A cert's key="DER hex" is written only at its first use; later packages
 * with the same cert give only index="7", so look the index up file-wide.
 * <updated-package name="P"> (the system copy behind an update) is skipped.
 */
static int package_info(const char *package, struct pkginfo *out) {
    memset(out, 0, sizeof(*out));
    /* PackageManager treats a leftover backup as the true file. */
    char *xml = read_file(PACKAGES_DIR "/packages-backup.xml", NULL);
    if (!xml) xml = read_file(PACKAGES_DIR "/packages.xml", NULL);
    if (!xml) { logf_("can't read packages.xml"); return -1; }

    char needle[200];
    snprintf(needle, sizeof(needle), "<package name=\"%s\"", package);
    char *tag = strstr(xml, needle);
    if (!tag) { free(xml); logf_("%s not in packages.xml", package); return -1; }
    char *tag_end = strchr(tag, '>');
    char *pkg_end = strstr(tag, "</package>");
    if (!tag_end || !pkg_end) { free(xml); return -1; }
    out->code_path = attr(tag, tag_end, "codePath");

    /* All signers must be pinned: one cert expected; refuse multi-signer. */
    char *sigs = strstr(tag_end, "<sigs");
    if (sigs && sigs < pkg_end) {
        char *sigs_end = strstr(sigs, "</sigs>");
        char *cert = strstr(sigs, "<cert ");
        char *cert2 = cert ? strstr(cert + 1, "<cert ") : NULL;
        if (cert && sigs_end && cert < sigs_end && !(cert2 && cert2 < sigs_end)) {
            char *cert_end = strchr(cert, '>');
            char *index = attr(cert, cert_end, "index");
            char *key = attr(cert, cert_end, "key");
            if (!key && index) {
                /* Find the first <cert index="N" key="..."> anywhere. */
                char want[64];
                snprintf(want, sizeof(want), "index=\"%s\"", index);
                for (char *p = strstr(xml, "<cert "); p && !key; p = strstr(p + 1, "<cert ")) {
                    char *pe = strchr(p, '>');
                    if (!pe) break;
                    char *idx = attr(p, pe, "index");
                    if (idx && !strcmp(idx, index)) key = attr(p, pe, "key");
                    free(idx);
                }
            }
            if (key) {
                size_t klen = strlen(key);
                uint8_t *der = malloc(klen / 2 + 1);
                long n = der ? unhex(key, klen, der, klen / 2 + 1) : -1;
                if (n > 0) { sha256(der, (size_t)n, out->cert_sha); out->have_cert = 1; }
                free(der);
            }
            free(index);
            free(key);
        } else if (cert2) {
            logf_("%s has more than one signer: refused", package);
        }
    }
    free(xml);
    return out->code_path && out->have_cert ? 0 : -1;
}

/* The APK inside codePath: base.apk (installed updates) or the one .apk (system dir). */
static char *installed_apk(const char *code_path) {
    struct stat st;
    if (stat(code_path, &st) < 0) return NULL;
    if (S_ISREG(st.st_mode)) return strdup(code_path);
    if (!S_ISDIR(st.st_mode)) return NULL;
    char path[PATH_MAX];
    snprintf(path, sizeof(path), "%s/base.apk", code_path);
    if (stat(path, &st) == 0 && S_ISREG(st.st_mode)) return strdup(path);
    DIR *d = opendir(code_path);
    if (!d) return NULL;
    char *found = NULL;
    int count = 0;
    for (struct dirent *e; (e = readdir(d));) {
        size_t n = strlen(e->d_name);
        if (n > 4 && !strcmp(e->d_name + n - 4, ".apk")) {
            count++;
            free(found);
            snprintf(path, sizeof(path), "%s/%s", code_path, e->d_name);
            found = strdup(path);
        }
    }
    closedir(d);
    if (count != 1) { free(found); return NULL; }
    return found;
}

static int valid_name(const char *s) {
    size_t n = strlen(s);
    if (n < 8 || n > 80) return 0;
    for (size_t i = 0; i < n; i++)
        if (!isalnum((unsigned char)s[i]) && s[i] != '_' && s[i] != '-') return 0;
    return 1;
}

static void answer(int fd, const char *text) {
    (void)!write(fd, text, strlen(text));
}


/* Reads the whole request, plus up to 3 fds (the client's stdin/out/err) sent with it. */
static size_t read_request(int fd, char *req, int fds[3], int *nfds) {
    size_t len = 0;
    *nfds = 0;
    for (;;) {
        struct iovec iov = {.iov_base = req + len, .iov_len = BETTA_ROOTD_MAX_REQUEST - len};
        union { struct cmsghdr h; char buf[CMSG_SPACE(3 * sizeof(int))]; } ctl;
        struct msghdr msg = {.msg_iov = &iov, .msg_iovlen = 1, .msg_control = ctl.buf, .msg_controllen = sizeof(ctl.buf)};
        ssize_t n = recvmsg(fd, &msg, MSG_CMSG_CLOEXEC);
        if (n < 0 && errno == EINTR) continue;
        for (struct cmsghdr *c = CMSG_FIRSTHDR(&msg); c; c = CMSG_NXTHDR(&msg, c)) {
            if (c->cmsg_level == SOL_SOCKET && c->cmsg_type == SCM_RIGHTS) {
                int cnt = (int)((c->cmsg_len - CMSG_LEN(0)) / sizeof(int));
                int *data = (int *)CMSG_DATA(c);
                for (int i = 0; i < cnt; i++) {
                    if (*nfds < 3) fds[(*nfds)++] = data[i]; else close(data[i]);
                }
            }
        }
        if (n <= 0) break;
        len += (size_t)n;
        if (len == BETTA_ROOTD_MAX_REQUEST) break;
    }
    req[len] = 0;
    return len;
}

/*
 * Bring-up only (betta_rootd.conf: bringup_shell yes): adb's shell user may
 * run `su -c COMMAND` and gets COMMAND run as root with its own stdio.
 * Remove the line (or set it to no) and shell gets "permission denied" again.
 */
/* The "Root access" switch in Betta Settings: /data/misc/betta_rootd/root_access holds "1". */
#ifndef ROOT_ACCESS_FILE
#define ROOT_ACCESS_FILE "/data/misc/betta_rootd/root_access"
#endif
static int root_access_on(void) {
    char *v = read_file(ROOT_ACCESS_FILE, NULL);
    int on = v && v[0] == '1';
    free(v);
    return on;
}

static void serve_shell(int fd, const struct conf *conf, uid_t uid) {
    (void)conf;
    char req[BETTA_ROOTD_MAX_REQUEST + 1];
    int fds[3], nfds;
    size_t len = read_request(fd, req, fds, &nfds);
    const char *a0 = req;
    const char *a1 = len > strlen(a0) + 1 ? a0 + strlen(a0) + 1 : NULL;
    if (strcmp(a0, "-c") || !a1 || a1 + strlen(a1) + 1 != req + len || nfds < 3) {
        answer(fd, "err only `su -c \"<command>\"` is supported\n");
        for (int i = 0; i < nfds; i++) close(fds[i]);
        close(fd);
        return;
    }
    logf_("bring-up root shell for uid %u: %.200s", uid, a1);
    pid_t pid = fork();
    if (pid == 0) {
        dup2(fds[0], 0); dup2(fds[1], 1); dup2(fds[2], 2);
        for (int i = 3; i < 64; i++) close(i);
        char *argv[] = {SHELL_PATH, "-c", (char *)a1, NULL};
        char *envp[] = {"PATH=/product/bin:/apex/com.android.runtime/bin:/system/bin:/system/xbin:/vendor/bin",
                        "ANDROID_ROOT=/system", "ANDROID_DATA=/data", "HOME=/data/local/tmp", NULL};
        execve(argv[0], argv, envp);
        _exit(127);
    }
    for (int i = 0; i < nfds; i++) close(fds[i]);
    int status = 0;
    if (pid < 0 || waitpid(pid, &status, 0) < 0) { answer(fd, "err fork/wait failed\n"); close(fd); return; }
    char msg[32];
    snprintf(msg, sizeof(msg), "exit %d\n", WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status));
    answer(fd, msg);
    close(fd);
}

/* Handles one connection. Returns nothing; always closes fd. */
static void serve(int fd) {
    struct ucred cred;
    socklen_t clen = sizeof(cred);
    if (getsockopt(fd, SOL_SOCKET, SO_PEERCRED, &cred, &clen) < 0) { close(fd); return; }

    struct conf conf;
    if (load_conf(&conf) < 0) { answer(fd, "err not configured\n"); close(fd); return; }

    if (cred.uid == 2000 && (conf.bringup_shell || root_access_on())) { serve_shell(fd, &conf, cred.uid); return; }

    long want_uid = package_uid(conf.package);
    if (want_uid < 0 || (long)cred.uid != want_uid) {
        logf_("refused uid %u (pid %d): not %s", cred.uid, cred.pid, conf.package);
        answer(fd, "permission denied\n");
        close(fd);
        return;
    }

    struct pkginfo info;
    char *apk = NULL;
    int pinned = 0;
    if (package_info(conf.package, &info) == 0) {
        for (int i = 0; i < conf.cert_count; i++)
            if (!memcmp(conf.certs[i], info.cert_sha, 32)) pinned = 1;
        apk = installed_apk(info.code_path);
    }
    if (!pinned || !apk) {
        logf_("refused %s: %s", conf.package, !pinned ? "signing cert not pinned" : "no installed APK");
        answer(fd, "permission denied\n");
        free(info.code_path); free(apk); close(fd);
        return;
    }

    /* Request: NUL-separated su arguments; expect exactly: -c COMMAND */
    char req[BETTA_ROOTD_MAX_REQUEST + 1];
    int fds[3], nfds;
    size_t len = read_request(fd, req, fds, &nfds);
    for (int i = 0; i < nfds; i++) close(fds[i]);   /* Betta's path needs none */
    const char *a0 = req;
    const char *a1 = len > strlen(a0) + 1 ? a0 + strlen(a0) + 1 : NULL;
    if (strcmp(a0, "-c") || !a1 || a1 + strlen(a1) + 1 != req + len) {
        answer(fd, "err only `su -c \"<Betta's root helper>\"` is supported\n");
        free(info.code_path); free(apk); close(fd);
        return;
    }

    /* COMMAND: CLASSPATH=<apk> app_process /system/bin <class> <uid> <name> */
    char cmd[BETTA_ROOTD_MAX_REQUEST + 1];
    snprintf(cmd, sizeof(cmd), "%s", a1);
    char *words[8];
    int nw = 0;
    char *save = NULL;
    for (char *w = strtok_r(cmd, " ", &save); w && nw < 8; w = strtok_r(NULL, " ", &save)) words[nw++] = w;
    char uidbuf[16];
    snprintf(uidbuf, sizeof(uidbuf), "%u", cred.uid);
    const char *why = NULL;
    if (nw != 6 || strtok_r(NULL, " ", &save)) why = "wrong shape";
    else if (strncmp(words[0], "CLASSPATH=", 10) || strcmp(words[0] + 10, apk)) why = "CLASSPATH is not Betta's APK";
    else if (strcmp(words[1], "app_process") || strcmp(words[2], "/system/bin")) why = "not app_process /system/bin";
    else if (strcmp(words[3], conf.helper_class)) why = "not Betta's helper class";
    else if (strcmp(words[4], uidbuf)) why = "uid argument is not the caller";
    else if (!valid_name(words[5])) why = "bad socket name";
    if (why) {
        logf_("refused command from %s: %s", conf.package, why);
        char msg[128];
        snprintf(msg, sizeof(msg), "err %s\n", why);
        answer(fd, msg);
        free(info.code_path); free(apk); close(fd);
        return;
    }

    pid_t pid = fork();
    if (pid == 0) {
        setsid();
        int devnull = open("/dev/null", O_RDWR);
        if (devnull >= 0) { dup2(devnull, 0); dup2(devnull, 1); dup2(devnull, 2); }
        char classpath[PATH_MAX + 16];
        snprintf(classpath, sizeof(classpath), "CLASSPATH=%s", apk);
        /* init's environment (ANDROID_ROOT, BOOTCLASSPATH, PATH...) plus CLASSPATH. */
        extern char **environ;
        size_t ne = 0;
        while (environ[ne]) ne++;
        char **envp = calloc(ne + 2, sizeof(char *));
        if (!envp) _exit(127);
        size_t k = 0;
        for (size_t i = 0; i < ne; i++)
            if (strncmp(environ[i], "CLASSPATH=", 10) && strncmp(environ[i], "LD_", 3)) envp[k++] = environ[i];
        envp[k++] = classpath;
        envp[k] = NULL;
        char *argv[] = {APP_PROCESS, "/system/bin", words[3], words[4], words[5], NULL};
        execve(argv[0], argv, envp);
        _exit(127);
    }
    if (pid < 0) {
        answer(fd, "err fork failed\n");
    } else {
        logf_("started %s for uid %u (pid %d)", conf.helper_class, cred.uid, pid);
        answer(fd, "ok\n");
    }
    free(info.code_path);
    free(apk);
    close(fd);
}

int main(void) {
    signal(SIGCHLD, SIG_IGN);   /* helpers are reaped automatically */
    signal(SIGPIPE, SIG_IGN);

    int srv = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (srv < 0) { logf_("socket: %s", strerror(errno)); return 1; }
    struct sockaddr_un addr = {.sun_family = AF_UNIX};
    size_t name_len = strlen(BETTA_ROOTD_SOCKET);
    memcpy(addr.sun_path + 1, BETTA_ROOTD_SOCKET, name_len);
    socklen_t addr_len = (socklen_t)(offsetof(struct sockaddr_un, sun_path) + 1 + name_len);
    if (bind(srv, (struct sockaddr *)&addr, addr_len) < 0 || listen(srv, 4) < 0) {
        logf_("bind/listen: %s", strerror(errno));
        return 1;
    }
    /* Where Betta's RootHelper writes the Root access switch (root only). */
    {
        char dir[256];
        snprintf(dir, sizeof(dir), "%s", ROOT_ACCESS_FILE);
        char *slash = strrchr(dir, '/');
        if (slash) { *slash = 0; mkdir(dir, 0700); }
    }
    logf_("listening on @%s", BETTA_ROOTD_SOCKET);
    for (;;) {
        int fd = accept4(srv, NULL, NULL, SOCK_CLOEXEC);
        if (fd < 0) { if (errno != EINTR) logf_("accept: %s", strerror(errno)); continue; }
        /* A stalled client must not block others for long. */
        struct timeval tv = {.tv_sec = 5};
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof(tv));
        pid_t child = fork();
        if (child == 0) {
            signal(SIGCHLD, SIG_DFL);   /* serve_shell waits for its command */
            close(srv);
            serve(fd);
            _exit(0);
        }
        close(fd);
    }
}
