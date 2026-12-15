// SPDX-License-Identifier: MIT
#include <stdio.h>
#include "q1sleep_sm.h"
static int fails;
#define CHECK(c) do { if (!(c)) { printf("FAIL line %d: %s\n", __LINE__, #c); fails++; } } while (0)
int main(void)
{
	struct q1_sm s; unsigned a;
	q1_sm_init(&s, 15000, 1);
	a = q1_sm_event(&s, Q1_EV_PROX_ON, 1000);          /* put on */
	CHECK(s.state == Q1_MOUNTED && (a & Q1_ACT_NOTIFY) && !(a & Q1_ACT_SCREEN_WAKE));
	a = q1_sm_event(&s, Q1_EV_PROX_OFF, 2000);         /* take off: timer starts */
	CHECK(s.state == Q1_UNMOUNTED && s.deadline_ms == 17000);
	CHECK(q1_sm_event(&s, Q1_EV_TIMER, 16999) == 0);   /* too early */
	a = q1_sm_event(&s, Q1_EV_PROX_ON, 10000);         /* back on in time */
	CHECK(s.state == Q1_MOUNTED && s.deadline_ms == -1);
	q1_sm_event(&s, Q1_EV_PROX_OFF, 20000);
	a = q1_sm_event(&s, Q1_EV_TIMER, 35000);           /* 15 s: ask Android to sleep */
	CHECK(s.state == Q1_WAITING_SLEEP && (a & Q1_ACT_SCREEN_SLEEP) && s.deadline_ms == 40000);
	q1_sm_event(&s, Q1_EV_SCREEN_OFF, 35100);          /* Android confirms */
	CHECK(s.state == Q1_STANDBY && s.deadline_ms == -1);
	a = q1_sm_event(&s, Q1_EV_PROX_ON, 50000);         /* put on: autowake */
	CHECK(s.state == Q1_MOUNTED && (a & Q1_ACT_SCREEN_WAKE));
	/* no confirmation: 5 s after the sleep request it goes to standby anyway */
	q1_sm_event(&s, Q1_EV_PROX_OFF, 60000);
	q1_sm_event(&s, Q1_EV_TIMER, 75000);
	q1_sm_event(&s, Q1_EV_TIMER, 80000);
	CHECK(s.state == Q1_STANDBY);
	/* autowake off: prox does not wake, power key (SCREEN_ON) does */
	q1_sm_init(&s, 15000, 0);
	q1_sm_event(&s, Q1_EV_SCREEN_OFF, 0);
	CHECK(q1_sm_event(&s, Q1_EV_PROX_ON, 1) == 0 && s.state == Q1_STANDBY);
	q1_sm_event(&s, Q1_EV_SCREEN_ON, 2);
	CHECK(s.state == Q1_MOUNTED);
	/* autosleep never (-1) */
	q1_sm_init(&s, -1, 1);
	q1_sm_event(&s, Q1_EV_PROX_ON, 0); q1_sm_event(&s, Q1_EV_PROX_OFF, 1);
	CHECK(s.state == Q1_UNMOUNTED && s.deadline_ms == -1);
	printf(fails ? "RESULT FAIL\n" : "RESULT PASS\n");
	return fails != 0;
}
