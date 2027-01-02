#!/bin/bash
cd /home/claude/game; for f in "$@"; do timeout 60 godot --headless --path . --check-only --script res://$f 2>&1 | grep -E -A1 "SCRIPT ERROR: Parse Error" | grep -vE "^--" | cut -c1-260 | head -${N:-12}; done
