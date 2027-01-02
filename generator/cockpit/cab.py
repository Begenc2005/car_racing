import numpy as np
from scipy import ndimage as nd
from skimage import measure
from kit import *
from cfg import *
import shell as SH, json
STEER={k:json.load(open('/home/claude/game/data/hero/%s.json'%k)).get('steer') for k in C}
class Cab:
    def __init__(s,n):
        s.n=n; s.c=C[n]; s.st=S[s.c['style']]; s.sh=SH.Shell(n); z=s.z=s.sh.z; th=s.th=SH.TH; s.ax=s.sh.ax; r=s.sh.r; s.r=r=np.where(np.abs(r-r[:,::-1])<.03,(r+r[:,::-1])/2,np.minimum(r,r[:,::-1])); k=np.minimum(s.sh.mask,s.sh.mask[:,::-1])
        for (a,b,w) in RIBS.get(n,[]):
            Z,A=np.meshgrid(z,np.degrees(th),indexing='ij')
            for m in(0,1):
                q=[(a[0],180-a[1]),(b[0],180-b[1])] if m else [a,b]; R=r; x0,y0,x1,y1=q[0][0],np.radians(q[0][1]),q[1][0],np.radians(q[1][1]); AA=np.radians(A); rr=.62; dx,dy=x1-x0,(y1-y0)*rr; t=np.clip(((Z-x0)*dx+(AA-y0)*rr*dy)/(dx*dx+dy*dy),0,1); d=np.hypot(Z-x0-t*dx,(AA-y0)*rr-t*dy); k=np.minimum(k,sm(w/2-.008,w/2+.008,d))
        if n in ROOF: zz=RIBS[n][1][0][0]; Z,A=np.meshgrid(z,np.degrees(th),indexing='ij'); ra=RIBS[n][1][0][1]; k=np.where((Z>zz)&(A>ra)&(A<180-ra),0,k)
        s.k=k; win=k>.5; s.win=win; samp=(SH.DZ,float(np.diff(th[:2])[0])*.68); s.dist=nd.gaussian_filter(nd.distance_transform_edt(~win,sampling=samp),1.3)
        # lower edge of the side windows
        half=np.degrees(th); lo=np.full(len(z),np.nan)
        for i in range(len(z)):
            j=np.where(win[i]&(half>-8)&(half<70))[0]
            if len(j): lo[i]=s.ax+r[i,j[0]]*np.sin(th[j[0]])
        g=~np.isnan(lo); cap=s.cap=s.c.get('cap'); s.half=half
        if cap: s.front_cap()
        side=np.interp(z,z[g],lo[g]); s.belt=nd.gaussian_filter1d(nd.median_filter(side,31),8)
        # below the sill the door is a plain wall, whatever the sheet metal outside does
        xb=np.zeros(len(z)); ri=np.where(half<=80)[0]; fl=max(s.c['eye'][1]-1.03,.15)
        for i in range(len(z)): y=np.maximum.accumulate(s.ax+np.sin(th[ri])*r[i,ri]+np.arange(len(ri))*1e-6); tb=np.interp(s.belt[i],y,th[ri]); xb[i]=np.cos(tb)*np.interp(tb,th[ri],r[i,ri])
        xb=nd.gaussian_filter1d(nd.median_filter(xb,31),9); s.xb=xb
        for i in range(len(z)):
            y=s.ax+np.sin(th[ri])*r[i,ri]; tb=np.arctan2(s.belt[i]-s.ax,xb[i]); q=ri[th[ri]<tb]; yy=s.ax+np.tan(th[q])*xb[i]; x=xb[i]+.02*sm(0,.25,s.belt[i]-yy); v=x/np.cos(th[q]); g2=(s.ax-fl)/np.maximum(-np.sin(th[q]),1e-3); v=np.where(th[q]<0,np.minimum(v,g2),v); r[i,q]=v; r[i,len(half)-1-q]=v
        s.r=r
        e=s.e=np.array(s.c['eye'],float); m=s.sh.z; i90=np.argmin(np.abs(half-90)); c=np.where(win[:,i90])[0]; s.half=half
        if not cap: s.zb=z[c[0]]; s.yb=s.ax+r[c[0],i90]
        t=STEER[n]; s.w=np.array([e[0],e[1]-.335,e[2]-.475]); s.tau=np.radians({'truck':26,'ev_off':28}.get(s.c['style'],20)); s.w[0]=e[0]
        s.m=Mesh(); s.parts={}
        s.tab()
    def front_cap(s):
        """an upright windscreen: seen from the front instead of from the axis"""
        x=s.cx=np.arange(-.98,.981,.01); y=s.cy=np.arange(s.ax-.35,s.ax+.80,.01); X,Y=np.meshgrid(x,y,indexing='ij'); o=np.stack([X,Y,0*X-3.2],-1).reshape(-1,3); t,i=s.sh.R.cast(o,np.broadcast_to(np.array([0,0,1.],'f4'),o.shape),1.6); keep=~np.isin(s.sh.M,('mirror','plate')); G=s.sh.g[keep]; t=t.reshape(X.shape); i=i.reshape(X.shape); z=-3.2+np.where(i>=0,t,1.3); z=nd.grey_opening(z,size=(3,3)); m=nd.grey_closing(z,size=(25,25)); o2=np.stack([X,Y,m-.012],-1).reshape(-1,3); t2,i2=s.sh.R.cast(o2,np.broadcast_to(np.array([0,0,1.],'f4'),o.shape),.6); t2=t2.reshape(X.shape); i2=i2.reshape(X.shape); pr=(m-z)>.02; z=np.where(pr&(i2>=0),m-.012+t2,z); gl=np.where(pr&(i2>=0),G[np.maximum(i2,0)],(i>=0)&G[np.maximum(i,0)]); z=nd.gaussian_filter(nd.median_filter(z,9),2); z=(z+z[::-1])/2; gl=nd.binary_opening(nd.binary_closing(gl,np.ones((3,3))),np.ones((5,5))); lab,q=nd.label(~gl); sz=nd.sum(~gl,lab,range(1,q+1))
        for j in range(q):
            if sz[j]<500: gl[lab==j+1]=True
        k=nd.gaussian_filter(gl.astype(float),2.5); k=np.minimum(k,k[::-1]); s.cz=z; s.ck=k; c=len(x)//2; w=np.where(k[c]>.5)[0]; s.yb=y[w[0]]; s.zb=float(z[c,w[0]]); s.cyt=y[w[-1]]; print('cap',s.yb,s.zb,s.cyt)
    def rr(s,z,a,what=None):
        """outer skin (or any map) at station z and angle a in degrees"""
        q=s.r if what is None else what; z,a=np.broadcast_arrays(z,a); sh=z.shape; z,a=np.atleast_1d(z,a); return nd.map_coordinates(q,[(z-s.z[0])/SH.DZ,(a-s.half[0])/(s.half[1]-s.half[0])],order=1,mode='nearest').reshape(sh)
    def tab(s):
        # half width of the room at a height
        s.ys=np.arange(s.ax-.62,s.ax+.62,.02); W=np.zeros((len(s.z),len(s.ys)))
        for i in range(len(s.z)):
            a=s.half<=90; x=np.cos(s.th[a])*s.r[i,a]; y=s.ax+np.sin(s.th[a])*s.r[i,a]; o=np.argsort(y); W[i]=np.interp(s.ys,y[o],x[o])
        s.W=nd.gaussian_filter(W,(3,1))
    def hw(s,z,y): z,y=np.broadcast_arrays(z,y); sh=z.shape; z,y=np.atleast_1d(z,y); return nd.map_coordinates(s.W,[(z-s.z[0])/SH.DZ,(y-s.ys[0])/.02],order=1,mode='nearest').reshape(sh)
    def onshell(s,z,a,off):
        r=s.rr(z,a)-off; A=np.radians(a); return np.stack([np.cos(A)*r,s.ax+np.sin(A)*r,np.broadcast_to(z,np.shape(r))],-1)
    # ------------------------------------------------------------------ roof, pillars, doors
    def shell(s):
        st=s.st; z=np.arange(s.z[0],s.z[-1],.0105); blt=np.interp(z,s.z,s.belt); hs=np.unique(np.r_[np.arange(0,.06,.006),[.060,.064,.070,.1495,.1545,.157,.1605,.1835,.187,.190,.269,.272,.276,.292,.345,.350,.354,.365],np.arange(.08,.15,.014),np.arange(.20,.27,.014),np.arange(.30,.345,.011),np.arange(.38,.95,.03)]); ab=s.ang2(z,blt); lowA=np.stack([s.ang2(z,blt-q) for q in hs[1:][::-1]],1); u=np.linspace(0,1,86)**1.12; upA=ab[:,None]+(90-ab)[:,None]*u[None]; R_=np.concatenate([lowA,upA],1); A=np.concatenate([R_,180-R_[:,-2::-1]],1); Z=np.broadcast_to(z[:,None],A.shape).copy(); d=s.rr(Z,A,s.dist); r=s.rr(Z,A); h1=np.concatenate([np.broadcast_to(hs[1:][::-1],lowA.shape),np.full(upA.shape,-1.)],1); h1[:,lowA.shape[1]]=0.; h=np.concatenate([h1,h1[:,-2::-1]],1); belt=blt[:,None]; low=h>0; ez=s.e[2]
        trim=.003+.039*(1-np.exp(-np.maximum(d-.003,0)/.017))+.014*sm(.05,.12,d)            # pillars and roof lining
        # door section: cap, leather field, strip, inlay, arm rest, pocket
        zf=sm(ez-.72,ez-.62,z)[:,None]*(1-sm(ez+.22,ez+.30,z))[:,None]; hp=np.interp(h,[0,.012,.035,.060,.065,.070,.150,.1545,.157,.160,.182,.1845,.187,.190,.270,.275,.292,.345,.365,.46,.475,.56,.62,.9],[.010,.050,.078,.086,.082,.084,.078,.076,.073,.083,.083,.073,.076,.074,.070,.078,.128,.128,.075,.070,.095,.100,.080,.07]); nf=np.interp(h,[0,.012,.035,.060,.9],[.010,.050,.078,.086,.086]); door=nf+(hp-nf)*zf; off=np.where(low,door,trim); 
        P=np.stack([np.cos(np.radians(A))*(r-off),s.ax+np.sin(np.radians(A))*(r-off),Z],-1)
        mat=np.where(low,LEATHER,CLOTH).astype(float); col=np.zeros(P.shape); col[:]=np.array(st['low']); roof=(A>38)&(A<142); cl=np.array(GRY) if np.mean(st['low'])<.1 else np.array(LGT); col[~low]=cl if st['seatk']!='bucket' else np.array(K(.050,.051,.054)); mat[(~low)&(~roof)]=SOFT
        def band(a_,b_,m_,c_): q=low&(h>=a_)&(h<b_)&(zf>.5); mat[q]=m_; col[q]=np.array(c_)
        col[low&(h<.064)]=np.array(st['top']); band(.157,.187,s.smat()[0],s.smat()[1]); band(.187,.272,SUEDE,st['ins']); band(.272,.35,LEATHER,st['top']); band(.35,2,SOFT,BLK)
        k=s.rr(Z,A,s.k); s.iso(s.m,P,mat,col,.5-k)
        s.Pdoor=(Z,A,h,P,zf)
        if s.cap:
            X,Y=np.meshgrid(s.cx,s.cy,indexing='ij'); dd=nd.gaussian_filter(nd.distance_transform_edt(s.ck<.5)*.01,1.3); off2=.003+.045*(1-np.exp(-np.maximum(dd-.003,0)/.02)); Pc=np.stack([X,Y,s.cz+off2],-1); ang=np.degrees(np.arctan2(Y-s.ax,X)); ang=np.where(ang<-90,ang+360,ang); lim=s.rr(np.full(X.shape,s.z[2]),ang)-.02-np.hypot(X,Y-s.ax); M2=Mesh(); s.iso(M2,Pc[::-1],np.full(X.shape,float(SOFT)),np.broadcast_to(np.array(K(.050,.051,.054)),X.shape+(3,)).copy(),np.minimum(.5-s.ck,lim*12)[::-1]); s.m.join(M2)
            for c in measure.find_contours(s.ck,.5):
                if len(c)>60: q=np.stack([s.cx[0]+c[:,0]*.01,s.cy[0]+c[:,1]*.01,nd.map_coordinates(s.cz,c.T,order=1)+.006],1); q=nd.gaussian_filter1d(q[:-1],3.,axis=0,mode='wrap')[::2]; tube(s.m,q,.0085,RUBBER,BLK,k=7,closed=True,caps=False)
        # seams on the doors
        for sg in(0,1):
            for hh in (.072,.148,.262):
                zz=np.arange(ez-.58,ez+.20,.01); aa=s.ang(zz,np.interp(zz,s.z,s.belt)-hh); of=float(np.interp(hh,[.06,.065,.07,.15,.155,.19,.262],[.086,.082,.084,.078,.076,.074,.0705])); p=s.onshell(zz,aa,of); nn=np.stack([-np.cos(np.radians(aa)),-np.sin(np.radians(aa)),0*aa],1)
                if sg: p[:,0]*=-1; nn[:,0]*=-1
                stitch(s.m,p,nn,st['thr'])
        # rubber lip round every window
        for c in measure.find_contours(s.k,.5):
            if len(c)<40: continue
            zz=s.z[0]+c[:,0]*SH.DZ; aa=s.half[0]+c[:,1]*(s.half[1]-s.half[0]); cl=np.hypot(*(c[0]-c[-1]))<2; rr=s.rr(zz,aa); q=np.stack([np.cos(np.radians(aa))*(rr-.006),s.ax+np.sin(np.radians(aa))*(rr-.006),zz],1); q=nd.gaussian_filter1d(q[:-1] if cl else q,5.,axis=0,mode='wrap' if cl else 'nearest')[::2]; tube(s.m,q,.0075,RUBBER,BLK,k=7,closed=cl,caps=False)
        # the end behind the seats
        zc=s.z[-1]-.02; aa=np.linspace(-62,242,120); R=s.rr(zc,aa)-.03; y=s.ax+np.sin(np.radians(aa))*R; x=np.cos(np.radians(aa))*R; top=min(s.e[1]-.16,np.interp(zc,s.z,s.belt)+.03); y=np.minimum(y,top+.02*np.cos(x*3)); P=np.stack([np.stack([x*f,s.ax-.2+(y-s.ax+.2)*f,np.full_like(x,zc-.05*(1-f))],-1) for f in(1,.97,.9,.5,0)]); grid(s.m,P,CARPET,ANT,flip=False)
        yf=s.floor(); xx=np.linspace(-1,1,40); zz=np.linspace(s.zb-.15,zc,30); X=np.stack([s.hw(q,max(yf+.08,s.ys[2]))*xx for q in zz]); P=np.stack([X,np.full_like(X,yf),np.broadcast_to(zz[:,None],X.shape)],-1); grid(s.m,P,CARPET,BLK,flip=False)
    def ang2(s,z,y):
        """the same for many places at once"""
        a=(s.half<=78)&(s.half>=-62); o=np.zeros(len(z)); Y=s.ax+np.sin(s.th[a])*s.r[:,a]; Y=np.maximum.accumulate(Y+np.arange(a.sum())*1e-6,axis=1); i=np.clip((z-s.z[0])/SH.DZ,0,len(s.z)-1.001); k=i.astype(int); f=i-k
        for j in range(len(z)): o[j]=np.interp(y[j],Y[k[j]],s.half[a])*(1-f[j])+np.interp(y[j],Y[min(k[j]+1,len(s.z)-1)],s.half[a])*f[j]
        return o
    def floor(s): return max(s.e[1]-1.0,.17)
    def ang(s,z,y):
        """angle at which the right side of the room has height y"""
        out=[]
        for q,h in zip(np.atleast_1d(z),np.broadcast_to(y,np.shape(np.atleast_1d(z)))): i=int(np.clip((q-s.z[0])/SH.DZ,0,len(s.z)-1)); a=s.half<=80; out.append(np.interp(h,s.ax+np.sin(s.th[a])*s.r[i,a],s.half[a]))
        return np.array(out)
    def iso(s,m,P,mat,col,f):
        """keeps the part of a net where f>0, cut cleanly along the line"""
        a,b=P.shape[:2]; t=grid_tris(a,b); p=P.reshape(-1,3); n=tri_normals(p,t); f=f.ravel(); mt=mat.ravel(); cl=col.reshape(-1,3); q=f[t]>0; full=t[q.all(1)]; part=t[q.any(1)&~q.all(1)]; V=[p];Nn=[n];M=[mt];Cc=[cl];o=len(p);T=[full]
        for rl in range(3):
            tt=np.roll(part,-rl,1); qq=f[tt]>0
            for one in(True,False):
                sel=tt[(qq[:,0]==one)&(qq[:,1]!=one)&(qq[:,2]!=one)]
                if not len(sel): continue
                A,B,D=sel.T; u=f[A]/(f[A]-f[B]); w=f[A]/(f[A]-f[D]); ab=p[A]+(p[B]-p[A])*u[:,None]; ad=p[A]+(p[D]-p[A])*w[:,None]; k=len(sel); V+=[ab,ad]; Nn+=[n[A]+(n[B]-n[A])*u[:,None],n[A]+(n[D]-n[A])*w[:,None]]; M+=[mt[A],mt[A]] if one else [mt[B],mt[D]]; Cc+=[cl[A],cl[A]] if one else [cl[B],cl[D]]; i=np.arange(k)
                if one: T.append(np.stack([A,o+i,o+k+i],1))
                else: T+= [np.stack([o+i,B,D],1),np.stack([o+i,D,o+k+i],1)]
                o+=2*k
        m.add(np.concatenate(V),np.concatenate(Nn),np.concatenate(T),np.concatenate(M),np.concatenate(Cc))
    def smat(s): return {'carbon':(CARBON,CF),'brushed':(BRUSHED,SIL),'wood':(WOOD,K(.16,.072,.030)),'gloss':(GLOSS,BLK)}[s.st['strip']]
    def metal(s): return s.st.get('metal',SIL)
