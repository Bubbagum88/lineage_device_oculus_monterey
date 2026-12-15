// SPDX-License-Identifier: MIT
#include "q1sleep_sm.h"

static unsigned go(struct q1_sm *s, enum q1_state to, int64_t now)
{
	unsigned act = Q1_ACT_NOTIFY;
	if (s->state == to)
		return 0;
	if (s->state == Q1_STANDBY)
		act |= Q1_ACT_SCREEN_WAKE;
	s->deadline_ms = -1;
	s->state = to;
	if (to == Q1_UNMOUNTED && s->autosleep_ms >= 0)
		s->deadline_ms = now + s->autosleep_ms;
	if (to == Q1_WAITING_SLEEP) {
		act |= Q1_ACT_SCREEN_SLEEP;
		s->deadline_ms = now + Q1_WAIT_FOR_SLEEP_MS;
	}
	return act;
}

void q1_sm_init(struct q1_sm *s, int64_t autosleep_ms, int autowake)
{
	s->state = Q1_UNMOUNTED;
	s->last_prox_on = 0;
	s->autosleep_ms = autosleep_ms;
	s->autowake = autowake;
	s->deadline_ms = autosleep_ms >= 0 ? autosleep_ms : -1; /* relative to t=0 start */
}

unsigned q1_sm_event(struct q1_sm *s, enum q1_event ev, int64_t now)
{
	switch (ev) {
	case Q1_EV_PROX_ON:
	case Q1_EV_SYSTEM_UP:
		s->last_prox_on = 1;
		/* From UNMOUNTED always; from STANDBY / WAITING only with autowake. */
		if (s->state == Q1_UNMOUNTED || s->autowake)
			return go(s, Q1_MOUNTED, now);
		return 0;
	case Q1_EV_PROX_OFF:
	case Q1_EV_SYSTEM_DOWN:
		s->last_prox_on = 0;
		if (s->state == Q1_MOUNTED)
			return go(s, Q1_UNMOUNTED, now);
		return 0;
	case Q1_EV_SCREEN_OFF:
		return go(s, Q1_STANDBY, now);
	case Q1_EV_SCREEN_ON:
		if (s->state == Q1_STANDBY)
			return go(s, s->last_prox_on ? Q1_MOUNTED : Q1_UNMOUNTED, now);
		return 0;
	case Q1_EV_TIMER:
		if (s->deadline_ms < 0 || now < s->deadline_ms)
			return 0;
		if (s->state == Q1_UNMOUNTED)
			return go(s, Q1_WAITING_SLEEP, now);
		if (s->state == Q1_WAITING_SLEEP)
			return go(s, Q1_STANDBY, now);
		s->deadline_ms = -1;
		return 0;
	}
	return 0;
}
