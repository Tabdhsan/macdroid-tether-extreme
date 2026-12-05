#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title MacDroid Share to Android
# @raycast.mode compact

# Optional parameters:
# @raycast.icon 🔁
# @raycast.packageName MacDroid

# Gives a plugged-in Android phone the Mac's internet over USB, or stops it
# (toggle). Needs `brew install gnirehtet`; first time, tap OK on the phone's
# VPN prompt. Calls the installed copy, so it works from any clone location.

M=/Library/PrivilegedHelperTools/macdroid/macdroid.sh
[ -x "$M" ] || { echo "MacDroid not installed: run sudo ./macdroid.sh install"; exit 1; }
"$M" share toggle 2>&1 | tail -n 1
