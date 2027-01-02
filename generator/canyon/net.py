# road network of the red canyon: nodes in km (x east, z south), edges with a class and way points
NODES=dict(A1=(-2.33,-3.80),Y1=(-2.24,-3.08),T1=(-2.16,-2.60),A2=(-2.72,-1.78),A3=(-3.58,1.40),A4=(-3.62,3.40),W1=(-1.22,-.47),W2=(1.20,1.80),S1=(-.42,2.62),N1=(.40,-1.20),
 P0=(1.47,-.50),P1=(1.80,-.24),P2=(2.30,1.66),B1=(2.90,1.13),E1=(3.05,.20),E2=(3.64,-.06),D1=(2.95,-.74),D3=(3.66,-3.60),
 G2=(-1.04,-2.53),F1=(-.62,.47),F2=(-.18,.40),H1=(3.36,-2.42),H2=(3.46,-1.64),
 M0=(-1.88,-.29),M3=(-1.52,1.66),X1=(3.62,3.02),Y2=(-2.60,-2.376),Y3=(-3.78,-1.956),C0=(.53,-.02))
#        class: max grade, turn cost, side slope cost, max turn step, keep away, longest bridge/tunnel, way point radius
CLS=dict(K=(.075,18,.7,1,30.,420,5),F=(.08,14,.7,1,30.,420,5),M=(.09,8,.40,2,30.,560,10),G=(.11,10,.5,2,30.,160,5),T=(.125,7,.25,3,4.,0,4),S=(.12,6,.9,2,30.,0,6))
# real: the line of the real road (USGS national map) is the corridor
REAL=('k1a','k1b','k1c','k2','t1a','t1b','p1','p2','p4','w1','w2','w3','d2')
E=[('k1a','K',['A1','Y1']),('k1b','K',['Y1','T1']),('k1c','K',['T1','A2']),('k2','K',['A2','A3']),('k3','K',['A3',(-3.66,2.4),'A4']),('t1a','T',['A2','M0']),('t1b','T',['M0','W1']),
('p1','F',['W1','N1']),('p2','F',['N1',(1.74,-.70),'D1']),('p4','F',['D1','E2']),('p5','F',['E2','E1']),
('w1','F',['W1','C0']),('w2','G',['C0','W2']),('w3','G',['W2','S1']),('d2','K',['H1','D3']),
('g0','F',['N1','P0']),('g1','F',['P1',(1.62,.55),(1.95,1.25),'P2']),('g4','M',['B1',(2.68,.95),'E1']),
('s1d','M',['J1','C0']),('s1a','K',['A3','F1']),('n1c','M',['J2','W1']),('d1d','M',['J3','D1']),('s2','G',['S1',(-1.6,3.2),'A4']),
('x1b','S',['M3','S1']),('x3a','S',['Y1','Y2'])]
SHAPE={'s2':'T'}
SECRET=('x1a','x1b','x2','x3a','x3b')
import numpy as _n
_k=lambda q:_n.array(NODES[q] if isinstance(q,str) else q)*1000.
def line(*q): q=[_k(a) for a in q]; return _n.vstack([_n.linspace(a,b,max(int(_n.hypot(*(b-a))/6),2)) for a,b in zip(q,q[1:])])
def smooth(p,s=60.): # round the corners of a hand drawn line
    from scipy.ndimage import gaussian_filter1d
    d=_n.r_[0,_n.cumsum(_n.hypot(*_n.diff(p,axis=0).T))]; p=p[_n.r_[True,_n.diff(d)>1e-6]]; d=d[_n.r_[True,_n.diff(d)>1e-6]]; t=_n.linspace(0,d[-1],int(d[-1]/3)); q=_n.stack([_n.interp(t,d,p[:,i]) for i in(0,1)],1); return gaussian_filter1d(q,s/3,axis=0,mode='nearest')*1. if s else q
