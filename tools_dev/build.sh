#!/bin/bash
# full export + split into engine / core / data packs
cd /home/claude/game; rm -f ../out/MeridianRush.exe; timeout 550 godot --headless --path . --export-release "Windows Desktop" ../out/MeridianRush.exe 2>&1 | grep -iE "error" | grep -vE "ALSA|snd|leaked"; python3 /home/claude/tools/split.py /home/claude/out/MeridianRush.exe /home/claude/out/split ${1:-75}
