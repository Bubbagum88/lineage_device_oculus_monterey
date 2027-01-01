# Meta server steps and account sign-in

Labels: meta-server
Title: Account sign-in, registration, default apps, Store and casting are untested

## Evidence so far
- measured: internet works; TLS to Meta's host answers (HTTP 400 to a bare request, certificate verify 0). No sign-in was tried.
- measured: remote-config fetches time out at boot and fall back to code defaults; device-auth credential fetch failed once before Wi-Fi was up.
- read: a remote-wipe poller runs from boot and polls a token every 5 s then every 5 min.

## Unknown
What the remote-wipe service does when a wipe request arrives for the account (guess: it could act on this slot). Whether registration, default app pulls, Store and unpatched casting work.

## Rule
Do **not** sign in with a real account on a test image until the remote-wipe service has been read and this issue says it is safe. Tokens never go in logs, issues or chat.

## Test
Read the service's decomp first (no headset). Then, one step at a time on a spare account if possible: registration, app pull, Store, casting.
