# everything built in the highlands: villages, farms, the bay bridge, fences, posts, signs, power lines, bales, wind turbines
import sys,os; sys.path.insert(0,'/home/claude/canyon'); sys.path.insert(0,'/home/claude/canyon/st'); os.chdir('/home/claude/canyon')
import numpy as np,pickle,json,math
from scipy.spatial import cKDTree
from hb import *; import signs
from tracks import E,ends,CL as CLS,TR,left
OUT='/home/claude/game/build_src/canyon/'; n=4096; h=np.fromfile('out/land.bin',np.float32).reshape(n,n); rd=np.fromfile('out/rd.bin',np.float32).reshape(n,n); fld=np.fromfile('out/fld.bin',np.float32).reshape(n,n); kind=np.load('out/kind.npy'); rock=np.load('out/rock.npy')
def H(x,z): u=np.clip((np.asarray(x,float)+4096)/2-.5,0,n-1.01);v=np.clip((np.asarray(z,float)+4096)/2-.5,0,n-1.01);i=u.astype(int);j=v.astype(int);a=u-i;b=v-j; return (h[j,i]*(1-a)+h[j,i+1]*a)*(1-b)+(h[j+1,i]*(1-a)+h[j+1,i+1]*a)*b
def at(a,x,z): return a[np.clip(((np.asarray(z)+4096)/2).astype(int),0,n-1),np.clip(((np.asarray(x)+4096)/2).astype(int),0,n-1)]
rng=np.random.default_rng(21)
MESH=[]; f=open(OUT+'struct.bin','wb')
def put(name,b,extra={}):
    a=b.arr() if isinstance(b,B) else b; e=dict(n=name,off=f.tell(),nv=len(a[0]),ni=len(a[5]),lo=np.round(a[0].min(0),2).tolist(),hi=np.round(a[0].max(0),2).tolist(),**extra); 
    P,N,U,L,C,I=a; I=I.reshape(-1,3); g=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]); fl=(g*N[I[:,0]]).sum(1)>0; I=np.where(fl[:,None],I[:,::-1],I)  # clockwise front faces
    for x in(P,N,U,L,C): f.write(np.ascontiguousarray(x,np.float32).tobytes())
    f.write(I.astype(np.int32).tobytes()); MESH.append(e)
SI=json.load(open('out/site.json')); HS=[]; T=[]; HO=[(int(k),x,float(H(x,z)),z,a) for k,x,z,a in SI['house']]; np.save('out/houses.npy',np.array([(k,x,y,z,a,SI['size'][str(k)][0],SI['size'][str(k)][2],SI['size'][str(k)][1]) for k,x,y,z,a in HO],np.float32)); HN=SI['size']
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

# which sign has "left"? tracks use u=-(...) for the right hand lane, so right = -left(tangent)
BOARDS=[]; JOBS=[]
dirn=lambda t,v:math.degrees(math.atan2(t[0]*v[1]-t[1]*v[0],t[0]*v[0]+t[1]*v[1]))   # + = to the right (z south)
def boards():
    for e in E:
        if CLS[e] in 'SR': continue
        for en in(0,1):
            nd=ends[e][en]; q=E[e]; tr=TR[(e,en)]; rows=[]; s=(tr+38 if en==0 else q.L-tr-38); f=en==1
            if q.L<150: continue
            p,t,r=rside(e,s,f); tt=q.tan(np.array([tr if en==0 else q.L-tr]))[0]*(1 if f else -1)
            for o in E:
                for eo in(0,1):
                    if (o,eo)==(e,en) or ends[o][eo]!=nd or CLS[o] in 'SR': continue
                    v=E[o].tan(np.array([TR[(o,eo)] if eo==0 else E[o].L-TR[(o,eo)]]))[0]*(1 if eo==0 else -1); a=dirn(tt,v); ar='s' if abs(a)<28 else ('sr' if 0<a<62 else ('r' if a>0 else ('sl' if a>-62 else 'l'))); rows.append((abs(a)+(0 if ar=='s' else 50),signs.NAMES[ends[o][1-eo]],E[o].L,ar,a))
            if len(rows)<2: continue
            rows.sort(key=lambda x:-0 if x[3]=='s' else (1 if x[4]<0 else 2)); rows=[(b_,('%.1f'%(c/1000)) if c<9950 else '%d'%round(c/1000),d_) for _,b_,c,d_,_ in rows][:3]; col='G' if CLS[e] in 'KB' else ('W' if CLS[e] in 'GT' else 'B'); key='%s_%d'%(e,en); JOBS.append((key,rows,col)); BOARDS.append((key,e,s,f))
