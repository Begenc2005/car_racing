import numpy as np,json,sys,struct,ctypes
from scipy import ndimage as nd
from fit import *
from ray import Ray
import shell as SH
def thin(full,t,mo):
    """few triangles where nothing bends: half a millimetre of freedom, edges and light keep their place"""
    full=np.ascontiguousarray(full,'f4'); at=np.ascontiguousarray(np.concatenate([full[:,3:6],full[:,6:8],full[:,12:15]],1),'f4'); d=np.zeros(t.size,'u4'); pos=np.ascontiguousarray(full[:,:3]); w=np.array([.0022,.0022,.0022,.05,.05,.0012,.0012,.0012],'f4')
    from ray import L as LB,_p; tt=np.ascontiguousarray(t.ravel(),'u4'); n=LB.thin(_p(d),_p(tt),int(t.size),_p(pos),len(pos),_p(at),at.shape[1],_p(w),ctypes.c_float(.00045)); d=d[:n]; u,inv=np.unique(d,return_inverse=True); return full[u],inv.reshape(-1,3).astype('i4')
class Full(Fit):
    # ------------------------------------------------------------------ air vents, centre stack
    def vent(s,x,y,w,h,kind,yaw=0.):
        m=s.m; p,n=s.dpt(x,y); tl=np.arctan2(n[1],n[2]); R=face(tl,yaw); M=s.metal(); o=p+n*.001
        if kind=='round':
            r=h/2; lathe(m,[(r*.80,-.030),(r*.80,.002),(r*.84,.0065),(r*.93,.0085),(r*1.02,.006),(r*1.06,.0),(r*1.06,-.02)],[SOFT,SOFT,BRUSHED,BRUSHED,BRUSHED,BRUSHED,SOFT],[BLK,BLK,M,M,M,M,BLK],R,o,48); lathe(m,[(0,.004),(r*.18,.0035),(r*.22,.001),(r*.22,-.02)],HARD,BLK,R,o,24); disc(m,r*.80,R,o-n*.024,SOFT,K(.003,.003,.003),32)
            for i in range(9): A=i*2*np.pi/9; d=R@np.array([np.cos(A),np.sin(A),0]); t=R@np.array([-np.sin(A),np.cos(A),0]); rbox(m,(r*.62,.0022,.018),.0009,HARD,ANT,np.stack([d,unit(t+R[:,2]*.5),unit(np.cross(d,t+R[:,2]*.5))],1),o+d*r*.50-n*.008,seg=1)
        elif kind=='line':
            hh=.016; rbox(m,(w+.010,hh+.010,.010),.004,GLOSS,BLK,R,o-n*.004); rbox(m,(w,hh,.004),.0015,SOFT,K(.002,.002,.002),R,o+n*.0002); k=int(w/.055); [rbox(m,(.0016,hh*.92,.012),.0006,HARD,ANT,R,o+R@np.array([(i+.5)*w/k-w/2,0,-.002]),seg=1) for i in range(k)]; rbox(m,(w,.0016,.006),.0007,BRUSHED,M,R,o+R@np.array([0,0,.0015]),seg=1)
        else:
            a=np.linspace(0,2*np.pi,64,endpoint=False) if kind!='hex' else np.radians([12,60,120,168,192,240,300,348]); q=np.stack([np.cos(a)*w/2,np.sin(a)*h/2],1) if kind!='hex' else np.stack([np.cos(a)*w/2,np.sign(np.sin(a))*h/2*np.minimum(1,np.abs(np.sin(a))*2.2+.0)],1)
            if kind=='slat': q=np.stack([np.sign(np.cos(a))*np.abs(np.cos(a))**.22*w/2,np.sign(np.sin(a))*np.abs(np.sin(a))**.3*h/2],1)
            L=[(.93,-.030),(.93,.001),(.955,.0050),(1.0,.0055),(1.04,.002),(1.05,-.006)]; P=np.stack([np.stack([q[:,0]*(1-(1-f)*h/w*1.0) if f<1 else q[:,0]+np.sign(q[:,0])*(f-1)*h/2,q[:,1]*f,np.full(len(q),z)],1)@R.T+o for f,z in L]); grid(m,P,np.array([SOFT,SOFT,BRUSHED,BRUSHED,BRUSHED,SOFT])[:,None],np.array([BLK,BLK,M,M,M,BLK])[:,None],cv=True,flip=True); plate(m,w*.95,h*.95,h*.15,R,o-n*.026,SOFT,K(.003,.003,.003)); ns=4 if h>.045 else 3
            Rl=R@rot((1,0,0),-.32); [rbox(m,(w*.95,.0022,.020),.0009,HARD if s.c['style']!='luxury' else BRUSHED,ANT if s.c['style']!='luxury' else CHR,Rl,o+R@np.array([0,(i-(ns-1)/2)*h*.90/ns,-.009]),seg=1) for i in range(ns)]; rbox(m,(.016,.009,.010),.003,HARD,BLK,R,o+R@np.array([0,0,.002]))
    def stack(s):
        st=s.st; m=s.m; e=s.e; M=s.metal(); side=np.sign(e[0]) if abs(e[0])>.05 else 0; x0=0. if side else .42; s.xc=x0; yd=s.yd; W=s.hw(s.zd-.05,yd-.09)-.03; k=st['vent']; yv=yd-.079
        h={'round':.066,'slat':.058,'hex':.056,'line':.03}[k]; w={'round':.066,'slat':.125,'hex':.120,'line':.34}[k]
        xs=[(-W+.13),(W-.13)]+([x0-.085,x0+.085] if st['scr'] in('tablet','inset','small','land') and k in('round',) else ([x0-.075,x0+.075] if k in('slat','hex') else []))
        if k=='line': xs=[-W+.20,W-.20,x0] if s.n!='vesper' else xs
        for x in xs:
            if abs(x-s.w[0])<.135 and k!='line' and s.n!='vesper': continue
            s.vent(x,yv,w,h,k,yaw=-.10*np.sign(x) if abs(x)>.3 else 0)
        # middle screen
        sc=st['scr']; yaw=(-.16 if side<0 else .16)*(abs(side)>0) if x0==0 else .35; yaw=-yaw if x0==0 else -.5; A2=(.5,0,.5,.625); s.rs={'wide':(.5,0,.5,.41),'portrait':(.5,.3,.25,.69),'pano':getattr(s,'rs',A2)}.get(sc,A2)
        def pane(w_,h_,c,tl,yw,rect,th=.011,r=.006,mat=GLOSS,col=BLK): R=face(tl,yw); rbox(m,(w_+.012,h_+.012,th),.0045,mat,col,R,c); plate(m,w_,h_,r,R,c+R[:,2]*(th/2+.0006),SCREEN,(1,1,1),rect); return R
        if sc=='tablet': c=np.array([x0,yd+.072,s.zd-.055]); pane(.245,.150,c,.12,yaw,A2); rbox(m,(.10,.06,.03),.008,SOFT,BLK,face(.12,yaw),c-face(.12,yaw)[:,2]*.022-[0,.05,0])
        elif sc=='land': c=np.array([x0,yd+.045,s.zd-.045]); pane(.345,.2156,c+[0,.005,0],.14,yaw*.5,A2); rbox(m,(.05,.12,.05),.01,BRUSHED,M,np.eye(3),c+[0,-.09,-.035])
        elif sc=='wide': c=np.array([x0+.02,yd+.040,s.zd-.060]); pane(.33,.135,c,.16,yaw*.5,s.rs)
        elif sc=='portrait': p,n=s.dpt(x0,yd-.20); tl=np.arctan2(n[1],n[2])+.0; c=p+n*.012+np.array([0,-.005,.0]); pane(.185,.255,c,.22,yaw*.6,s.rs,th=.016)
        elif sc=='inset': p,n=s.dpt(x0,yd-.165); pane(.185,.1156,p+n*.010,np.arctan2(n[1],n[2]),0,A2)
        elif sc=='small': p,n=s.dpt(x0,yd-.155); pane(.15,.09375,p+n*(.010 if s.n!='vesper' else .026),np.arctan2(n[1],n[2]),yaw*.5,A2)
        # knobs of the heating and a row of switches
        if sc not in('land','pano'):
            yk=yd-(.245 if sc in('inset','small') else .145 if sc!='portrait' else .36); p,n=s.dpt(x0,yk); R=face(np.arctan2(n[1],n[2])); rbox(m,(.215,.050,.012),.006,GLOSS,BLK,R,p+n*.002)
            for i in(-1,0,1):
                if sc=='portrait' and i==0: continue
                o=p+R@np.array([i*.074,0,.008]); a=np.linspace(0,2*np.pi,72,endpoint=False); rr=.0155*(1+.018*np.cos(a*24)); Q=np.stack([np.stack([np.cos(a)*rr*f,np.sin(a)*rr*f,np.full(72,z)],1)@R.T+o for f,z in((1.08,0),(1.08,.003),(1,.0035),(.97,.0165),(.90,.0185),(0.02,.0185))]); grid(m,Q,np.array([HARD,HARD,BRUSHED,BRUSHED,BRUSHED,GLOSS])[:,None],np.array([BLK,BLK,M,M,M,BLK])[:,None],cv=True,flip=True); rbox(m,(.0014,.008,.0006),.0002,SCREEN,K(.8,.8,.8),R,o+R@np.array([0,.0095,.0187]))
            for i in range(6): o=p+R@np.array([(i-2.5)*.030,-.0385,.002]); rbox(m,(.0265,.0125,.008),.0022,HARD,ANT,R,o); rbox(m,(.008,.0013,.0004),.0001,SCREEN,K(.5,.5,.5),R,o+R[:,2]*.0042)
        if s.c['style'] in('super','super2','proto','proto2','hyper2'):      # a row of toggles behind little hoops
            p,n=s.dpt(x0,yd-.345 if sc!='portrait' else yd-.40); R=face(np.arctan2(n[1],n[2])+.2)
            for i in range(5): o=p+R@np.array([(i-2)*.030,0,.004]); lathe(m,[(.0058,0),(.0052,.003),(.0026,.004),(.0021,.014),(.0032,.022),(.0024,.0245),(0,.025)],BRUSHED,M,R@rot((1,0,0),.35*(1 if i%2 else -1)),o,16); tube(m,np.stack([p+R@np.array([(i-2.5)*.030,q,z]) for q,z in((-.018,0),(-.018,.020),(-.010,.027),(.010,.027),(.018,.020),(.018,0))]),.0019,CHROME,CHR,k=8)
            tube(m,np.stack([p+R@np.array([2.5*.030,q,z]) for q,z in((-.018,0),(-.018,.020),(-.010,.027),(.010,.027),(.018,.020),(.018,0))]),.0019,CHROME,CHR,k=8)
    # ------------------------------------------------------------------ console between the seats
    def console(s):
        st=s.st; m=s.m; e=s.e; M=s.metal()
        if s.n=='vesper': return
        yt=e[1]-.565; s.yt=yt; z0=s.zd-.10; z1=e[2]+.33; w=.115 if st['lever']!='none' else .125; w=min(w,abs(e[0])-.135) if abs(e[0])<.27 else w; zz=np.linspace(z0,z1,60); top=yt+.17*(1-sm(0,.20,zz-z0))**1.5-.01*sm(.3,.5,zz-z0)+.045*sm(e[2]-.02,e[2]+.02,zz); hh=.34; sec=[(-1,-1,SOFT,BLK),(-1,-.25,LEATHER,st['low']),(-.995,-.10,LEATHER,st['low']),(-.96,-.03,LEATHER,st['low']),(-.90,-.004,LEATHER,st['low']),(-.84,.0,LEATHER,st['low'])]; sec=[(a,b,c_,d) for a,b,c_,d in sec]+[(-.80,-.0012,*s.smat()),(-.4,.0,*s.smat()),(.4,.0,*s.smat()),(.80,-.0012,*s.smat())]+[(-a,b,c_,d) for a,b,c_,d in sec[::-1]]
        P=np.stack([np.stack([w*q[0]*np.ones(60),top+hh*q[1],zz],1) for q in sec],1); mt=np.array([q[2] for q in sec]); cl=np.array([q[3] for q in sec]); mt=np.broadcast_to(mt[None],P.shape[:2]).copy(); cl=np.broadcast_to(cl[None],P.shape).copy(); arm=zz>e[2]+.0; mt[arm]=np.where(mt[arm]==s.smat()[0],LEATHER,mt[arm]); cl[arm,5:11]=np.array(st['top']); grid(m,P,mt,cl,flip=True); m.add(P[-1],np.broadcast_to([0,0,1.],P[-1].shape),[[0,i,i+1] for i in range(1,len(sec)-1)],SOFT,BLK)
        for q in(4,9+0): pass
        for sg in(-1,1): c=np.stack([np.full(60,sg*w*.865),top+.0005,zz],1); stitch(m,c,(0,1,0),st['thr'])
        f=lambda z:float(np.interp(z,zz,top)); lv=st['lever']; zl=s.zd+.13
        if lv in('seq','hball','thandle'):
            o=np.array([0,f(zl),zl]); a=np.linspace(0,2*np.pi,40,endpoint=False); Q=[]                                   # gaiter in folds
            for t in np.linspace(0,1,15): r=.052*(1-t)**.8+.011; r=r*(1+.10*np.sin(t*34)*(1-t)); sq=.55+.45*t; x=np.sign(np.cos(a))*np.abs(np.cos(a))**sq*r; y=np.sign(np.sin(a))*np.abs(np.sin(a))**sq*r*1.15; Q.append(np.stack([x,np.full(40,.075*t**.8),y+.010*t],1)+o)
            grid(m,np.stack(Q),SUEDE if st['seatk']=='bucket' else LEATHER,BLK,cv=True,flip=False); stitch(m,np.vstack([np.stack(Q)[:,10]]),(0,0,1),st['thr']); stitch(m,np.stack(Q)[:,30],(0,0,-1),st['thr']); fr=np.stack([np.sign(np.cos(a))*np.abs(np.cos(a))**.5*.060,0*a+.001,np.sign(np.sin(a))*np.abs(np.sin(a))**.5*.068],1)+o; tube(m,fr,.0042,BRUSHED,M,k=8,closed=True)
            h={'seq':.175,'hball':.140,'thandle':.15}[lv]; k=o+[0,h,.018]; tube(m,np.stack([o+[0,.06,.008],k-[0,.02,.002]]),.0058,CHROME if lv!='thandle' else BRUSHED,CHR if lv!='thandle' else M,k=16)
            if lv=='hball': lathe(m,[(0,.027),(.010,.0262),(.0175,.0215),(.0235,.0125),(.0255,.0),(.0235,-.0125),(.0165,-.022),(.0095,-.029),(.0085,-.040)],[BRUSHED,BRUSHED]+[HARD if s.n!='toygar' else BRUSHED]*5+[CHROME]*2,[BLK,BLK]+[BLK if s.n!='toygar' else K(.5,.5,.52)]*5+[CHR]*2,np.stack([[1,0,0],[0,0,-1],[0,1,0]],1),k,40)
            elif lv=='seq': lathe(m,[(0,.045),(.012,.0435),(.0165,.038),(.0185,.02),(.0175,-.03),(.0155,-.05),(.008,-.055)],[BRUSHED]*3+[SUEDE]*4,[M]*3+[BLK]*4,np.stack([[1,0,0],[0,0,-1],[0,1,0]],1),k,32)
            else: rbox(m,(.085,.030,.036),.013,LEATHER,BLK,rot((1,0,0),-.25),k); rbox(m,(.022,.012,.006),.002,HARD,ANT,rot((1,0,0),-.25),k+[.0,.0,.0185])
        elif lv=='rotary': o=np.array([0,f(zl),zl]); Rz=np.stack([[1,0,0],[0,0,-1],[0,1,0]],1); a=np.linspace(0,2*np.pi,96,endpoint=False); rr=.031*(1+.012*np.cos(a*48)); grid(m,np.stack([np.stack([np.cos(a)*rr*q,np.sin(a)*rr*q,np.full(96,z)],1)@Rz.T+o for q,z in((1.12,0),(1.12,.004),(1,.005),(1,.022),(.94,.0255),(.80,.0265),(.02,.0255))]),np.array([CHROME,CHROME,BRUSHED,BRUSHED,CHROME,GLOSS,GLOSS])[:,None],np.array([CHR,CHR,M,M,CHR,BLK,BLK])[:,None],cv=True,flip=True)
        elif lv=='toggle':
            o=np.array([0,f(zl),zl]); rbox(m,(.085,.006,.155),.0028,GLOSS,BLK,np.eye(3),o+[0,.002,0]); [ (lathe(m,[(0,.0085),(.0085,.008),(.0105,.006),(.0112,.002),(.0135,.0015),(.0140,-.001)],[HARD,HARD,BRUSHED,BRUSHED,BRUSHED,BRUSHED],[ANT,ANT,M,M,M,M],np.stack([[1,0,0],[0,0,-1],[0,1,0]],1),o+[0,.005,-.052+.034*i],32)) for i in range(3)]
            lathe(m,[(0,.010),(.013,.0095),(.0150,.007),(.0155,.002),(.0195,.0015),(.0205,-.001)],[HARD]*3+[BRUSHED]*3,[RED]*3+[M]*3,np.stack([[1,0,0],[0,0,-1],[0,1,0]],1),o+[0,.005,.058],40)
        # cups and a tray
        if lv!='toggle' or True:
            for i in range(2 if z1-zl>.45 else 1): o=np.array([0.,f(zl+.125+.088*i)+.0006,zl+.135+.088*i]); Rz=np.stack([[1,0,0],[0,0,-1],[0,1,0]],1); lathe(m,[(.041,.001),(.039,.0028),(.0365,.001),(.0355,-.004)],BRUSHED,M,Rz,o,48); disc(m,.036,Rz,o+[0,.0008,0],SOFT,K(.0025,.0025,.0025),40)
        if lv in('seq','hball'): o=np.array([w*.45,f(zl+.10),zl+.11]); tube(m,np.stack([o+[0,.004,.13],o+[0,.030,.06],o+[0,.040,-.03]]),np.array([.011,.0105,.0125]),LEATHER,BLK,k=16); lathe(m,[(0,.010),(.006,.0095),(.0075,.006),(.0078,0)],CHROME,CHR,np.stack([[1,0,0],[0,.25,-.97],[0,.97,.25]],1)@np.diag([1,1,1]),o+[0,.040,-.040],20)
    # ------------------------------------------------------------------ seats
    def seat(s,x):
        st=s.st; m=s.m; e=s.e; bk=st['seatk']=='bucket'; yc=e[1]-.70; zh=e[2]+.155; wd=min(.50,2*(s.hw(e[2],yc)-.10-abs(x))) if abs(x)>.05 else .5; wd=max(wd,.42); wd=min(wd,2*(abs(x)-.118)) if abs(x)>.05 and s.n!='vesper' else wd
        path=[(yc-.055,zh-.50),(yc+.015,zh-.50),(yc+.050,zh-.44),(yc+.030,zh-.28),(yc+.0,zh-.10),(yc+.020,zh+.0),(yc+.11,zh+.045),(yc+.28,zh+.085),(yc+.46,zh+.145),(yc+.56,zh+.185),(yc+.60,zh+.225),(yc+.585,zh+.27)]
        q=spline(path,90); c=np.stack([np.full(90,x),q[:,0],q[:,1]],1); d=unit(np.gradient(c,axis=0)); n=np.stack([0*d[:,0],-d[:,2],d[:,1]],1); n=-n; L=np.linspace(0,1,90); u=np.linspace(-1,1,61); bol=(.062 if bk else .036)*(sm(.04,.16,L)*(1-sm(.43,.50,L)*.5)*(1-sm(.86,.97,L))); W=wd/2*(1-.05*np.exp(-((L-.46)/.06)**2))*(1-.22*sm(.78,.98,L)*(1 if bk else .5)); ab=np.abs(u); B=sm(.50,.80,ab)*(1-sm(.86,1.0,ab)**1.5*.9); edge=-.065*sm(.90,1.,ab)**2; groove=-.006*np.exp(-((ab-.555)/.018)**2); pad=.012*(1-(ab/.55)**2)*(ab<.55)
        ch=np.zeros((90,61)); 
        for i in range(90): ch[i]=-.0045*(np.abs(np.sin(L[i]*np.pi*(22 if not bk else 17)))<.10)*(ab<.545)*(.13<L[i]<.90)
        H=bol[:,None]*B[None]+edge[None]+(groove+pad)[None]+nd.gaussian_filter(ch,(.7,1.)); P=c[:,None]+np.array([1,0,0])*(W[:,None]*u[None])[...,None]+n[:,None]*H[...,None]; mt=np.where(ab<.545,SUEDE if bk else LEATHER,LEATHER); cc=np.where(ab[:,None]<.545,np.array(st['ins']),np.array(st['seat'])); grid(m,P,mt[None],cc[None],flip=False)
        for sg in(-1,1): j=int(np.argmin(np.abs(u-sg*.60))); stitch(m,P[4:80,j],n[4:80],st['thr'])
        # shell of the back and the sides
        Q=np.stack([P[:,0],P[:,0]-n*.05,c-np.array([1,0,0])*(W*.55)[:,None]-n*.085,c+np.array([1,0,0])*(W*.55)[:,None]-n*.085,P[:,-1]-n*.05,P[:,-1]],1); grid(m,Q,CARBON if bk and st['strip']=='carbon' else SOFT,CF if bk and st['strip']=='carbon' else BLK,flip=True)
        # head rest
        if not bk or True:
            o=np.array([x,yc+.665,zh+.205]); R=rot((1,0,0),.22); a=np.linspace(0,2*np.pi,48,endpoint=False); k=[]; 
            for t in np.linspace(-1,1,17): f=(1-np.abs(t)**3.2)**.45; k.append(np.stack([np.sign(np.cos(a))*np.abs(np.cos(a))**.6*.125*f,np.full(48,t*.075),np.sign(np.sin(a))*np.abs(np.sin(a))**.7*.045*f],1)@R.T+o)
            grid(m,np.stack(k),LEATHER,st['seat'],cv=True,flip=True); [tube(m,np.stack([o+[sg*.055,-.05,.0],o+[sg*.055,-.16,-.01]]),.006,CHROME,CHR,k=12) for sg in(-1,1)]
        # belt
        bx=x+np.sign(x if abs(x)>.05 else -1)*wd*.40; zz=np.array([[bx,yc+.60,zh+.30],[bx-np.sign(x if abs(x)>.05 else -1)*.02,yc+.50,zh+.135],[bx-np.sign(x if abs(x)>.05 else -1)*.01,yc+.30,zh+.075],[bx+np.sign(x if abs(x)>.05 else -1)*.025,yc+.08,zh+.02],[bx+np.sign(x if abs(x)>.05 else -1)*.03,yc-.05,zh-.02]]); b=spline(zz,40); sec=np.array([[-.024,0],[.024,0],[.024,.0016],[-.024,.0016]]); dd,sd,uu=frames(b,False,(0,.3,-1.)); grid(m,b[:,None]+np.array([1,0,0])*sec[None,:,:1]+uu[:,None]*(sec[None,:,1:]+.004),KNIT,st['thr'] if bk else BLK,cv=True,flip=False)
    # ------------------------------------------------------------------ mirror, visors, lamp, door furniture, pedals
    def small(s):
        st=s.st; m=s.m; e=s.e; M=s.metal(); i=len(s.z)
        # where the windscreen ends above
        a90=np.argmin(np.abs(s.half-90)); w=np.where(s.win[:,a90])[0]; br=np.where(np.diff(w)>3)[0]; zt=s.z[w[br[0]] if len(br) else w[-1]] if len(w) else s.z[0]

        if s.n in ROOF and s.n!='akhal': zt=RIBS[s.n][1][0][0]
        if s.n=='akhal': zt=-.52
        if s.n=='nocturne': zt=-.42
        if s.cap: zt=s.zb+.06
        zt=min(zt,e[2]-.25); yt=s.ax+s.rr(zt,90.); s.zt=zt; zm=zt-.045 if s.n!='vesper' else -.74; ym=s.ax+float(s.rr(zm,90.))-.085; c=np.array([0,ym,zm+.02]); dv=unit(e-c); aim=unit(dv+np.array([0,.02,1.])); tl=np.arcsin(aim[1]); yw=np.arctan2(aim[0],aim[2]); R=face(tl,yw); ms=.78 if s.n=='vesper' else 1.; rbox(m,(.245*ms,.066*ms,.018),.009,HARD,BLK,R,c-R[:,2]*.010); plate(m,.233*ms,.055*ms,.012,R,c+R[:,2]*.0006,MIRROR,(1,1,1),(0,0,1,1)); tube(m,np.stack([c-R[:,2]*.012,c+[0,.045,-.03],np.array([0,s.ax+float(s.rr(zm-.02,90.))-.008,zm-.02])]),np.array([.009,.006,.012]),HARD,BLK,k=14)
        if s.n not in('solaris','samum','akhal','nocturne','gaplan') :
            for sg in(-1,1): xx=np.linspace(.10,.10+min(.34,s.hw(zt+.1,yt-.05)*.55),14)*sg; zz=np.linspace(zt+.030,zt+.155,8); X,Z=np.meshgrid(xx,zz,indexing='ij'); 
            for sg in(-1,1):
                xx=np.linspace(.10,.10+min(.34,s.hw(zt+.1,yt-.06)*.55),14)*sg; zz=np.linspace(zt+.080,zt+.215,8); X,Z=np.meshgrid(xx,zz,indexing='ij'); r=s.rr(Z,90-np.degrees(np.arctan2(X,.40)))-.058; A=np.radians(90-np.degrees(np.arctan2(X,.40))); P=np.stack([np.cos(A)*r,s.ax+np.sin(A)*r,Z],-1); up=unit(np.stack([np.cos(A),np.sin(A),0*A],-1)); grid(m,P,CLOTH,GRY if np.mean(st['low'])<.1 else LGT,flip=sg<0); ed=np.concatenate([P[:,0],P[-1],P[::-1,-1],P[0,::-1]]); tube(m,ed,.0065,CLOTH,GRY if np.mean(st['low'])<.1 else LGT,k=8,closed=True)
            o=np.array([0,s.ax+float(s.rr(zt+.13,90.))-.062,zt+.13]); Rz=np.stack([[1,0,0],[0,0,1],[0,-1,0]],1); rbox(m,(.15,.022,.095),.010,HARD,ANT,np.eye(3),o+[0,.004,0]); [plate(m,.040,.030,.006,Rz,o+[q*.045,-.0072,-.01],SCREEN,K(.22,.20,.17)) for q in(-1,1)]; [rbox(m,(.018,.004,.012),.002,HARD,BLK,np.eye(3),o+[q*.022,-.008,.028]) for q in(-1,0,1)]
        # doors: lever, switches, speaker, pull
        for sg in(-1,1):
            if s.n=='vesper' and False: continue
            zz=e[2]-.50; yy=float(np.interp(zz,s.z,s.belt)); a=float(s.ang(zz,yy-.112)[0]); p=s.onshell(zz,a,.0845); n=-np.array([np.cos(np.radians(a)),np.sin(np.radians(a)),0]); p[0]*=sg; n[0]*=sg; f=np.array([0,0,1.]); u=np.cross(f,n)*sg; u=u if u[1]>0 else -u; R=np.stack([f,u,n],1); R=R if np.linalg.det(R)>0 else np.stack([-f,u,n],1)
            rbox(m,(.125,.046,.006),.0028,GLOSS,BLK,R,p+n*.0005); q=np.stack([p+R[:,0]*x_+n*z_ for x_,z_ in((-.050,.004),(-.040,.016),(0,.020),(.045,.018))]); tube(m,q,np.array([.006,.0062,.0058,.0045]),CHROME if s.c['style'] in('luxury','muscle') else BRUSHED,CHR if s.c['style'] in('luxury','muscle') else M,k=12)
            zz=e[2]-.24; yy=float(np.interp(zz,s.z,s.belt)); a=float(s.ang(zz,yy-.296)[0]); p=s.onshell(zz,a,.118); p[0]*=sg; p[1]=s.onshell(zz,a,.118)[1]+.010
            for k_ in range(4 if sg==np.sign(e[0]) or e[0]==0 else 1): rbox(m,(.020,.007,.026),.0028,HARD,ANT,np.eye(3),p+[0,.004,-.05+.032*k_]); 
            zz=e[2]-.50; yy=float(np.interp(zz,s.z,s.belt)); a=float(s.ang(zz,yy-.415)[0]); p=s.onshell(zz,a,.080); n=-np.array([np.cos(np.radians(a)),np.sin(np.radians(a)),0]); p[0]*=sg; n[0]*=sg; X=np.array([0,0,1.]); Y=np.cross(n,X); R=np.stack([X,Y,n],1); lathe(m,[(.064,.004),(.068,.0075),(.072,.006),(.074,-.002)],BRUSHED,M,R,p,56); lathe(m,[(0,.0085),(.03,.0075),(.055,.0055),(.065,.004)],KNIT,K(.010,.010,.011),R,p,40)
        # tweeters in the corners of the windscreen, pedals
        yf=s.floor()
        for i_,(dx,wp,hp) in enumerate(((.10,.050,.120),(-.045,.075,.065),(-.155,.060,.065))):
            if i_==2 and st['lever'] not in('hball',): continue
            p=np.array([s.w[0]+dx,yf+.14,s.zd-.20]); R=rot((1,0,0),-.9); rbox(m,(wp,hp,.008),.003,BRUSHED,K(.45,.45,.46),R,p); [rbox(m,(wp*.86,.006,.004),.0018,RUBBER,BLK,R,p+R@np.array([0,(k_-2)*hp/5.2,.005])) for k_ in range(5)]
    # ------------------------------------------------------------------ glass and wipers
    def panes(s):
        """inner face of all windows; the windscreen also knows where on it a point lies, for the rain"""
        z=s.z[::2]; a=s.half[::3]; Z,A=np.meshgrid(z,a,indexing='ij'); r=s.rr(Z,A)-.0035; k=s.rr(Z,A,s.k); P=np.stack([np.cos(np.radians(A))*r,s.ax+np.sin(np.radians(A))*r,Z],-1); lab,n=nd.label(s.win); a90=np.argmin(np.abs(s.half-90)); w=np.where(s.win[:,a90])[0]; l0=lab[w[3],a90] if len(w) else -1; front=np.where((lab==l0)&(s.z[:,None]<s.zt+.02),1.,0.) if s.n in('nocturne','akhal','solaris','samum') else (lab==l0)*1.
        s.front=front; fr=nd.map_coordinates(nd.grey_dilation(front,size=(7,7)),[(Z-s.z[0])/SH.DZ,(A-s.half[0])/(s.half[1]-s.half[0])],order=0)
        # a plane through the middle of the windscreen
        zz=np.linspace(s.zb+.03,s.zt-.03,20); q=np.stack([0*zz,s.ax+s.rr(zz,np.full(20,90.)),zz],1); up=unit(q[-1]-q[0]); s.gO=q[0]; s.gX=np.array([1,0,0.]); s.gY=up; s.gN=np.cross(up,s.gX)*-1; s.gN=s.gN if s.gN[1]>0 else -s.gN
        if s.cap: s.gO=np.array([0,s.yb+.03,s.zb]); s.gY=np.array([0,1.,0]); s.gN=np.array([0,0,-1.])
        m=Mesh(); col=np.zeros(P.shape); col[...,0]=fr; s.iso(m,P,np.full(P.shape[:2],float(GLOSS)),col,k-.5); 
        if s.cap: X,Y=np.meshgrid(s.cx[::2],s.cy[::2],indexing='ij'); Pc=np.stack([X,Y,s.cz[::2,::2]+.0035],-1); cc=np.zeros(Pc.shape); cc[...,0]=1; s.iso(m,Pc[::-1],np.full(X.shape,float(GLOSS)),cc,(s.ck[::2,::2]-.5)[::-1])
        p,n,u,c,kk,t=m.arr(); d=p-s.gO; m.U=[np.stack([d@s.gX,d@s.gY],1).astype('f4')]; m.P=[p];m.N=[n];m.C=[c];m.K=[kk];m.T=[t]; s.parts['glass']=(m,np.eye(3),np.zeros(3)); s.glen=float(np.linalg.norm(q[-1]-q[0])) if not s.cap else s.cyt-s.yb-.06; s.wipers()
    def onglass(s,x,y,out=.0):
        """point of the outer skin over a place on the windscreen plane"""
        o=s.gO+s.gX*x+s.gY*y; d=s.gN; lo,hi=-.35,.35
        if s.cap: return np.array([o[0],o[1],float(nd.map_coordinates(s.cz,[[(o[0]-s.cx[0])/.01],[(o[1]-s.cy[0])/.01]],order=1,mode='nearest')[0])-out])
        for _ in range(26):
            mi=(lo+hi)/2; p=o+d*mi; rad=np.hypot(p[0],p[1]-s.ax); a=np.degrees(np.arctan2(p[1]-s.ax,p[0])); ins=rad<float(s.rr(min(max(p[2],s.z[0]),s.z[-1]),a)) and p[2]>s.z[0]; lo,hi=(mi,hi) if ins else (lo,mi)
        return o+d*(lo+out)
    def wipers(s):
        L=s.glen; hwg=s.hw(s.zb+.05,s.yb)-.06; one=s.n in('falcone','basilisk','solaris','samum','akhal','vesper'); piv=[(0.,-.045)] if one else [(-hwg*.62,-.035),(hwg*.10,-.035)]; ln=[min(L*.92,hwg*.95)] if one else [min(L*.90,.62),min(L*.86,.55)]; s.wp=[]
        rest=-83. if not one else -84.; end=60. if not one else 80.; rest0=86. # measured from straight up; positive to the right
        for i,(px,py) in enumerate(piv):
            a0,a1=(84.,-34.) if not one else (82.,-82.); 
            if not one: a0,a1=(83.,-20.) if i==0 else (80.,-36.)
            m=Mesh(); l=ln[i]; # local frame: y along the arm, z off the glass
            tube(m,np.array([[0,-.02,.012],[0,.06,.020],[0,l*.45,.021],[.002,l*.62,.013]]),np.array([.0105,.0085,.0055,.0042]),HARD,BLK,k=10); lathe(m,[(0,.030),(.010,.029),(.0145,.024),(.015,.0)],HARD,BLK,np.eye(3),(0,0,.0),24); y0,y1=l*.26,l*1.0; yy=np.linspace(y0,y1,24); sec=np.array([[-.0009,.0005],[.0009,.0005],[.0016,.006],[.0058,.0075],[.0052,.0115],[.0008,.0150],[-.0008,.0150],[-.0052,.0115],[-.0058,.0075],[-.0016,.006]]); f=np.minimum(1,np.minimum(yy-y0,y1-yy)/.02+.45); P=np.stack([np.stack([sec[:,0]*q,np.full(10,y),sec[:,1]],1) for y,q in zip(yy,f)]); grid(m,P,RUBBER,BLK,cv=True,flip=True)
            X=[]
            for a in np.linspace(a0,a1,33): A=np.radians(a); p0=s.onglass(px,py); d2=np.array([np.sin(A),np.cos(A)]); p1=s.onglass(px+d2[0]*l*.62,py+d2[1]*l*.62); pm=s.onglass(px+d2[0]*l*.9,py+d2[1]*l*.9); d=unit((p1+pm)/2-p0); sd=np.array([-d2[1],d2[0]])*.05; q1=s.onglass(px+d2[0]*l*.62+sd[0],py+d2[1]*l*.62+sd[1]); n=unit(np.cross(d,unit(q1-p1))); n=n if n@s.gN>0 else -n; x=np.cross(d,n); X.append([*np.stack([x,d,n],1).ravel(),*(p0+n*.0015)])
            s.parts['wiper%d'%i]=(m,np.eye(3),np.zeros(3)); s.wp.append(dict(pivot=[float(px),float(py)],len=float(l),r0=float(y0),a0=a0,a1=a1,x=[[round(float(q),5) for q in r] for r in X]))
    def build(s):
        s.shell(); s.dash(); s.cluster(); s.wheel(); s.stack(); s.console(); [s.seat(x) for x in ([s.e[0]] if s.n=='vesper' else [s.e[0],-s.e[0]])]; s.small(); s.panes(); return s
    def save(s,out):
        import meshoptimizer as mo
        s.parts['static']=(s.m,np.eye(3),np.zeros(3)); A=[];I=[];o=0
        for k,(m,R,c) in s.parts.items():
            if k=='glass': continue
            p,n,u,cl,mt,t=m.arr(); A.append(p@R.T+c); I.append(t+o); o+=len(p)
        R_=Ray(np.concatenate(A),np.concatenate(I)); head=dict(id=s.n,parts=[],eye=s.e.tolist(),wheel=s.w.tolist(),tau=float(s.tau),style=s.c['style'],clu=s.st['clu'],wipers=getattr(s,'wp',[]),gO=s.gO.tolist(),gX=s.gX.tolist(),gY=s.gY.tolist(),amb=list(s.st['amb']),rc=list(s.rc),rs=list(s.rs),scr=s.st['scr'],aux=s.st.get('aux',0),lever=s.st['lever']); B=b''
        for k,(m,R,c) in s.parts.items():
            p,n,u,cl,mt,t=m.arr(); a=p[t]; ok=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1)>1e-11; t=t[ok]
            if k!='glass': L=R_.light(p@R.T+c,n@R.T,72,.30)
            else: L=np.ones((len(p),3),'f4')
            full=np.concatenate([p,n,u,cl,mt[:,None],L],1).astype('f4'); key=np.round(np.concatenate([p*4e3,n*24,u*2e3,cl*200,mt[:,None]],1)).astype(np.int64); _,ix,inv=np.unique(key,axis=0,return_index=True,return_inverse=True); t=inv.ravel()[t]; full=full[ix]; t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])]
            if k in('static','glass'): full,t=thin(full,t,mo)
            if k in('static','glass'): full,t=thin(full,t,mo)
            head['parts'].append(dict(name=k,nv=len(full),ni=int(t.size),R=R.ravel().tolist(),c=np.asarray(c,float).tolist(),off=len(B))); B+=full.astype('<f4').tobytes()+t.astype('<i4').tobytes()
        np.stack([s.r,s.k]).astype('<f4').tofile(out.replace('.bin','_r.bin')); head.update(open=bool(getattr(s,'shopen',0)),nz=len(s.z),nth=len(s.half),z0=float(s.z[0]),a0=float(s.half[0]),da=float(s.half[1]-s.half[0]),ax=float(s.ax),zb=float(s.zb),yb=float(s.yb),zt=float(s.zt),belt=float(np.interp(s.e[2],s.z,s.belt)) if len(s.z)>2 else 0.); h=json.dumps(head).encode(); open(out,'wb').write(struct.pack('<I',len(h))+h+B); print(s.n,{q['name']:(q['nv'],q['ni']//3) for q in head['parts'] if q['name'] in('static','wheel','glass')},round(len(B)/1e6,1),'MB')
if __name__=='__main__':
    import time
    for n in sys.argv[1:]: t=time.time(); Full(n).build().save('/home/claude/game/build_src/cab/%s.bin'%n); print(round(time.time()-t),'s')
