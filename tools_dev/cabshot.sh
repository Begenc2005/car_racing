#!/bin/bash
# cabshot.sh WxH : draws the cockpits listed in /tmp/cab.txt to /tmp/c_NAME.jpg
export MALLOC_ARENA_MAX=2 DISPLAY=:7 VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json LP_NUM_THREADS=2; cd /home/claude/game
(for i in $(seq 200); do sleep 2; grep -qE "SCRIPT ERROR|Parse Error" /tmp/cab.log 2>/dev/null && { sleep 1; pkill -f tests/cab.tscn; break; }; pgrep -f tests/cab.tscn >/dev/null || [ $i -lt 5 ] || break; done) &
timeout ${T:-550} godot --path . --audio-driver Dummy --windowed --resolution ${1:-1280x720} res://tests/cab.tscn > /tmp/cab.log 2>&1; grep -E "ERROR|SHOT|CAB" /tmp/cab.log | sort | uniq -c | cut -c1-240 | head -20
