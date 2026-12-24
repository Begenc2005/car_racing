#!/bin/bash
# solo.sh "tracks" "car:skill ..."  -> one AI car alone, 2 laps
cd /home/claude/game; one(){ IFS='|' read T C S <<< "$1"; TRACK=$T CAR=$C SK=$S timeout 280 godot --headless --fixed-fps 60 --path . --audio-driver Dummy res://tests/solo.tscn 2>&1 | grep -E "FINISH|TIMEOUT|SCRIPT ERROR|solo.gd"; }; export -f one
for t in $1; do for c in $2; do echo "$t|${c%%:*}|${c##*:}"; done; done | xargs -P 3 -I{} bash -c 'one "{}"'
