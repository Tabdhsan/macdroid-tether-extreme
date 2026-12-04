#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title MacDroid Toggle
# @raycast.mode compact

# Optional parameters:
# @raycast.icon 📱
# @raycast.packageName MacDroid

# Turns MacDroid on or off. No password needed after the one-time
# `sudo ./macdroid.sh install`.
# Calls the installed copy, so it works from any clone location.

M=/Library/PrivilegedHelperTools/macdroid/macdroid.sh
[ -x "$M" ] || { echo "MacDroid not installed: run sudo ./macdroid.sh install"; exit 1; }
"$M" toggle 2>&1 | tail -n 1
