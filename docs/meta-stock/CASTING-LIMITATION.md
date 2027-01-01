# Casting on the vanilla Meta-stock image: a limitation of Meta's account gating

Status: read-only diagnosis on a vanilla image (no Magisk, no Zygisk, SELinux permissive). Each claim is marked READ (seen in logs, decomp or a read-back on the headset) or INFERRED (reasoning from what was read).

## Symptom (READ)
Casting from the headset to a TV connects but shows a black screen and carries no sound. The TCP control connection to the receiver is made and the cast state reaches CASTING, but Horizon never starts the video encoder or the audio capture. The native call that sets up casting fails with "Context::Get: Called before context was initialized" and "No packagename set".

## What it is not (READ)
- Not the dual-homed receiver RTCP drop (no "unknown address" lines; the headset had one IP).
- Not the vrcast teardown crash (no such exception in the logs).

## Cause
1. READ: Horizon's platform plugin manager only calls its native platform init when the headset is docked AND (stored account credentials exist OR the enterprise setting `managed_device` is 2 or higher). The vanilla image has no accounts.
2. READ, experiment: `managed_device` was set to 2 through Meta's own preferences tool (the Oculus store, not Android settings) and restored to its previous value afterwards, verified by read-back. Native init then ran, and failed at the next step: the logged-in-user lookup threw CursorIndexOutOfBounds because no user object exists (`key_user_object` in `user_profile_shared_preferences`, served by the profile content provider). Result: "Failed to initialize Platform: -1".
3. READ: `local_account_mode_enabled_v1` only skips the sign-in step of first-time setup. It creates no user, so it does not satisfy either gate.
4. INFERRED: casting needs both a credentials-or-enterprise gate and a real logged-in user profile. This is Meta's own account gating in Horizon, not a bug in this port or in the Lineage base.

## Decisions
- We declined to forge credentials or a user profile. No substitute identity is built.
- The cast feedback shim stays parked. It only addresses the dual-homed-receiver RTCP stage, which is not what blocks casting here. It would also need a Zygisk-free loading route (INFERRED: a Horizon wrapper or preload) because this image has no Zygisk.
- Context: the broader goal is to run Meta's stack without a Meta login. Casting is the one feature found so far that resists it.

## Options left
- Sign in to a real account (not done on test images, see the account plan).
- Cast another way, for example PC-side mirroring.
