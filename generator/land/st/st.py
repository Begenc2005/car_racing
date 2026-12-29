# everything built in the highlands: villages, farms, the bay bridge, fences, posts, signs, power lines, bales, wind turbines
import sys,os; sys.path.insert(0,'/home/claude/land'); sys.path.insert(0,'/home/claude/land/st'); os.chdir('/home/claude/land')
import numpy as np,pickle,json,math
from scipy.spatial import cKDTree
from hb import *; import signs
from tracks import E,ends,CL as CLS,TR,left
OUT='/home/claude/game/build_src/land/'; n=4096; h=np.fromfile('out/land.bin',np.float32).reshape(n,n); rd=np.fromfile('out/rd.bin',np.float32).reshape(n,n); fld=np.fromfile('out/fld.bin',np.float32).reshape(n,n); kind=np.load('out/kind.npy'); rock=np.load('out/rock.npy')
def H(x,z): u=np.clip((np.asarray(x,float)+4096)/2-.5,0,n-1.01);v=np.clip((np.asarray(z,float)+4096)/2-.5,0,n-1.01);i=u.astype(int);j=v.astype(int);a=u-i;b=v-j; return (h[j,i]*(1-a)+h[j,i+1]*a)*(1-b)+(h[j+1,i]*(1-a)+h[j+1,i+1]*a)*b
def at(a,x,z): return a[np.clip(((np.asarray(z)+4096)/2).astype(int),0,n-1),np.clip(((np.asarray(x)+4096)/2).astype(int),0,n-1)]
rng=np.random.default_rng(21)
# ------------------------------------------------------------------ house models
V=[dict(w=11.5,d=8.2,floors=2,wall=PL,roof=CL,rt=(.80,.92,1.0),shut=(.16,.26,.17),upper=None,balcony=False,chimney=2),
 dict(w=9.2,d=7.6,floors=2,wall=ST,tint=(1.05,1.02,.96),roof=SL,shut=(.26,.34,.42),stone=0,chimney=1),
 dict(w=13.0,d=8.6,floors=2,wall=PL,tint=(1,.97,.9),roof=SL,shut=(.40,.14,.10),balcony=True,upper=WP,chimney=1,pitch=34,ovh=.95),
 dict(w=8.6,d=7.2,floors=1.5,wall=OC,tint=(1.0,.96,.90),roof=CL,rt=(.78,.88,.95),shut=(.62,.60,.54),chimney=1,pitch=42),
 dict(w=14.5,d=9.4,floors=1.5,wall=WP,tint=(.95,.80,.66),roof=CL,rt=(.78,.88,.95),shut=None,barn=True,chimney=0,pitch=36,stone=.9,h0=3.5),
 dict(w=10.4,d=7.8,floors=2,wall=OC,tint=(1.05,.86,.72),roof=CL,rt=(.78,.88,.95),shut=(.14,.30,.34),chimney=2,porch=True),
 dict(w=12.2,d=9.0,floors=2.5 and 3,wall=PL,tint=(.98,.99,1.0),roof=SL,shut=(.13,.17,.24),chimney=2,pitch=40,balcony=True),
 dict(w=7.4,d=6.4,floors=1,wall=ST,tint=(.98,.96,.92),roof=CL,rt=(1.05,.95,.9),shut=(.32,.22,.14),stone=0,chimney=1,pitch=40),
 dict(w=16.,d=8.0,floors=1,wall=ST,tint=(1,.98,.95),roof=SL,shut=None,barn=True,chimney=0,pitch=33,stone=0,h0=3.9),
 dict(w=9.8,d=8.4,floors=2,wall=DW,tint=(1.5,1.15,.85),roof=SL,rt=(1.1,1.05,1.),shut=(.60,.56,.48),balcony=True,upper=DW,chimney=1,pitch=32,ovh=1.05,stone=1.0)]
MESH=[]; f=open(OUT+'struct.bin','wb')
def put(name,b,extra={}):
    a=b.arr() if isinstance(b,B) else b; e=dict(n=name,off=f.tell(),nv=len(a[0]),ni=len(a[5]),lo=np.round(a[0].min(0),2).tolist(),hi=np.round(a[0].max(0),2).tolist(),**extra); 
    P,N,U,L,C,I=a; I=I.reshape(-1,3); g=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); fl=(g*N[I[:,0]]).sum(1)>0; I=np.where(fl[:,None],I[:,::-1],I)  # clockwise front faces
    for x in(P,N,U,L,C): f.write(np.ascontiguousarray(x,np.float32).tobytes())
    f.write(I.astype(np.int32).tobytes()); MESH.append(e)
HS=[]
for i,v in enumerate(V):
    for lod in(0,1): q=House(seed=i+3,lod=lod,**v); put('house%d_%d'%(i,lod),q.b); print('house',i,lod,q.b.tris(),round(q.top,1)) if lod==0 else None
    HS.append((v['w'],v['d'],q.top,v.get('ovh',.65)))
