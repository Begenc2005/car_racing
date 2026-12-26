# equipment of the mountain tunnel: jet fans, cable trays, lane signals, emergency stations, exits, edge lights
import pickle,numpy as np,json
from embreex import rtcore_scene as rtcs; from embreex.mesh_construction import TriangleMesh
G='/home/claude/game/'; S=pickle.load(open('/home/claude/city/stage2.pkl','rb')); M=S['M']; T=[]
for k in M:
    if k[0] in('arch0','road','COLW'):
        g=M[k]; t=g['p'][g['i']]; s=(t[:,:,2].mean(1)<-880)&(np.abs(t[:,:,0].mean(1))<300); T.append(t[s])
T=np.concatenate(T).astype(np.float32); sc=rtcs.EmbreeScene(); TriangleMesh(sc,T)
def ray(o,d): r=sc.run(np.array([o],np.float32),np.array([d],np.float32),query='DISTANCE')[0]; return r if r<1e6 else np.nan
X=[];R=[]
for x in np.arange(-232,253,4.):
    zm=-948.4+(abs(x)/262.)**2*30
    for _ in range(3): a=ray((x,48.,zm),(0,0,1)); b=ray((x,48.,zm),(0,0,-1)); zm+=(a-b)/2
    X.append(x); R.append((zm,a,48+ray((x,48.,zm+7),(0,1,0)),48-ray((x,48.,zm+7),(0,-1,0)),48-ray((x,48.,zm-7),(0,-1,0)),48-ray((x,48.,zm+a-1.0),(0,-1,0)),48-ray((x,48.,zm-a+1.0),(0,-1,0))))
X=np.array(X);R=np.array(R)
for q in(5,6): d=R[:,q]-R[:,q-2]; R[:,q]=R[:,q-2]+np.median(d)
F=[np.polynomial.Polynomial.fit(X,R[:,i],6 if i!=1 else 4) for i in range(7)]; print('fit err',[round(float(np.abs(F[i](X)-R[:,i]).max()),2) for i in range(7)])
def fr(x): # frame at x: origin on the axis, along, side (towards +z), values
    z=F[0](x); d=F[0].deriv()(x); t=np.array([1,0,d]); t/=np.linalg.norm(t); s=np.array([-t[2],0,t[0]]); hw=F[1](x)*t[0]; return np.array([x,0,z]),t,s,hw,F[2](x),(F[3](x),F[4](x)),(F[5](x),F[6](x))
