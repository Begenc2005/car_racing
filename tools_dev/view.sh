#!/bin/bash
# view.sh OUT.jpg COLS "id,yaw,pitch,dist,fov;..."   yaw 0 = nose towards camera
rm -f /tmp/v_*.jpg; export VIEW="$3"; /home/claude/tools/run.sh res://tests/view.tscn ${4:-960x560} 500 60 | grep -E 'ERROR|error' | head -8; python3 /home/claude/tools/sheet.py $1 $2 ${5:-960} $(ls /tmp/v_*.jpg | sort -t_ -k2 -n)
