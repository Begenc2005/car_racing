# mesh builder for everything that people put into the country: houses, bridges, fences, posts, signs
import numpy as np,math
# texture layers
PL,OC,CL,SL,ST,WP,DW,SH,MA,PT,SG,SG2=range(12)   # white plaster, ochre plaster, clay tiles, slates, old stone, weathered planks, dark planks, shutter, masonry, plain paint, signs
class B:
    def __init__(s): s.P=[];s.N=[];s.U=[];s.L=[];s.C=[];s.I=[];s.n=0
    def add(s,P,N,U,lay,tint=(1,1,1),ao=1.,kind=0.,I=None):
        P=np.asarray(P,float).reshape(-1,3); m=len(P); N=np.broadcast_to(np.asarray(N,float),(m,3)); U=np.asarray(U,float).reshape(-1,2); ao=np.broadcast_to(np.asarray(ao,float),(m,)); t=np.broadcast_to(np.asarray(tint,float),(m,3))
        s.P.append(P);s.N.append(N);s.U.append(U);s.L.append(np.column_stack([np.full(m,float(lay)),np.full(m,float(kind))]));s.C.append(np.column_stack([t,ao]));I=np.array([0,1,2,0,2,3]) if I is None else np.asarray(I); s.I.append(I+s.n); s.n+=m
    def quad(s,a,b,c,d,lay,tint=(1,1,1),ao=1.,kind=0.,uv=None,rot=0):
        """corners counter clockwise seen from outside; uv in metres"""
        a,b,c,d=[np.asarray(v,float) for v in(a,b,c,d)]; u=b-a; v=d-a; n=np.cross(u,v); l=np.linalg.norm(n)
        if l<1e-9: n=np.cross(c-a,v); l=max(np.linalg.norm(n),1e-9)
        n/=l
        if uv is None:
            eu=u/max(np.linalg.norm(u),1e-9); ev=np.cross(n,eu); q=np.array([[0,0]]+[[np.dot(p-a,eu),np.dot(p-a,ev)] for p in(b,c,d)]); q[:,1]*=-1
            o=np.array([abs(a[0])+abs(a[2]),-a[1]]) if abs(n[1])<.5 else np.zeros(2); q=q+o
            if rot: q=q[:,::-1]
            uv=q
        s.add([a,b,c,d],n,uv,lay,tint,ao,kind)
    def box(s,lo,hi,lay,tint=(1,1,1),ao=1.,M=None,faces='xXyYzZ',rot=0):
        x0,y0,z0=lo; x1,y1,z1=hi; f=lambda *p:(np.array(p,float) if M is None else M(np.array(p,float)))
        Q=dict(X=((x1,y0,z1),(x1,y0,z0),(x1,y1,z0),(x1,y1,z1)),x=((x0,y0,z0),(x0,y0,z1),(x0,y1,z1),(x0,y1,z0)),Y=((x0,y1,z1),(x1,y1,z1),(x1,y1,z0),(x0,y1,z0)),y=((x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)),Z=((x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)),z=((x1,y0,z0),(x0,y0,z0),(x0,y1,z0),(x1,y1,z0)))
        for k in faces: s.quad(*[f(*p) for p in Q[k]],lay,tint,ao,rot=rot)
    def beam(s,a,b,w,h,lay,tint=(1,1,1),ao=1.,up=(0,1,0),caps=True):
        """box along a->b"""
        a=np.asarray(a,float);b=np.asarray(b,float); d=b-a; L=np.linalg.norm(d); d/=max(L,1e-9); r=np.cross(d,up); r/=max(np.linalg.norm(r),1e-9); u=np.cross(r,d); c=[(-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2)]; A=[a+r*x+u*y for x,y in c]; E=[b+r*x+u*y for x,y in c]
        for i in range(4): j=(i+1)%4; s.quad(A[j],A[i],E[i],E[j],lay,tint,ao,uv=[q[::-1] for q in [[0,0],[[h,w][i%2==0],0],[[h,w][i%2==0],L],[0,L]]] if lay==DW else [[0,0],[[h,w][i%2==0],0],[[h,w][i%2==0],L],[0,L]])
        if caps: s.quad(A[0],A[1],A[2],A[3],lay,tint,ao); s.quad(E[1],E[0],E[3],E[2],lay,tint,ao)
    def tube(s,pts,r,lay,tint=(1,1,1),ao=1.,seg=8,cap=True,kind=0.,vs=1.):
        pts=np.asarray(pts,float); r=np.broadcast_to(np.asarray(r,float),(len(pts),)); d=np.gradient(pts,axis=0); d/=np.linalg.norm(d,axis=1,keepdims=True); ref=np.array([0,1.,0]) if abs(d[0][1])<.9 else np.array([1.,0,0]); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]; P=[];N=[];U=[]
        for i in range(len(pts)):
            x=np.cross(d[i],ref); x=np.cross(d[i],(1.,.1,.2)) if np.linalg.norm(x)<1e-3 else x; x/=np.linalg.norm(x); y=np.cross(x,d[i])
            for k in range(seg+1): a=2*math.pi*k/seg; n=x*math.cos(a)+y*math.sin(a); P.append(pts[i]+n*r[i]); N.append(n); U.append((2*math.pi*r[i]*k/seg*vs,L[i]*vs))
        I=[]; 
        for i in range(len(pts)-1):
            for k in range(seg): a=i*(seg+1)+k; b=a+seg+1; I+=[a,a+1,b+1,a,b+1,b]
        s.add(P,N,U,lay,tint,ao,kind,I)
        if cap:
            for e,sg in((0,-1),(-1,1)):
                base=0 if e==0 else (len(pts)-1)*(seg+1); C=[pts[e]]+[P[base+k] for k in range(seg+1)]; I=[]; 
                for k in range(seg): I+=[0,k+1,k+2] if sg<0 else [0,k+2,k+1]
                s.add(C,d[e]*sg,[[c[0],c[2]] for c in C],lay,tint,ao,kind,I)
    def merge(s,o,M=None,R=None):
        """append builder o moved by rotation R (3x3) and offset M"""
        R=np.eye(3) if R is None else R; M=np.zeros(3) if M is None else np.asarray(M,float); a=o.arr(); s.P.append(a[0]@R.T+M);s.N.append(a[1]@R.T);s.U.append(a[2]);s.L.append(a[3]);s.C.append(a[4]);s.I.append(a[5]+s.n);s.n+=len(a[0])
    def arr(s): return [np.concatenate(x) for x in(s.P,s.N,s.U,s.L,s.C)]+[np.concatenate(s.I)]
    def tris(s): return sum(len(i) for i in s.I)//3
