#!/bin/bash
# full world rebuild: city -> meshes -> light bake.  world.sh "bake args"
set -e
cd /home/claude/city; python3 city.py | tail -1; python3 bake.py | tail -1; python3 export.py | tail -1; [ -f /home/claude/city/post.py ] && python3 post.py
cd /home/claude/game; timeout 200 godot --headless --path . --script tools/build_city.gd 2>&1 | grep -E 'save'
cd /home/claude/gi; python3 prep.py | tail -1; ./bake ${1:-24 64 48 96 128} | tail -1; python3 pack.py | tail -1; cd /home/claude/game; godot --headless --path . --script tools/build_gi.gd 2>&1 | grep -E "night"
