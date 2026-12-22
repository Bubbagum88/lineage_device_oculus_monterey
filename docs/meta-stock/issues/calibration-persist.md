# calibrationserver aborts: /persist is read-only

Labels: workaround
Title: Online calibration cannot be written

Evidence (logs): `calibrationserver` aborts with SIGABRT ("Failed to write online calibration data"); `/persist` is mounted read-only and we never write it. Tracking logs "treating initial calibration as nominal". Unknown: effect on tracking and passthrough accuracy. Test: compare tracking error with a writable calibration location (never `persist` itself) or a bind-mounted copy.
