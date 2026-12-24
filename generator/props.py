# street furniture modelled in code. vertex colour = albedo, uv2 = (roughness+metal*2, emission kind)
import sys; sys.path.insert(0,'/home/claude/city')
from mesh import MB,Fr,box,rect
class PB(MB):
    pass
def cyl(mb,x,z,y0,y1,r0,r1,seg,col,w,cap=True,ax='y',o=(0,0,0)):
    P=[];N=[]
    for k in range(seg):
        a0,a1=k/seg*2*math.pi,(k+1)/seg*2*math.pi; q=[]; nn=[]
        for a,y,r in((a0,y0,r0),(a1,y0,r0),(a1,y1,r1),(a0,y1,r1)): q.append((x+math.cos(a)*r,y,z+math.sin(a)*r)); nn.append((math.cos(a),0,math.sin(a)))
        P.append(q[::-1]); N.append(nn[::-1])
    P=np.array(P,float); N=np.array(N,float)
    mb.quads(P,N,np.zeros((seg,4,2)),w,col)
    if cap and r1>.001:
        c=np.array([[(x,y1,z),(x+math.cos(b)*r1,y1,z+math.sin(b)*r1),(x+math.cos(a)*r1,y1,z+math.sin(a)*r1),(x,y1,z)] for a,b in((k/seg*2*math.pi,(k+1)/seg*2*math.pi) for k in range(seg))]); mb.quads(c,[0,1,0],np.zeros((seg,4,2)),w,col)
def bx(mb,x0,x1,y0,y1,z0,z1,col,w,faces='FKLRTB'): box2(mb,Fr([x0,y0,0],[1,0,0]),0,x1-x0,0,y1-y0,z0,z1,w,col,faces)
def box2(mb,fr,s0,s1,t0,t1,d0,d1,w,col,faces):
    b=MB(); box(b,fr,s0,s1,t0,t1,d0,d1,0,col,faces); g=b.get(); mb.tris(g['p'],g['i'],g['n'],g['u'],w,col)
def beam(mb,a,b,r,col,w,seg=6,r2=None):
    a,b=np.array(a,float),np.array(b,float); d=b-a; L=np.linalg.norm(d); d/=L; x=np.cross(d,[0,1,0] if abs(d[1])<.9 else [1,0,0]); x/=np.linalg.norm(x); y=np.cross(d,x); r2=r if r2 is None else r2; P=[];N=[]
    for k in range(seg):
        A0,A1=k/seg*2*math.pi,(k+1)/seg*2*math.pi; n0=x*math.cos(A0)+y*math.sin(A0); n1=x*math.cos(A1)+y*math.sin(A1); P.append([a+n0*r,a+n1*r,b+n1*r2,b+n0*r2]); N.append([n0,n1,n1,n0])
    P=np.array(P); N=np.array(N); 
    if np.dot(np.cross(P[0,1]-P[0,0],P[0,3]-P[0,0]),N[0,0])<0: P=P[:,::-1]; N=N[:,::-1]
    mb.quads(P,N,np.zeros((seg,4,2)),w,col)
GR=(.055,.06,.065,1); AL=(.42,.43,.45,1); ME=(2.42,0); PA=(.45,0); WH=(.9,.92,.95,1)
def lamp1(lod):
    m=MB(); s=8 if lod==0 else 4; cyl(m,0,0,0,.5,.14,.12,s,GR,PA); cyl(m,0,0,.5,8.2,.085,.055,s,GR,PA); beam(m,[0,8.1,0],[0,8.45,-2.0],.045,GR,PA,s,.04); bx(m,-.16,.16,8.42,8.52,-2.75,-1.85,GR,PA); bx(m,-.13,.13,8.405,8.42,-2.7,-1.95,WH,(.5,1),'B'); return m
def lamp2(lod):
    m=MB(); s=8 if lod==0 else 4; cyl(m,0,0,0,.6,.17,.15,s,GR,PA); cyl(m,0,0,.6,9.6,.10,.06,s,GR,PA)
    for g in(-1,1): beam(m,[0,9.4,0],[g*2.0,9.85,0],.05,GR,PA,s,.04); a,b=sorted((g*1.85,g*2.85)); bx(m,a,b,9.82,9.93,-.17,.17,GR,PA); a,b=sorted((g*1.95,g*2.8)); bx(m,a,b,9.805,9.82,-.14,.14,WH,(.5,1),'B')
    return m
def lamp3(lod):
    m=MB(); cyl(m,0,0,0,4.0,.07,.05,6,GR,PA); cyl(m,0,0,4.0,4.45,.16,.2,8,WH,(.5,1)); cyl(m,0,0,4.45,4.55,.3,.05,8,GR,PA); return m
