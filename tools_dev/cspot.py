import json,sys,numpy as np
T=json.load(open('/home/claude/game/data/tracks.json'))[sys.argv[1]]; c=np.array(T['c']).reshape(-1,3); k=np.array(T['k']); w=np.array(T['w']); N=json.load(open('/home/claude/game/data/canyon.json'))['nodes']; n=len(c)
for i in map(int,sys.argv[2:]):
    a=slice(max(i-12,0),i+12); p=c[i]; nd=min(N,key=lambda q:np.hypot(N[q][0]-p[0],N[q][1]-p[2])); print(i,np.round(p,1),'minR %.0f'%(1/np.abs(k[a]).max()),'w %.1f'%w[i],'grade %.2f'%((c[(i+4)%n,1]-c[i-4,1])/24),'node',nd,round(np.hypot(N[nd][0]-p[0],N[nd][1]-p[2])))
bad=np.where(np.abs(k)>1/14)[0]; g=np.split(bad,np.where(np.diff(bad)>3)[0]+1) if len(bad) else []
print('tight',[(int(q[0]),int(q[-1]),round(1/np.abs(k[q]).max(),1)) for q in g])
