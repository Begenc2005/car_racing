# find the places where big LED screens belong: flat pieces of facade and blade signs that a driver really sees, never behind a tree or a lamp
import numpy as np,json,math,sys
from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
f=open('/home/claude/gi/in.bin','rb'); H=np.fromfile(f,np.int32,7); nv,nt=H[:2]; V=np.fromfile(f,np.float32,nv*3).reshape(-1,3); I=np.fromfile(f,np.uint32,nt*3).reshape(-1,3); f.seek(nv*4,1); f.seek(nt*12*2,1); pas=np.fromfile(f,np.float32,nt)
sc=rtcs.EmbreeScene(); TriangleMesh(sc,V[I[pas==0]]); sa=rtcs.EmbreeScene(); TriangleMesh(sa,V[I])
def cast(s,o,d): r=s.run(np.ascontiguousarray(o,np.float32),np.ascontiguousarray(d,np.float32),query='DISTANCE'); return np.where(r>1e6,1e6,r)
def tri(o,d): return sc.run(np.ascontiguousarray(o,np.float32),np.ascontiguousarray(d,np.float32))
TA=V[I[pas==0]]; TN=np.cross(TA[:,1]-TA[:,0],TA[:,2]-TA[:,0]); TN/=np.linalg.norm(TN,axis=1,keepdims=True)+1e-9
T=json.load(open('/home/claude/game/data/tracks.json')); TR={k:np.array(v['c']).reshape(-1,3) for k,v in T.items()}
UP=np.array([0,1.,0]); cand=[]
for k in ('downtown','downtown_r','marina','marina_r'):
    c=TR[k]; n=len(c); tg=np.roll(c,-2,0)-np.roll(c,2,0); tg[:,1]=0; tg/=np.linalg.norm(tg,axis=1,keepdims=True); lt=np.cross(UP,tg)
    for h in (13.,17.,22.):
        O=[];D=[]
        for a in (-90,-65,-40,-15,0,15,40,65,90):
            r=math.radians(a); O.append(c[::2]+UP*h); D.append(tg[::2]*math.cos(r)+lt[::2]*math.sin(r))
        O=np.concatenate(O);D=np.concatenate(D); d=cast(sc,O,D); ti=tri(O,D); ok=(d<95)&(d>8)&(ti>=0)
        for o,q,dd,t in zip(O[ok],D[ok],d[ok],ti[ok]):
            m=TN[t]*(-1 if TN[t]@q>0 else 1)
            if abs(m[1])>.05: continue
            m=np.array([m[0],0,m[2]]); m/=np.linalg.norm(m); p=o+q*dd
            if p[2]<-250 or p[2]>120 and p[0]<-300: continue
            cand.append((*p,*m))
C=np.array(cand); key=np.round(np.column_stack([C[:,:3]/[3,4,3],np.arctan2(C[:,3],C[:,5])[:,None]*3])).astype(int); _,ix=np.unique(key,axis=0,return_index=True); C=C[ix]; print('candidates',len(C))
def flat(p,m,w,h):
    """how far the wall stands proud of the plane, None when it is not flat or not there"""
    r=np.cross(UP,m); U,W_=np.meshgrid(np.linspace(-.51,.51,13)*w,np.linspace(-.52,.52,37)*h); o=p+m*5+U.reshape(-1,1)*r+W_.reshape(-1,1)*UP; d=cast(sc,o,np.tile(-m,(len(o),1))); 
    if d.max()>5.75 or d.min()<4.35: return None
    # nothing in front, trees and lamps included
    d2=cast(sa,p+m*max(5.4-d.min(),.4)+U.reshape(-1,1)*r*.9+W_.reshape(-1,1)*UP*.9,np.tile(m,(len(o),1))); 
    if (d2<9).mean()>.06: return None
    return 5-d.min()
DR=[]
for k in ('downtown','downtown_r','marina','marina_r','grand','grand_r'):
    c=TR[k][::4]; tg=np.roll(c,-1,0)-np.roll(c,1,0); tg/=np.linalg.norm(tg,axis=1,keepdims=True); w=1. if 'downtown' in k else .5; DR.append(np.column_stack([c+UP*2.2,tg,np.full(len(c),w)]))
DR=np.concatenate(DR)
def seen(p,m,w,h,two=False):
    v=p-DR[:,:3]; d=np.linalg.norm(v,axis=1); u=v/d[:,None]; ca=(u*DR[:,3:6]).sum(1); f=-(u@m); f=abs(f) if two else f; g=(d<170)&(d>16)&(ca>.80)&(f>.22)
    if g.sum()<3: return 0
    o=DR[g,:3]; r=np.cross(UP,m); vis=np.zeros(g.sum())
    for a,b in ((0,0),(-.36,-.36),(.36,-.36),(-.36,.36),(.36,.36)):
        q=p+m*.25*(0 if two else 1)+r*w*a+UP*h*b; e=q-o; l=np.linalg.norm(e,axis=1); vis+=cast(sa,o,e/l[:,None])>l-.6
    return float((DR[g,6]*(vis/5)*f[g]*np.minimum(1,w*h*1200/(d[g]**2)/30)*(ca[g]-.7)*3).sum())
out=[]
for i,(x,y,z,mx,_,mz) in enumerate(C):
    p=np.array([x,y,z]); m=np.array([mx,0,mz])
    for w,h,kd in ((14.2,8.,'W'),(10.6,6.,'W'),(5.4,9.6,'V')):
        q=flat(p,m,w,h)
        if q is None: continue
        s=seen(p+m*(q+.3),m,w,h)
        if s>.6: out.append((s*(1.15 if w>14 else 1.),*(p+m*(q+.32)),*m,w,h,kd))
        break
    # blade: stands out from the wall, seen from both sides
    w,h=3.6,7.2; b=np.cross(UP,m); pc=p+m*(w*.5+.7); 
    if pc[1]-h/2>7.6:
        U,W_=np.meshgrid(np.linspace(-.5,.5,6)*w,np.linspace(-.5,.5,7)*h); o=pc+b*1.6+U.reshape(-1,1)*m+W_.reshape(-1,1)*UP; fr=cast(sa,o,np.tile(-b,(len(o),1)))
        if fr.min()>3.2:
            oo=p+m*.05+np.array([0,1,0])*np.linspace(-.45,.45,5)[:,None]*h; at=cast(sc,oo+m*.4,np.tile(-m,(5,1)))
            if at.max()<.75:
                s=seen(pc,b,w,h,True)
                if s>.6: out.append((s*.9,*pc,*b,w,h,'B'))
out.sort(key=lambda q:-q[0]); print('usable',len(out),[round(q[0],1) for q in out[:10]])
sel=[]; cnt={'W':0,'V':0,'B':0}; lim={'W':9,'V':6,'B':12}
for q in out:
    p=np.array(q[1:4]); k=q[9]
    if cnt[k]>=lim[k] or any(np.linalg.norm(p-np.array(e[1:4]))<(38 if k!='B' and e[9]!='B' else 30) for e in sel): continue
    sel.append(q); cnt[k]+=1
print(cnt); 
for q in sel: print(q[9],'score %.1f'%q[0],np.round(q[1:4],1),'n',np.round([q[4],q[6]],2),q[7:9])
json.dump([[round(float(v),3) for v in (q[1],q[2],q[3],q[4],q[6],q[7],q[8])]+[1 if q[9]=='B' else 0] for q in sel],open('/home/claude/game/data/screens.json','w'))
