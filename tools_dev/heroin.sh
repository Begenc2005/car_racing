#!/bin/bash
# heroin.sh id... : put freshly built hero cars into the game
G=/home/claude/game; B=/home/claude/build/hero
for id in "$@"; do rm -f $G/assets/cars/hero/$id.glb.import $G/assets/cars/hero/${id}_*; cp $B/$id.glb $G/assets/cars/hero/; cp $B/$id.json $G/data/hero/; cp $B/${id}_rim.png $G/assets/cars/rims/; done
mkdir -p /tmp/bk1; cd /home/claude/tools; python3 - "$@" <<'P'
import sys,re
s=open('/home/claude/tools/blob.py').read(); s=s.replace("for glb,out,meta,hero in jobs:","ids=%r\nfor glb,out,meta,hero in [j for j in jobs if j[3] and os.path.basename(j[0])[:-4] in ids]:"%sys.argv[1:],1); open('/tmp/blob1.py','w').write(s)
P
/home/claude/tools/blender/blender -b -P /tmp/blob1.py 2>&1 | grep -E '^OK|Error'
cd $G; godot --headless --path . --import 2>&1 | grep -iE 'error|fail' | grep -vE 'ALSA|snd|audio' | head -10; python3 /home/claude/tools/fiximport.py; godot --headless --path . --import 2>&1 | grep -iE 'error|fail' | grep -vE 'ALSA|snd|audio' | head -10; ls -la assets/cars/hero | awk '{print $5,$9}' | grep -v import
