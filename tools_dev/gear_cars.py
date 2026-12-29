import sys
exec(open('/home/claude/tools/gear.py').read())
PI=math.pi
from shapely.geometry import Polygon,Point
# ---------- rims. R = bead radius, Af/Ab = outer/inner flange position
def outline(R,Af,Ab):
    return [(R+.018,Af),(R+.0185,Af-.0035),(R+.003,Af-.008),(R-.001,Af-.030),(R-.019,Af-.052),(R-.019,Ab+.055),(R-.001,Ab+.030),(R+.003,Ab+.008),(R+.0185,Ab+.0035),(R+.018,Ab),(R+.010,Ab+.0005),(R-.007,Ab+.012),(R-.010,Ab+.032),(R-.027,Ab+.058),(R-.027,Af-.058),(R-.011,Af-.034),(R-.0075,Af-.012),(R+.010,Af)]
def barrel(R,Af,Ab):
    P=outline(R,Af,Ab); return lambda r,a: poly(r,a,P)-.0009
def barrel_mesh(R,Af,Ab,seg=128):      # the same outline, corners rounded, turned on the lathe
    g=Polygon(outline(R,Af,Ab)).buffer(.0009,quad_segs=2); q=np.array(g.exterior.coords)[:-1]; keep=[p for p in q if not (p[0]>R-.004+.02 and False)]; return rev(keep,seg)
def lugs(r,t,a,n,rl,af,F,rh=.0125,dep=.022,off=0.):
    p=2*PI/n; tt=wrap(t-off,p); u=r*np.cos(tt)-rl; v=r*np.sin(tt); d=np.hypot(u,v); return smax(F,-np.maximum(d-rh-np.maximum(a-af+.003,0)*.9,(af-dep)-a),.003)
def rim_y10(R,Af,Ab):       # five pairs of slender spokes, concave, milled flutes
    B=barrel(R,Af,Ab); p=2*PI/5; fh=Af-.050; ro=R-.013; gr=(.26,.84,.0064,.0050,.0050)
    def F(r,t,a):
        s=None
        for sg in(-1,1): q=bar(r,t,a,.050,sg*.17,ro,sg*.29,(.0128,.0108),(fh+.002,Af-.011),(.040,.030),e=.0032,crown=0.,bulge=-.006,per=p,flare=.010,groove=gr); s=q if s is None else smin(s,q,.018)
        hub=rbox([r-.079,a-fh+.10*np.maximum(r-.055,0),(fh-.060)-a],.006); f=smin(s,hub,.012); f=smin(f,B(r,a),.012); f=lugs(r,t,a,5,.057,fh,f,off=0.); return smax(f,-np.maximum(r-.030,(fh-.012)-a),.0025)
    return dict(F=F,n=5,r0=.020,hub=(.0295,fh-.0095),lug=(5,.057,fh-.020,0.),split=None,tris=32000)
def rim_blade(R,Af,Ab):     # ten broad blades, diamond-cut face, dark flanks
    B=barrel(R,Af,Ab); p=2*PI/10; fh=Af-.030; ro=R-.010
    def top(r): q=np.clip((r-.05)/(ro-.05),0,1); return lerp(fh,Af-.007,q)+4*q*(1-q)*.004
    def F(r,t,a):
        s=bar(r,t,a,.050,0,ro,0,(.0135,.0275),(fh,Af-.007),(.032,.026),e=.004,bulge=.004,per=p,flare=.012); s=smax(s,-bar(r,t,a,.125,0,ro-.020,0,(.0030,.0085),(Af+.05,Af+.05),(.15,.15),e=.004,per=p),.003)
        hub=rbox([r-.080,a-fh,(fh-.055)-a],.004); f=smin(s,hub,.012); f=smin(f,B(r,a),.010); return smax(f,-np.maximum(r-.036,(fh-.010)-a),.002)
    return dict(F=F,n=10,r0=.026,hub=(.0355,fh-.0085),lug=None,split=lambda r,t,a: a-np.where(r>ro-.004,Af-.0085,top(r)-.0018),tris=30000)
