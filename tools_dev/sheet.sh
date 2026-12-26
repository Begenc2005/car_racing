cd /home/claude/game; rm -f /tmp/tl_*.png; godot --headless --path . --import 2>&1 | grep -i "error" | head -5
export DISPLAY=:7 VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json; timeout 300 godot --path . --audio-driver Dummy --resolution 640x400 res://tests/tline.tscn 2>&1 | grep -i error | head -5
python3 - <<'P'
import cv2,glob,numpy as np
L=sorted(glob.glob('/tmp/tl_*.png')); T=[]
for f in L:
    a=cv2.imread(f); a=a[90:330,120:520]; a=cv2.resize(a,None,fx=1.2,fy=1.2,interpolation=cv2.INTER_CUBIC); cv2.putText(a,f[8:-4],(8,24),0,.7,(0,0,255),2); T.append(a)
while len(T)%5: T.append(T[0]*0)
cv2.imwrite('/tmp/c.jpg',np.vstack([np.hstack(T[i:i+5]) for i in range(0,len(T),5)]))
P