# real houses (scans and hand made models with photographed walls): near model, closed hull with its own photograph for the distance
import cv2 as _cv
_H='/home/claude/build/house2/out/'; HNEW=['tudor','red','farm','barn','shed','half','cabin','church']; _sz=json.load(open(_H+'size.json'))
def plinth(h):      # the stone base follows the outline of the walls down into the slope
    z=np.load(_H+h+'_0.npz'); t=z['p'][z['i']]; y0,y1=(1.5,2.4) if h=='half' else (.05,.9); q=t[(t[...,1].min(1)<y1)&(t[...,1].max(1)>y0)&(np.ptp(t[...,1],axis=1)>.12)]; R=.08; n=int(44/R); m=np.zeros((n,n),np.uint8)
    for a in q:
        k_=np.round((a[:,[0,2]]/R+n/2)*16).astype(np.int32); _cv.polylines(m,[k_],True,255,1,shift=4)
    m=_cv.morphologyEx(_cv.copyMakeBorder(m,40,40,40,40,_cv.BORDER_CONSTANT),_cv.MORPH_CLOSE,np.ones((37,37),np.uint8))[40:-40,40:-40]; P=[];N=[];U=[];I=[]
    CO=[c for c in _cv.findContours(m,_cv.RETR_EXTERNAL,_cv.CHAIN_APPROX_NONE)[0] if _cv.contourArea(c)*R*R>=7.]; print('  base',h,[round(_cv.contourArea(c)*R*R) for c in CO])
    for c in CO:
        c=_cv.approxPolyDP(c,3.2,True)[:,0].astype(float); c=(c-n/2)*R; ce=c.mean(0); L=0.; ar=np.sum(c[:,0]*np.roll(c[:,1],-1)-np.roll(c[:,0],-1)*c[:,1])
        for k in range(len(c)):
            a,b=c[k],c[(k+1)%len(c)]; d=b-a; l=math.hypot(*d); nr=np.array([d[1],0,-d[0]])/max(l,1e-6)*(1 if ar>0 else -1); o=len(P)
            for x,s_ in((a,L),(b,L+l)):
                for y in(-6.2,.06): v=np.array([x[0],y,x[1]])+nr*.02; P.append(v); N.append(nr); U.append((s_*.42,-y*.42))
            I+=[(o,o+1,o+3),(o,o+3,o+2)]; L+=l
    k=len(P); return np.array(P),np.array(N),np.array(U),np.tile([[10.,0.]],(k,1)),np.tile([[.9,.88,.85,.85]],(k,1)),np.array(I)
def _new():
    for i,h in enumerate(HNEW):
        pl=plinth(h)
        for lod in(0,1):
            z=np.load(_H+h+'_%d.npz'%lod); A=[np.concatenate([a,b]).astype(np.float32) for a,b in zip([z['p'],z['n'],z['u'],z['l'],z['c']],pl[:5])]; put('house%d_%d'%(10+i,lod),(*A,np.concatenate([z['i'],pl[5]+len(z['p'])]).ravel()))
        HS.append((_sz[h][0],_sz[h][2],_sz[h][1],.3)); print('house',10+i,h,HS[-1])
_new()
# ------------------------------------------------------------------ where people live
HO=[]; tree=lambda:cKDTree(np.array([(q[1],q[3]) for q in HO])) if HO else None
def site(e,s,sd,k,off,turn=0.):
    q=E[e]; p=q.at([s])[0]; t=q.tan(np.array([s]))[0]; r=left(t[None])[0]*sd; w,d,top,ov=HS[k]; c=p+r*(q.hw+off+d/2); a=math.atan2(-r[0],-r[1])+turn   # +z of the house looks back at the road
    M=rotY(a); cs=[M@np.array([x,0,z]) for x in(-w/2-.4,w/2+.4) for z in(-d/2-.4,d/2+.4)]; cs=np.array([[c[0]+v[0],c[1]+v[2]] for v in cs]); hh=H(cs[:,0],cs[:,1]); 
    if hh.max()-hh.min()>(3.3 if k<10 else 5.6 if k==17 else 4.6) or hh.min()<3.2: return False
    if np.interp(s,q.d,q.st.astype(float))>0: return False
    lk=np.hypot((c[0]+980)/800,(c[1]+130)/440)<1.2
    if lk and hh.min()<28.8: return False
    g=[(c[0]+(M@np.array([x,0,z]))[0],c[1]+(M@np.array([x,0,z]))[2]) for x in np.linspace(-w/2,w/2,5) for z in np.linspace(-d/2,d/2,4)]; g=np.array(g)
    if at(rd,g[:,0],g[:,1]).min()<2.6 or at(rock,g[:,0],g[:,1]).max()>.35: return False
    for o in HO:
        if math.hypot(o[1]-c[0],o[3]-c[1])<(math.sqrt(HS[o[0]][0]*max(HS[o[0]][1],HS[o[0]][0]))+math.sqrt(w*max(w,d)))/2+2.4: return False
    y=float(np.median(hh)*.45+hh.max()*.55)+.12; HO.append((k,float(c[0]),y,float(c[1]),a)); return True
def hamlet(e,a,b,step,kinds,off=(4.5,10.),sides=(-1,1),p=.9):
    L=E[e].L; s=a*L; m=0
    while s<b*L:
        for sd in sides:
            if rng.random()<p:
                for t_ in range(6):
                    if site(e,s+rng.uniform(-4,4),sd,int(rng.choice(kinds if t_<4 else [16,15,3,7])),rng.uniform(*off),rng.normal(0,.08)): m+=1; break
        s+=step*rng.uniform(.85,1.2)
    print('hamlet',e,m)