def rim_mesh(R,Af,Ab):      # motorsport mesh: ten spokes that fork, deep polished lip
    B=barrel(R,Af,Ab); p=2*PI/10; fh=Af-.052; ro=R-.013; rm=.58*R; fm=Af-.030
    def F(r,t,a):
        s=bar(r,t,a,.050,0,rm,0,(.0125,.0100),(fh,fm),(.036,.028),e=.0032,crown=0.,per=p)
        for sg in(-1,1): s=smin(s,bar(r,t,a,rm-.004,0,ro,sg*p*.27,(.0082,.0085),(fm,Af-.016),(.028,.024),e=.0032,crown=0.,per=p,flare=.012),.005)
        hub=rbox([r-.072,a-fh,(fh-.055)-a],.005); f=smin(s,hub,.013); f=smin(f,B(r,a),.010); f=lugs(r,t,a,5,.054,fh,f,off=PI/10); return smax(f,-np.maximum(r-.030,(fh-.012)-a),.0025)
    return dict(F=F,n=5,r0=.020,hub=(.0295,fh-.0095),lug=(5,.054,fh-.020,PI/10),split=None,tris=42000)
def rim_race(R,Af,Ab):      # centre-lock magnesium wheel: six V pairs, very concave
    B=barrel(R,Af,Ab); p=2*PI/6; fh=Af-.075; ro=R-.013
    def F(r,t,a):
        s=None
        for sg in(-1,1): q=bar(r,t,a,.052,sg*.10,ro,sg*.325,(.0120,.0085),(fh,Af-.012),(.050,.024),e=.0032,crown=0.,bulge=-.010,per=p,flare=.012,groove=(.30,.86,.0062,.0044,.0050)); s=q if s is None else smin(s,q,.010)
        hub=rbox([r-.066,a-fh,(fh-.055)-a],.005); f=smin(s,hub,.012); f=smin(f,B(r,a),.012); return smax(f,-np.maximum(r-.040,(fh-.014)-a),.002)
    return dict(F=F,n=6,r0=.026,hub=None,lock=(.039,fh-.013),lug=None,split=None,tris=36000)
def rim_turb(R,Af,Ab):      # twenty fine blades leaning into the turn, for the grand tourer
    B=barrel(R,Af,Ab); p=2*PI/20; fh=Af-.034; ro=R-.012
    def F(r,t,a):
        s=bar(r,t,a,.070,0,ro,.16,(.0056,.0075),(fh,Af-.010),(.034,.030),e=.0035,crown=.0014,bulge=-.003,per=p,flare=.010); hub=rbox([r-.083,a-fh-.0015,(fh-.055)-a],.005); f=smin(s,hub,.010); f=smin(f,B(r,a),.011); return smax(f,-np.maximum(r-.036,(fh-.010)-a),.002)
    return dict(F=F,n=20,r0=.026,hub=(.0355,fh-.0085),lug=None,split=None,tris=36000)
# ---------- small parts
def cap(r,a,h=.006):      # domed cap with a polished ring
    q=np.linspace(0,1,9); dome=[(r*.86*math.cos(x*PI/2)+1e-5,a+h*.55+h*.45*math.sin(x*PI/2)) for x in q]
    ring=[(r,a-.004),(r,a+h*.70),(r*.985,a+h*.86),(r*.93,a+h*.86),(r*.885,a+h*.60),(r*.87,a-.004)]
    return [('chrome',rev(ring,48)),('gloss_black',rev([(r*.89,a)]+dome,48,close=False))]
