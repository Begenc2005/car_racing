#!/bin/bash
cd /home/claude/game; run(){ PHYS=${PHYS:-120} EV=$1 timeout 280 godot --headless --fixed-fps 60 --path . --audio-driver Dummy res://tests/race.tscn 2>&1 | grep -E "EVENT|GRADE|FINISH|TIMEOUT|SCRIPT ERROR|race.gd|elim" | cut -c1-600 > /tmp/ev${PHYS:-120}_$1.log; }; export -f run
seq $1 $2 | xargs -P 2 -I{} bash -c 'run {}'
for i in $(seq $1 $2); do cat /tmp/ev${PHYS:-120}_$i.log | grep -v "eliminated"; done
