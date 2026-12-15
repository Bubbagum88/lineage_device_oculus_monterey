#!/bin/sh
# Builds the Oculus binder stand-ins (static aarch64). Needs gcc-aarch64-linux-gnu.
set -e
cd "$(dirname "$0")/../../tools/ovrstub" && sh build.sh