from shapely.geometry import Polygon,Point; from shapely import affinity; from shapely.ops import unary_union
def emblem(maker,r):
    S=lambda P: Polygon(P); star=lambda n,a,b,o=0.: S([((a if i%2==0 else b)*math.sin(PI*i/n+o),(a if i%2==0 else b)*math.cos(PI*i/n+o)) for i in range(2*n)]); ringp=lambda a,b: Point(0,0).buffer(a,32).difference(Point(0,0).buffer(b,32)); U=unary_union
    m={'NORDEN':lambda:U([star(4,.92,.20),ringp(.60,.50)]),'IRONSIDE':lambda:S([(-.75,.55),(.75,.55),(.62,-.10),(0,-.80),(-.62,-.10)]).difference(S([(-.45,.32),(.45,.32),(.36,-.05),(0,-.45),(-.36,-.05)])),
       'GOURAMI':lambda:U([ringp(.85,.72),affinity.rotate(S([(-.60,-.09),(.60,-.09),(.60,.09),(-.60,.09)]),0),affinity.rotate(S([(-.60,-.09),(.60,-.09),(.60,.09),(-.60,.09)]),90)]),'ANKA':lambda:U([S([(0,.85),(.20,.85),(.80,-.70),(.50,-.70)]),S([(0,.85),(-.20,.85),(-.80,-.70),(-.50,-.70)]),S([(-.40,-.25),(.40,-.25),(.32,-.02),(-.32,-.02)])]),
       'LODOS':lambda:U([affinity.rotate(S([(0,.08),(.30,.85),(-.25,.70)]),k*120,origin=(0,0)) for k in range(3)]+[Point(0,0).buffer(.14)]),'UMBRA':lambda:Point(0,0).buffer(.80,32).difference(Point(.30,.18).buffer(.66,32)),'SCUDERI':lambda:U([S([(-.70,.15),(0,.85),(.70,.15),(.42,.15),(0,.52),(-.42,.15)]),S([(-.70,-.45),(0,.25),(.70,-.45),(.42,-.45),(0,-.08),(-.42,-.45)])]),
       'HELIX':lambda:U([affinity.rotate(S([(-.12,.80),(.12,.80),(.42,-.80),(.18,-.80)]),k*60,origin=(0,0)) for k in range(3)]).difference(Point(0,0).buffer(.22)),'ATHERIS':lambda:U([S([(-.80,.70),(-.48,.70),(0,-.35),(.48,.70),(.80,.70),(.10,-.85),(-.10,-.85)]),S([(-.12,.70),(.12,.70),(0,.35)])]),'AETHER':lambda:U([ringp(.85,.74),star(3,.62,.24)]),'MERGEN':lambda:U([S([(0,.90),(.30,.30),(-.30,.30)]),S([(-.09,.40),(.09,.40),(.09,-.85),(-.09,-.85)]),ringp(.62,.50).intersection(S([(-1,-1),(1,-1),(1,.05),(-1,.05)]))]),'TURAN':lambda:U([S([(-.80,.62),(.80,.62),(.80,.36),(-.80,.36)]),S([(-.16,.45),(.16,.45),(.16,-.85),(-.16,-.85)])]),'KOPET':lambda:U([S([(-.90,-.55),(-.30,.55),(.02,-.02),(.30,.36),(.90,-.55)])]).difference(S([(-.42,-.36),(-.27,0),(-.10,-.36)])),'SAHRA':lambda:U([affinity.scale(Point(0,.28).buffer(.42,24),1,1),S([(-.92,-.18),(-.30,.02),(.30,-.22),(.92,-.02),(.92,-.30),(.30,-.50),(-.30,-.26),(-.92,-.46)]),S([(-.92,-.60),(-.30,-.40),(.30,-.64),(.92,-.44),(.92,-.66),(.30,-.86),(-.30,-.62),(-.92,-.82)])]),'MERIDIAN':lambda:U([S([(-.85,-.62),(-.60,.62),(-.34,.62),(0,-.10),(.34,.62),(.60,.62),(.85,-.62),(.58,-.62),(.44,.12),(.10,-.62),(-.10,-.62),(-.44,.12),(-.58,-.62)])]),'GARAGUM':lambda:U([star(8,.90,.52),]).difference(Point(0,0).buffer(.30,24))}[maker]()
    return affinity.scale(m,r,r,origin=(0,0))
import mapbox_earcut
def tri2(g):
    V=[];F=[];n=0
    for p in (g.geoms if hasattr(g,'geoms') else [g]):
        rg=[np.array(p.exterior.coords)[:-1]]+[np.array(i.coords)[:-1] for i in p.interiors]; v=np.concatenate(rg); e=np.cumsum([len(x) for x in rg]).astype(np.uint32); f=mapbox_earcut.triangulate_float64(v,e).reshape(-1,3); V.append(v); F.append(f+n); n+=len(v)
    return np.concatenate(V),np.concatenate(F)
def flat(g,a):            # outline laid flat at height a, seen from outside (u to the right = +z, v up = +y)
    v,f=tri2(g); P=np.stack([np.full(len(v),-a),v[:,1],v[:,0]],1); n=np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]]); f=np.where((n[:,0]>0)[:,None],f[:,::-1],f); return P,f