def spiral(a,c,R,turns,b,cw=1):
    """from a into a circle round c (tangent), some turns, tangent out to b"""
    a,b,c=_k(a),_k(b),_k(c); R=R*1.
    def tang(p,sg): v=p-c; d=_n.hypot(*v); t0=_n.arctan2(v[1],v[0]); return t0+sg*_n.arccos(R/d)
    t0=tang(a,cw); t1=tang(b,-cw)
    if cw>0:
        while t1<t0: t1+=2*_n.pi
    else:
        while t1>t0: t1-=2*_n.pi
    t=_n.linspace(t0,t1+cw*2*_n.pi*turns,400*(turns+1)); arc=c+R*_n.column_stack([_n.cos(t),_n.sin(t)]); return _n.vstack([_n.linspace(a,arc[0],30)[:-1],arc,_n.linspace(arc[-1],b,30)[1:]])
_H=_n.fromfile('/home/claude/canyon/out/core.bin',_n.float32).reshape(4096,4096)
from scipy.ndimage import gaussian_filter1d as _gf1,gaussian_filter as _gf,map_coordinates as _mc,minimum_filter as _mf
_S=_gf(_H[::2,::2],5.); _S0=_gf(_H[::2,::2],1.5); _GZ,_GX=_n.gradient(_S,4.)
def _at(A,p): return float(_mc(A,[[(p[1]+4096)/4-.5],[(p[0]+4096)/4-.5]],order=1,mode='nearest')[0])
def snake(p,w=6.):
    """sideways search along the line: the level strip next to it (legs of a switchback cannot be mixed up)"""
    p=smooth(p,4.); t=_n.gradient(p,axis=0); t/=_n.hypot(*t.T)[:,None]; nn=_n.column_stack([-t[:,1],t[:,0]]); o=_n.arange(-w,w+.1,1.); gz,gx=_n.gradient(_gf(_H,.6),2.); m=_n.hypot(gx,gz); q=p[:,None]+nn[:,None]*o[None,:,None]; C=_mc(m,[(q[...,1]+4096)/2-.5,(q[...,0]+4096)/2-.5],order=1)+(o/w)**2*.08
    J=(o[:,None]-o[None])**2*.35; V=C[0]; B=[]
    for c in C[1:]: k=V[:,None]+J; i=k.argmin(0); B.append(i); V=k.min(0)+c
    j=[int(V.argmin())]
    for i in B[::-1]: j.append(int(i[j[-1]]))
    e=_gf1(_n.minimum(1,_n.maximum(0,1.6-_n.abs(_gf1(_n.gradient(_n.unwrap(_n.arctan2(t[:,1],t[:,0]))),2))*25)),2); return smooth(p+nn*(o[_n.array(j[::-1])]*e)[:,None],3.)
def serp(a,poly,g,R,zstop,side,first=None):
    """walk down a slope at an even grade; hairpins at the edge of the allowed area"""
    from shapely.geometry import Polygon,Point
    A=Polygon([(x*1000,z*1000) for x,z in poly]); p=_k(a).astype(float); P=[p.copy()]; st=3.; z=_at(_S,p); Z=[z]; th=None; n=0; since=0.
    while z>zstop and len(P)<6000:
        G=_n.array([_at(_GX,p),_at(_GZ,p)]); m=_n.hypot(*G); dn=-G/max(m,1e-3); err=_at(_S,p)-z   # keep to the planned height
        ga=_n.clip(g+err*.02,.0,.25); q=_n.clip(ga/max(m,.02),-.95,.95); an=_n.arccos(q); c,s_=_n.cos(an),_n.sin(an)*side; want=_n.array([dn[0]*c-dn[1]*s_,dn[0]*s_+dn[1]*c]); w=_n.arctan2(want[1],want[0])
        if th is None: th=w
        d=(w-th+_n.pi)%(2*_n.pi)-_n.pi; th+=_n.clip(d,-st/26.,st/26.); p=p+st*_n.array([_n.cos(th),_n.sin(th)]); z-=g*st; P.append(p.copy()); Z.append(z); since+=st
        if since>90 and not A.contains(Point(*(p+_n.array([_n.cos(th),_n.sin(th)])*R))): # turn round, downhill side
            dn2=-_n.array([_at(_GX,p),_at(_GZ,p)]); cr=_n.cos(th)*dn2[1]-_n.sin(th)*dn2[0]; sg=1. if cr>0 else -1.; k=int(_n.pi*R/st)
            for i in range(k): th+=sg*st/R; p=p+st*_n.array([_n.cos(th),_n.sin(th)]); z-=g*.6*st; P.append(p.copy()); Z.append(z)
            side=-side; since=0.; n+=1
    print('   serpentine',a,'hairpins',n,'off ground',_n.round(_n.percentile([abs(_at(_S0,q)-v) for q,v in zip(P,Z)],[50,90,100]),1),'length',len(P)*3,'to',_n.round(p),'z',round(z),'ground',round(_at(_S,p))); return _n.column_stack([_n.array(P),Z])
