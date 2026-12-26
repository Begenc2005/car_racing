#!/bin/bash
# sndrec.sh OUT.wav [env ...]: race sound recorded in step with the simulation
o=$1; shift; rm -rf /tmp/mv; mkdir -p /tmp/mv; cd /home/claude/game; timeout 30 godot --headless --path . --check-only --script tests/snd.gd 2>&1 | grep -A1 "Parse Error" && exit 1
env DISPLAY=:7 VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json "$@" timeout 580 godot --path . --resolution 160x90 --write-movie /tmp/mv/a.avi --fixed-fps 60 tests/snd.tscn 2>&1 | grep -vE "^$|Godot|Vulkan|ALSA|Movie|dbus" | cut -c1-${W:-600} | tail -${T:-12}
ffmpeg -v error -y -i /tmp/mv/a.avi -vn $o; ffprobe -v error -show_entries format=duration -of csv=p=0 $o; ffmpeg -i $o -af volumedetect -f null - 2>&1 | grep -E "mean|max_vol"
