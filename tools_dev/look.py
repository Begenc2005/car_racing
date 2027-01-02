# look.py name tx tz dist bearing_deg camh pitch fov tod  -> lc line (camera placed at bearing from target, looking at it, height rel. to ground)
import sys,math
n,tx,tz,d,b,h,p,f,t=sys.argv[1:10]; tx,tz,d,b=float(tx),float(tz),float(d),math.radians(float(b))
cx,cz=tx+d*math.sin(b),tz+d*math.cos(b); yaw=-math.degrees(math.atan2(cx-tx,cz-tz)); print(n,round(cx,1),h,round(cz,1),round(yaw,1),p,f,t,'rel')
