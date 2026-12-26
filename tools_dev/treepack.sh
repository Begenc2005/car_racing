#!/bin/bash
# after treecard.py acer linden: pack meshes, distant pictures, import
cd /home/claude/city; python3 trees.py 2>&1 | grep -E "Error|line|linden|acer" ; cd /home/claude/game; OUTN=_new timeout 120 godot --headless --path . -s res://tools/build_props.gd 2>&1 | tail -1; timeout 300 godot --headless --path . --import 2>&1 | grep -iE "error" | head -5