mix=[10,11,16,11,0,6,15,10,14,1]; al=[0,2,6,9,16,14,10]; cs=[11,10,3,16,5,11,7]
def church(tries):      # one church to a village, on the flattest plot near its middle
    for e,a,b in tries:
        for off in(7.,11.,16.,22.):
            for s in np.linspace(a,b,14):
                for sd in(-1,1):
                    if site(e,s*E[e].L,sd,17,off): print('church',e,round(float(s),3),off); return
    print('no room for a church',tries)
church([('l3',.66,.95),('r1',.05,.2)]); church([('l2',.82,.97),('w1',.02,.1)]); church([('h1',.74,.95),('h2a',.05,.16),('r2',.9,.97)]); church([('h1',.04,.21),('w3',.85,.98),('h1',.01,.3)]); church([('w1',.89,.98),('w2',.02,.12)]); church([('v3',.04,.19),('v2',.80,.96),('v3',.01,.4),('g2',.8,.99)]); church([('n1',.89,.97),('s1',.006,.034),('t1',.01,.12),('s1',.004,.10),('n1',.8,.98)])
hamlet('l3',.62,.97,19,mix); hamlet('r1',.03,.22,20,mix); hamlet('l4',.02,.16,20,mix); hamlet('w2',.90,.985,20,mix)       # Lakeham
hamlet('l2',.80,.98,20,al); hamlet('w1',.02,.10,21,al); hamlet('t1',.94,.985,20,al)                                  # Alderwick
hamlet('h1',.72,.96,21,cs,(6.,13.)); hamlet('h2a',.04,.16,21,cs,(6.,13.)); hamlet('r2',.90,.975,19,cs)                 # Amber Bay
hamlet('h1',.03,.22,22,cs,(6.,13.)); hamlet('w3',.90,.98,19,cs)                                                         # Sorrel Cape
hamlet('w1',.88,.985,20,al); hamlet('w2',.02,.12,20,al); hamlet('w3',.02,.09,20,al)                                     # Pinehollow
hamlet('v3',.03,.20,20,mix); hamlet('v2',.86,.97,20,mix); hamlet('g2',.90,.98,19,[3,15,13,1])                               # Valemark
hamlet('n1',.88,.98,20,al); hamlet('s1',.005,.035,20,al); hamlet('t1',.01,.06,20,al)                                    # Highfell
hamlet('g1',.03,.12,19,[1,15,13,14]); hamlet('r2',.02,.08,19,[16,3,11]); hamlet('g1',.90,.98,19,[15,1,13]); hamlet('g3',.02,.06,19,[15,14])
hamlet('v1',.70,.94,21,cs); hamlet('k1',.005,.05,20,cs)
nv=len(HO)
for e,s in(('w3',.30),('w3',.62),('r2',.35),('r2',.60),('l1',.40),('l2',.35),('g1',.45),('g2',.40),('h1',.45),('w1',.5),('w2',.45),('r2',.18),('l4',.6),('v1',.3),('g3',.4),('h2a',.5)):   # farms: a house and its barns
    sd=rng.choice([-1,1]); 
    for t in range(6):
        ss=(s+t*.012)*E[e].L
        if site(e,ss,sd,int(rng.choice([12,11,10,12])),13.): site(e,ss+26,sd,13,15.+rng.uniform(0,6),.25); site(e,ss-26,sd,14,17.+rng.uniform(0,6),-1.45); break
        sd=-sd
