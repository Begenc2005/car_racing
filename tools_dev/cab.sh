#!/bin/bash
# cab.sh id... : build cockpits and import them
cd /home/claude/cockpit; python3 full.py "$@" > /tmp/full.log 2>&1 || { tail -5 /tmp/full.log; exit 1; }; grep -vE "^[0-9]+ s$" /tmp/full.log | tail -${N:-16}; python3 lens.py "$@" | grep -i "no glass"; cd /home/claude/game; godot --headless --path . -s tools/build_cab.gd -- "$@" 2>&1 | grep -E "cab |SCRIPT|ERROR: [^P0-9]"
