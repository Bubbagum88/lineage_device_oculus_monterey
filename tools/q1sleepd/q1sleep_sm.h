// SPDX-License-Identifier: MIT
/* Headset sleep state machine for Lineage on Quest 1. Pure logic, no I/O: see docs/SLEEP.md. */
#ifndef Q1SLEEP_SM_H
#define Q1SLEEP_SM_H
#include <stdint.h>

enum q1_state { Q1_MOUNTED = 1, Q1_UNMOUNTED = 2, Q1_STANDBY = 3, Q1_WAITING_SLEEP = 4 };
enum q1_event {
	Q1_EV_PROX_ON,      /* headset put on  */
	Q1_EV_PROX_OFF,     /* headset taken off */
	Q1_EV_SYSTEM_UP,    /* counts as put on  */
	Q1_EV_SYSTEM_DOWN,  /* counts as taken off */
	Q1_EV_SCREEN_OFF,   /* Android went to sleep by itself (power key, timeout) */
	Q1_EV_SCREEN_ON,
	Q1_EV_TIMER,        /* the deadline from q1_sm_deadline_ms passed */
};
/* What the caller must do after a call. */
#define Q1_ACT_SCREEN_SLEEP 1  /* PowerManager.goToSleep */
#define Q1_ACT_SCREEN_WAKE  2  /* PowerManager.wakeUp */
#define Q1_ACT_NOTIFY       4  /* state changed: tell clients (ovrstub) */

struct q1_sm {
	enum q1_state state;
	int last_prox_on;       /* last prox/system event was a "put on" */
	int64_t autosleep_ms;   /* -1 = never */
	int autowake;           /* prox on wakes from STANDBY */
	int64_t deadline_ms;    /* -1 = none */
};
#define Q1_WAIT_FOR_SLEEP_MS 5000

void q1_sm_init(struct q1_sm *s, int64_t autosleep_ms, int autowake);
/* Returns Q1_ACT_* flags. now_ms is a monotonic clock. */
unsigned q1_sm_event(struct q1_sm *s, enum q1_event ev, int64_t now_ms);
#endif
