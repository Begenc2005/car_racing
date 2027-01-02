# the outer rim of the road strip dives under the meadow, so that grass can grow right up to the shoulder (run after export.py / draw.py)
import json,numpy as np
G='/home/claude/game/build_src/canyon/'; J=json.load(open(G+'mesh.json')); H=np.fromfile(G+'height.bin',np.uint16).reshape(4096,4096).astype(np.float32)/65535*1600-150; f=open(G+'mesh.bin','r+b'); n=0
def ht(x,z):
    u=np.clip((x+4096)*.5-.5,0,4094.9);v=np.clip((z+4096)*.5-.5,0,4094.9);i=u.astype(int);j=v.astype(int);a=u-i;b=v-j; return (H[j,i]*(1-a)+H[j,i+1]*a)*(1-b)+(H[j+1,i]*(1-a)+H[j+1,i+1]*a)*b
for e in J['mesh']:
    if e['kind']!='road': continue
    nv=e['nv']; f.seek(e['off']); v=np.frombuffer(f.read(nv*12),np.float32).reshape(-1,3).copy(); f.seek(e['off']+nv*32); u2=np.frombuffer(f.read(nv*8),np.float32).reshape(-1,2); h=ht(v[:,0]+e['o'][0],v[:,2]+e['o'][2])-e['o'][1]; m=(u2[:,0]<-2.5)&(v[:,1]>h-.16)&(v[:,1]<h+1.2); v[m,1]=h[m]-.16; n+=m.sum(); f.seek(e['off']); f.write(v.tobytes())
print('rim points lowered',n)
