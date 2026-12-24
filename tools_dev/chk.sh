#!/bin/bash
# parse-check gd files quickly
cd /home/claude/game; timeout 90 godot --headless --path . --import >/dev/null 2>&1; rc=0
for f in "$@"; do o=$(timeout 40 godot --headless --path . --check-only --script "$f" 2>&1 | grep -E 'Error|error' | grep -vE 'ALSA|snd'); if [ -n "$o" ]; then echo "== $f"; echo "$o" | head -12; timeout 40 godot --headless --path . --check-only --script "$f" 2>&1 | grep -E 'at: GDScript' | head -12; rc=1; fi; done; exit $rc
