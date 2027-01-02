cd /home/claude/game; export DISPLAY=:7 VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json; timeout 100 godot --path . --audio-driver Dummy tests/trk.tscn 2>&1 | grep -E "STORE|ERROR" ; python3 -c "
import cv2,numpy as np;im=cv2.imread('/tmp/ruts.png',0);print(im.shape,im.max(),(im>20).mean())
y,x=np.where(im>100)
if len(x): cy,cx=int(y.mean()),int(x.mean());cv2.imwrite('/tmp/x.jpg',cv2.resize(im[max(cy-100,0):cy+100,max(cx-200,0):cx+200],None,fx=3,fy=3))"