class Mesh:
    def __init__(s): s.v=[];s.i=[];s.n=0
    def add(s,p,n,c,r,kind=0,uv=None,I=None):
        m=len(p); uv=np.zeros((m,2)) if uv is None else uv; s.v.append(np.column_stack([p,n,uv,np.full(m,r),np.full(m,float(kind)),np.tile(list(c)+[1.],(m,1))])); s.i.append(np.asarray(I)+s.n); s.n+=m
    def quad(s,a,b,c_,d,c,r,kind=0,uv=((0,1),(1,1),(1,0),(0,0))):
        P=np.array([a,b,c_,d]); n=np.cross(P[1]-P[0],P[3]-P[0]); n/=max(np.linalg.norm(n),1e-9); s.add(P,np.tile(n,(4,1)),c,r,kind,np.array(uv,float),[[0,1,2],[0,2,3]])
    def box(s,o,ax,h,c,r,kind=0,skip=()): # centre, 3 axes, half sizes
        ax=np.array(ax,float); h=np.array(h,float)
        for j in range(3):
            for sg in(1,-1):
                if (j,sg) in skip: continue
                u,v=ax[(j+1)%3]*h[(j+1)%3],ax[(j+2)%3]*h[(j+2)%3]; e=o+ax[j]*h[j]*sg
                if sg<0: u=-u
                s.quad(e-u-v,e+u-v,e+u+v,e-u+v,c,r,kind)
    def tube(s,path,rad,c,r,sides=6,kind=0,up=(0,1,0)):
        path=np.array(path,float); n=len(path); T_=np.gradient(path,axis=0); T_/=np.linalg.norm(T_,axis=1,keepdims=True); A=np.cross(T_,up); A/=np.maximum(np.linalg.norm(A,axis=1,keepdims=True),1e-6); B=np.cross(A,T_); a=np.arange(sides)*2*np.pi/sides; N=A[:,None]*np.cos(a)[None,:,None]+B[:,None]*np.sin(a)[None,:,None]; P=path[:,None]+N*(np.array(rad).reshape(-1,1,1) if np.ndim(rad) else rad)
        I=[]
        for i in range(n-1):
            for k in range(sides): q=(k+1)%sides; I+=[[i*sides+k,(i+1)*sides+k,(i+1)*sides+q],[i*sides+k,(i+1)*sides+q,i*sides+q]]
        s.add(P.reshape(-1,3),N.reshape(-1,3),c,r,kind,None,np.array(I)[:,::-1])
    def lathe(s,o,t,prof,c,r,seg=28,kind=0): # prof: (along,radius) polyline, normals to the left of travel
        t=t/np.linalg.norm(t); a_=np.cross(t,[0,1,0]); a_/=np.linalg.norm(a_); b_=np.cross(a_,t); pr=np.array(prof,float); a=np.linspace(0,2*np.pi,seg+1); D=a_[None]*np.cos(a)[:,None]+b_[None]*np.sin(a)[:,None]
        for (l0,r0),(l1,r1) in zip(pr[:-1],pr[1:]):
            P0=o+t*l0+D*r0; P1=o+t*l1+D*r1; nn=np.array([-(r1-r0),(l1-l0)]); nn/=np.linalg.norm(nn); N=t*nn[0]+D*nn[1]; m=seg+1; I=[]
            for k in range(seg): I+=[[k,k+1,m+k+1],[k,m+k+1,m+k]]
            P=np.concatenate([P0,P1]); s.add(P,np.concatenate([N,N]),c,r,kind,None,I)
            # orientation: face along N
            q=s.i[-1]-(s.n-len(P)); g=np.cross(P[q[:,1]]-P[q[:,0]],P[q[:,2]]-P[q[:,0]]).sum(0) if False else (np.cross(P[q[:,1]]-P[q[:,0]],P[q[:,2]]-P[q[:,0]])*np.concatenate([N,N])[q[:,0]]).sum()
            if g<0: s.i[-1]=s.i[-1][:,::-1]
    def out(s,o): v=np.concatenate(s.v); v[:,:3]-=o; return v,np.concatenate(s.i)
GREY=(.30,.31,.32);DARK=(.035,.036,.038);ZINC=(.42,.43,.44);RED=(.42,.012,.008);WHITE=(.62,.62,.60);UP=np.array([0,1.,0])
CH=65.; x0,x1=-234.,254.; n=int(np.ceil((x1-x0)/CH)); K=[Mesh() for _ in range(n)]; SG=K; KIND={'sos':13,'ext':13,'exit':13,'dist':13,'arrow':15,'cross':15,'door':14,'cab':14}
def at(x): return min(max(int((x-x0)/CH),0),n-1)
AT={'sos':(0,0,.25,.25),'ext':(.25,0,.25,.25),'exit':(.5,0,.5,.25),'dist':(0,.25,.5,.25),'arrow':(.5,.25,.25,.25),'cross':(.75,.25,.25,.25),'door':(0,.5,.25,.5),'cab':(.25,.5,.25,.5),'num':(.5,.5,.5,.25)}
def sign(m,c,u,v,w,h,name): # picture on a quad: centre, right, up
    a=AT[name]; e=.004; uv=((a[0]+e,a[1]+a[3]-e),(a[0]+a[2]-e,a[1]+a[3]-e),(a[0]+a[2]-e,a[1]+e),(a[0]+e,a[1]+e)); u=np.array(u)*w/2; v=np.array(v)*h/2; m.quad(c-u-v,c+u-v,c+u+v,c-u+v,(1,1,1),.35,KIND[name],uv)