def head(m,x,y,z,lod,scale=1.):
    k=scale; bx(m,x-.17*k,x+.17*k,y,y+1.0*k,z-.05,z+.12,(.02,.02,.022,1),PA,'FKLRTB' if lod==0 else 'KLRT')
    if lod==0: bx(m,x-.32*k,x+.32*k,y-.14*k,y+1.14*k,z+.0,z+.03,(.02,.02,.022,1),PA,'FK')
    for i,e in enumerate((4,3,2)):   # bottom green, amber, red
        cy=y+(.17+.33*i)*k; n=10 if lod==0 else 5; r=.125*k; P=np.array([[(x,cy,z-.065),(x+math.cos(a)*r,cy+math.sin(a)*r,z-.065),(x+math.cos(b)*r,cy+math.sin(b)*r,z-.065),(x,cy,z-.065)] for a,b in((j/n*2*math.pi,(j+1)/n*2*math.pi) for j in range(n))]); q=P if np.cross(P[0,1]-P[0,0],P[0,2]-P[0,0])[2]<0 else P[:,::-1]; m.quads(q,[0,0,-1],np.zeros((n,4,2)),[.3,e],[(.02,.9,.25,1),(1.,.5,.02,1),(1.,.03,.02,1)][i])
        if lod==0: bx(m,x-r-.01,x+r+.01,cy+r-.02,cy+r+.01,z-.24,z-.05,(.02,.02,.022,1),PA,'TBLRK')
def tl_arm(lod):
    m=MB(); s=8 if lod==0 else 4; cyl(m,0,0,0,.4,.17,.15,s,AL,ME); cyl(m,0,0,.4,6.4,.11,.085,s,AL,ME); beam(m,[0,6.1,0],[6.6,6.5,0],.075,AL,ME,s,.05); head(m,6.2,5.55,-.12,lod); head(m,3.1,5.4,-.12,lod); head(m,.0,3.0,-.2,lod,.8); bx(m,-.12,.12,1.0,1.4,-.2,-.1,(.6,.45,.02,1),PA); return m
def tl_pole(lod):
    m=MB(); cyl(m,0,0,0,3.7,.07,.06,6,AL,ME); head(m,0,2.55,-.14,lod,.9); return m
def grate(lod):
    m=MB(); bx(m,-.75,.75,.0,.012,-.75,.75,(.03,.026,.022,1),(1.0,0),'T'); 
    for a in(-.75,.67): bx(m,a,a+.08,0,.03,-.75,.75,(.09,.088,.085,1),(2.6,0),'TLR'); bx(m,-.75,.75,0,.03,a,a+.08,(.09,.088,.085,1),(2.6,0),'TFK')
    if lod==0:
        for k in range(-5,6):
            if abs(k)>1: bx(m,k*.12-.025,k*.12+.025,.0,.026,-.67,.67,(.09,.088,.085,1),(2.6,0),'T')
    return m
def spire(lod):
    m=MB(); cyl(m,0,0,0,14,.45,.25,6,AL,ME); cyl(m,0,0,14,34,.18,.03,5,(.7,.72,.75,1),ME); cyl(m,0,0,33.8,34.6,.3,.3,6,(1,.03,.02,1),(.3,5)); return m
def cable(lod):
    m=MB(); beam(m,[0,0,0],[0,1,0],.09,(.72,.73,.75,1),(.5,0),5); return m
def ramp(lod):  # steel stunt ramp 7.2 m wide, 11 m long, 1.55 high on an open truss; car travels -Z
    m=MB(); n=10; w=3.6; zz=np.linspace(5.5,-5.5,n+1); f=np.linspace(0,1,n+1); yy=1.55*(f**1.55); ST=(.16,.165,.175,1); SW=(.45,0); OR=(1.,.32,.02,1)
    for i in range(n):
        Q=np.array([[(-w,yy[i],zz[i]),(w,yy[i],zz[i]),(w,yy[i+1],zz[i+1]),(-w,yy[i+1],zz[i+1])]]); nn=np.cross(Q[0,1]-Q[0,0],Q[0,3]-Q[0,0]); nn/=np.linalg.norm(nn); k0,k1=f[i]*11,f[i+1]*11; m.quads(Q,nn,np.array([[[0,k0],[1,k0],[1,k1],[0,k1]]],float),(.45,6),(.13,.135,.14,1))
        U=Q[:,::-1].copy(); U[...,1]-=.10; m.quads(U,-nn,np.zeros((1,4,2)),(.6,0),(.03,.03,.032,1))
        for sg in(-1,1):
            S=np.array([[(sg*w,yy[i]-.16,zz[i]),(sg*w,yy[i+1]-.16,zz[i+1]),(sg*w,yy[i+1]+.03,zz[i+1]),(sg*w,yy[i]+.03,zz[i])]]); S=S if sg>0 else S[:,::-1]; m.quads(S,[sg,0,0],np.zeros((1,4,2)),(.4,0),(.62,.30,.01,1))
    for sg in(-1,1):
        x=sg*(w-.09); beam(m,[x,.07,5.2],[x,.07,-5.45],.055,ST,SW,6)
        for i in range(3,n+1):
            if yy[i]>.24: beam(m,[x,.07,zz[i]],[x,yy[i]-.10,zz[i]],.038,ST,SW,5)
            if i<n and yy[i]>.18: beam(m,[x,.07,zz[i]],[x,yy[i+1]-.10,zz[i+1]],.026,ST,SW,5)
        beam(m,[sg*(w+.02),.06,5.45],[sg*(w+.02),1.57,-5.48],.028,OR,(.3,7),6)
    for y in(.07,1.38): beam(m,[-w+.09,y,-5.42],[w-.09,y,-5.42],.05,ST,SW,6)
    for k in range(4): x0=-w+.09+k*(2*w-.18)/4; x1=x0+(2*w-.18)/4; beam(m,[x0,.07 if k%2 else 1.38,-5.42],[x1,1.38 if k%2 else .07,-5.42],.032,ST,SW,5); beam(m,[x1,.07,-5.42],[x1,1.38,-5.42],.035,ST,SW,5)
    bx(m,-w,w,1.42,1.56,-5.52,-5.44,(.62,.30,.01,1),(.4,0),'FKLRTB'); return m