boards(); JOBS=JOBS[:60]; im2=signs.boards(JOBS); signs.save(im2,11); im2.resize((1024,1024)).save('/tmp/s2.jpg'); print('boards',len(BOARDS),'drawn',len(signs.BO))
def ground(p): return float(H(p[0],p[1]))
for key,e,s,f_ in BOARDS:
    if key not in signs.BO: continue
    q=E[e]; p,t,r=rside(e,s,f_); 
    if np.interp(s,q.d,q.st.astype(float))>0: continue
    big=CLS[e] in 'HBK'; w,hh=(4.2,1.58) if big else (3.2,1.2); c=p+r*(q.hw+1.9+w/2); y=q.y([s])[0]+2.0; b=cell(*c); plate(b,c,r,w,hh,signs.BO[key],y,SG2)
    for u in(-w*.32,w*.32): k=c+r*u; k=k-(-t)*(-.06)*0+t*.08; pole(b,k,min(ground(k),y)-.3,y+hh,.05)
# curves: chevrons outside, warnings ahead; reflector posts everywhere
nchev=nw=nd_=0
for e,q in E.items():
    if CLS[e] in 'SRT': continue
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
                p,t,r=rside(e,x,fw); c=p+r*(q.hw+(1.35 if CLS[e] in 'HBK' else .95)); y=float(H(*c)); yr=q.y([x])[0]
                if at(rd,*c)<.55 or abs(y-yr)>.9: continue
                bb=cell(*c); r3=np.array([r[0],0,r[1]]); t3=np.array([t[0],0,t[1]]); w=.06; d_=.045; A=np.array([c[0],y-.2,c[1]]); up=np.array([0,1.15,0]); fc=R['de'] if CLS[e]!='G' else R['de2']; q0=uvb(fc); 
                bb.quad(A-r3*w-t3*d_,A+r3*w-t3*d_,A+r3*w-t3*d_+up,A-r3*w-t3*d_+up,SG,(1,1,1),1.,2.,uv=q0); bb.quad(A+r3*w+t3*d_,A-r3*w+t3*d_,A-r3*w+t3*d_+up,A+r3*w+t3*d_+up,SG,(1,1,1),1.,2.,uv=q0); bb.quad(A+r3*w-t3*d_,A+r3*w+t3*d_,A+r3*w+t3*d_+up,A+r3*w-t3*d_+up,PT,(.72,.72,.70)); bb.quad(A-r3*w+t3*d_,A-r3*w-t3*d_,A-r3*w-t3*d_+up,A-r3*w+t3*d_+up,PT,(.72,.72,.70)); bb.quad(A-r3*w-t3*d_+up,A+r3*w-t3*d_+up,A+r3*w+t3*d_+up*1.03,A-r3*w+t3*d_+up*1.03,PT,(.72,.72,.70)); nd_+=1
        x+=step
print('chevrons',nchev,'warnings',nw,'posts',nd_)
# tunnel plates
for x,y,z,tx,tz,w,H_,e in pickle.load(open('out/mesh.pkl','rb'))['TUN']:
    if CLS[e] in 'STG': continue
    q=E[e]; s=q.d[np.argmin(np.hypot(q.p[:,0]-x,q.p[:,1]-z))]; out=np.array([tx,tz]); tg=q.tan(np.array([s]))[0]; fw=(tg@out)<0; s2=s+(-60 if fw else 60); p,t,r=rside(e,s2,fw); c=p+r*(q.hw+1.8); yy=q.y([s2])[0]+1.8; bb=cell(*c); plate(bb,c-t*.045,r,.9,.9,R['tu'],yy); pole(bb,c,ground(c)-.4,yy+.9)
# ------------------------------------------------------------------ wooden fences where gravel roads have a drop beside them, paddocks
def fence(P,Y,b=None,tint=(.62,.54,.46)):
    P=np.asarray(P); L=np.r_[0,np.cumsum(np.hypot(*np.diff(P,axis=0).T))]; m=max(int(L[-1]/2.4),1); s=np.linspace(0,L[-1],m+1); x=np.interp(s,L,P[:,0]);z=np.interp(s,L,P[:,1]);y=np.interp(s,L,Y); 
    for i in range(m+1):
        bb=cell(x[i],z[i]); j=rng.normal(0,.015,2); bb.box((x[i]-.06,y[i]-.5,z[i]-.06),(x[i]+.06,y[i]+1.08+j[0],z[i]+.06),WP,tint,.95,faces='xXzZY')
        if i<m:
            for hh in(.42,.88): bb.beam((x[i],y[i]+hh+rng.normal(0,.02),z[i]),(x[i+1],y[i+1]+hh+rng.normal(0,.02),z[i+1]),.045,.12,WP,tint,.95,caps=False)
