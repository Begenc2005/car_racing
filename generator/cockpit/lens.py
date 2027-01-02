# lens.py id... : lay a live glass over the outside mirrors (appended to the finished cockpit file)
import numpy as np,json,struct,sys
from car import *
from kit import MIRROR
SEL=dict(vulcan=('glass_dark',.77,1.07,1.16,-.175,-.15),sovereign=('chrome',.76,.94,1.09,-.78,-.73),akhal=('chrome',.84,.86,.96,-.60,-.49),alabay=('glass gloss_black',.775,1.49,1.72,-2.13,-2.05),kestrel=('mirror',.3,0,9,-9,9),gaplan=('mirror',.3,0,9,-9,9),toygar=('mirror',.3,0,9,-9,9),nocturne=('mirror',.3,0,9,-9,9),falcone=('mirror',.3,0,9,-9,9),yildirim=('mirror',.3,0,9,-9,9))
def lens(n):
    mats,x0,y0,y1,z0,z1=SEL[n]; V,T,M,N=load(n); P=V[T]; c=P.mean(1); nn=N[T].mean(1); nn/=np.maximum(np.linalg.norm(nn,axis=1),1e-9)[:,None]
    s=np.isin(M,mats.split())&(abs(c[:,0])>x0)&(c[:,1]>y0)&(c[:,1]<y1)&(c[:,2]>z0)&(c[:,2]<z1)&(nn[:,2]>.7); out=[]
    for sg in(-1,1):
        w=s&(np.sign(c[:,0])==sg)
        if not w.any(): print(n,'no glass',sg); continue
        t=T[w]; u,i=np.unique(t,return_inverse=True); p=V[u]; q=N[u]/np.linalg.norm(N[u],axis=1)[:,None]; a=i.reshape(-1,3); fn=np.cross(p[a[:,1]]-p[a[:,0]],p[a[:,2]]-p[a[:,0]]); f=(fn*q[a].mean(1)).sum(1)<0; a[f]=a[f][:,::-1]
        ax=np.abs(p[:,0]); k=(ax-ax.min())/max(np.ptp(ax),1e-4); v=(p[:,1]-p[:,1].min())/max(np.ptp(p[:,1]),1e-4); H=.42 if sg<0 else .36; asp=np.ptp(ax)/max(np.ptp(p[:,1]),1e-4); h=min((H+.03)/max(asp,.8),.27)
        uv=np.stack([4+sg*(-.03+(H+.03)*k),-.62*h+h*v],1); print(n,sg,'%d tri %.0fx%.0f mm'%(len(a),np.ptp(ax)*1e3,np.ptp(p[:,1])*1e3)); out.append((p+q*.003,q,uv,a))
    return out
def put(n):
    fn='/home/claude/game/build_src/cab/%s.bin'%n; b=open(fn,'rb').read(); l=struct.unpack('<I',b[:4])[0]; h=json.loads(b[4:4+l]); B=b[4+l:]
    for q in h['parts']:
        if q['name']=='lens': B=B[:q['off']]
    h['parts']=[q for q in h['parts'] if q['name']!='lens']; L=lens(n); vs=[];ts=[];o=0
    for p,q,uv,a in L: m=len(p); vs.append(np.concatenate([p,q,uv,np.ones((m,3)),np.full((m,1),float(MIRROR)),np.ones((m,3))],1)); ts.append(a+o); o+=m
    if not L: return
    v=np.concatenate(vs).astype('<f4'); t=np.concatenate(ts).astype('<i4'); h['parts'].append(dict(name='lens',nv=len(v),ni=int(t.size),R=np.eye(3).ravel().tolist(),c=[0,0,0],off=len(B))); B+=v.tobytes()+t.tobytes(); j=json.dumps(h).encode(); open(fn,'wb').write(struct.pack('<I',len(j))+j+B)
if __name__=='__main__':
    for n in sys.argv[1:] or list(SEL):
        if n in SEL: put(n)
