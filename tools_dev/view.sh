#!/bin/bash
# view.sh OUT.jpg COLS "id,yaw,pitch,dist,fov;..."   yaw 0 = nose towards camera
rm -f /tmp/v_*.jpg; export VIEW="$3"; /home/claude/tools/run.sh res://tests/view.tscn ${4:-960x560} ${6:-900} 60 | grep -E 'ERROR|error' | head -8; python3 /home/claude/tools/svsheet.py $1 $(ls /tmp/v_[0-9]*.jpg | sort -t_ -k2 -n)