def snap(p,w=13.,sg=7.):
    """the real road lies within a few metres of the mapped line: the cheapest way along ground that is level across"""
    from skimage.graph import route_through_array; import cv2
    d=_n.r_[0,_n.cumsum(_n.hypot(*_n.diff(p,axis=0).T))]; t=_n.arange(0,d[-1],4.); q=_n.column_stack([_n.interp(t,d,p[:,i]) for i in(0,1)]); a=_n.maximum(((q.min(0)+4096)/2-16).astype(int),0); b=_n.minimum(((q.max(0)+4096)/2+16).astype(int),4095); H=_H[a[1]:b[1],a[0]:b[0]]; gz,gx=_n.gradient(_gf(H,.7),2.); m=_n.hypot(gx,gz); L=_n.full(H.shape,255,_n.uint8); cv2.polylines(L,[_n.round(((q+4096)/2-a)*16).astype(_n.int32)],False,0,1,shift=4); D=cv2.distanceTransform(L,cv2.DIST_L2,5)*2.; C=1+_n.clip(m-.10,0,1.2)*9+_n.maximum(D-w,0)**2*2+(D/w)**2*.5
    o=[]; i=_n.round(((q+4096)/2-a)).astype(int); k=max(int(len(q)/12),1); ids=list(range(0,len(q),12)); ids[-1]=len(q)-1
    # short hops, so that neighbouring legs of a switchback are never mixed up
    cur=(i[0][1],i[0][0])
    for j0,j1 in zip(ids,ids[1:]):
        M=C.copy(); R=_n.full(H.shape,255,_n.uint8); cv2.polylines(R,[i[max(j0-3,0):j1+4].astype(_n.int32)],False,0,1); E_=cv2.distanceTransform(R,cv2.DIST_L2,5)*2.; M=M+_n.maximum(E_-w,0)**2*20
        y,x=i[j1][1],i[j1][0]; e=(y,x)
        if j1<len(q)-1: ys,xs=_n.mgrid[max(y-5,0):y+6,max(x-5,0):x+6]; ys=_n.clip(ys,0,H.shape[0]-1); xs=_n.clip(xs,0,H.shape[1]-1); j=_n.argmin(C[ys,xs]+((ys-y)**2+(xs-x)**2)*.03); e=(ys.flat[j],xs.flat[j])
        r,_=route_through_array(M,cur,e,fully_connected=True,geometric=True); o+=r if not o else r[1:]; cur=e
    o=_n.array(o,float)[:,::-1]+a; return smooth(o*2+1-4096,sg)
def wash(*q):
    """along the bottom of a canyon"""
    from skimage.graph import route_through_array
    h=_H[::2,::2]; lo=_gf(_mf(h,31),6); C=.25+_n.clip(h-lo,0,60)*.35+_n.clip(3.-h,0,9)*9.; o=[]
    for a,b in zip(q,q[1:]): a,b=_k(a),_k(b); i=lambda p:(int((p[1]+4096)/4),int((p[0]+4096)/4)); r,_=route_through_array(C,i(a),i(b),fully_connected=True,geometric=True); o+=[(x*4-4094.,z*4-4094.) for z,x in r]
    return smooth(_n.vstack([_k(q[0]),_n.array(o)[2:-2],_k(q[-1])]),13.)
