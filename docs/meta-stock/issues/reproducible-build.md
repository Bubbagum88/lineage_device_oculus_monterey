# Reproducible build from the tester's own firmware

Labels: build
Title: One script from your own v50 firmware to the image

Evidence: the image is built by hand with `debugfs` edits (see BUILD-FROM-YOUR-FIRMWARE.md). Unknown: an ordered script that does all of it and gives equal hashes on two machines. Test: run the script from scratch on a clean machine with a different person's dump and compare image hashes. No Meta file may enter the repository.
