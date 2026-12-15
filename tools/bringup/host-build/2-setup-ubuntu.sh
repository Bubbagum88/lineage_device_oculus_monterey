#!/bin/bash
# Step 2 (inside WSL: `wsl -d Ubuntu-20.04`): build packages for LineageOS 17.1.
# Package list from the LineageOS build guide for 17.1-era branches.
set -e
sudo apt-get update
sudo apt-get install -y bc bison build-essential ccache curl flex g++-multilib gcc-multilib \
  git gnupg gperf imagemagick lib32ncurses5-dev lib32readline-dev lib32z1-dev liblz4-tool \
  libncurses5 libncurses5-dev libsdl1.2-dev libssl-dev libxml2 libxml2-utils lzop pngcrush \
  rsync schedtool squashfs-tools xsltproc zip zlib1g-dev python2 python3 unzip
# Android 10's build still calls `python` and expects Python 2.
sudo ln -sf /usr/bin/python2 /usr/local/bin/python
mkdir -p ~/bin
curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo > ~/bin/repo
chmod a+x ~/bin/repo
grep -q 'HOME/bin' ~/.bashrc || echo 'export PATH="$HOME/bin:$PATH"' >> ~/.bashrc
grep -q USE_CCACHE ~/.bashrc || cat >> ~/.bashrc <<'B'
export USE_CCACHE=1
export CCACHE_EXEC=/usr/bin/ccache
B
ccache -M 50G
git config --global user.name >/dev/null || git config --global user.name "builder"
git config --global user.email >/dev/null || git config --global user.email "builder@localhost"
echo "Done. Close and reopen the WSL window, then run 3-sync-and-build.sh."
