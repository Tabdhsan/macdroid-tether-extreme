#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title MacDroid Status
# @raycast.mode inline
# @raycast.refreshTime 30s

# Optional parameters:
# @raycast.icon 📱
# @raycast.packageName MacDroid

# Shows MacDroid's state in Raycast's root search, refreshed every 30s:
# ON with latency and exit IP, starting, or OFF. Read-only, no sudo.
# Calls the installed copy, so it works from any clone location.

M=/Library/PrivilegedHelperTools/macdroid/macdroid.sh
[ -x "$M" ] || { echo "MacDroid not installed: run sudo ./macdroid.sh install"; exit 1; }
"$M" status 2>&1 | head -n 1
