#!/bin/bash
# movie.sh NAME WxH FPS "cmds" [timeout]: films a scripted session with sound (one frame after the other, however long each takes)
/home/claude/tools/ovr.sh ${2%x*} ${2#*x}; export DISPLAY=:7 VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json LP_NUM_THREADS=2 MR_TEST="$4"
pgrep Xvfb >/dev/null || (Xvfb :7 -screen 0 1920x1080x24 >/dev/null 2>&1 & sleep 1)
mkdir -p /home/claude/mov; cd /home/claude/game; rm -f /home/claude/mov/$1.avi
timeout ${5:-7200} godot --path . --windowed --resolution $2 --write-movie /home/claude/mov/$1.avi --fixed-fps $3 res://scenes/main.tscn 2>&1 | while IFS= read -r l; do echo "$l T@$(date +%T)"; done | grep --line-buffered -E "MARK|SHOT|ERROR|TOOK|sim "  > /home/claude/mov/$1.log; echo DONE >> /home/claude/mov/$1.log
