#!/bin/bash
# maps -> visibility -> structures -> plants -> shade -> engine files
set -e; cd /home/claude/land; g++ -O3 -march=native -ffast-math -fopenmp shade.cpp -o shade
python3 st/st.py | grep -vE "^\{|^house [0-9]" > /tmp/a_st.log; python3 maps.py; ./horizon vis; cp out/vis.bin ../game/build_src/land/vis.bin
python3 place.py | tail -3; python3 grassmap.py; python3 sil.py | tail -1
for q in "day 214.3 48" "golden 218.5 11" "dusk 217.4 9" "night 130 42"; do ./shade $q; done
python3 - <<'P'
import numpy as np,shutil
o='/home/claude/land/out/'; T='/home/claude/game/build_src/land/'
for t in('day','golden','dusk','overcast','night'):
    r=np.fromfile(o+'sun_%s.bin'%t,np.uint8); g=np.fromfile(o+'shade_%s.bin'%t,np.uint8) if t!='overcast' else (255*(1-.75*np.fromfile(o+'canopy.bin',np.float32))).astype(np.uint8); np.stack([r,g],1).tofile(T+'sunw_%s.bin'%t)
    if t!='overcast': shutil.move(o+'tiles_%s.bin'%t,T+'tiles_%s.bin'%t)
P
python3 verge.py; python3 lift.py
python3 cliffs.py place; python3 cliffcheck.py fix