def nitro(lod):  # gas bottle in a ring of light
    m=MB(); t=.42; ax=np.array([math.sin(t),math.cos(t),0]); P0=-ax*.42; P1=ax*.24; BL=(.012,.10,.42,1); CH=(.75,.77,.80,1)
    beam(m,P0,P1,.165,BL,(2.22,0),18); beam(m,P1,P1+ax*.10,.165,BL,(2.22,0),18,.06); beam(m,P0-ax*.05,P0,.09,BL,(2.22,0),18,.165); beam(m,P1+ax*.10,P1+ax*.17,.045,(.75,.52,.18,1),(2.25,0),10); beam(m,P1+ax*.17,P1+ax*.21,.075,CH,(2.15,0),10)
    beam(m,-ax*.20,-ax*.17,.171,(.05,.75,1.,1),(.3,8),18); beam(m,ax*.03,ax*.06,.171,(.05,.75,1.,1),(.3,8),18); beam(m,-ax*.16,ax*.02,.168,(.85,.88,.92,1),(.4,0),18)
    q=np.array([P1[0]+ax[0]*.14,P1[1]+ax[1]*.14,0]); beam(m,q,q+np.array([ax[1],-ax[0],0])*.13,.02,CH,(2.15,0),6)
    for R_,r_,tl in((.60,.020,0.),(.52,.009,.35)):
        N_=28
        for k in range(N_):
            a,b=k/N_*2*math.pi,(k+1)/N_*2*math.pi; p=lambda u:np.array([math.cos(u)*R_,math.sin(u)*R_*math.cos(tl),math.sin(u)*R_*math.sin(tl)]); beam(m,p(a),p(b),r_,(.05,.75,1.,1),(.3,8),4)
    return m
def chevron(lod):  # direction board 3.2 x 1.1 pointing +X, faces +Z
    m=MB(); 
    for x in(-1.3,1.3): bx(m,x-.05,x+.05,0,1.2,-.09,-.02,GR,PA)
    m.quads(np.array([[(-1.6,.55,0),(1.6,.55,0),(1.6,1.65,0),(-1.6,1.65,0)]]),[0,0,1],np.array([[[0,0],[1,0],[1,1],[0,1]]],float),(.4,9),(1,1,1,1)); bx(m,-1.6,1.6,.55,1.65,-.04,-.001,GR,PA,'KLRTB'); return m
def gantry(lod):  # start/finish arch 15 m wide
    m=MB()
    for x in(-8.4,8.4): bx(m,x-.45,x+.45,0,7.2,-.45,.45,(.03,.032,.038,1),PA); bx(m,x-.47,x+.47,.4,6.6,-.08,.08,(1,1,1,1),(.3,10),'LRFK')
    bx(m,-8.85,8.85,6.2,8.4,-.5,.5,(.03,.032,.038,1),PA)
    m.quads(np.array([[(-8.2,6.4,.51),(8.2,6.4,.51),(8.2,8.2,.51),(-8.2,8.2,.51)]]),[0,0,1],np.array([[[0,0],[1,0],[1,1],[0,1]]],float),(.4,11),(1,1,1,1)); m.quads(np.array([[(8.2,6.4,-.51),(-8.2,6.4,-.51),(-8.2,8.2,-.51),(8.2,8.2,-.51)]]),[0,0,-1],np.array([[[0,0],[1,0],[1,1],[0,1]]],float),(.4,11),(1,1,1,1)); return m
for nm,fn in dict(lamp1=lamp1,lamp2=lamp2,lamp3=lamp3,tl_arm=tl_arm,tl_pole=tl_pole,grate=grate,spire=spire,cable=cable,ramp=ramp,nitro=nitro,chevron=chevron,gantry=gantry).items():
    for l in(0,1):
        g=fn(l).get(); wr(nm,l,dict(p=g['p'],n=g['n'],u=g['u'],c=g['c'],i=g['i']),g['w']); print(nm,l,len(g['i']),end=' ')
print()