# ---- jet fans, four abreast
for x in np.arange(-190,240,86.):
    o,t,s,hw,yc,yr,yw=fr(x); m=K[at(x)]
    for z in(-9.7,-6.9,6.9,9.7):
        c=o+s*z+UP*(yc-1.12); r=.60
        m.lathe(c,t,[(-2.25,r+.02),(-2.25,r+.06),(-2.05,r+.07),(-.62,r+.07),(-.58,r+.13),(.58,r+.13),(.62,r+.07),(2.05,r+.07),(2.25,r+.06),(2.25,r+.02)],GREY,2.42)
        for sg in(1,-1): m.lathe(c,t*sg,[(2.25,r+.02),(2.12,r-.06),(1.2,r-.09),(.32,r-.09)],(.16,.165,.17),.55); m.lathe(c,t*sg,[(.30,r-.09),(.30,.20)],DARK,.7,20)
        for sg in(1,-1):
            m.lathe(c,t*sg,[(.55,.001),(.52,.12),(.42,.19),(.30,.21)],ZINC,.4,16)
            for j in range(9):
                a=j*2*np.pi/9; d=np.cross(t,UP); rad=d*np.cos(a)+UP*np.sin(a); tan=np.cross(t,rad); p=c+t*sg*.36; w=tan*.10+t*.05; m.quad(p+rad*.20-w,p+rad*.50-w*1.2,p+rad*.50+w*1.2,p+rad*.20+w,(.10,.10,.105),.45); m.quad(p+rad*.20+w,p+rad*.50+w*1.2,p+rad*.50-w*1.2,p+rad*.20-w,(.10,.10,.105),.45)
        for q in(-1.35,1.35):  # hangers
            for e in(-.42,.42): b=c+t*q+s*e; m.box(b+UP*((1.12+r*.55)/2),(t,UP,s),(.035,(1.12-r*.55)/2+.02,.035),ZINC,2.45)
            m.box(c+t*q+UP*(r+.13),(t,UP,s),(.05,.03,.50),ZINC,2.45)
        m.box(c+t*.95+s*(r+.10)*np.sign(z)*-1,(t,UP,s),(.14,.11,.06),DARK,.5)
# ---- cable trays with their cables, on both walls
for sd in(1,-1):
    st=np.arange(x0,x1+.1,4.0)
    for a,b in zip(st[:-1],st[1:]):
        P=[]
        for x in(a,b):
            o,t,s,hw,yc,yr,yw=fr(x); P.append((o+s*sd*(hw-.05)+UP*(yc-3.28),s*sd))
        (pa,sa),(pb,sb)=P; m=K[at((a+b)/2)]; w=.42
        def q4(u0,h0,u1,h1,c,r):
            A,B,C,D=pa-sa*u0+UP*h0,pb-sb*u0+UP*h0,pb-sb*u1+UP*h1,pa-sa*u1+UP*h1; m.quad(A,B,C,D,c,r); m.quad(D,C,B,A,c,r)
        q4(.02,0,w,0,ZINC,2.5); q4(w,0,w,.10,ZINC,2.5); q4(.02,0,.02,.10,ZINC,2.5)
        for u,h,r,c in((.08,.055,.042,(.012,.012,.013)),(.17,.05,.036,(.014,.014,.015)),(.25,.06,.045,(.012,.012,.013)),(.34,.045,.030,(.20,.035,.01))): j=.012*np.sin(a*3+u*40); m.tube([pa-sa*(u+j)+UP*h,pb-sb*(u-j*.5)+UP*h],r,c,.5,6)
        for f in(.25,.75): c=pa+(pb-pa)*f; m.box(c-sa*.23-UP*.03,((pb-pa)/np.linalg.norm(pb-pa),UP,sa),(.022,.022,.23),ZINC,2.5); m.box(c-sa*.03-UP*.20,((pb-pa)/np.linalg.norm(pb-pa),UP,sa),(.022,.18,.022),ZINC,2.5)
        # hand rail on the walkway edge and a fire main at the foot of the wall
        yw0=fr(a)[6][0 if sd>0 else 1]; yw1=fr(b)[6][0 if sd>0 else 1]; ba=pa*np.array([1,0,1])+UP*(yw0+.42); bb=pb*np.array([1,0,1])+UP*(yw1+.42); m.tube([ba-sa*.13,bb-sb*.13],.075,(.36,.012,.008),.38,8)
        m.box((ba+bb)/2-sa*.10,((pb-pa)/np.linalg.norm(pb-pa),UP,sa),(.03,.10,.10),ZINC,2.5)
# ---- light studs along the barriers: white on the near side, amber along the middle
for x in np.arange(x0+2,x1-1,6.):
    o,t,s,hw,yc,yr,yw=fr(x); m=K[at(x)]
    for sd in(1,-1):
        for z,c in((hw-1.72,(1.,.95,.86)),(.42,(1.,.42,.03))):
            b=o+s*sd*z; f=-s*sd if z>5 else s*sd; y=yr[0 if sd>0 else 1]+.58; b=b+f*.02+UP*y; m.box(b,(t,UP,f),(.09,.035,.03),(.05,.05,.05),.5); m.box(b+f*.018,(t,UP,f),(.075,.022,.018),c,.3,12)
