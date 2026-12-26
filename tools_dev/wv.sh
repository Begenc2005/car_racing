#!/bin/bash
# wv.sh OUT COLS ids... : straight look at the front left wheel of each car (YAW env)
O=$1; C=$2; shift 2
V=$(python3 - "$@" <<'P'
import json,sys,os,math
r=[]; y=float(os.environ.get('YAW','-78'))
for c in sys.argv[1:]:
    m=json.load(open(f'/home/claude/game/data/hero/{c}.json')); w=m['wheels']['FL']; x,yy,z=w[0],w[2],-w[1]
    # the view looks at (0,ty,tz): shift tz so that the wheel sits in the middle
    t=math.radians(y); k=x/ math.sin(t) if abs(math.sin(t))>.1 else 0
    r.append(f"{c},{y},3,{float(os.environ.get('DIST','2.8'))},{float(os.environ.get('FOV','17'))},{yy:.3f},{z+k*math.cos(t):.3f}")
print(';'.join(r))
P
)
timeout 580 ./view.sh $O $C "$V" ${SZ:-700x700} ${TW:-640}
