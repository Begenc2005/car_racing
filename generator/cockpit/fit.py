import numpy as np
from kit import *
from cfg import *
from cab import Cab
def face(tilt,yaw=0.):
    """frame of a panel that looks back to the driver: x right, y up in the panel, z out of it"""
    return rot((0,1,0),yaw)@np.stack([[1,0,0],[0,np.cos(tilt),-np.sin(tilt)],[0,np.sin(tilt),np.cos(tilt)]],1)
class Fit(Cab):
    # ------------------------------------------------------------------ dashboard
    def dash(s):
        st=s.st; e=s.e; sty=s.c['style']; s.zd=s.w[2]-(.165 if sty not in('proto','proto2') else .20); s.yd=min(s.yb+.012,e[1]-.215); top,low=st['top'],st['low']; sm_,sc=s.smat(); zg=s.zb-.06
        zd,yd=s.zd,s.yd; L=max(zd-zg,.30)
        # section: distance from the front edge, height, material, colour
        H=.56; prof=[(-L,s.yb-.035-yd,LEATHER,top),(-L*.62,-.012,LEATHER,top),(-.20,.004,LEATHER,top),(-.10,.008,LEATHER,top),(-.045,.003,LEATHER,top),(-.016,-.010,LEATHER,top),(-.004,-.028,LEATHER,top),(-.006,-.046,LEATHER,top),(-.016,-.054,LEATHER,top),(-.024,-.0565,LEATHER,top),
              (-.0245,-.0580,sm_,sc),(-.0205,-.0600,sm_,sc),(-.018,-.075,sm_,sc),(-.020,-.098,sm_,sc),(-.0235,-.1005,sm_,sc),(-.0265,-.1025,LEATHER,low),(-.022,-.106,LEATHER,low),(-.006,-.125,LEATHER,low),(.004,-.16,LEATHER,low),(.000,-.21,LEATHER,low),(-.018,-.255,LEATHER,low),(-.050,-.285,LEATHER,low),(-.060,-.290,SOFT,BLK),(-.085,-.33,SOFT,BLK),(-.16,-.42,SOFT,BLK),(-.26,-.50,SOFT,BLK),(-.30,-.62,SOFT,BLK)]
        q=np.array([p[:2] for p in prof]); # round the line between the points of one material
        pts=[];mt=[];cl=[]
        for a in range(len(prof)-1):
            k=max(2,int(np.linalg.norm(q[a+1]-q[a])/.012)); t=np.arange(k)/k; p0=q[max(a-1,0)];p1=q[a];p2=q[a+1];p3=q[min(a+2,len(q)-1)]; 
            for u in t: pts.append(.5*(2*p1+(p2-p0)*u+(2*p0-5*p1+4*p2-p3)*u*u+(3*p1-p0-3*p2+p3)*u**3) if np.linalg.norm(p2-p1)>.012 and np.linalg.norm(p1-p0)>.008 else p1+(p2-p1)*u); mt.append(prof[a][2]); cl.append(prof[a][3])
        pts.append(q[-1]); mt.append(prof[-1][2]); cl.append(prof[-1][3]); q=np.array(pts); s.dprof=q
        u=np.sin(np.linspace(-1,1,150)*np.pi/2*.985); Z=zd+q[:,0]; Y=yd+q[:,1]; W=np.array([s.hw(min(max(z,s.z[0]),s.z[-1]),y) for z,y in zip(Z,Y)])-.03; W=np.maximum(W,.3); X=u[:,None]*W[None]
        bow=.07*(np.abs(u)**2.2)[:,None]*(sm(-.35,-.02,q[:,0]))[None]; dz=-bow*0+bow*.0; hump=s.hump(X)                     # the front edge bends towards the passenger's knees and rises before the driver
        up=sm(-.36,-.12,q[:,0])*(1-sm(.0,.1,-q[:,1])); Yy=Y[None]+hump*up[None]; Zz=Z[None]+.03*np.cos(X/ max(W[0],.5)*1.3)*sm(-.3,-.05,q[:,0])[None]-.03
        P=np.stack([X,Yy,Zz],-1); s.Pd=P; s.du=u; grid(s.m,P,np.array(mt)[None,:],np.array(cl)[None],flip=True)
        i1=int(np.argmin(np.abs(q[:,1]+.040)+(q[:,0]<-.03))); 
        for ii,tw in((np.argmin(np.abs(q[:,0]+.050)+(q[:,1]<-.02)*9),.0028),(np.argmin(np.abs(q[:,1]+.113)),0.),(np.argmin(np.abs(q[:,1]+.245)),0.)): c=P[:,ii]; d=unit(np.gradient(c,axis=0)); v=unit(P[:,min(ii+1,P.shape[1]-1)]-P[:,ii-1]); n=np.cross(v,d); n=n*np.sign(n[len(n)//2]@np.array([0,.6,.8])); stitch(s.m,c,n,st['thr'],twin=tw)
        s.zf=lambda x: float(np.interp(x,X[:,i1],Zz[:,i1]))
    def hump(s,X):
        k={'twin':.010,'retro':.006,'triple':.010,'tach':.010,'wide':.004}.get(s.st['clu'],0.); return k*np.exp(-((X-s.w[0])/.17)**4)
    def dpt(s,x,y,out=0.):
        """point on the face of the dashboard at a place and height below its top"""
        i=int(np.argmin(np.abs(s.Pd[:,40,0]-x))); q=s.Pd[i]; f=np.arange(len(q))>np.argmax(q[:,1]); j=np.where(f)[0]; j=j[np.argmin(np.abs(q[j,1]-y))]; d=q[min(j+2,len(q)-1)]-q[j-2]; n=unit(np.array([0,-d[2],d[1]])); n=n if n[2]>0 else -n; yaw=0.; return q[j]+np.array([x-q[j,0],0,0])+n*out,n
    # ------------------------------------------------------------------ instruments
    def cluster(s):
        st=s.st; k=st['clu']; w=s.w; m=s.m; M=s.metal(); tl=.30; cy=max(s.yd+.040,s.e[1]-.165); lim=float(s.hw(s.zd-.05,min(cy,s.yd+.03)))-.055; hwc={'twin':.178,'retro':.215,'triple':.205,'tach':.19,'wide':.185,'slab':.131,'race':.11}.get(k,.1); cx=float(np.clip(w[0],-lim+hwc,lim-hwc)) if lim>hwc else 0.; cx=w[0]+float(np.clip(cx-w[0],-.07,.07)); c=np.array([cx,cy,s.zd-.055]); R=face(tl); s.needles=[]; s.cR=R
        def dial(x,y,r,rect,name=None,glass=True,ring=M,dz=0.):
            o=c+R@np.array([x,y,dz]); lathe(m,[(r*.985,-.004),(r*1.0,.004),(r*1.02,.011),(r*1.075,.0125),(r*1.12,.008),(r*1.13,-.03)],BRUSHED if ring is not CHR else CHROME,ring,R,o,64); disc(m,r,R,o,SCREEN,(1,1,1),64,rect)
            if name: s.needle(name,o+R@np.array([0,0,.004]),R,r)
        def hood(wd,ht,dp,mat=LEATHER,col=None,sq=3.2,th=.007):
            """visor over the instruments: an arch that comes towards the driver"""
            a=np.linspace(-.10*np.pi,1.10*np.pi,64); cx=np.sign(np.cos(a))*np.abs(np.cos(a))**(2/sq)*wd; cy_=np.sign(np.sin(a))*np.abs(np.sin(a))**(2/sq)*ht; B=np.stack([cx,cy_,0*a],1); col=col or st['top']; q=[(1+.0,-.05,0),(1.0,.0,0),(1.0,dp*.85,0),(1.004,dp*.97,.0),(1.02,dp,.0),(1.045,dp*.985,.0),(1.062,dp*.93,.0),(1.075,dp*.6,0),(1.10,-.02,0),(1.13,-.13,0)]; P=np.stack([c+(np.stack([B[:,0]*f,B[:,1]*f,np.full(len(a),z)-.35*np.maximum(-B[:,1],0)],1))@R.T for f,z,_ in q]); mt=np.array([SOFT,SOFT,SOFT,mat,mat,mat,mat,mat,mat,mat]); cc=np.array([BLK,BLK,BLK]+[col]*7); grid(m,P,mt[:,None],cc[:,None],flip=True)
            ed=P[6]; nn=unit(ed-c); stitch(m,ed[6:-6],nn[6:-6],st['thr'])
        A=s.rc=(0,0,.5,{'wide':.376,'slab':.354,'pano':.327,'race':.443}.get(k,.5))      # the instruments fill the upper left quarter of the picture sheet
        if k=='twin': hood(.178,.074,.085); [dial(x,-.004,.061,(u,0,.25,.5),nm) for x,u,nm in((-.088,0,'rpm'),(.088,.25,'spd'))]; plate(m,.05,.085,.004,R,c+R@np.array([0,-.004,.001]),SCREEN,(1,1,1),(0,.5,.0735,.25)); plate(m,.37,.17,.03,R,c+R@np.array([0,0,-.012]),SOFT,BLK)
        elif k=='retro':
            hood(.215,.080,.075,sq=4.5)
            for x,u,nm in((-.108,0,'rpm'),(.108,.25,'spd')): dial(x,-.002,.068,(u,0,.25,.5),nm,ring=CHR)
            dial(0,.022,.026,(0,.5,.125,.25),'fuel',ring=CHR); dial(0,-.040,.026,(.125,.5,.125,.25),'temp',ring=CHR); plate(m,.43,.165,.03,R,c+R@np.array([0,0,-.014]),BRUSHED,K(.30,.30,.31))
        elif k=='triple': hood(.205,.082,.09); dial(0,.002,.072,(0,0,.25,.5),'rpm'); dial(-.118,-.010,.046,(.25,0,.25,.5),'spd'); dial(.118,-.010,.046,(0,.5,.125,.25),'fuel'); plate(m,.41,.17,.03,R,c+R@np.array([0,0,-.014]),CARBON,CF)
        elif k=='tach': hood(.190,.082,.10); dial(0,.002,.074,(0,0,.25,.5),'rpm'); plate(m,.085,.10,.01,R,c+R@np.array([-.128,-.008,.002]),SCREEN,(1,1,1),(.25,0,.2125,.5)); plate(m,.085,.10,.01,R,c+R@np.array([.128,-.008,.002]),SCREEN,(1,1,1),(0,.5,.2125,.5)); plate(m,.38,.17,.03,R,c+R@np.array([0,0,-.014]),CARBON,CF)
        elif k=='wide': hood(.185,.070,.06); plate(m,.335,.126,.012,R,c+R@np.array([0,-.004,.003]),SCREEN,(1,1,1),A); rbox(m,(.35,.14,.012),.005,GLOSS,BLK,R,c+R@np.array([0,-.004,-.005]))
        elif k=='slab': s.cR=R=face(.16); c=np.array([cx,max(s.yd+.040,s.e[1]-.160),s.zd-.075]); rbox(m,(.262,.100,.011),.005,GLOSS,BLK,R,c); plate(m,.25,.0885,.005,R,c+R@np.array([0,0,.0058]),SCREEN,(1,1,1),A); H=c[1]-s.yd+.03; rbox(m,(.10,H,.03),.008,SOFT,BLK,np.eye(3),c+np.array([0,-.035-H/2,-.022]))
        elif k=='pano':      # one bent pane from pillar to pillar
            hwv=s.hw(s.zd-.1,s.yd)-.16; xx=np.linspace(-hwv,hwv,80); hh=.062; base=s.yd+.050; P=np.zeros((80,8,3)); v=np.linspace(-1,1,8); R0=face(.2)
            for i,x in enumerate(xx): P[i]=np.array([x,base,s.zd-.10-.16*(1-(x/hwv)**2)*.25])+np.outer(v*hh,R0[:,1])
            def span(x0,x1,rect,lift): q=(xx>=x0)&(xx<=x1); p=P[q]; U=(xx[q]-x0)/(x1-x0); vv=.5-.5*v; uv=np.stack([rect[0]+np.broadcast_to(U[:,None],p.shape[:2])*rect[2],rect[1]+np.broadcast_to(vv[None],p.shape[:2])*rect[3]],-1).reshape(-1,2); grid(m,p*1+R0[:,2]*lift,SCREEN,(1,1,1),uv=uv)
            span(w[0]-.19,w[0]+.19,A,.001); s.rs=(.5,0,.5,.295); span(w[0]+.20,w[0]+.62,s.rs,.001); span(w[0]+.63,hwv,(.5,.32,.5,.295),.001)
            sec=np.stack([np.r_[-.004,-.014,-.014,-.004],np.r_[hh+.007,hh+.004,-hh-.004,-hh-.007]],1); q=np.stack([np.concatenate([(P[i,0]-R0[:,1]*.007+R0[:,2]*.0005)[None],(P[i,-1]+R0[:,1]*.007+R0[:,2]*.0005)[None],(P[i,-1]+R0[:,1]*.005-R0[:,2]*.014)[None],(P[i,0]-R0[:,1]*.005-R0[:,2]*.014)[None]]) for i in range(80)]); grid(m,q,GLOSS,BLK,cv=True,flip=False); tube(m,np.stack([xx[::4],np.full(20,base-hh-.02),P[::4,0,2]-.02],1),.02,SOFT,BLK,k=10)
        elif k=='race': s.cR=R=face(.16); c=np.array([cx,max(s.yd+.046,s.e[1]-.155),s.zd-.07]); rbox(m,(.215,.105,.03),.008,CARBON,CF,R,c+R@np.array([0,0,-.010])); plate(m,.185,.082,.004,R,c+R@np.array([0,-.004,.0062]),SCREEN,(1,1,1),A); [rbox(m,(.011,.006,.006),.002,SCREEN,(1,1,1),R,c+R@np.array([(i-5.5)*.0155,.0455,.004])) for i in range(0)]
        if cy-s.yd>.075 and k not in('slab','pano'): rbox(m,(.20,cy-s.yd-.02,.05),.012,LEATHER,st['top'],np.eye(3),np.array([cx,(cy+s.yd)/2-.045,s.zd-.085]))      # a foot when it stands high above the board
        if st.get('aux'):
            for i,(u,nm) in enumerate(((0,'boost'),(.125,'oil'),(.25,'afr'))): R2=face(.30,-.25); o=np.array([-.075+.075*i,s.yd+.036,s.zd-.10]); lathe(m,[(.026,.0),(.0275,.006),(.030,.007),(.0315,.003),(.0315,-.045),(.02,-.05)],HARD,BLK,R2,o,40); disc(m,.0262,R2,o+R2[:,2]*.0006,SCREEN,(1,1,1),40,(u,.75,.125,.25)); s.needle(nm,o+R2[:,2]*.003,R2,.026)
    def needle(s,name,o,R,r):
        m=Mesh(); a=np.array([0,1,0.]); col=K(.75,.03,.01) if s.st['clu']!='triple' else K(.72,.70,.66); L=r*.80; p=np.array([[-.0016,-.014*r/.06,0],[.0016,-.014*r/.06,0],[.0005,L,0],[-.0005,L,0]])*1.; z=.0009; P=np.concatenate([p+[0,0,z],p]); t=[[0,1,2],[0,2,3],[1,0,4],[1,4,5],[2,1,5],[2,5,6],[3,2,6],[3,6,7],[0,3,7],[0,7,4]]; m.add(P,tri_normals(P,np.array(t))*.3+np.array([0,0,1]),t,SCREEN,col,np.full((8,2),-1.)); lathe(m,[(0,.0042),(r*.10,.0038),(r*.135,.0026),(r*.14,-.001)],HARD,BLK,np.eye(3),(0,0,0),28); s.parts['needle_'+name]=(m,R,o)
    # ------------------------------------------------------------------ steering wheel
    def wheel(s):
        st=s.st; k=st['wheel']; m=Mesh(); M=s.metal(); rad={'classic':.190,'four':.186,'two':.180}.get(k,.176); rt=.0155 if k!='classic' else .0135; rm={'suede':SUEDE,'leather':LEATHER,'carbon':CARBON}[st['rim']]; rc=CF if rm==CARBON else (st['top'] if st['rim']=='suede' else BLK)
        a=np.linspace(0,2*np.pi,160,endpoint=False); x=np.cos(a)*rad; y=np.sin(a)*rad; cut=-.80*rad if k in('d3','d3b','two') else -9
        if k=='yoke': x=np.sign(np.cos(a))*np.abs(np.cos(a))**.75*rad*.98; y=np.clip(np.sin(a)*rad,-.66*rad,.60*rad)
        y=np.where(y<cut,cut+(y-cut)*.12,y); c=nd_smooth(np.stack([x,y,0*x],1),3 if k!='yoke' else 5)
        g=1+.13*(np.exp(-((np.degrees(a)-38)/13)**2)+np.exp(-((np.degrees(a)-142)/13)**2))*(k!='classic')+.05*np.exp(-((np.degrees(a)%180-0)/24)**2)*(k!='classic'); sec=np.stack([np.cos(np.linspace(0,2*np.pi,18,endpoint=False)),np.sin(np.linspace(0,2*np.pi,18,endpoint=False))*1.16],1); 
        mat=np.full(160,float(rm)); col=np.tile(np.array(rc,'f4'),(160,1)); dg=np.degrees(a)
        gr=((dg>20)&(dg<62))|((dg>118)&(dg<160)) if k in('d3','d3b','yoke') else np.zeros(160,bool)
        if st['rim']=='carbon': mat[gr|((dg>200)&(dg<250))|((dg>290)&(dg<340))]=LEATHER; col[mat==LEATHER]=np.array(BLK)
        d,sd,u=frames(c,True,(0,0,1)); P=c[:,None]+sd[:,None]*(sec[None,:,:1]*(rt*g)[:,None,None])+u[:,None]*(sec[None,:,1:]*(rt*g)[:,None,None]); grid(m,P,mat[:,None],col[:,None],cu=True,cv=True)
        if k in('d3','d3b'): i=40; q=P[i-2:i+3]; cc=c[i-2:i+3]; grid(m,cc[:,None]+(q-cc[:,None])*1.012,SUEDE,st['thr'],cv=True)      # twelve o'clock mark
        inner=c-unit(c)*0; n2=unit(-c); s2=unit(n2+np.array([0,0,.55])); seam=c+s2*(rt*g)[:,None]; stitch(m,np.vstack([seam,seam[:1]]),np.vstack([s2,s2[:1]]),st['thr'],step=.0062,ln=.005)
        # boss
        bw,bh={'classic':(.10,.10),'four':(.165,.125),'two':(.175,.095),'yoke':(.19,.12)}.get(k,(.128,.110)); hb=Mesh()
        if k=='classic': lathe(hb,[(0,.016),(.026,.0155),(.030,.0135),(.032,.0115),(.050,.008),(.056,.0),(.056,-.03)],[CHROME,CHROME,CHROME,LEATHER,LEATHER,LEATHER,SOFT],[CHR,CHR,CHR,BLK,BLK,BLK,BLK],np.eye(3),(0,0,-.022),56)
        else:
            aa=np.linspace(0,2*np.pi,72,endpoint=False); px=np.sign(np.cos(aa))*np.abs(np.cos(aa))**.62*bw/2; py=np.sign(np.sin(aa))*np.abs(np.sin(aa))**.62*bh/2; py=np.where(py<0,py*(1.15-.25*(px/(bw/2))**2),py*(1-.12*(px/(bw/2))**2)); Q=np.stack([np.stack([px*f,py*f,np.full(72,z)],1) for f,z in((.02,.008),(.35,.0078),(.7,.0055),(.88,.0015),(.96,-.004),(1.,-.012),(1.,-.045))]); grid(hb,Q,np.array([LEATHER]*6+[SOFT])[:,None],np.array([BLK if np.mean(st['top'])>.03 else st['top']]*6+[BLK])[:,None],cv=True,flip=False)
            lathe(hb,[(0,.0105),(.015,.0100),(.0168,.0095),(.0175,.007)],[GLOSS,GLOSS,CHROME,CHROME],[BLK,BLK,CHR,CHR],np.eye(3),(0,0,.0),40); s.emblem(hb,(0,0,.0106),.0115)
            ss=np.stack([px*.80,py*.80,np.full(72,.0045)],1); stitch(hb,np.vstack([ss,ss[:1]]),(0,0,1),st['thr'])
        m.join(hb,np.eye(3),(0,0,-.018))
        # spokes
        def spoke(a0,w0,w1,mat,col,hole=False,twin=0):
            for off in ([0] if not twin else [-twin,twin]):
                L0=.040 if k=='classic' else .045; A=np.radians(a0); d=np.array([np.cos(A),np.sin(A),0]); n=np.array([-d[1],d[0],0]); i=int(np.argmin(np.abs(np.unwrap(a-A+np.pi)%(2*np.pi)-np.pi))); end=np.linalg.norm(c[i])-rt*.3; t=np.linspace(0,1,16); w=(w0+(w1-w0)*sm(0,1,t))/2; w=w*(1-.22*np.sin(np.pi*t)); z=-.030+.030*sm(.1,.95,t); ct=d[None]*(L0+(end-L0)*t)[:,None]+n*off; th=.0045; sec=np.stack([np.stack([w,np.full(16,th)],1),np.stack([w-.0025,np.full(16,th+.0022)],1),np.stack([-w+.0025,np.full(16,th+.0022)],1),np.stack([-w,np.full(16,th)],1),np.stack([-w,np.full(16,-th)],1),np.stack([w,np.full(16,-th)],1)],1); P=ct[:,None]+n*sec[...,:1]+np.array([0,0,1])*(sec[...,1:]+z[:,None,None]); grid(m,P,mat,col,cv=True,flip=False)
        mm,mc=(BRUSHED,M) if st['strip']!='carbon' or k=='classic' else (CARBON,CF)
        if k=='classic': [spoke(q,.030,.024,BRUSHED,K(.62,.62,.62),twin=0) for q in(0,180,270)]
        elif k=='four': [spoke(q,.050,.034,HARD,BLK) for q in(4,176)]; [spoke(q,.026,.022,BRUSHED,M) for q in(236,304)]
        elif k=='two': [spoke(q,.046,.034,HARD,BLK) for q in(-4,184)]; spoke(270,.060,.050,HARD,BLK)
        elif k=='yoke': [spoke(q,.060,.044,CARBON,CF) for q in(0,180)]; [spoke(q,.030,.030,CARBON,CF) for q in(-34,214)]
        else: [spoke(q,.046,.032,mm,mc) for q in(3,177)]; spoke(270,.020,.018,mm,mc,twin=.019)
        # switches
        if k!='classic':
            for sg in(-1,1):
                px=sg*(bw/2+.022); rbox(m,(.034,.046,.010),.004,GLOSS,BLK,np.eye(3),(px,.004,-.016))
                for j in range(3): rbox(m,(.026,.0115,.004),.0016,HARD,ANT,np.eye(3),(px,.0185-.0145*j,-.0105)); rbox(m,(.007,.0016,.0006),.0003,SCREEN,K(.5,.5,.5),np.eye(3),(px,.0185-.0145*j,-.0083))
            if k in('d3b','yoke'):
                for sg,cc in((-1,RED),(1,BLU if s.c['style']!='super' else K(.5,.5,.5))): lathe(m,[(0,.0105),(.0075,.010),(.0088,.0082),(.0092,.004),(.0112,.0035),(.0118,0)],[HARD]*3+[BRUSHED]*3,[cc]*3+[M]*3,np.eye(3),(sg*(bw/2+.012),-.040,-.018),28)
        if k not in('classic','two','four') or s.n in('sovereign','gaplan'):       # paddles behind
            for sg in(-1,1): t=np.linspace(-1,1,14); yy=t*.062+.012; xx=sg*(.108+.018*(1-t**2)+.010*t); w=.017*(1-.45*np.abs(t)**3); P=np.stack([np.stack([xx+w*f,yy,np.full(14,-.050+z)],1) for f,z in((-1,.0),(-.9,.0022),(.9,.0022),(1,0),(1,-.0018),(-1,-.0018))],1); grid(m,P,CARBON if st['strip']=='carbon' else BRUSHED,CF if st['strip']=='carbon' else M,cv=True,flip=sg<0)
        s.parts['wheel']=(m,face(s.tau),s.w)
        # column and stalks
        R=face(s.tau); lathe(s.m,[(.034,-.02),(.040,-.05),(.046,-.10),(.050,-.30)],SOFT,BLK,R@np.diag([1,1,1.]),s.w-R[:,2]*.02,36) if False else tube(s.m,np.stack([s.w-R[:,2]*q for q in(.045,.07,.12,.34)]),np.array([.036,.045,.052,.056]),SOFT,BLK,k=28)
        for sg in(-1,1): b=s.w-R[:,2]*.072; q=np.stack([b+R@np.array([sg*x,.006+yy,z]) for x,yy,z in((.04,0,0),(.09,.004,.004),(.135,.008,.010),(.165,.010,.014))]); tube(s.m,q,np.array([.0075,.0062,.0070,.0055]),HARD,BLK,k=12); rbox(s.m,(.030,.0125,.011),.004,HARD,ANT,R@rot((0,0,1),sg*.06),b+R@np.array([sg*.152,.0092,.0125])); rbox(s.m,(.010,.0012,.0003),.0001,SCREEN,K(.45,.45,.45),R@rot((0,0,1),sg*.06),b+R@np.array([sg*.152,.0092,.0182]))
    def emblem(s,m,c,r):
        """each make has its own small sign"""
        G={'N':[(-1,-1,-1,1),(-1,1,1,-1),(1,-1,1,1)],'I':[(0,-1,0,1),(-.6,1,.6,1),(-.6,-1,.6,-1)],'G':[(.9,.7,.3,1),(.3,1,-.5,1),(-.5,1,-.95,.5),(-.95,.5,-.95,-.5),(-.95,-.5,-.5,-1),(-.5,-1,.9,-1),(.9,-1,.9,0),(.9,0,.15,0)],'A':[(-1,-1,0,1),(0,1,1,-1),(-.55,-.35,.55,-.35)],'K':[(-.8,-1,-.8,1),(-.8,-.05,.9,1),(-.25,.28,.9,-1)],'S':[(.9,.8,-.5,1),(-.5,1,-.9,.5),(-.9,.5,.9,-.45),(.9,-.45,.5,-1),(.5,-1,-.9,-.8)],'T':[(0,-1,0,1),(-1,1,1,1)],'L':[(-.7,1,-.7,-1),(-.7,-1,.9,-1)],'U':[(-.9,1,-.9,-.4),(-.9,-.4,-.4,-1),(-.4,-1,.4,-1),(.4,-1,.9,-.4),(.9,-.4,.9,1)],'E':[(-.7,-1,-.7,1),(-.7,1,.9,1),(-.7,0,.6,0),(-.7,-1,.9,-1)],'O':[(-.9,.5,-.9,-.5),(-.9,-.5,-.4,-1),(-.4,-1,.4,-1),(.4,-1,.9,-.5),(.9,-.5,.9,.5),(.9,.5,.4,1),(.4,1,-.4,1),(-.4,1,-.9,.5)],'R':[(-.8,-1,-.8,1),(-.8,1,.5,1),(.5,1,.85,.55),(.85,.55,.5,.1),(.5,.1,-.8,.1),(.1,.1,.9,-1)],'V':[(-1,1,0,-1),(0,-1,1,1)],'M':[(-1,-1,-1,1),(-1,1,0,-.2),(0,-.2,1,1),(1,1,1,-1)],'H':[(-.8,-1,-.8,1),(.8,-1,.8,1),(-.8,0,.8,0)]}
        L=G.get(s.maker()[0],G['O']); q=r*.62
        for x0,y0,x1,y1 in L: A=np.array([x0*.72,y0])*q; B=np.array([x1*.72,y1])*q; d=B-A; l=np.hypot(*d); an=np.arctan2(d[1],d[0]); rbox(m,(l+r*.13,r*.19,.0016),.0005,CHROME,CHR,rot((0,0,1),an),np.array([*(A+B)/2,0])+np.array(c),seg=2)
    def maker(s):
        import re; t=open('/home/claude/game/scripts/car/car_library.gd').read(); return re.search(r'"%s": \{"name": "[^"]*", "maker": "([^"]*)"'%s.n,t).group(1)
def nd_smooth(c,s):
    from scipy.ndimage import gaussian_filter1d; return gaussian_filter1d(c,s,axis=0,mode='wrap')
