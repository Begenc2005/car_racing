#!/bin/bash
# newcar.sh id ex_x,ex_y,ex_z ws_y,ws_z : build, install, far body, plug
cd /home/claude/tools; ./blender/blender -b -P hero.py -- $1 2>&1 | grep -E "DONE|Error|error|UNMATCH|AOFIX|TAIL|PLATE|LINER|LINING|INFO $1|^FQ|^TRIS" | cut -c1-260
python3 -c "
import json; p='/home/claude/build/hero/$1.json'; d=json.load(open(p)); d['ex']=[$2]; d['ws']=[$3]; json.dump(d,open(p,'w'),indent=1)"
./heroin.sh $1 | grep -iE "^OK|error"; rm -f /home/claude/build/hero/orig_$1.glb; python3 gear_main.py $1 | grep -E "SAVED|Error"; ./blender/blender -b -P herofar.py -- $1 2>&1 | grep -E "^FAR|Error"; python3 plug.py $1; cd ../game; godot --headless --path . --import 2>&1 | grep -iE "error" | head -5
