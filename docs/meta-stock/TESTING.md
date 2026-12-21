# Testing a meta-stock image

The image carries a selftest (`/system/bin/meta20-selftest.sh`, output `/sdcard/selftest20.txt`) that runs at 60, 120 and 300 seconds after boot (results `/sdcard/selftest20.txt`, and `selftest20-all.txt`), plus `su -c meta20-selftest-now` for one more pass on demand (`/sdcard/selftest20-now.txt`) and `su -c meta20-bundle` to pack the diagnostics. Meaning of each result line:

| Line | PASS means | FAIL / INFO means |
|---|---|---|
| `services_up` | The expected services (list in `/system/etc/meta20-expected-services.txt`) are running | A service is missing. Known on 28: charger, update_verifier, health HAL, wait_for_keymaster are not running by design; `wifitelemetry` restarts |
| `no_crashloop` | No service restarts in a loop | A service restarts repeatedly (known: `wifitelemetry`) |
| `controllers` | Every controller the sensor hub reports connected is also listed by the tracking service | A connected controller is not tracked. A controller with a flat battery is not connected, so it is not counted |
| `systemux`, `bar` | Meta's SystemUX and the shell bar are up | The shell did not draw |
| `screencap` | A screenshot is a valid PNG | Needs `persist.oculus.disableProtected=1` |
| `net_ping`, `dns_meta` | Internet and Meta's hostnames resolve | No Wi-Fi |
| `tcp443_meta` | TCP 443 to Meta's host opens | On images before 27 this check was wrong (it can say closed while TLS works); trust the curl TLS line |
| `no_delayed_reboot` | No NuxOta "delayed reboot" log lines | A reboot loop may be coming |
| `reboot_watch` | Uptime only grows between samples | The device rebooted between samples |
| `nuxota_pm`, `nuxota_log` | INFO: whether NuxOta is registered and what it logged | `registered=0` means NuxOta is not installed by pm |
| `crash_counts`, `avc` | INFO: tombstones, ANRs, SELinux denials (SELinux is permissive) | Large new counts are worth reporting |

Other lines are information, not pass/fail. A FAIL is a lead, not a verdict; read the log line behind it.

## Manual checks after boot

Head tracking (`getheadtrackingdata` valid), controllers (`trackinginterface_cli ls`), keyboard, passthrough from quick settings, Wi-Fi join, and a screenshot. The full list is [RELEASE-CHECKLIST.md](RELEASE-CHECKLIST.md).
