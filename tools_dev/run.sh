#!/bin/bash
# run.sh scene WxH timeout
export MALLOC_ARENA_MAX=2 MALLOC_TRIM_THRESHOLD_=262144 MALLOC_TOP_PAD_=262144 DISPLAY=:7 VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json LP_NUM_THREADS=2
pgrep Xvfb >/dev/null || (Xvfb :7 -screen 0 1920x1080x24 >/dev/null 2>&1 & sleep 1)
cd /home/claude/game; timeout ${3:-300} godot --path . ${XARG} --audio-driver Dummy ${FPS:+--fixed-fps $FPS} --windowed --resolution $2 $1 2>&1 | grep --line-buffered -vE 'ALSA|^$|llvmpipe|Godot Engine|vulkan' | stdbuf -oL head -${4:-25}
