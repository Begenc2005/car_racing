# spruce, cypress: trunk and boughs as folded, drooping cards; three levels of detail
import numpy as np,json
O='/home/claude/game/build_src/land/'
def tree(seed,H,R,lod,kind):
    r=np.random.default_rng(seed); P=[];N=[];U=[];U2=[];C=[];I=[]
    def add(p,n,u,c,i): o=len(P); P.extend(p);N.extend(n);U.extend(u);U2.extend([(0,0)]*len(p));C.extend(c);I.extend([[a+o,b+o,d+o] for a,b,d in i])
    # trunk
    sg=9 if lod==0 else 5; ys=np.array([-.4,0,.35,1.5,H*.35,H*.7,H*.985]) if lod==0 else np.array([-.4,0,H*.5,H*.98]); rb=H*.0135*(1.25 if kind=='spruce' else 1.); lean=np.array([r.normal(0,.010),r.normal(0,.010)]); ax=lambda y:np.array([lean[0]*y,y,lean[1]*y])
    p=[];n=[];u=[];c=[];i=[]
    for k,y in enumerate(ys):
        rr=rb*max(1-y/H,.02)**.85*(1.7 if y<0.1 else (1.18 if y<.5 else 1))
        for q in range(sg+1): a=q/sg*2*np.pi; d=np.array([np.cos(a),0,np.sin(a)]); p.append(ax(y)+d*rr); n.append(d); u.append((q/sg*max(round(rb*6.28/.8),1),y/2.2)); c.append((0,np.clip(.35+.65*np.exp(-max(y-1.,0)/3.),0,1),0,1))
    for k in range(len(ys)-1):
        for q in range(sg): a=k*(sg+1)+q; i+=[(a,a+sg+1,a+1),(a+1,a+sg+1,a+sg+2)]
    add(p,n,u,c,i)
    # boughs
    y0=(1.3 if kind=='spruce' else .55); nb=[(330,3),(105,2)][lod] if kind=='spruce' else [(300,2),(90,1)][lod]; B,seg=nb; ga=2.39996
    for b in range(B):
        t=((b+.5)/B)**(.80 if kind=='spruce' else .9); y=y0+(H*.965-y0)*t; prof=(1-t)**.92*(1-.35*np.exp(-t*9)) if kind=='spruce' else np.sin(np.pi*np.clip(t*.93+.05,0,1)**.62)**.8*.9
        L=R*max(prof,.045)*r.uniform(.80,1.16)*(1.0 if lod==0 else 1.12)+.12; a=b*ga+r.normal(0,.35); d=np.array([np.cos(a),0,np.sin(a)]); s=np.array([-d[2],0,d[0]])
        if kind=='spruce': up0=np.interp(t,[0,.3,.7,1],[-.12,.02,.38,1.1])+r.normal(0,.08); dr=np.interp(t,[0,.5,1],[.52,.42,.06])*r.uniform(.7,1.25); lift=.34
        else: up0=2.1+r.normal(0,.2); dr=-.05; lift=0.
        w=L*(.56 if kind=='spruce' else .62)*r.uniform(.85,1.2)*(1. if lod==0 else 1.45); v=r.integers(8); vr,vc=divmod(int(v),2); u0,v0=vc*.5,vr*.25; fold=r.uniform(.22,.42)*(1 if kind=='spruce' else .6); roll=r.normal(0,.28); base=ax(y)
        p=[];n=[];u=[];c=[];i=[]; prev=None
        for k in range(seg+1):
            q=k/seg; dd=d*(np.cos(np.arctan(up0))); yy=np.sin(np.arctan(up0))*q*L-dr*L*q*q+lift*L*max(q-.55,0)**2*2; ct=base+dd*q*L+np.array([0,yy,0]); sd=s*np.cos(roll)+np.array([0,1,0])*np.sin(roll); ww=w*.5; dn=np.array([0,-1,0])*fold*w
            tang=dd*L+np.array([0,np.sin(np.arctan(up0))*L-2*dr*L*q,0]); nn=np.cross(tang,s); nn=nn if nn[1]>0 else -nn; nn/=np.linalg.norm(nn)
            for e,(sx,vv) in enumerate(((-1,1.),(0,.5),(1,0.))): 
                pp=ct+sd*sx*ww+(dn if sx else 0)*1.0; p.append(pp); out=(ct-ax(y))*.35+d*.35+nn*.9+sd*sx*.45; n.append(out/np.linalg.norm(out)); u.append((u0+.5*np.clip(q*.985+.006,0,1),v0+.25*(.02+.96*vv))); rad=np.hypot(*(pp-ax(y))[[0,2]])/max(R*max(prof,.1),.2); c.append((1,np.clip(.22+.80*rad**1.1+.12*t,0,1),np.clip(q*.8+t*.5,0,1),1))
        for k in range(seg):
            for e in range(2): a_=k*3+e; i+=[(a_,a_+3,a_+1),(a_+1,a_+3,a_+4)]
        add(p,n,u,c,i)
    return [np.array(x,np.float32) for x in(P,N,U,U2,C)]+[np.array(I,np.int32)]
J=[]; f=open(O+'flora_mesh.bin','wb')
for nm,sd,H,R,k in (('spruce',3,17.,2.75,'spruce'),('spruceb',8,14.5,2.55,'spruce'),('cypress',5,11.,1.05,'cypress')):
    for lod in(0,1):
        a=tree(sd,H,R,lod,k); J.append(dict(n='%s_%d'%(nm,lod),off=f.tell(),nv=len(a[0]),ni=a[5].size)); [f.write(x.tobytes()) for x in a]; print(nm,lod,'tris',len(a[5]))
json.dump(J,open(O+'flora_mesh.json','w')); f.close()