for P,Rr,Y,s,u,sg in pickle.load(open('out/mesh.pkl','rb'))['RAILS']: Q=P+Rr*np.asarray(u)[:,None]; fence(Q,np.asarray(Y))
def line(e,a,b_,sd,off=7.5,step=44.):
    q=E[e]; runs_=[[]]
    for s in np.arange(a*q.L,b_*q.L,step):
        p,t,r=rside(e,s,True); c=p+r*sd*(q.hw+off); y=ground(c); g=[ground(c+np.array([dx,dz])) for dx,dz in((18,0),(-18,0),(0,18),(0,-18))]
        if at(rd,*c)<4 or at(rock,*c)>.3 or np.interp(s,q.d,q.st.astype(float))>0 or y<2.5 or max(abs(v-y) for v in g)>7: runs_.append([]); continue
        runs_[-1].append((c,t,r,y))
    for Q_ in runs_:
        if len(Q_)<5: continue
        prev=None
        for c,t,r,y in Q_:
            bb=cell(*c,'mid'); r3=np.array([r[0],0,r[1]]); t3=np.array([t[0],0,t[1]]); top=np.array([c[0],y+8.6,c[1]]); bb.tube([(c[0],y-.6,c[1]),(c[0],y+4,c[1]),tuple(top)],[.14,.12,.095],WP,(.55,.44,.36),1.,8,vs=1.); bb.beam(top-r3*.95-[0,.35,0],top+r3*.95-[0,.35,0],.10,.12,WP,(.55,.45,.38)); A=[]
            for u in(-.85,0.,.85): f0=top+r3*u+[0,-.28 if u else .02,0]; bb.tube([f0,f0+[0,.09,0],f0+[0,.10,0],f0+[0,.18,0],f0+[0,.24,0]],[.03,.045,.028,.05,.02],PT,(.42,.30,.22),1.,6); A.append(f0+[0,.22,0])
            if prev is not None:
                for a0,a1 in zip(prev,A):
                    g=np.linspace(0,1,9)[:,None]; q_=a0+(a1-a0)*g; q_[:,1]-=1.0*4*(g*(1-g))[:,0]; mid=cell(q_[4,0],q_[4,2],'mid'); mid.tube(q_,.022,PT,(.05,.05,.05),1.,3,cap=False,kind=4.022)
            prev=A; ALL.append(('pole',c[0],y,c[1]))
line('k2',.03,.97,-1,11.); line('k1b',.1,.95,-1,11.); line('k1c',.05,.95,-1,11.); line('k3',.03,.95,-1,11.)