import os,pickle as _p
_c='/home/claude/canyon/out/serp.pkl'
if os.path.exists(_c) and os.path.getmtime(_c)>os.path.getmtime(__file__): SP=_p.load(open(_c,'rb'))
else:
    SP={'s1c':serp('F2',[(-.24,.60),(-.10,.55),(.02,.1),(.14,-.22),(-.22,-.28),(-.30,.1)],.088,17.,275,-1),'n1b':serp('G2',[(-1.52,-2.52),(-.70,-2.50),(-.72,-2.05),(-.80,-1.80),(-1.30,-1.90),(-1.60,-2.25)],.088,17.,215,-1),'d1c':serp('H2',[(3.05,-1.95),(3.62,-1.66),(3.58,-1.25),(3.30,-1.05),(2.92,-1.10),(2.86,-1.60)],.088,17.,200,1)}
    _p.dump(SP,open(_c,'wb'))
for a_,b_ in(('J1','s1c'),('J2','n1b'),('J3','d1c')): NODES[a_]=tuple(SP[b_][-1][:2]/1000.)
HAND={'b0':('L','P0','P1',lambda:line('P0','P1')),'b1':('B','C0','E1',lambda:line('C0','E1')),'tb':('L','P2','B1',lambda:line('P2','B1')),
 's1b':('M','F1','F2',lambda:spiral('F1',(-.41,.455),68.,3,'F2',1)),'d1b':('M','H1','H2',lambda:spiral('H1',(3.45,-1.93),72.,3,'H2',1)),'n1a':('M','T1','G2',lambda:spiral('T1',(-1.50,-2.74),118.,1,'G2',-1)),
 's1c':('M','F2','J1',lambda:SP['s1c'][:,:2]),'n1b':('M','G2','J2',lambda:SP['n1b'][:,:2]),'d1c':('M','H2','J3',lambda:SP['d1c'][:,:2]),'x2':('S','S1','X1',lambda:wash('S1',(-.30,2.78),(1.0,2.80),'X1')),
 'x1a':('S','M0','M3',lambda:smooth(line('M0',(-1.84,.22),(-1.62,.62),(-1.72,1.05),(-1.52,1.38),'M3'),40)),'x3b':('R','Y2','Y3',lambda:line('Y2','Y3'))}
P=lambda q:NODES[q] if isinstance(q,str) else q
TRACE=_n.array([(-3305,330),(-3335,395),(-3400,460),(-3430,510),(-3465,560),(-3505,620),(-3520,680),(-3528,730),(-3515,780),(-3512,806),(-3475,830),(-3440,837),(-3410,834),(-3398,855),(-3394,878),(-3380,896),(-3365,905),(-3358,888),(-3350,862),(-3322,852),(-3309,848),(-3297,844),(-3288,837),(-3287,827),(-3296,821),(-3306,824),(-3319,833),(-3340,849),(-3362,857),(-3385,846),(-3396,826),(-3410,808),(-3440,787),(-3475,760),(-3488,700),(-3481,672),(-3472,690),(-3460,740),(-3430,770),(-3400,788),(-3378,797),(-3340,785),(-3312,770),(-3297,765),(-3281,760),(-3272,752),(-3273,742),(-3283,737),(-3293,743),(-3304,753),(-3318,763),(-3340,768),(-3370,758),(-3400,725),(-3408,690),(-3404,645),(-3392,600),(-3394,570),(-3382,555),(-3372,575),(-3367,620),(-3358,670),(-3345,690),(-3330,692),(-3332,670),(-3337,640),(-3322,590),(-3318,530),(-3318,500),(-3300,455),(-3260,425),(-3220,390)],float) # the old switchbacks, followed by eye on the laser picture
def trace(q,t=TRACE):
    i=_n.argmin(_n.hypot(*(q-t[0]).T)); j=i+_n.argmin(_n.hypot(*(q[i:]-t[-1]).T)); return q[:i-4],q[j+4:]
