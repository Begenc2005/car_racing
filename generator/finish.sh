#!/bin/bash
# after ./bake: tunnel fixes, packing, engine files, import
cd /home/claude/gi; cp out_r.bin out_r0.bin; python3 tunnel.py 2>&1 | tail -1; python3 tunnel2.py 2>&1 | tail -1; mv out_v2.bin out_v.bin; python3 pack.py 2>&1 | tail -1; cd ../game; timeout 500 godot --headless --path . --script tools/build_gi.gd 2>&1 | grep -vE "^$|Godot|leaked|at:" | tail -2; timeout 500 godot --headless --path . --import 2>&1 | grep -iE "^ERROR|SHADER ERR|SCRIPT ERR" | head
