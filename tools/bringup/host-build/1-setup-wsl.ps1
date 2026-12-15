# Step 1 (Windows PowerShell, run as administrator): Ubuntu 20.04 in WSL2, stored on E:.
# A LineageOS 17.1 build needs ~300 GB; WSL's default disk lives on C:, so the
# distro is moved to <WSL_DIR>\Ubuntu-20.04 before anything big goes in it.
cd <PROJECT_DIR>\ports\lineageos

wsl --install -d Ubuntu-20.04 --no-launch
# If this was the first WSL install, Windows asks for a reboot. Reboot, then run
# this script again from here.

# First launch: it asks you for a Linux user name and password. Type `exit`
# when you get a prompt.
ubuntu2004.exe

wsl --shutdown
New-Item -ItemType Directory -Force <WSL_DIR> | Out-Null
wsl --export Ubuntu-20.04 <WSL_DIR>\ubuntu2004.tar
wsl --unregister Ubuntu-20.04
wsl --import Ubuntu-20.04 <WSL_DIR>\Ubuntu-20.04 <WSL_DIR>\ubuntu2004.tar --version 2
Remove-Item <WSL_DIR>\ubuntu2004.tar
wsl -l -v
