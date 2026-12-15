/*
 * SPDX-FileCopyrightText: 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 *
 * /system/bin/su on the Quest 1 LineageOS build: NOT a general su.
 *
 * It holds no privilege itself (no setuid bit). It forwards its arguments to
 * betta_rootd, which runs exactly one command, Betta's own root helper, and
 * only when the caller is Betta (see betta_rootd.c). Anyone else gets
 * "permission denied" and exit status 1, as with a denied Magisk prompt.
 * Betta calls it the same way it calls Magisk's su on stock:
 *   su -c "CLASSPATH=<Betta APK> app_process /system/bin <helper class> <uid> <name>"
 */
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/uio.h>
#include <sys/un.h>
#include <unistd.h>

#include "common.h"

int main(int argc, char **argv) {
    char req[BETTA_ROOTD_MAX_REQUEST];
    size_t len = 0;
    if (argc > 2 && !strcmp(argv[1], "-c")) {
        /* `su -c a b c` means `su -c "a b c"`, as in other su implementations
         * (adb shell and PowerShell both drop inner quotes). */
        memcpy(req, "-c", 3);
        len = 3;
        for (int i = 2; i < argc; i++) {
            size_t n = strlen(argv[i]);
            if (len + n + 2 > sizeof(req)) { fprintf(stderr, "su: arguments too long\n"); return 1; }
            if (i > 2) req[len++] = ' ';
            memcpy(req + len, argv[i], n);
            len += n;
        }
        req[len++] = 0;
    } else {
        for (int i = 1; i < argc; i++) {
            size_t n = strlen(argv[i]) + 1;
            if (len + n > sizeof(req)) { fprintf(stderr, "su: arguments too long\n"); return 1; }
            memcpy(req + len, argv[i], n);
            len += n;
        }
    }

    int fd = socket(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0);
    if (fd < 0) { perror("su: socket"); return 1; }
    struct sockaddr_un addr = {.sun_family = AF_UNIX};
    /* Abstract name: sun_path[0] stays 0. */
    size_t name_len = strlen(BETTA_ROOTD_SOCKET);
    memcpy(addr.sun_path + 1, BETTA_ROOTD_SOCKET, name_len);
    socklen_t addr_len = (socklen_t)(offsetof(struct sockaddr_un, sun_path) + 1 + name_len);
    if (connect(fd, (struct sockaddr *)&addr, addr_len) < 0) {
        fprintf(stderr, "su: betta_rootd is not running\n");
        return 1;
    }
    /* The request goes with our stdin/stdout/stderr, for bring-up root shells. */
    struct iovec iov = {.iov_base = req, .iov_len = len};
    union { struct cmsghdr h; char buf[CMSG_SPACE(3 * sizeof(int))]; } ctl;
    memset(&ctl, 0, sizeof(ctl));
    struct msghdr msg = {.msg_iov = &iov, .msg_iovlen = 1, .msg_control = ctl.buf, .msg_controllen = sizeof(ctl.buf)};
    struct cmsghdr *c = CMSG_FIRSTHDR(&msg);
    c->cmsg_level = SOL_SOCKET;
    c->cmsg_type = SCM_RIGHTS;
    c->cmsg_len = CMSG_LEN(3 * sizeof(int));
    int stdio[3] = {0, 1, 2};
    memcpy(CMSG_DATA(c), stdio, sizeof(stdio));
    if (sendmsg(fd, &msg, 0) != (ssize_t)len) { perror("su: send"); return 1; }
    shutdown(fd, SHUT_WR);

    char answer[256];
    ssize_t n = read(fd, answer, sizeof(answer) - 1);
    close(fd);
    if (n <= 0) { fprintf(stderr, "su: no answer from betta_rootd\n"); return 1; }
    answer[n] = 0;
    if (strncmp(answer, "ok", 2) == 0) return 0;
    if (strncmp(answer, "exit ", 5) == 0) return atoi(answer + 5);
    fprintf(stderr, "su: %s", answer);
    return 1;
}