# ------------------------------------------------------------------ the sky bridge: a row of slender pillars, each with its mast and fan of stays
def skybridge():
    q=E['b1']; L=q.L; b=lambda x,z:cell(x,z,'far'); hw=q.hw; F=lambda s:rside('b1',s,True); y=lambda s:float(q.y([s])[0]); gr=lambda s:float(H(*q.at([s])[0])); tint=(1.02,1.0,.97)
    on=[s for s in np.arange(0,L,2.) if np.interp(s,q.d,q.st.astype(float))==2]; s0,s1=on[0],on[-1]; n=6; span=(s1-s0)/n; tw=[s0+span*(i+.5) for i in range(n)]
    for k in range(40):     # pillars do not stand in the river or on a road if a few metres help
        for i,s in enumerate(tw):
            bst=min(((abs(d)*.01+(3 if gr(s+d)<1.5 else 0)+(4 if at(rd,*q.at([s+d])[0])<16 else 0)+max(0,20-at(rd,*q.at([s+d])[0]))*.1),s+d) for d in range(-40,41,4)); tw[i]=bst[1]
        break
    print('sky bridge',round(s0),round(s1),'span',round(span),'decks',[round(y(s)) for s in tw],'heights',[round(y(s)-gr(s)) for s in tw])
    def hollow(bb,c,r3,t3,y0,y1,w0,w1,seg=8):
        for i in range(seg):
            a,b_=i/seg,(i+1)/seg; A=c+[0,y0+(y1-y0)*a,0]; C=c+[0,y0+(y1-y0)*b_,0]; u0=w0+(w1-w0)*a; u1=w0+(w1-w0)*b_; cr=[(-1,-.55),(-.55,-1),(.55,-1),(1,-.55),(1,.55),(.55,1),(-.55,1),(-1,.55)]
            P0=[A+r3*u*u0[0]/2+t3*v*u0[1]/2 for u,v in cr]; P1=[C+r3*u*u1[0]/2+t3*v*u1[1]/2 for u,v in cr]; [bb.quad(P0[(j+1)%8],P0[j],P1[j],P1[(j+1)%8],13,tint,1.,0.,uv=[[2.,-A[1]],[0,-A[1]],[0,-C[1]],[2.,-C[1]]]) for j in range(8)]
    for s in tw:
        p,t,r=F(s); yd=y(s); r3=np.array([r[0],0,r[1]]); t3=np.array([t[0],0,t[1]]); c=np.array([p[0],0,p[1]]); bb=b(*p); g=gr(s)-7; hT=min(68.,span*.21); ht=yd-3.2-g; sp=yd-3.2-min(62.,ht*.45)
        hollow(bb,c,r3,t3,g,sp,np.array([13.,15.])*(.62+.38*min(ht/200,1)),np.array([10.,9.5]),10)          # one shaft below
        for sd in(-1,1): hollow(bb,c+t3*sd*2.9,r3,t3,sp-1,yd-3.0,np.array([10.,3.4]),np.array([9.,2.3]),6)       # two blades under the deck
        bb.box((-1,0,-1),(1,1,1),13,(.86,.84,.80),1.,lambda v:c+r3*v[0]*10.5+t3*v[2]*11.5+np.array([0,g+5+v[1]*3.5,0]))
        ye=hw+2.3; top=yd+hT*.52      # two legs beside the road lean together and carry one slender mast
        for sd in(-1,1):
            hollow(bb,c+r3*0,r3,t3,0,0.001,np.array([.01,.01]),np.array([.01,.01]),1) if False else None
            for k in range(6): f0,f1=k/6,(k+1)/6; x0,x1=ye*(1-f0**1.35),ye*(1-f1**1.35); bb.beam(c+r3*sd*x0+[0,yd-2.6+(top-yd+2.6)*f0,0],c+r3*sd*x1+[0,yd-2.6+(top-yd+2.6)*f1,0],1.5-.3*f0,3.0-.7*f0,13,tint)
        bb.box((-1,-1.4,-1),(1,0,1),13,tint,1.,lambda v:c+r3*v[0]*(ye+.9)+t3*v[2]*1.6+np.array([0,yd-2.2+v[1],0]))
        bb.beam(c+[0,top-1.5,0],c+[0,yd+hT,0],1.5,2.5,13,tint); bb.tube([c+[0,yd+hT,0],c+[0,yd+hT+5,0]],.07,PT,(.5,.5,.5)); ALL.append(('beacon',c[0],yd+hT+5.1,c[2]))
        for i in range(11):
            h1=yd+hT*(.60+.37*i/10)
            for dr in(-1,1):
                ds=(26+(span*.47-26)*i/10)*dr; sx=s+ds
                if sx<s0+3 or sx>s1-3: continue
                p2,t2,r2=F(sx)
                for sd in(-1,1):
                    e2=np.array([p2[0]+r2[0]*sd*(hw+1.75),y(sx)-.1,p2[1]+r2[1]*sd*(hw+1.75)]); a0=c+t3*dr*1.1+r3*sd*.5+[0,h1,0]; g_=np.linspace(0,1,7)[:,None]; q_=a0+(e2-a0)*g_; q_[:,1]-=.8*4*(g_*(1-g_))[:,0]*abs(ds)/160.; b(q_[3,0],q_[3,2]).tube(q_,.085,PT,(.86,.86,.85),1.,5,cap=False,kind=4.085)
                    b(*p2).box((-.18,-.6,-.28),(.18,.7,.28),PT,(.50,.51,.52),1.,lambda v,e2=e2:e2+v)
    ss=np.arange(s0,s1+4,8.)
    for a_,b_ in zip(ss[:-1],ss[1:]):       # steel box girder
        c0,c1=[(lambda p,t,r,yy:[np.array([p[0]+r[0]*u,yy+v,p[1]+r[1]*u]) for u,v in((-(hw+2.2),-.35),(-(hw+2.2),-.95),(-3.4,-4.1),(3.4,-4.1),(hw+2.2,-.95),(hw+2.2,-.35))])(*F(min(s,s1)),y(min(s,s1))) for s in(a_,b_)]
        for j in range(5): b((c0[0]+c0[5])[0]/2,(c0[0]+c0[5])[2]/2).quad(c0[j],c0[j+1],c1[j+1],c1[j],PT,(.74,.73,.70),[1,.8,.72,.8,1][j],uv=[[a_,j*2.],[a_,j*2.+2],[b_,j*2.+2],[b_,j*2.]])
    for x in np.arange(s0+6,s1-6,2.4):      # wind screens of glass and steel posts are left open: only the posts, every gust shows
        pass