def lock(r,a,side=1):     # centre-lock nut: castellated ring with a safety pin seat
    p=2*PI/12
    def F(rr,t,aa): tt=wrap(t,p); u=rr*np.cos(tt); v=rr*np.sin(tt); b=rbox([rr-r,rr*0+aa-(a+.030)+.35*np.maximum(rr-r*.72,0),(a-.004)-aa],.003); b=smax(b,-np.maximum(np.hypot(u-r*1.02,v)-r*.13,(a+.008)-aa),.0015); return smax(b,-np.maximum(rr-r*.60,(a+.012)-aa),.002)
    P,f=mesh(F,(.004,r+.004),None,(a-.006,a+.034),h=.0008,n=12,target=7200); return [('locknut',(P,f,F)),('chrome_dark',rev([(r*.58,a+.010),(r*.58,a+.0165),(r*.50,a+.0185),(r*.30,a+.0185),(r*.27,a+.014),(1e-5,a+.013)],36,close=False)),('gloss_black',rev([(r*1.45,a+.001),(r*.5,a+.001)],36,close=False))]
def rotor(R0,R1,ac,th,seg=96):     # uv: x = turn, y = 0..1 across the face, 2..3 across the edge
    t=np.arange(seg+1)*2*PI/seg; rows=[]; e=.0012
    def strip(p,q,vp,vq,nr,na): 
        V=[];N=[];U=[]
        for (r,a),v in((p,vp),(q,vq)): V.append(cart(np.full(seg+1,r),t,np.full(seg+1,a))); N.append(np.stack([np.full(seg+1,-na),nr*np.cos(t),nr*np.sin(t)],1)); U.append(np.stack([t/2/PI,np.full(seg+1,v)],1))
        f=[]
        for k in range(seg): f+=[[k,k+1,k+seg+2],[k,k+seg+2,k+seg+1]]
        V=np.concatenate(V);N=np.concatenate(N);f=np.array(f); fn=np.cross(V[f[0,1]]-V[f[0,0]],V[f[0,2]]-V[f[0,0]]); 
        if fn@N[0]<0: f=f[:,::-1]
        rows.append((V,N,np.concatenate(U),f))
    h=th/2; s=math.sqrt(.5); strip((R0,ac+h),(R1-e,ac+h),0,1,0,1); strip((R1-e,ac+h),(R1,ac+h-e),1,1,s,s); strip((R1,ac+h-e),(R1,ac-h+e),2,3,1,0); strip((R1,ac-h+e),(R1-e,ac-h),1,1,s,-s); strip((R0,ac-h),(R1-e,ac-h),0,1,0,-1)
    n=0;V=[];N=[];U=[];F=[]
    for v,nn,u,f in rows: V.append(v);N.append(nn);U.append(u);F.append(f+n);n+=len(v)
    return [np.concatenate(x) for x in(V,N,U,F)]
def bell(R0,ac,th,top):    # hat of the disc with bobbins
    a=ac+th/2; P=rev([(R0+.009,a+.0004),(R0+.009,a+.0022),(R0-.001,a+.0030),(R0-.006,a+.006),(R0-.013,top-.003),(R0-.017,top),(.030,top)],72,close=False); B=[]
    for k in range(12): t=2*PI*(k+.5)/12; c=cart(np.array(R0+.0035),np.array(t),np.array(a+.001)); B.append(cyl(c,[-1,0,0],.0046,.0042,12))
    return P,cat(B)