def rotY(a): c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
WHITE=(.90,.88,.83)
class House:
    """walls with real openings, stone base, timber, roof with thickness; front looks to +z, road there"""
    def __init__(s,w=11.,d=8.,floors=2,wall=PL,tint=(1,1,1),roof=CL,rt=(1,1,1),pitch=38,ovh=.65,shut=(.20,.27,.20),frame=(.80,.78,.72),stone=.7,seed=1,lod=0,ridge='x',balcony=False,upper=None,chimney=2,barn=False,porch=False,h0=2.9,gutter=True):
        s.__dict__.update(locals()); s.b=B(); s.rng=np.random.default_rng(seed); s.go()
    def wall_(s,p0,p1,y0,y1,ops,lay,tint,base=0.):
        """p0,p1 xz of the lower corners, seen from outside left to right"""
        b=s.b; p0=np.array(p0,float); p1=np.array(p1,float); L=np.linalg.norm(p1-p0); e=(p1-p0)/L; n=np.array([-e[1],e[0]]); 
        P=lambda u,y,o=0.: np.array([p0[0]+e[0]*u+n[0]*o,y,p0[1]+e[1]*u+n[1]*o])
        # outward normal: (left to right) x up
        us={0.,L}; ys={y0,y1}
        if y1-y0>2: ys|={y0+.55,y1-.7}
        for o in ops: us|={o[0],o[1]}; ys|={o[2],o[3]}
        us=sorted(us); ys=sorted(ys); ao=lambda y,u:(.72+.28*min(1,(y-y0)/.9))*(.62+.38*min(1,(y1-y)/.9)) if y1-y0>2 else 1.
        for i in range(len(us)-1):
            for j in range(len(ys)-1):
                cu=(us[i]+us[i+1])/2; cy=(ys[j]+ys[j+1])/2
                if s.lod==0 and any(o[0]<cu<o[1] and o[2]<cy<o[3] for o in ops): continue
                a,b_,c,d=P(us[i],ys[j]),P(us[i+1],ys[j]),P(us[i+1],ys[j+1]),P(us[i],ys[j+1]); k0=us[i]+p0[0]*1.7+p0[1]; s.b.add([a,b_,c,d],np.array([n[0],0,n[1]]),[[k0,-ys[j]],[k0+us[i+1]-us[i],-ys[j]],[k0+us[i+1]-us[i],-ys[j+1]],[k0,-ys[j+1]]],lay,tint,[ao(ys[j],0),ao(ys[j],0),ao(ys[j+1],0),ao(ys[j+1],0)])
        for o in ops: s.opening(P,o,lay,tint)
    def opening(s,P,o,lay,tint):
        u0,u1,v0,v1,t=o; b=s.b; D=-.17
        if s.lod: b.quad(P(u0,v0,.02),P(u1,v0,.02),P(u1,v1,.02),P(u0,v1,.02),DW if t in('door','gate') else PT,(.35,.33,.30) if t in('door','gate') else (.03,.035,.04),.8,0 if t in('door','gate') else 1.,uv=[[0,0],[u1-u0,0],[u1-u0,v0-v1],[0,v0-v1]]); return
        for a,c in(((u0,v0),(u0,v1)),((u1,v1),(u1,v0)),((u0,v1),(u1,v1)),((u1,v0),(u0,v0))): b.quad(P(*a),P(*a,D) if False else P(a[0],a[1],D),P(c[0],c[1],D),P(*c),lay,tint,.62)
        M=lambda q:P(q[0],q[1],q[2]); fr=s.frame
        if t in('win','small'):
            f=.07; b.quad(P(u0,v0,D+.02),P(u1,v0,D+.02),P(u1,v1,D+.02),P(u0,v1,D+.02),PT,(.03,.035,.04),1.,1.,uv=[[u0,v0],[u1,v0],[u1,v1],[u0,v1]])
            B_=lambda a,c,z0=D+.02,z1=D+.075:b.box((a[0],a[1],z0),(c[0],c[1],z1),PT,fr,.85,M,'xXyYZ'); B_((u0,v0),(u0+f,v1)); B_((u1-f,v0),(u1,v1)); B_((u0+f,v0),(u1-f,v0+f)); B_((u0+f,v1-f),(u1-f,v1)); um=(u0+u1)/2
            if t=='win': B_((um-.035,v0+f),(um+.035,v1-f)); vm=v0+(v1-v0)*.62; B_((u0+f,vm-.018),(um-.035,vm+.018),D+.02,D+.05); B_((um+.035,vm-.018),(u1-f,vm+.018),D+.02,D+.05)
            b.box((u0-.09,v0-.09,D),(u1+.09,v0,.07),13 if s.wall in(PL,OC) else PT,(1.02,.97,.88) if s.wall in(PL,OC) else (.5,.48,.45),1.,M,'xXyYZ')
            if s.shut is not None and t=='win':
                w=(u1-u0)/2
                for a in(u0-w-.03,u1+.03): b.box((a,v0-.02,.015),(a+w,v1+.02,.055),SH,s.shut,.95,M,'xXyYZ')
        elif t=='door':
            b.quad(P(u0,v0,D+.03),P(u1,v0,D+.03),P(u1,v1,D+.03),P(u0,v1,D+.03),DW,(.62,.52,.42),.9,uv=[[0,0],[u1-u0,0],[u1-u0,v0-v1],[0,v0-v1]]); b.box((u0-.14,v0,0),(u0,v1+.14,.05),13,(1.05,.99,.89),1.,M,'xXYZ'); b.box((u1,v0,0),(u1+.14,v1+.14,.05),13,(1.05,.99,.89),1.,M,'xXYZ'); b.box((u0,v1,0),(u1,v1+.14,.05),13,(1.05,.99,.89),1.,M,'yYZ'); b.box((u0-.25,v0-.35,0),(u1+.25,v0,.75),MA,(.85,.83,.8),1.,M,'xXYZ')
        else: # barn gate: two leaves with cross braces
            b.quad(P(u0,v0,D+.10),P(u1,v0,D+.10),P(u1,v1,D+.10),P(u0,v1,D+.10),WP,(.55,.42,.32),.85,uv=[[0,0],[0,u1-u0],[v0-v1,u1-u0],[v0-v1,0]]); um=(u0+u1)/2; t_=(.42,.33,.26)
            for a,c in((u0,um),(um,u1)):
                for y in(v0+.12,v1-.22): b.box((a+.04,y,D+.10),(c-.04,y+.16,D+.15),DW,t_,.9,M,'xXyYZ')
                q=[(a+.06,v0+.28),(a+.22,v0+.28),(c-.06,v1-.22),(c-.22,v1-.22)]; b.quad(P(*q[0],D+.14),P(*q[1],D+.14),P(*q[2],D+.14),P(*q[3],D+.14),DW,t_,.9)
    def planter(s,x0,x1,y,z):
        """wooden trough on the rail, full of geraniums: leaves and blossoms are small double sided cards"""
        b=s.b; g=np.random.default_rng(int(s.w*100)); m=max(1,int((x1-x0)/1.35)); e=np.linspace(x0,x1,m+1); BL=[(.56,.030,.028),(.60,.10,.20),(.62,.035,.05),(.72,.62,.60)]
        def card(c,n,r,lay,tint,ao):
            n=n/np.linalg.norm(n); u=np.cross(n,(.31,.77,.55)); u/=np.linalg.norm(u); v=np.cross(n,u); a=g.uniform(0,6.28); u,v=u*math.cos(a)+v*math.sin(a),v*math.cos(a)-u*math.sin(a); k=5; P=[c+(u*math.cos(6.2832*i/k)+v*math.sin(6.2832*i/k))*r*g.uniform(.8,1.1) for i in range(k)]; I=[0,1,2,0,2,3,0,3,4]
            up=n if n[1]>0 else -n; N=up*.55+np.array([0,.6,.25]); N/=np.linalg.norm(N); U=np.zeros((k,2)); b.add(P,N,U,lay,tint,ao,0.,I); b.add(P,N*np.array([1,1,1]),U,lay,tint,ao*.8,0.,I[::-1])
        for i in range(m):
            a,c=e[i]+.05,e[i+1]-.05; b.box((a,y-.02,z-.11),(c,y+.16,z+.09),DW,(.50,.40,.31),.9); col=BL[int(g.integers(0,3))] if g.random()<.85 else BL[3]; n=int((c-a)*46)
            for q in range(n):
                t=g.random(); hang=g.random()<.38; p=np.array([a+(c-a)*g.random(),y+.16+abs(g.normal(0,.085)) if not hang else y+.16-g.random()*.20,z+g.normal(0,.075) if not hang else z+.10+g.random()*.05]); nn=np.array([g.normal(0,.5),1.0 if not hang else .25,.35+g.random()*.6]); f=g.uniform(.75,1.25); card(p,nn,g.uniform(.030,.052),PT,(.055*f,.125*f,.028*f),.55+.4*t)
            for q in range(int((c-a)*30)):
                hang=g.random()<.30; p=np.array([a+(c-a)*g.random(),y+.22+abs(g.normal(0,.075)) if not hang else y+.12-g.random()*.14,z+g.normal(.02,.08) if not hang else z+.15]); f=g.uniform(.75,1.2); card(p,np.array([g.normal(0,.4),.9,.7]),g.uniform(.020,.036),PT,tuple(v*f for v in col),1.)
    def go(s):
        b=s.b; w,d=s.w/2,s.d/2; h=s.h0*s.floors if s.floors==int(s.floors) else s.h0*int(s.floors)+1.2; s.H=h; r=s.rng; tw=s.tint; lay=s.wall
        # ridge along x: eaves front and back
        run=d+s.ovh; tp=math.tan(math.radians(s.pitch)); top=h+d*tp; s.top=top
        def wins(L,fl,door=False,n=None):
            o=[]; n=n or max(1,int((L-1.2)/2.5)); sp=L/n; ww=1.0
            for f in range(int(s.floors)):
                y=f*s.h0+.95
                for i in range(n):
                    c=sp*(i+.5)
                    if f==0 and door and i==(n//2 if n%2 else r.integers(0,2)*(n-1) if n>1 else 0): o.append((c-.55,c+.55,0.02,2.15,'door')); continue
                    if r.random()<.10: continue
                    o.append((c-ww/2,c+ww/2,y,y+1.35,'win'))
            return o
        if s.barn: F=[(s.w/2-1.9,s.w/2+1.9,.02,3.3,'gate')]+[(1.2,2.0,1.6,2.3,'small'),(s.w-2.0,s.w-1.2,1.6,2.3,'small')]; Bk=[(s.w/2-.5,s.w/2+.5,.02,2.1,'door')]; Sd=[]
        else: F=wins(s.w,0,True); Bk=wins(s.w,0); Sd=wins(s.d,0,n=max(1,int(s.d/3.6)))
        up=s.upper
        s.wall_((-w,d),(w,d),0,h,F,lay,tw); s.wall_((w,-d),(-w,-d),0,h,Bk,lay,tw); s.wall_((w,d),(w,-d),0,h,Sd,lay,tw); s.wall_((-w,-d),(-w,d),0,h,Sd,lay,tw)
        # gables
        gl=up if up is not None else lay; gt=(.60,.50,.42) if gl in(WP,DW) else tw
        for x,sg in((w,1),(-w,-1)):
            g=[(x,h,d*sg),(x,h,-d*sg),(x,top,0)]; n=(sg,0,0); u=[[p[2]*(-sg),-p[1]] for p in g]; u=[q[::-1] for q in u] if gl in(WP,DW) else u; b.add(g,n,u,gl,gt,[.85,.85,.6],0.,[0,1,2])
            if not s.barn and top-h>1.9 and not s.lod: y=h+.55; b.box((x-.02 if sg>0 else x-.05,y-.08,-.52),(x+.05 if sg>0 else x+.02,y+1.18,.52),PT,s.frame); b.quad(*[(x+.06*sg,*q) for q in([(y,.42*sg),(y,-.42*sg),(y+1.1,-.42*sg),(y+1.1,.42*sg)])],PT,(.03,.035,.04),1.,1.)
        # roof: two slabs with real thickness
        ov=s.ovh; L=w+ov*.8; th=.16; zc=d+ov; ye=h-ov*tp; sl=math.hypot(zc,top-ye); nl=1/math.hypot(1,tp)
        for sg in(1,-1):
            A=np.array([-L*sg,ye+th,zc*sg]);C=np.array([L*sg,ye+th,zc*sg]);E=np.array([L*sg,top+th+.02,0]);G=np.array([-L*sg,top+th+.02,0]); m=1 if s.lod else 3
            for i in range(m):
                a0,a1=i/m,(i+1)/m; b.quad(A+(G-A)*a0,C+(E-C)*a0,C+(E-C)*a1,A+(G-A)*a1,s.roof,s.rt,[1.,1.,1.,1.],uv=[[0,-sl*a0],[2*L,-sl*a0],[2*L,-sl*a1],[0,-sl*a1]])
            if s.lod: continue
            dn=np.array([0,-th,0]); b.quad(C+dn,A+dn,G+dn,E+dn,WP,(.55,.45,.36),.45,rot=1); b.quad(A+dn,C+dn,C,A,DW,(.6,.5,.42),.9)
            for q0,q1,sgn in((A,G,-sg),(C,E,sg)):
                a,c=(q0,q1) if sgn*sg<0 else (q1,q0); k=np.array([sgn*.03,0,0]); b.quad(c+dn*1.6+k,a+dn*1.6+k,a+k,c+k,DW,(.55,.46,.38),.85); b.quad(a+dn*1.6+k,c+dn*1.6+k,c+k,a+k,DW,(.55,.46,.38),.85)
            if s.gutter: b.tube([A+[0,-.10,.07*sg],C+[0,-.10,.07*sg]],.075,PT,(.30,.29,.28),.9,6); b.tube([C+[-ov*.8*sg-.12*sg,-.15,.02*sg],[ (w-.10)*sg,h-.75,(d+.07)*sg],[(w-.10)*sg,.15,(d+.07)*sg]],.045,PT,(.30,.29,.28),.9,6)
            n=int(2*L/.95)   # rafter ends under the eaves
            for i in range(n): x=-L+.4+i*(2*L-.8)/max(n-1,1); p0=np.array([x,ye+.02,(zc-.03)*sg]); p1=np.array([x,h+.0,(d-.02)*sg]); b.beam(p0+[0,-.02,0],p1+[0,-.02,0],.09,.13,DW,(.5,.42,.34),.55)
        if not s.lod: b.tube([(-L,top+th+.03,0),(L,top+th+.03,0)],.13,s.roof if s.roof==CL else PT,s.rt if s.roof==CL else (.22,.22,.23),1.,8)
        # base of stone, reaches into the ground
        sb=.07; b.box((-w-sb,-3.6,-d-sb),(w+sb,s.stone if s.stone>0 else .0,d+sb),ST,(1,.98,.94),.9,faces='xXYzZ')
        for i in range(s.chimney):
            x=(-w*.55,w*.5,0.)[i]; z=(.9,-.8,.5)[i]; y=top-abs(z)*tp; b.box((x-.34,y-.6,z-.34),(x+.34,top+.75,z+.34),ST,(1,1,1),1.,faces='xXzZ'); b.box((x-.42,top+.75,z-.42),(x+.42,top+.87,z+.42),13,(.95,.92,.88))
            if not s.lod: b.box((x-.24,top+.87,z-.24),(x+.24,top+1.12,z+.24),13,(.40,.37,.34),1.,faces='xXzZ'); b.box((x-.36,top+1.12,z-.36),(x+.36,top+1.18,z+.36),13,(.85,.82,.78))
        if s.balcony and s.floors>=2:
            y=s.h0+.02; x0,x1=-w*.62,w*.62; b.box((x0,y-.16,d),(x1,y,d+1.25),DW,(.55,.45,.36),.8)
            if not s.lod:
                for x in np.linspace(x0+.1,x1-.1,4): b.beam((x,y-.95,d+.03),(x,y-.16,d+1.05),.12,.14,DW,(.5,.42,.34),.75)
                for z0,z1 in(((x0,d+1.2),(x1,d+1.2)),((x0,d+.02),(x0,d+1.2)),((x1,d+.02),(x1,d+1.2))):
                    A=np.array([z0[0],0,z0[1]]);C=np.array([z1[0],0,z1[1]]); 
                    for yy in(.12,1.0): b.beam(A+[0,y+yy,0],C+[0,y+yy,0],.09,.07,DW,(.52,.43,.34),.95)
                    n=max(2,int(np.linalg.norm(C-A)/.14)); 
                    for i in range(n): p=A+(C-A)*(i+.5)/n; b.box((p[0]-.035,y+.15,p[2]-.035),(p[0]+.035,y+.97,p[2]+.035),DW,(.56,.46,.37),.95,faces='xXzZ',rot=1)
                s.planter(x0+.12,x1-.12,y+1.03,d+1.32)
        if s.porch:
            y=2.45; x0,x1=-w*.95,w*.35; n=5; A=np.array([x0,y+.55,d+.02]);C=np.array([x1,y+.55,d+.02]);E=np.array([x1,y,d+2.5]);G=np.array([x0,y,d+2.5]); b.quad(G,E,C,A,s.roof,s.rt); b.quad(E+[0,-.10,0],G+[0,-.10,0],A+[0,-.10,0],C+[0,-.10,0],WP,(.5,.42,.34),.5)
            for x in np.linspace(x0+.12,x1-.12,n): b.box((x-.09,-.6,d+2.2),(x+.09,y+.02,d+2.38),DW,(.55,.46,.37),.95,faces='xXzZ',rot=1)
            b.box((x0,y-.06,d+2.18),(x1,y+.12,d+2.40),DW,(.5,.42,.34),.9); b.box((x0-.1,-2.2,d),(x1+.1,.03,d+2.6),ST,(.95,.92,.87),.9,faces='xXYZ')
