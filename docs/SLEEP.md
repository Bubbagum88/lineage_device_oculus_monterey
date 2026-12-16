# Sleep when the headset is taken off

Status: state machine written and host-tested (`tools/q1sleepd/`). The daemon `q1sleepd.cpp` is
written but NOT compiled (no AOSP tree here) and nothing is tested on a headset. Treat it as a draft
that needs a build fix pass.

## What stock does (read from the v50 decompile, not seen on a headset)
- The sensors HAL exposes the MCU's prox sensor as a power-state callback with four events:
  system up, system down, prox on (put on), prox off (taken off). Kernel node
  `/dev/syncboss_powerstate0`, which the HAL opens.
- A power service keeps four states: MOUNTED, UNMOUNTED, STANDBY, WAITING_FOR_SLEEP.
  - prox off in MOUNTED -> UNMOUNTED, and starts the auto-sleep timer (setting in seconds, default
    15, -1 = never).
  - prox on in UNMOUNTED -> MOUNTED. From STANDBY it wakes only if the auto-wake setting is on
    (default on).
  - timer in UNMOUNTED -> WAITING_FOR_SLEEP: calls Android `goToSleep()`, then waits 5 s for the
    screen-off broadcast; at the end of the 5 s it goes to STANDBY regardless.
  - SCREEN_OFF from anywhere -> STANDBY; SCREEN_ON in STANDBY -> MOUNTED if the last prox event was
    "on", else UNMOUNTED. Leaving STANDBY calls `wakeUp()`.
  - It also publishes the state to clients (trackingservice-side libraries map it to
    RUNNING / STANDBY / SLEEP), and holds wake-lock intents (mounted / unmounted, capped 300 s).
- "Low power" is Android's normal screen-off suspend. No separate Quest power mode was found there.

## Lineage today (from logs/vr-survey and overnight boot logs)
- Kernel: prox cal pushed (canc 20, thdl 31, thdh 44), "Enabling powerstate events", has-prox true.
- The `IPowerstate` HAL is registered. Nothing listens, so nothing sleeps the screen.
- `tools/ovrstub` stands in for the power service toward Meta's tracking stack. It reports a fixed
  state and switches on SIGUSR1 (RUNNING), SIGHUP (STANDBY), SIGUSR2 (SLEEP).

## Plan: a separate layer, `q1sleepd`
- Core: `q1sleep_sm.[ch]`, pure logic, same transitions as above. Wake locks are left out for now.
- Outputs (to write): screen sleep/wake by `input keyevent 223/224`; on Q1_ACT_NOTIFY signal ovrstub
  (MOUNTED -> SIGUSR1, STANDBY/UNMOUNTED/WAITING -> as agreed with the tracking side; needs a check
  of what trackingservice does with STANDBY).
- Inputs (to write): screen on/off from Android; settings from properties (`persist.q1.autosleep_s`,
  `persist.q1.autowake`). Prox: see open question.
- Decided (a): hwbinder client. Codes from the generated Java interface: IPowerstate 1 register,
  2 unregister, 3 isMounted, 4 setBackoff(int), 5 setEnabled(bool); callback 1 oneway
  notifyPowerstateEvent(int32): 0 up, 1 down, 2 prox on, 3 prox off.
- Run: `q1sleepd -l -v` (log only, rc file, `setprop ctl.start q1sleepd`), read `logcat -s q1sleepd`.
  Only after the events look right, `-a`. Gap: Android's own screen on/off (power key) is not fed to
  the state machine yet.
- Was open, now settled: how to read prox. Options: (a) a hwbinder client for
  `IPowerstate` (needs its transaction codes; they are not in the tree), (b) read
  `/dev/syncboss_powerstate0` ourselves (message format is only known from strings), (c) a small
  Java or shell shim in Meta's userspace. (a) matches stock. A first run with `-v` logging the
  events the HAL already sends would settle it.

Test: `cd tools/q1sleepd && gcc -o /tmp/t test_sm.c q1sleep_sm.c && /tmp/t`