# ---- emergency stations every 80 m on alternating sides, both walls
for i,x in enumerate(np.arange(-205,245,75.)):
    o,t,s,hw,yc,yr,yw=fr(x); m=K[at(x)]; g=SG[at(x)]
    for sd in(1,-1):
        y=yw[0 if sd>0 else 1]; c=o+s*sd*(hw-.02); f=-s*sd; rt=np.cross(UP,f)
        m.box(c+f*.17+UP*(y+1.05+.42),(rt,UP,f),(.62,.95,.17),RED,.38); sign(g,c+f*.345+UP*(y+1.05+.42),rt,UP,1.18,1.84,'cab')
        for q in(1,-1):   # lit sign box standing out from the wall
            p=c+f*.42+UP*(y+3.0); m.box(p,(t,UP,f),(.075,.36,.36),WHITE,.4,0) if q>0 else None; sign(g,p+t*q*.077,np.cross(UP,t*q),UP,.68,.68,'sos')
        m.box(c+f*.03+UP*(y+3.0),(rt,UP,f),(.10,.20,.03),ZINC,2.4)
        # small distance plates between the stations
    x2=x+37.
    if x2<x1-3:
        o,t,s,hw,yc,yr,yw=fr(x2); m=K[at(x2)]; g=SG[at(x2)]
        for sd in(1,-1): y=yw[0 if sd>0 else 1]; c=o+s*sd*(hw-.02); f=-s*sd; rt=np.cross(UP,f); m.box(c+f*.04+UP*(y+2.05),(rt,UP,f),(1.02,.40,.04),(.02,.10,.05),.4); sign(g,c+f*.085+UP*(y+2.05),rt,UP,1.96,.74,'dist')
# ---- emergency exits
for x in(-92.,38.,168.):
    o,t,s,hw,yc,yr,yw=fr(x); m=K[at(x)]; g=SG[at(x)]
    for sd in(1,-1):
        y=yw[0 if sd>0 else 1]; c=o+s*sd*(hw-.02); f=-s*sd; rt=np.cross(UP,f)
        m.box(c+f*.10+UP*(y+1.25+.02),(rt,UP,f),(1.22,1.36,.10),(.40,.41,.40),.6); sign(g,c+f*.205+UP*(y+1.10),rt,UP,1.90,2.20,'door')
        m.box(c+f*.20+UP*(y+3.05),(rt,UP,f),(1.10,.34,.16),WHITE,.4); sign(g,c+f*.365+UP*(y+3.05),rt,UP,2.12,.62,'exit')
        for q in(1,-1): m.box(c+f*.14+rt*q*1.36+UP*(y+1.35),(rt,UP,f),(.05,1.2,.05),(.03,.9,.22),.3,12)
# ---- lane signals over every lane
for x in(-160.,0.,150.):
    o,t,s,hw,yc,yr,yw=fr(x); m=K[at(x)]; g=SG[at(x)]
    for z in(-11.0,-7.3,-3.6,3.6,7.3,11.0):
        c=o+s*z+UP*(yc-.98); m.box(c,(t,UP,s),(.13,.47,.47),DARK,.45); m.box(c+UP*.72,(t,UP,s),(.035,.26,.035),ZINC,2.45)
        for q in(1,-1): fwd=(q<0)==(z>0); sign(g,c+t*q*.133,np.cross(UP,t*q),UP,.84,.84,'arrow' if fwd else 'cross')
f=open(G+'build_src/props_tun.bin','wb'); man=[]; pos=[]
for i in range(n):
    xc=x0+(i+.5)*CH; o,t,s,hw,yc,yr,yw=fr(min(xc,x1)); o=o+UP*(yc-4); pos.append([round(float(q),3) for q in o])
    for nm,ms in(('tunkit%d'%i,K[i]),):
        v,I=ms.out(o); I=np.asarray(I)
        # godot wants clockwise fronts
        e=dict(name=nm,lod=0,off=f.tell(),nv=len(v),ni=I.size); 
        for a,b in((0,3),(3,6),(6,8),(8,10),(10,14)): f.write(v[:,a:b].astype('<f4').tobytes())
        f.write(I[:,[0,2,1]].astype('<i4').tobytes()); man.append(e); print(nm,len(v),I.size//3,end=' | ')
f.close(); json.dump(man,open(G+'build_src/props_tun.json','w')); json.dump(pos,open(G+'data/tunnel.json','w')); print(pos)