if __name__=='__main__':
    import subprocess,numpy as np,cv2,sys,pickle
    from mapv import base
    h_=np.fromfile('out/core.bin',np.float32).reshape(4096,4096)
    from realp import paths
    RP=paths([(n,P(w[0]),P(w[-1])) for n,c,w in E if n in REAL]); f=open('out/corr.txt','w')
    for n,p in RP.items(): f.write('%s %d %s\n'%(n,len(p)+2,' '.join('%.1f %.1f'%tuple(q) for q in np.vstack([np.array(P([w for m,c,w in E if m==n][0][0]))*1000,p,np.array(P([w for m,c,w in E if m==n][0][-1]))*1000]))))
    f.close()
    s=''.join('%s %g %g %g %d %g %g %g %d %s\n'%((n,)+(CLS[c] if n not in('d1d','s1d','n1c','g4') else CLS[c][:5]+(0,CLS[c][6]))+(len(w),' '.join('%g %g'%P(q) for q in w))) for n,c,w in E)
    r=subprocess.run(['./route'],input=s,capture_output=True,text=True); print(r.stderr); L=r.stdout.split('\n'); i=0; R={}
    while i<len(L) and L[i].strip(): n,k=L[i].split(); k=int(k); R[n]=np.array([[float(v) for v in l.split()] for l in L[i+1:i+1+k]]); i+=k+1
    for n in RP:
        if n in R: a=np.array(P([w for m,c,w in E if m==n][0][0]))*1000; b=np.array(P([w for m,c,w in E if m==n][0][-1]))*1000; q=RP[n]; q=q[(np.hypot(*(q-a).T)>45)&(np.hypot(*(q-b).T)>45)]; q=snap(np.vstack([a,q,b])) if n!='t1a' else np.vstack([snap(np.vstack([a,trace(q)[0],TRACE[0]])),snake(TRACE)[1:-1],snap(np.vstack([TRACE[-1],trace(q)[1],b]))]); R[n]=np.column_stack([q,np.zeros(len(q))])
    pickle.dump(R,open('out/route.pkl','wb')); im,f=base(); C=dict(S=(0,255,0),K=(255,0,255),F=(0,255,255),M=(255,255,255),G=(0,120,255),T=(0,90,255),B=(255,200,0))
    for (n,c,w) in E:
        if len(R.get(n,[]))>2:
            Q=R[n]; cv2.polylines(im,[f(Q[:,:2])],False,C[c],3,cv2.LINE_AA,3); [cv2.line(im,*[tuple(int(v)//8 for v in f(Q[i,:2])) for i in (k-1,k)],(255,80,0) if Q[k,2]==2 else (0,0,0),9,cv2.LINE_AA) for k in range(1,len(Q)) if Q[k,2]>0]
            print(n,c,round(np.linalg.norm(np.diff(Q[:,:2],axis=0),axis=1).sum()),[('tunnel' if Q[k,2]==1 else 'bridge',int(np.hypot(*(Q[k,:2]-Q[k-1,:2])))) for k in range(1,len(Q)) if Q[k,2]>0]); m=f(Q[len(Q)//2,:2])//8; cv2.putText(im,n,tuple(int(v) for v in m),0,.7,(0,0,0),4); cv2.putText(im,n,tuple(int(v) for v in m),0,.7,(255,255,255),2)
    for n,(c,a,b,g) in HAND.items(): q=g(); R[n]=np.column_stack([q,np.zeros(len(q))]); cv2.polylines(im,[f(q)],False,(255,220,0),2,cv2.LINE_AA,3); print(n,c,round(np.hypot(*np.diff(q,axis=0).T).sum()),'heights',*[round(float(h_[int((v[1]+4096)/2),int((v[0]+4096)/2)])) for v in (q[0],q[-1])])
    pickle.dump(R,open('out/route.pkl','wb')); print({k:round(float(h_[int((v[1]*1000+4096)/2),int((v[0]*1000+4096)/2)])) for k,v in NODES.items()})
    for k,v in NODES.items(): q=f(np.array(v)*1000)//8; cv2.circle(im,tuple(int(a) for a in q),6,(0,0,255),-1); cv2.putText(im,k,(int(q[0])+8,int(q[1])),0,.6,(0,0,255),2)
    cv2.imwrite('/tmp/roads.jpg',im,[1,86])
