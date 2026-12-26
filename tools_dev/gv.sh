#!/bin/bash
# gv.sh id : import and show the front wheel from two sides
cd /home/claude/game; godot --headless --path . --import 2>&1 | grep -iE "error" | head -5; cd ../tools; TW=900 SZ=900x900 ./wv.sh /tmp/l2.jpg 1 $1; TW=900 SZ=900x900 YAW=${2:--55} ./wv.sh /tmp/l3.jpg 1 $1; python3 -c "
import cv2,numpy as np; a=cv2.imread('/tmp/l2.jpg');b=cv2.imread('/tmp/l3.jpg'); cv2.imwrite('/tmp/l.jpg',np.hstack([a[:900,:900],b[:900,:900]]))"
