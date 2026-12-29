#!/bin/bash
# see.sh [-r] "cmds with shot:a1 .. a4" COLS W H : run in the live session (or restart it with -r), tile the shots into /tmp/t.jpg
cd /home/claude/tools; python3 tabs.py; R=0; [ "$1" = -r ] && { R=1; shift; }
N=$(echo "$1" | tr ';' '\n' | grep '^shot:' | cut -d: -f2); for n in $N; do rm -f /tmp/ui_$n.jpg; done; rm -f /tmp/t.jpg
if [ $R = 1 ] || ! pgrep -f scenes/main.tscn >/dev/null; then timeout 570 ./cap.sh ${PRE:-0} "$1" ${WH:-1280x720} | tail -12; else ./live.sh "$1" 540 | tail -12; fi
F=""; for n in $N; do [ -f /tmp/ui_$n.jpg ] && F="$F /tmp/ui_$n.jpg"; done; [ -n "$F" ] && python3 tile.py /tmp/t.jpg ${2:-2} ${3:-1000} ${4:-562} $F; ls -la /tmp/t.jpg
