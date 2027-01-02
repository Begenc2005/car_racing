#!/bin/bash
# ck.sh COLS id... : build, import, look forward and to the right
C=$1; shift; /home/claude/tools/cab.sh "$@" || exit 1; rm -f /tmp/cab.txt; F=""; for i in "$@"; do echo "$i ${i}1 0 -8 68 day" >> /tmp/cab.txt; echo "$i ${i}2 30 -22 62 day" >> /tmp/cab.txt; F="$F /tmp/c_${i}1.jpg /tmp/c_${i}2.jpg"; done; rm -f $F; T=${T:-400} /home/claude/tools/cabshot.sh 1280x720 | grep -vE "SHOT|CAB|Killed"; python3 /home/claude/tools/tile.py /tmp/x.jpg $C ${W:-960} ${H:-540} $F
