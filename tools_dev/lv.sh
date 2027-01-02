#!/bin/bash
# lv.sh start [WxH] | lv.sh go (reads /tmp/lc, waits, makes /tmp/lt.jpg from all shots, COLS) | lv.sh stop
export MALLOC_ARENA_MAX=2 MALLOC_TRIM_THRESHOLD_=262144 MALLOC_TOP_PAD_=262144 DISPLAY=:7 VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json LP_NUM_THREADS=2
case $1 in
 stop) pkill -f "tests/land.tscn"; exit;;
 start) pkill -f "tests/land.tscn"; sleep 1; cd /home/claude/game; LAND=${LAND:-canyon} LIVE=1 setsid nohup godot --path . --audio-driver Dummy --windowed --resolution ${2:-1280x720} res://tests/land.tscn > /tmp/land.log 2>&1 &
   for i in $(seq 190); do grep -qE "WORLD READY|SCRIPT ERROR|Parse Error" /tmp/land.log && break; sleep 3; done; grep -E "READY|ERROR|SHADER|error" /tmp/land.log | head -12 | cut -c1-260;;
 go) N=$(grep -vE "^(resh|car|plants|glob|bolt|season|ruts|#)" /tmp/lc.txt | awk "{n=(\$1==\"trk\")?\$2:\$1; print \"/tmp/l_\"n\".jpg\"}"); for f in $N; do [ -e $f ] && rm $f; done; for q in $(seq 100); do [ -e /tmp/lc ] || break; sleep 1; done; cp /tmp/lc.txt /tmp/lc.tmp; mv /tmp/lc.tmp /tmp/lc; echo "$N" > /tmp/lc.n;&
 wait) N=$(cat /tmp/lc.n); for i in $(seq 265); do m=0; for f in $N; do [ -e $f ] || m=1; done; [ $m = 0 ] && break; pgrep -f tests/land.tscn >/dev/null || break; sleep 2; done; sleep 2; [ $m = 1 ] && echo "NOT ALL READY - run wait again"; grep -E "ERROR|SHADER|error" /tmp/land.log | tail -4 | cut -c1-260; python3 /home/claude/tools/tile.py /tmp/lt.jpg ${2:-2} ${3:-1000} ${4:-562} $N;;
esac