skybridge()
# ------------------------------------------------------------------ head frame of the mine, sign of the roadhouse, windsock
def headframe(x,z,a):
    y=float(H(x,z)); M=rotY(a); P=lambda u,v,w:M@np.array([u,v,w])+np.array([x,y,z]); b=cell(x,z,'mid'); t=(.50,.40,.32); ht=10.5
    for u in(-1,1):
        for w in(-1,1): b.beam(P(u*2.3,-.8,w*2.3),P(u*1.15,ht,w*1.15),.34,.34,WP,t)
    for k in range(4):
        f0,f1=k/4,(k+1)/4; r0,r1=2.3-1.15*f0,2.3-1.15*f1; y0,y1=ht*f0+.5,ht*f1
        for q in range(4):
            c=[(-1,-1),(1,-1),(1,1),(-1,1)]; A,B_=c[q],c[(q+1)%4]; b.beam(P(A[0]*r1,y1,A[1]*r1),P(B_[0]*r1,y1,B_[1]*r1),.20,.24,WP,t); b.beam(P(A[0]*r0,y0,A[1]*r0),P(B_[0]*r1,y1,B_[1]*r1),.10,.20,WP,(.56,.45,.36)) if (k+q)%2 else b.beam(P(B_[0]*r0,y0,B_[1]*r0),P(A[0]*r1,y1,A[1]*r1),.10,.20,WP,(.56,.45,.36))
    for w in(-1,1): b.beam(P(6.4,-.8,w*1.5),P(1.2,ht-.5,w*1.1),.32,.32,WP,t)
    for w in np.linspace(-1.5,1.5,9): b.box((-1.7,-.05,-.17),(1.7,.05,.17),WP,t,1.,lambda v,w=w:P(v[0],ht+.22+v[1],w+v[2]))
    g=np.linspace(0,2*np.pi,25); R_=1.25
    for k in range(24): b.beam(P(math.cos(g[k])*R_,ht+1.75+math.sin(g[k])*R_,0),P(math.cos(g[k+1])*R_,ht+1.75+math.sin(g[k+1])*R_,0),.10,.12,PT,(.24,.13,.08),caps=False)
    for k in range(6): an=k*math.pi/6; b.beam(P(math.cos(an)*-R_,ht+1.75-math.sin(an)*R_,0),P(math.cos(an)*R_,ht+1.75+math.sin(an)*R_,0),.05,.06,PT,(.24,.13,.08),caps=False)
    for w in(-.45,.45): b.beam(P(-.9,ht+.25,w),P(0,ht+1.8,w),.18,.18,WP,t); b.beam(P(.9,ht+.25,w),P(0,ht+1.8,w),.18,.18,WP,t)
    b.tube([P(R_,ht+1.7,0),P(6.2,1.2,0)],.022,PT,(.06,.05,.05),1.,4,cap=False); b.tube([P(-R_*.98,ht+1.7,0),P(-R_*.6,.2,0)],.022,PT,(.06,.05,.05),1.,4,cap=False)
    b.tube([P(5.9,1.05,-1.1),P(5.9,1.05,1.1)],[.62,.62],WP,(.46,.36,.28),1.,14); b.box((-1.5,-.3,-1.5),(1.5,.35,1.5),WP,(.42,.33,.26),1.,lambda v:P(*v))
headframe(*SI['site']['head'])
def roadsign(x,z,a):
    y=float(H(x,z)); M=rotY(a); P=lambda u,v,w:M@np.array([u,v,w])+np.array([x,y,z]); b=cell(x,z,'mid')
    for u in(-2.2,2.2): b.tube([P(u,-.8,0),P(u,8.4,0)],.11,PT,(.30,.31,.30),1.,10)
    b.box((-3.1,5.6,-.16),(3.1,8.0,.16),PT,(.055,.075,.085),1.,lambda v:P(*v)); b.box((-3.2,5.5,-.13),(3.2,5.6,.13),PT,(.60,.58,.50),1.,lambda v:P(*v)); b.box((-3.2,8.0,-.13),(3.2,8.1,.13),PT,(.60,.58,.50),1.,lambda v:P(*v))