print('houses',len(HO),'village',nv)
np.save('out/houses.npy',np.array([(k,x,y,z,a,HS[k][0],HS[k][1],HS[k][2]) for k,x,y,z,a in HO],np.float32))
# ------------------------------------------------------------------ loose pieces, collected in 256 m cells
CE={}
def cell(x,z,g='near'):
    k=(g,int((x+4096)//256),int((z+4096)//256)); 
    if k not in CE: CE[k]=B()
    return CE[k]
LOFT=np.array
def uvb(r,w=None): return [[r[0],r[3]],[r[2],r[3]],[r[2],r[1]],[r[0],r[1]]]
def plate(b,c,right,wd,ht,face,y0,lay=SG,back=True,thick=.03):
    """upright sign: c = foot centre xz, right = unit vector to the right as seen by the reader"""
    r=np.array([right[0],0,right[1]]); nn=np.cross(r,[0,1,0]); c3=np.array([c[0],0,c[1]]); up=np.array([0,1.,0]); A=c3-r*wd/2+up*y0; b.quad(A,A+r*wd,A+r*wd+up*ht,A+up*ht,lay,(1,1,1),1.,2.,uv=uvb(face)); 
    if back: k=nn*-thick; b.quad(A+r*wd+k,A+k,A+k+up*ht,A+r*wd+k+up*ht,PT,(.33,.34,.35),.9)
def pole(b,c,y0,y1,r=.032): b.tube([(c[0],y0,c[1]),(c[0],y1,c[1])],r,PT,(.40,.41,.42),1.,6)
R=signs.R; ALL=[]
def rside(e,s,f): q=E[e]; p=q.at([s])[0]; t=q.tan(np.array([s]))[0]*(1 if f else -1); r=left(t[None])[0]*-1.; return p,t,r   # r: to the right of the direction of travel
chk=E['h1'].at([10.])[0]
# which sign has "left"? tracks use u=-(...) for the right hand lane, so right = -left(tangent)
BOARDS=[]; JOBS=[]
dirn=lambda t,v:math.degrees(math.atan2(t[0]*v[1]-t[1]*v[0],t[0]*v[0]+t[1]*v[1]))   # + = to the right (z south)
def boards():
    for e in E:
        for en in(0,1):
            nd=ends[e][en]; q=E[e]; tr=TR[(e,en)]; rows=[]; s=(tr+38 if en==0 else q.L-tr-38); f=en==1
            if q.L<150: continue
            p,t,r=rside(e,s,f); tt=q.tan(np.array([tr if en==0 else q.L-tr]))[0]*(1 if f else -1)
            for o in E:
                for eo in(0,1):
                    if (o,eo)==(e,en) or ends[o][eo]!=nd: continue
                    v=E[o].tan(np.array([TR[(o,eo)] if eo==0 else E[o].L-TR[(o,eo)]]))[0]*(1 if eo==0 else -1); a=dirn(tt,v); ar='s' if abs(a)<28 else ('sr' if 0<a<62 else ('r' if a>0 else ('sl' if a>-62 else 'l'))); rows.append((abs(a)+(0 if ar=='s' else 50),signs.NAMES[ends[o][1-eo]],E[o].L,ar,a))
            if not rows: continue
            rows.sort(key=lambda x:-0 if x[3]=='s' else (1 if x[4]<0 else 2)); rows=[(b_,('%.1f'%(c/1000)) if c<9950 else '%d'%round(c/1000),d_) for _,b_,c,d_,_ in rows][:3]; col='G' if CLS[e] in 'HB' else ('W' if CLS[e]=='G' else 'B'); key='%s_%d'%(e,en); JOBS.append((key,rows,col)); BOARDS.append((key,e,s,f))
boards(); JOBS=JOBS[:60]; im2=signs.boards(JOBS); signs.save(im2,11); im2.resize((1024,1024)).save('/tmp/s2.jpg'); print('boards',len(BOARDS),'drawn',len(signs.BO))
def ground(p): return float(H(p[0],p[1]))
for key,e,s,f_ in BOARDS:
    if key not in signs.BO: continue
    q=E[e]; p,t,r=rside(e,s,f_); 
    if np.interp(s,q.d,q.st.astype(float))>0: continue
    big=CLS[e] in 'HB'; w,hh=(4.2,1.58) if big else (3.2,1.2); c=p+r*(q.hw+1.9+w/2); y=q.y([s])[0]+2.0; b=cell(*c); plate(b,c,r,w,hh,signs.BO[key],y,SG2)
    for u in(-w*.32,w*.32): k=c+r*u; k=k-(-t)*(-.06)*0+t*.08; pole(b,k,min(ground(k),y)-.3,y+hh,.05)
# curves: chevrons outside, warnings ahead; reflector posts everywhere
nchev=nw=nd_=0
for e,q in E.items():
    k=np.convolve(q.k,np.ones(5)/5,'same'); S=q.d; lo,hi=TR[(e,0)]+14,q.L-TR[(e,1)]-14; st=lambda s:np.interp(s,S,q.st.astype(float)); K=lambda s:np.interp(s,S,k)
    # sense of k: sign from geometry
    s=lo; a1,b1=q.tan(np.array([q.L/2]))[0],q.tan(np.array([q.L/2+6]))[0]
    turn=lambda s:(lambda a,b_:math.atan2(a[0]*b_[1]-a[1]*b_[0],a@b_)/12.)(q.tan(np.array([max(s-6,0)]))[0],q.tan(np.array([min(s+6,q.L)]))[0])   # + right, per metre
    ss=np.arange(lo,hi,3.); T_=np.array([turn(x) for x in ss]); sharp=np.abs(T_)>(1/62. if CLS[e]!='G' else 1/38.); lab=[];i=0
    while i<len(ss):
        if sharp[i]:
            j=i
            while j+1<len(ss) and sharp[j+1] and np.sign(T_[j+1])==np.sign(T_[i]): j+=1
            if (j-i)*3>9: lab.append((ss[i],ss[j],np.sign(T_[i]),1/np.abs(T_[i:j+1]).max()))
            i=j+1
        else: i+=1
    if CLS[e]!='G':
        for a,b_,sg,rad in lab:
            step=float(np.clip(rad*.26,4.5,10.)); 
            for x in np.arange(a+1,b_+step*.5,step):
                p,t,r=rside(e,min(x,b_),True); o=-sg   # outside: right turn -> left side
                c=p+r*o*(q.hw+1.55); 
                if st(x)>0 or at(rd,*(c+r*o*.6))<.6: continue
                y=max(ground(c),q.y([x])[0]-.9); y0=q.y([x])[0]+.95; bb=cell(*c); 
                for face,dr in((R['chr'] if sg>0 else R['chl'],1),(R['chl'] if sg>0 else R['chr'],-1)):   # both directions of travel
                    rr=r*dr; tt=t*dr; m=rr*math.cos(.30)*1.+tt*0; ang=.45*sg*dr; rx=rr*math.cos(ang)-tt*math.sin(ang)*-1.*0 if False else rr; plate(bb,c-tt*.03,rx,.62,.74,face,y0,SG,back=False)
                pole(bb,c,min(ground(c),y)-.4,y0+.74,.038); nchev+=1
        i=0
        while i<len(lab):   # warnings: one curve or a series
            j=i
            while j+1<len(lab) and lab[j+1][0]-lab[j][1]<170: j+=1
            for x,fw in((lab[i][0]-75,True),(lab[j][1]+75,False)):
                if x<lo or x>hi or st(x)>0: continue
                sg=lab[i][2] if fw else -lab[j][2]; p,t,r=rside(e,x,fw); c=p+r*(q.hw+1.7); y=q.y([x])[0]+1.75; bb=cell(*c); fc=R['sp'] if j>i else (R['cr'] if sg>0 else R['cl']); plate(bb,c-t*.045,r,.92,.92,fc,y); pole(bb,c,min(ground(c),y)-.4,y+.9); v=min(z[3] for z in lab[i:j+1]); plate(bb,c-t*.045,r,.72,.72,R['v40'] if v<26 else R['v60'],y-.78); nw+=1
            i=j+1
    for x in np.arange(lo,hi,1.):     # posts
        pass
    x=lo
    while x<hi:
        cu=abs(turn(x)); step=50 if cu<1/400. else (25 if cu<1/120. else 14)
        if CLS[e]=='G': step*=2
        if st(x)<.01:
            for fw in(True,False):
                p,t,r=rside(e,x,fw); c=p+r*(q.hw+(1.35 if CLS[e] in 'HB' else .95)); y=float(H(*c)); yr=q.y([x])[0]
                if at(rd,*c)<.55 or abs(y-yr)>.9: continue
                bb=cell(*c); r3=np.array([r[0],0,r[1]]); t3=np.array([t[0],0,t[1]]); w=.06; d_=.045; A=np.array([c[0],y-.2,c[1]]); up=np.array([0,1.15,0]); fc=R['de'] if CLS[e]!='G' else R['de2']; q0=uvb(fc); 
                bb.quad(A-r3*w-t3*d_,A+r3*w-t3*d_,A+r3*w-t3*d_+up,A-r3*w-t3*d_+up,SG,(1,1,1),1.,2.,uv=q0); bb.quad(A+r3*w+t3*d_,A-r3*w+t3*d_,A-r3*w+t3*d_+up,A+r3*w+t3*d_+up,SG,(1,1,1),1.,2.,uv=q0); bb.quad(A+r3*w-t3*d_,A+r3*w+t3*d_,A+r3*w+t3*d_+up,A+r3*w-t3*d_+up,PT,(.72,.72,.70)); bb.quad(A-r3*w+t3*d_,A-r3*w-t3*d_,A-r3*w-t3*d_+up,A-r3*w+t3*d_+up,PT,(.72,.72,.70)); bb.quad(A-r3*w-t3*d_+up,A+r3*w-t3*d_+up,A+r3*w+t3*d_+up*1.03,A-r3*w+t3*d_+up*1.03,PT,(.72,.72,.70)); nd_+=1
        x+=step
print('chevrons',nchev,'warnings',nw,'posts',nd_)
# tunnel plates
for x,y,z,tx,tz,w,H_,e in pickle.load(open('out/mesh.pkl','rb'))['TUN']:
    q=E[e]; s=q.d[np.argmin(np.hypot(q.p[:,0]-x,q.p[:,1]-z))]; out=np.array([tx,tz]); tg=q.tan(np.array([s]))[0]; fw=(tg@out)<0; s2=s+(-60 if fw else 60); p,t,r=rside(e,s2,fw); c=p+r*(q.hw+1.8); yy=q.y([s2])[0]+1.8; bb=cell(*c); plate(bb,c-t*.045,r,.9,.9,R['tu'],yy); pole(bb,c,ground(c)-.4,yy+.9)
# ------------------------------------------------------------------ wooden fences where gravel roads have a drop beside them, paddocks
def fence(P,Y,b=None,tint=(.62,.54,.46)):
    P=np.asarray(P); L=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; m=max(int(L[-1]/2.4),1); s=np.linspace(0,L[-1],m+1); x=np.interp(s,L,P[:,0]);z=np.interp(s,L,P[:,1]);y=np.interp(s,L,Y); 
    for i in range(m+1):
        bb=cell(x[i],z[i]); j=rng.normal(0,.015,2); bb.box((x[i]-.06,y[i]-.5,z[i]-.06),(x[i]+.06,y[i]+1.08+j[0],z[i]+.06),WP,tint,.95,faces='xXzZY')
        if i<m:
            for hh in(.42,.88): bb.beam((x[i],y[i]+hh+rng.normal(0,.02),z[i]),(x[i+1],y[i+1]+hh+rng.normal(0,.02),z[i+1]),.045,.12,WP,tint,.95,caps=False)
for P,Rr,Y,s,u,sg in pickle.load(open('out/mesh.pkl','rb'))['RAILS']: Q=P+Rr*np.asarray(u)[:,None]; fence(Q,np.asarray(Y))
def yard(o):
    k,x,y,z,a=o; w,d,_,_=HS[k]; M=rotY(a); pt=lambda u,v:(lambda q:(x+q[0],z+q[2]))(M@np.array([u,0,v])); C=[pt(-w/2-5,d/2-1),pt(-w/2-5,-d/2-9),pt(w/2+5,-d/2-9),pt(w/2+5,d/2-1)]; 
    for a_,b_ in zip(C[:-1],C[1:]):
        m=int(math.hypot(b_[0]-a_[0],b_[1]-a_[1])/1.2)+2; g=np.linspace(0,1,m); q=np.column_stack([a_[0]+(b_[0]-a_[0])*g,a_[1]+(b_[1]-a_[1])*g]); yy=H(q[:,0],q[:,1]); 
        if at(rd,q[:,0],q[:,1]).min()<1.5 or yy.max()-yy.min()>5 or any(math.hypot(o2[1]-c_[0],o2[3]-c_[1])<HS[o2[0]][0]/2+2 for o2 in HO if o2 is not o for c_ in(q[0],q[m//2],q[-1])): continue
        fence(q,yy)
for i,o in enumerate(HO):
    if (i%3==0 or i>=nv) : yard(o)
# ------------------------------------------------------------------ power line along the valley
def line(e,a,b_,sd,off=7.5,step=44.):
    q=E[e]; prev=None
    for s in np.arange(a*q.L,b_*q.L,step):
        p,t,r=rside(e,s,True); c=p+r*sd*(q.hw+off); y=ground(c)
        if at(rd,*c)<4 or at(rock,*c)>.4 or np.interp(s,q.d,q.st.astype(float))>0 or y<2.5 or any(math.hypot(o[1]-c[0],o[3]-c[1])<9 for o in HO): prev=None; continue
        bb=cell(*c,'mid'); r3=np.array([r[0],0,r[1]]); t3=np.array([t[0],0,t[1]]); top=np.array([c[0],y+8.6,c[1]]); bb.tube([(c[0],y-.6,c[1]),(c[0],y+4,c[1]),tuple(top)],[.14,.12,.095],WP,(.55,.44,.36),1.,8,vs=1.); bb.beam(top-r3*.95-[0,.35,0],top+r3*.95-[0,.35,0],.10,.12,WP,(.55,.45,.38)); A=[]
        for u in(-.85,0.,.85): f0=top+r3*u+[0,-.28 if u else .02,0]; bb.tube([f0,f0+[0,.09,0],f0+[0,.10,0],f0+[0,.18,0],f0+[0,.24,0]],[.03,.045,.028,.05,.02],PT,(.42,.30,.22),1.,6); A.append(f0+[0,.22,0])
        if prev is not None:
            for a0,a1 in zip(prev,A):
                g=np.linspace(0,1,9)[:,None]; q_=a0+(a1-a0)*g; q_[:,1]-=1.0*4*(g*(1-g))[:,0]; mid=cell(q_[4,0],q_[4,2],'mid'); mid.tube(q_,.022,PT,(.05,.05,.05),1.,3,cap=False,kind=4.022)
        prev=A; ALL.append(('pole',c[0],y,c[1]))
line('w3',.05,.95,1); line('r2',.03,.97,-1); line('l2',.05,.95,1); line('w1',.10,.6,-1); line('h1',.05,.7,1,10.)
# ------------------------------------------------------------------ straw bales on the stubble
bx=[]
J_,I_=np.nonzero((fld>.8)&(kind==1)&(rd<260)&(rd>8)); print('wheat texels',len(J_))
for i in range(4000 if len(J_) else 0):
    k_=rng.integers(len(J_)); x,z=I_[k_]*2-4095.,J_[k_]*2-4095.
    if len(bx)<240 and all(math.hypot(x-a_[0],z-a_[1])>16 for a_ in bx): bx.append((x,z))
for x,z in bx:
    y=float(H(x,z)); a=rng.uniform(0,math.pi); u=np.array([math.cos(a),0,math.sin(a)])*.62; c=np.array([x,y+.66,z]); cell(x,z).tube([c-u,c-u*.97,c+u*.97,c+u],[.62,.70,.70,.62],12,(1,.98,.9),1.,18,vs=.8)
print('bales',len(bx))
# ------------------------------------------------------------------ the bay bridge: two pylons, fans of stays, piers
def baybridge():
    q=E['h3']; L=q.L; b=lambda x,z:cell(x,z,'far'); dk=2.3; hw=q.hw; F=lambda s:rside('h3',s,True); y=lambda s:float(q.y([s])[0]); wet=lambda s:float(H(*q.at([s])[0]))
    on=[s for s in np.arange(0,L,2.) if np.interp(s,q.d,q.st.astype(float))==2]; s0,s1=on[0],on[-1]; mid=(s0+s1)/2; sp=170.; tops=(mid-sp,mid+sp); print('bridge from',s0,'to',s1,'deck',y(mid)); tint=(1.0,1.0,1.02)
    for s in tops:
        p,t,r=F(s); yd=y(s); r3=np.array([r[0],0,r[1]]); t3=np.array([t[0],0,t[1]]); c=np.array([p[0],0,p[1]]); hT=78.; bb=b(*p)
        def leg(a_,b_,w0,w1):   # hollow box leg
            a_=np.asarray(a_);b_=np.asarray(b_); 
            for i in range(6): k0,k1=i/6,(i+1)/6; A=a_+(b_-a_)*k0;C=a_+(b_-a_)*k1; wa=w0+(w1-w0)*k0;wb=w0+(w1-w0)*k1; cr=[(-1,-1),(1,-1),(1,1),(-1,1)]; P0=[A+r3*u*wa[0]/2+t3*v*wa[1]/2 for u,v in cr]; P1=[C+r3*u*wb[0]/2+t3*v*wb[1]/2 for u,v in cr]; [bb.quad(P0[(j+1)%4],P0[j],P1[j],P1[(j+1)%4],PT+4 if False else MA+0 if False else 13,tint,1.,0.,uv=[[wa[j%2],A[1]*-1],[0,A[1]*-1],[0,C[1]*-1],[wb[j%2],C[1]*-1]]) for j in range(4)]
        w0,w1=np.array([3.4,5.2]),np.array([2.4,3.8]); g=min(wet(s),0)-4
        for sd in(-1,1): leg(c+r3*sd*12.5+[0,g,0],c+r3*sd*11.2+[0,yd-3.0,0],np.array([4.2,6.4]),w0); leg(c+r3*sd*11.2+[0,yd-3.0,0],c+r3*sd*1.6+[0,yd+hT*.80,0],w0,w1); leg(c+r3*sd*1.55+[0,yd+hT*.80,0],c+r3*sd*1.45+[0,yd+hT,0],w1,np.array([2.3,3.2]))
        bb.beam(c-r3*11.5+[0,yd-4.6,0],c+r3*11.5+[0,yd-4.6,0],4.2,3.0,13,tint); bb.box((-1,0,-1),(1,1,1),13,tint,1.,lambda v:c+r3*v[0]*3.1+t3*v[2]*2.0+np.array([0,yd+hT*.80+v[1]*(hT*.20),0]),'xXzZY')
        bb.box((-1,-6,-1),(1,1.6,1),13,(.8,.8,.8),1.,lambda v:c+r3*v[0]*17+t3*v[2]*7.5+np.array([0,v[1],0]))
        bb.tube([c+[0,yd+hT,0],c+[0,yd+hT+5,0]],.07,PT,(.5,.5,.5)); ALL.append(('beacon',c[0],yd+hT+5.1,c[2]))
        for i in range(15):
            ht=yd+hT*(.815+.17*i/14)
            for dr in(-1,1):
                ds=(20+10.2*i)*dr; sx=s+ds
                if sx<s0+4 or sx>s1-4: continue
                p2,t2,r2=F(sx)
                for sd in(-1,1): e2=np.array([p2[0]+r2[0]*sd*(hw+1.9),y(sx)-.15,p2[1]+r2[1]*sd*(hw+1.9)]); a0=c+r3*sd*2.0+t3*dr*1.9+[0,ht-c[1],0]; g_=np.linspace(0,1,7)[:,None]; q_=a0+(e2-a0)*g_; q_[:,1]-=.9*4*(g_*(1-g_))[:,0]*abs(ds)/160.; b(q_[3,0],q_[3,2]).tube(q_,.085,PT,(.80,.81,.82),1.,5,cap=False,kind=4.085); b(*p2).box((-.18,-.7,-.25),(.18,.7,.25),PT,(.45,.46,.47),1.,lambda v,e2=e2:e2+v)
    # box girder under the deck
    ss=np.arange(s0,s1,8.); 
    for a_,b_ in zip(ss[:-1],ss[1:]):
        c0,c1=[(lambda p,t,r,yy:[np.array([p[0]+r[0]*u,yy+v,p[1]+r[1]*u]) for u,v in((-(hw+2.2),-.35),(-(hw+2.2),-.95),(-4.6,-3.1),(4.6,-3.1),(hw+2.2,-.95),(hw+2.2,-.35),(hw+1.0,.05),(-(hw+1.0),.05))])(*F(s),y(s)) for s in(a_,b_)]
        for j in(0,1,2,3,4): b((c0[0]+c0[5])[0]/2,(c0[0]+c0[5])[2]/2).quad(c0[j],c0[j+1],c1[j+1],c1[j],13,tint,[1,.8,.75,.8,1][j],uv=[[a_,j*2.],[a_,j*2.+2],[b_,j*2.+2],[b_,j*2.]])
    for s in np.arange(s0+34,s1-20,54.):
        if min(abs(s-t_) for t_ in tops)<sp*.97 and tops[0]-150<s<tops[1]+150: continue
        p,t,r=F(s); g=min(wet(s),0)-4; r3=np.array([r[0],0,r[1]]); t3=np.array([t[0],0,t[1]]); c=np.array([p[0],0,p[1]]); yy=y(s)-3.05; bb=b(*p)
        for sd in(-1,1): bb.tube([c+r3*sd*3.4+[0,g,0],c+r3*sd*3.4+[0,yy-1.2,0]],[1.15,1.0],13,tint,1.,14,cap=False)
        bb.box((-1,-1.5,-1),(1,0,1),13,tint,.95,lambda v:c+r3*v[0]*5.4+t3*v[2]*1.25+np.array([0,yy+v[1],0]))
baybridge()
# ------------------------------------------------------------------ wind turbines on the long ridges
from scipy.ndimage import maximum_filter,gaussian_filter
g=gaussian_filter(h,30)[::16,::16]; mx=(g==maximum_filter(g,9))&(g>210)&(g<560); yy,xx=np.nonzero(mx); c=[(x*32-4096+16,y*32-4096+16) for y,x in zip(yy,xx)]; c=[p for p in c if at(rd,*p)>120 and at(rd,*p)<1500 and abs(p[0])<3500 and abs(p[1])<3500]; TB=[]
for p in c:
    if all(math.hypot(p[0]-q[0],p[1]-q[1])>330 for q in TB) and len(TB)<11: TB.append(p)
print('turbines',len(TB)); T=[]
for x,z in TB:
    y=float(H(x,z)); b=cell(x,z,'far'); b.tube([(x,y-3,z),(x,y+2,z),(x,y+40,z),(x,y+80,z)],[2.3,2.2,1.85,1.35],PT,(.80,.81,.82),1.,18); T.append([x,round(y+81.3,2),z])
nac=B(); nac.box((-1.6,-1.5,-6.5),(1.6,1.7,2.6),PT,(.82,.83,.84)); put('nacelle',nac)
rot=B(); rot.tube([(0,0,0),(0,0,.6),(0,0,1.6),(0,0,2.3)],[1.5,1.6,1.1,.15],PT,(.82,.83,.84),1.,14)
for k in range(3):
    a=k*2*math.pi/3; u=np.array([math.sin(a),math.cos(a),0]); v=np.array([math.cos(a),-math.sin(a),0]); S=[(1.2,.9,.9),(5,1.9,.7),(10,2.2,.5),(22,1.5,.3),(34,.9,.16),(41,.35,.06)]
    for (r0,w0,t0),(r1,w1,t1) in zip(S[:-1],S[1:]):
        P=lambda r,w,t,i:u*r+v*[-.3*w,.0*w,.7*w,.0][i]+np.array([0,0,.9])+np.array([0,0,1])*[0,t*.5,0,-t*.5][i]
        for i in range(4): j=(i+1)%4; rot.quad(P(r0,w0,t0,i),P(r0,w0,t0,j),P(r1,w1,t1,j),P(r1,w1,t1,i),PT,(.84,.85,.86))
put('rotor',rot)
# ------------------------------------------------------------------ village lamps
LP=[]; lamp=B(); lamp.tube([(0,-.4,0),(0,4.6,0),(0,5.0,.15),(0,5.15,.7),(0,5.15,1.25)],[.075,.055,.045,.04,.04],PT,(.10,.11,.12),1.,8); lamp.box((-.16,5.06,1.0),(.16,5.18,1.75),PT,(.12,.13,.14)); lamp.quad((-.12,5.055,1.05),(-.12,5.055,1.70),(.12,5.055,1.70),(.12,5.055,1.05),PT,(1,.85,.6),1.,3.); put('lamp',lamp)
def lamps(e,a,b_,step=34.):
    q=E[e]; sd=1
    for s in np.arange(max(a*q.L,TR[(e,0)]+6),min(b_*q.L,q.L-TR[(e,1)]-6),step):
        p,t,r=rside(e,s,True); c=p+r*sd*(q.hw+1.25); y=float(H(*c)); 
        if at(rd,*c)>.6 and abs(y-q.y([s])[0])<1.0: v=-r*sd; LP.append([round(float(c[0]),2),round(y,2),round(float(c[1]),2),round(math.atan2(v[0],v[1]),3)])
        sd=-sd
for q in(('l3',.60,1),('r1',0,.23),('l4',0,.17),('w2',.89,1),('l2',.79,1),('w1',0,.11),('t1',.935,1),('h1',.71,1),('h2a',0,.17),('r2',.89,1),('h1',0,.23),('w3',.89,1),('w1',.87,1),('w2',0,.13),('w3',0,.10),('v3',0,.21),('v2',.85,1),('g2',.90,1),('n1',.87,1),('s1',0,.036),('t1',0,.062),('v1',.69,.95),('h2b',0,1.)): lamps(*q)
print('lamps',len(LP))
# light pools of the lamps on a 2 m map
lm=np.zeros((n,n),np.float32)
for x,y,z,a in LP:
    cx,cz=x+math.sin(a)*1.4,z+math.cos(a)*1.4; i,j=int((cx+4096)/2),int((cz+4096)/2); w=12; I,J_=np.meshgrid(np.arange(i-w,i+w+1),np.arange(j-w,j+w+1)); r2=((I+.5)*2-4096-cx)**2+((J_+.5)*2-4096-cz)**2; lm[J_,I]+=1./(1+r2/22.)**1.6
(np.sqrt(np.clip(lm,0,1))*255).astype(np.uint8).tofile(OUT+'lampm.bin')
# ------------------------------------------------------------------ write
for (g_,x,z),b in sorted(CE.items(),key=lambda k:k[0]):
    a=b.arr(); o=np.array([x*256-4096+128.,0,z*256-4096+128.]); a[0]=a[0]-o; put('c_%s_%d_%d'%(g_,x,z),a,dict(o=o.tolist(),g=g_))
f.close(); fx=lambda v:v.item() if hasattr(v,'item') else v; hz=[[int(k),round(x,2),round(y,2),round(z,2),round(a,4)] for k,x,y,z,a in HO]
json.dump(dict(mesh=MESH),open(OUT+'struct.json','w')); json.dump(dict(houses=hz,size=[[w,d,round(t,2)] for w,d,t,_ in HS],turbines=T,lamps=LP,beacons=[a[1:] for a in ALL if a[0]=='beacon'],poles=[[round(v,2) for v in a[1:]] for a in ALL if a[0]=='pole']),open('/home/claude/game/data/land_built.json','w'),default=fx)
print('meshes',len(MESH),'tris',sum(m['ni'] for m in MESH)//3,'MB',os.path.getsize(OUT+'struct.bin')/1e6)