def shield(R1,a): return rev([(.028,a),(R1*.80,a),(R1+.004,a-.006),(R1+.004,a-.008),(R1*.80,a-.002),(.028,a-.002)],64)
def caliper(R1,ac,th,ao,name,pots=3,L=.27,tc=0.):
    """monobloc caliper around the disc, middle at angle 0; ao = highest allowed outer face"""
    h=th/2+.0022; rm=R1-.024; ai=ac-(ao-ac)*.94; hl=L/2/rm
    def F(r,t,a):
        s=t*rm; q=np.abs(s)/(L/2); top=ao-.0095*np.clip(q,0,1.2)**4-.10*np.maximum(R1-.040-r,0); lo=ai+.006*np.clip(q,0,1.2)**4
        o=rbox([np.abs(s)-L/2+.35*np.maximum(np.abs(r-rm)-.012,0),r-(R1+.0155-.006*np.clip(q,0,1.2)**4),(R1-.060+.010*np.clip(q,0,1.2)**2)-r],.012); b=rbox([o,a-top,lo-a],.007)
        for i in range(pots):    # piston housings
            c=(i-(pots-1)/2)*L*.80/pots; d=np.hypot(s-c,r-(R1-.027)); b=smin(b,np.maximum(np.maximum(d-.0205,a-(top+.0022)),lo+.02-a),.004); b=smax(b,-np.maximum(np.abs(d-.0168)-.0011,(top+.0006)-a),.0014)
        b=smax(b,-np.maximum(np.maximum(np.abs(a-ac)-h,r-(R1+.0045)),(R1-.2)-r),.0015)      # room for the disc
        for sg in(-1,1): b=smax(b,-rbox([np.abs(s-sg*L*.215)-L*.135,np.abs(a-ac)-.0205,(R1-.01)-r],.006),.004)      # windows over the pads
        g=np.maximum(np.abs(r-(R1+.0065))-.0018,np.abs(s)-L*.33); return smax(b,-np.maximum(g,(top-.0012)-a),.001)   # styling line
    P,f=mesh(F,(R1-.066,R1+.020),(-hl*1.12,hl*1.12),(ai-.004,ao+.006),h=.0012,target=6500); parts=[('caliper',P,f,F)]
    pads=[];bolts=[]
    for sg in(-1,1):
        rr=np.array([R1-.054,R1+.001]); tt=np.linspace(-L*.36/rm,L*.36/rm,13); V=np.array([cart(r,t,ac+sg*x) for x in(th/2+.0004,th/2+.013) for r in rr for t in tt]).reshape(-1,3); q=[]
        ix=lambda k,i,j:k*26+i*13+j
        for j in range(12): q+=[[ix(0,0,j),ix(0,0,j+1),ix(0,1,j+1),ix(0,1,j)],[ix(1,0,j),ix(1,1,j),ix(1,1,j+1),ix(1,0,j+1)],[ix(0,1,j),ix(0,1,j+1),ix(1,1,j+1),ix(1,1,j)],[ix(0,0,j),ix(1,0,j),ix(1,0,j+1),ix(0,0,j+1)]]
        for j in(0,12): q.append([ix(0,0,j),ix(0,1,j),ix(1,1,j),ix(1,0,j)])
        f4=np.array(q); f3=np.concatenate([f4[:,[0,1,2]],f4[:,[0,2,3]]]); g=trimesh.Trimesh(V,f3,process=True); g.fix_normals(); pads.append((np.array(g.vertices),np.array(g.faces)))
    for s in(-L*.43,L*.43):
        for x in(-.022,.022): bolts.append(cyl(cart(np.array(R1+.010),np.array(s/rm),np.array(ac+x)),cart(np.array(1.),np.array(s/rm),np.array(0.)),.0058,.0085,10,hexa=False))
    parts.append(('chrome_dark',*cat(pads))); parts.append(('chrome',*cat(bolts)))
    return parts,rm,tc
from matplotlib.textpath import TextPath; from matplotlib.font_manager import FontProperties
def text(word,r,a,h,Lmax,seg=.006):     # lettering bent around the axle
    tp=TextPath((0,0),word,size=1,prop=FontProperties(fname='/usr/share/fonts/truetype/google-fonts/Poppins-BoldItalic.ttf')); g=None
    for p in tp.to_polygons(closed_only=True):
        if len(p)<4: continue
        q=Polygon(p).buffer(0); g=q if g is None else g.symmetric_difference(q)
    x0,y0,x1,y1=g.bounds; k=min(h/(y1-y0),Lmax/(x1-x0)); g=affinity.scale(affinity.translate(g,-(x0+x1)/2,-(y0+y1)/2),k,k,origin=(0,0)).simplify(k*.004); v,f=tri2(g); return v,f
def place_text(word,r,t0,af,h,Lmax,up):    # up=+1: tops of the letters point away from the axle
    v,f=text(word,r,0,h,Lmax); s,u=v[:,0]*up,v[:,1]*up; rr=r+u; t=t0+s/r; P=cart(rr,t,af(rr,(t-t0))); n=np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]]); f=np.where((n[:,0]>0)[:,None],f[:,::-1],f); return P,f