roadsign(*SI['site']['sign'])
x,z,_=SI['site']['windsock']; y=float(H(x,z)); b=cell(x,z,'mid'); b.tube([(x,y-.5,z),(x,y+6.2,z)],.05,PT,(.70,.70,.68),1.,8); b.tube([(x+.1,y+6.0,z),(x+1.0,y+5.9,z+.25),(x+2.0,y+5.62,z+.5),(x+2.9,y+5.2,z+.7)],[.42,.36,.28,.18],PT,(.72,.22,.06),1.,12,cap=False)
LP=[]; lamp=B(); lamp.tube([(0,-.4,0),(0,4.6,0),(0,5.0,.15),(0,5.15,.7),(0,5.15,1.25)],[.075,.055,.045,.04,.04],PT,(.10,.11,.12),1.,8); lamp.box((-.16,5.06,1.0),(.16,5.18,1.75),PT,(.12,.13,.14)); lamp.quad((-.12,5.055,1.05),(-.12,5.055,1.70),(.12,5.055,1.70),(.12,5.055,1.05),PT,(1,.85,.6),1.,3.); put('lamp',lamp)
def lamps(e,a,b_,step=34.):
    q=E[e]; sd=1
    for s in np.arange(max(a*q.L,TR[(e,0)]+6),min(b_*q.L,q.L-TR[(e,1)]-6),step):
        p,t,r=rside(e,s,True); c=p+r*sd*(q.hw+1.25); y=float(H(*c)); 
        if at(rd,*c)>.6 and abs(y-q.y([s])[0])<1.0: v=-r*sd; LP.append([round(float(c[0]),2),round(y,2),round(float(c[1]),2),round(math.atan2(v[0],v[1]),3)])
        sd=-sd
for q in(('g0',.80,1),('g1',0,.12),('g1',.88,1),('g4',0,.10)): lamps(*q)
print('lamps',len(LP))
# light pools of the lamps on a 2 m map
lm=np.zeros((n,n),np.float32)
for x,y,z,a in LP:
    cx,cz=x+math.sin(a)*1.4,z+math.cos(a)*1.4; i,j=int((cx+4096)/2),int((cz+4096)/2); w=12; I,J_=np.meshgrid(np.arange(i-w,i+w+1),np.arange(j-w,j+w+1)); r2=((I+.5)*2-4096-cx)**2+((J_+.5)*2-4096-cz)**2; lm[J_,I]+=1./(1+r2/22.)**1.6
(np.sqrt(np.clip(lm,0,1))*255).astype(np.uint8).tofile(OUT+'lampm.bin')
# ------------------------------------------------------------------ write
for (g_,x,z),b in sorted(CE.items(),key=lambda k:k[0]):
    a=b.arr(); o=np.array([x*256-4096+128.,0,z*256-4096+128.]); a[0]=a[0]-o; put('c_%s_%d_%d'%(g_,x,z),a,dict(o=o.tolist(),g=g_))
f.close(); fx=lambda v:v.item() if hasattr(v,'item') else v; hz=[[int(k),round(x,2),round(y,2),round(z,2),round(a,4)] for k,x,y,z,a in HO]; json.dump(dict(prop=[dict(q,y=round(float(H(q['x'],q['z']))+q['dy'],3)) for q in SI['prop']],site={k:[v[0],round(float(H(v[0],v[1])),2),*v[1:]] if k not in('mouth','mouth2','house','mine','hangar','liner') else v for k,v in SI['site'].items()}),open('/home/claude/game/data/canyon_things.json','w'))
json.dump(dict(mesh=MESH),open(OUT+'struct.json','w')); json.dump(dict(houses=hz,size=[[w,d,round(t,2)] for w,d,t,_ in HS],turbines=T,lamps=LP,beacons=[a[1:] for a in ALL if a[0]=='beacon'],poles=[[round(v,2) for v in a[1:]] for a in ALL if a[0]=='pole']),open('/home/claude/game/data/canyon_built.json','w'),default=fx)
print('meshes',len(MESH),'tris',sum(m['ni'] for m in MESH)//3,'MB',os.path.getsize(OUT+'struct.bin')/1e6)
