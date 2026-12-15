/*
 * SPDX-FileCopyrightText: 2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 *
 * betta_rootd: what the daemon and its `su` client agree on.
 */
#pragma once

/* Abstract unix socket (no file, nothing left behind). */
#define BETTA_ROOTD_SOCKET "betta_rootd"
/* One request: up to this many bytes of NUL-separated arguments. */
#define BETTA_ROOTD_MAX_REQUEST 4096
