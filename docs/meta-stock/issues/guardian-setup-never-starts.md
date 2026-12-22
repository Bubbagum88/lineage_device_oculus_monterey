# Guardian setup never starts

Labels: guardian
Title: Guardian setup does not start on boot or from the tile (stuck NotInSetup)

## Evidence so far
- measured (logs, image 28): the Guardian state machine `GuardianSetup` stays `NotInSetup`; a tile click gives only a force-show cycle. Guardian's active boundary is invalid (0 polygons) and the system raises SETUP_ACTIVE every tick ("active guardian not valid"), but VrShell's own `setupActive` stays false and the shell stays in its desktop flow.
- measured: the dialog panel works (the "adjust" dialog drew); Guardian publishes no setup dialog.
- measured: "Couldn't switch to room-scale" appears when there is no stored boundary (expected).
- read (decomp): the intended chain is tile click, `guardian-adjust` dialog result, `systemux://guardian/switch-roomscale` or `stationary-setup`, then `SetGuardianMode` and `StartGuardianSetup`.
- read: 20 Guardian gatekeepers are all off (server config absent); none is shown to gate the setup dialog.

## Unknown
Which step of the chain does not fire; whether first-time-setup state (NUX flags) or the missing NuxOta back-fill blocks it; whether a gatekeeper default is involved.

## Test that would settle it
After image 30 (NuxOta registered) with the NUX flags reset: does the first-boot flow offer Guardian setup? If not, set `persist.oculus.log_guardian_flows=1`, click the tile once, and pull one full bundle; look for the `systemux://guardian/` result lines.
