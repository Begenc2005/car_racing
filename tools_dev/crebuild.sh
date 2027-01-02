#!/bin/bash
# crebuild.sh : canyon roads changed -> everything that hangs on them, engine files last
set -e; cd /home/claude/canyon; G=/home/claude/game
python3 carve.py | tail -1; python3 mesh2.py | tail -1; python3 tracks.py | grep -E "^   L|lanes" ; python3 extra.py | tail -1
[ -f /tmp/aux.npy ] || python3 albedo.py 2>&1 | grep blocks; python3 maps.py; (cd st; python3 canyon_st.py | tail -1); ./horizon vis; cp out/vis.bin $G/build_src/canyon/; python3 place.py | tail -1
./horizon day 214.3 48 .018; ./horizon golden 218.5 11 .016; ./horizon dusk 217.4 9 .05; ./horizon night 130 42 .03; ./horizon overcast 212.5 42 .5
for q in "day 214.3 48" "golden 218.5 11" "dusk 217.4 9" "night 130 42"; do ./shade $q; done
python3 - <<'P'
import numpy as np,shutil,os
o='/home/claude/canyon/out/'; T='/home/claude/game/build_src/canyon/'
for t in('day','golden','dusk','overcast','night'):
    r=np.fromfile(o+'sun_%s.bin'%t,np.uint8); g=np.fromfile(o+'shade_%s.bin'%t,np.uint8) if t!='overcast' else np.full(len(r),255,np.uint8); np.stack([r,g],1).tofile(T+'sunw_%s.bin'%t)
    if os.path.exists(o+'tiles_%s.bin'%t): shutil.move(o+'tiles_%s.bin'%t,T+'tiles_%s.bin'%t)
P
python3 export.py | tail -1; python3 verge.py; python3 lift.py | cut -c1-50; cd $G; REGION=canyon godot --headless --path . -s tools/build_land.gd -- mesh far struct maps vis place h11 shade 2>&1 | grep -E "SCRIPT|roads.scn|built.scn"; echo REBUILT
