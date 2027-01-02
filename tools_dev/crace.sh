#!/bin/bash
# crace.sh track car [timeout]
cd /home/claude/game; PHYS=120 TRACK=$1 CAR=${2:-vesper} LAPS=1 TMAX=${TMAX:-900} timeout ${3:-900} godot --headless --fixed-fps 60 --path . --audio-driver Dummy res://tests/race.tscn > /tmp/cr_$1.log 2>&1; grep -E "FINISH|HITS|OFFW|WHERE|TIMEOUT|OFFROAD|SCRIPT ERROR|WRECK|TELE|RESP" /tmp/cr_$1.log | cut -c1-700 | head -14
