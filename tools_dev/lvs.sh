#!/bin/bash
# lvs.sh [COLS W H]: start fresh, draw everything in /tmp/lc.txt, stop early when something is broken
rm -f /tmp/lc; W=${PW:-1280}; H=${PH:-720}; PW=$W PH=$H /home/claude/tools/lv.sh start ${W}x$H | head -5; if grep -qE "SCRIPT ERROR|Parse Error|SHADER ERROR" /tmp/land.log || ! grep -q "WORLD READY" /tmp/land.log; then grep -E -A3 "ERROR|error" /tmp/land.log | head -12 | cut -c1-300; exit 1; fi; /home/claude/tools/lv.sh go ${1:-1} ${2:-1280} ${3:-720} | tail -4
