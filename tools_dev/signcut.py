# signcut.py : warning triangles and speed limits get their real outline (they were square plates); the church goes out of the structures
import json,numpy as np,math,shutil,os
D='/home/claude/game/build_src/land/'; J=json.load(open(D+'struct.json')); B=open(D+'struct.bin','rb').read(); S=2048.
tri=[(x*400,528) for x in range(5)]+[(0,928)]; cir=[(400+i*400,928) for i in range(4)]
def chamfer(P,k=.045):
    o=[]; n=len(P)
    for i in range(n):
        a,b,c=np.array(P[i-1],float),np.array(P[i],float),np.array(P[(i+1)%n],float); o+=[b+(a-b)*k,b+(c-b)*k]
    return o
c0=np.array([192.,231.]); T=[tuple((c0+(np.array(p,float)-c0)*.984)/384) for p in((10,340),(374,340),(192,14))]; TP=chamfer(T); CP=[(.5+.471*math.cos(-a),.5+.471*math.sin(-a)) for a in np.linspace(0,2*math.pi,24,endpoint=False)]   # counter-clockwise as the reader sees it, v downwards
out=bytearray(); N=0; M=[]
for e in J['mesh']:
    if str(e['n']).startswith('house17'): continue
    o=int(e['off']); nv,ni=int(e['nv']),int(e['ni']); g=lambda c,k,t=np.float32:np.frombuffer(B,t,c*nv if t==np.float32 else c,k).reshape(-1,c if t==np.float32 else 1)
    p=np.frombuffer(B,np.float32,nv*3,o).reshape(-1,3); n=np.frombuffer(B,np.float32,nv*3,o+nv*12).reshape(-1,3); u=np.frombuffer(B,np.float32,nv*2,o+nv*24).reshape(-1,2); l=np.frombuffer(B,np.float32,nv*2,o+nv*32).reshape(-1,2); c=np.frombuffer(B,np.float32,nv*4,o+nv*40).reshape(-1,4); ix=np.frombuffer(B,np.int32,ni,o+nv*56).reshape(-1,3)
    kill=np.zeros(nv,bool); ap,an,au,al,ac,ai=[],[],[],[],[],[]; k=nv
    for i in np.where((np.abs(l[:,0]-10)<.1)&(np.abs(l[:,1]-2)<.1))[0]:
        if kill[i] or i+3>=nv: continue
        x0,y1=u[i]*S; x1,_=u[min(i+1,nv-1)]*S; y0=u[min(i+3,nv-1)][1]*S; key=(round(float(x0)),round(float(y0)))
        if abs(x1-x0-384)>2 or abs(y1-y0-384)>2: continue
        P=TP if key in tri else (CP if key in cir else None)
        if P is None: continue
        A,R,U=p[i],p[i+1]-p[i],p[i+3]-p[i]; q=np.array([A+R*a+U*(1-b) for a,b in P]); m=len(P); uv=np.array([[(x0+a*384)/S,(y0+b*384)/S] for a,b in P]); kill[i:i+4]=True
        ap.append(q);an.append(np.repeat(n[i:i+1],m,0));au.append(uv);al.append(np.repeat(l[i:i+1],m,0));ac.append(np.repeat(c[i:i+1],m,0)); f=np.array([(0,j,j+1) for j in range(1,m-1)]); 
        # same turning sense as the old quad
        t0=[t for t in ix if i<=t.min() and t.max()<=i+3][0]; s0=np.sign(np.cross(p[t0[1]]-p[t0[0]],p[t0[2]]-p[t0[0]])@np.cross(R,U)); s1=np.sign(np.cross(q[1]-q[0],q[2]-q[0])@np.cross(R,U)); ai.append((f if s0==s1 else f[:,::-1])+k); k+=m; N+=1
        j=i+4
        if j+3<nv and abs(l[j,1])<.1 and np.linalg.norm(p[j]-p[i+1])<.06:
            d=p[j+1]-p[i]; kill[j:j+4]=True; ap.append(q+d);an.append(np.repeat(n[j:j+1],m,0));au.append(np.repeat(u[j:j+1],m,0)+uv);al.append(np.repeat(l[j:j+1],m,0));ac.append(np.repeat(c[j:j+1],m,0)); ai.append((f[:,::-1] if s0==s1 else f)+k); k+=m
    if ap:
        keep=~kill[ix].any(1); ix2=np.concatenate([ix[keep]]+ai); p,n,u,l,c=[np.concatenate([a]+b).astype(np.float32) for a,b in((p,ap),(n,an),(u,au),(l,al),(c,ac))]; used=np.zeros(len(p),bool); used[ix2]=True; mp=np.cumsum(used)-1; p,n,u,l,c=[a[used] for a in(p,n,u,l,c)]; ix=mp[ix2]
    e2=dict(e); e2.update(off=len(out),nv=len(p),ni=int(ix.size)); 
    for a in(p,n,u,l,c): out+=a.astype(np.float32).tobytes()
    out+=ix.astype(np.int32).tobytes(); M.append(e2)
print('signs',N,'meshes',len(J['mesh']),'->',len(M),'MB',len(B)/1e6,'->',len(out)/1e6)
if N:
    if not os.path.exists(D+'struct_v50.bin'): shutil.move(D+'struct.bin',D+'struct_v50.bin'); shutil.move(D+'struct.json',D+'struct_v50.json')
    open(D+'struct.bin','wb').write(out); json.dump(dict(mesh=M),open(D+'struct.json','w'))
