"""Building generators."""
import numpy as np, math
from mesh import *
from shapely.geometry import Polygon,Point,LineString
from shapely import affinity
import mapbox_earcut as earcut
# layers
L=dict(brick_red=0,brick_salmon=1,brick_new=2,brick_white=3,brick_wall=4,stucco=5,concrete=6,concrete_dark=7,travertine=8,granite=9,marble_black=10,clad_ribbed=11,clad_brick=12,tile_dark=13,metal=14,bitumen=15,gravel=16,slab=17,herring=18,pavers=19,cobble=20,grass=21,asphalt=22,plain=23,wood=24,roof_tiles=25,sand=26,rock=27)
W=(1,1,1,1)
def lin(h):  # sRGB hex -> linear rgba
    c=[int(h[i:i+2],16)/255 for i in(0,2,4)]; return tuple([q/12.92 if q<.04045 else ((q+.055)/1.055)**2.4 for q in c]+[1.])
STUCCO=['e8dcc4','e6cfa5','dcb98e','d9a98a','cfd3cc','b9c4bf','e9e6df','d6c3b4','c9b28f','a9b5bd','e2b8a0','efe3cf']
ROOMS_SHOP=[0,1,2,3,4,5,6,7,8]; ROOMS_HOME=[9,10,11,12,13]; ROOMS_OFFICE=[14,15,6]
def fill(P,y,mb,layer,col,uvrot=0.):
    P=np.asarray(P,float); 
    if Polygon(P).exterior.is_ccw is None: return
    I=earcut.triangulate_float64(P,np.array([len(P)],np.uint32)).reshape(-1,3)
    Q=np.column_stack([P[:,0],np.full(len(P),y) if np.isscalar(y) else y,P[:,1]])
    a=P[I[:,1]]-P[I[:,0]]; b=P[I[:,2]]-P[I[:,0]]; cr=a[:,0]*b[:,1]-a[:,1]*b[:,0]
    I=np.where((cr>0)[:,None],I[:,[0,2,1]],I)   # up-facing: x east, z south -> ccw seen from above = negative cross
    mb.tris(Q,I,[0,1,0],P,[layer,0],col)
class Ctx:
    """mesh sinks for a chunk at two lods + collision/shadow lists"""
    def __init__(s): s.arch=[MB(),MB()]; s.gl=[MB(),MB()]; s.rail=MB(); s.sign=MB(); s.shadow=MB(); s.fac=MB(); s.inst=[]
def prism(mb,P,y0,y1,top=True):
    P=np.asarray(P); n=len(P)
    for i in range(n):
        a,b=P[i],P[(i+1)%n]; d=b-a; l=np.hypot(*d); 
        if l<1e-3: continue
        N=[-d[1]/l*-1,0,-d[0]/l*1]; Q=np.array([[[a[0],y0,a[1]],[b[0],y0,b[1]],[b[0],y1,b[1]],[a[0],y1,a[1]]]]); mb.quads(Q,[0,0,1],np.zeros((1,4,2)),[0,0],W)
    if top: fill(P,y1,mb,0,W)
def ccw(P):
    """orient so that walking the ring keeps outside on the right when seen from outside s->right. (x east,z south)"""
    P=np.asarray(P,float); a=np.sum(P[:,0]*np.roll(P[:,1],-1)-np.roll(P[:,0],-1)*P[:,1]); return P[::-1] if a>0 else P
def frames(P,y):
    """list of (Frame, length) for each ring edge, outward facing"""
    P=ccw(P); out=[]
    for i in range(len(P)):
        a,b=P[i],P[(i+1)%len(P)]; l=np.hypot(*(b-a))
        if l<.05: continue
        # seen from outside, s runs a->b or b->a such that S x U = outward
        S=np.array([b[0]-a[0],0,b[1]-a[1]])/l; N=np.cross(S,[0,1,0]); out.append((i,a,b,S,N,l))
    c=Polygon(P); res=[]
    for i,a,b,S,N,l in out:
        m=(a+b)/2; q=Point(m[0]+N[0]*.05,m[1]+N[2]*.05)
        if c.contains(q): a,b=b,a; S=-S
        res.append((Fr([a[0],y,a[1]],S),l,i))
    return res
def window_rows(cx,fr,l,lod,rng,st,y0,nf,fh,col,blank=False,shopbase=True):
    """punched windows on a wall from height y0, nf floors of fh. st: style dict"""
    a=cx.arch[lod]; g=cx.gl[lod]; lay=st['layer']; y1=y0+nf*fh
    n=int(max(1,round((l-2*st['edge'])/st['bay']))) if l>st['bay']*.9 else 0
    if blank or n==0: rect(a,fr,0,l,y0,y1,0,lay,col); return
    bw=(l-2*st['edge'])/n; ww=min(st['ww'],bw*.78); wh=st['wh']; sl=st['sill']; dep=st['dep']
    c=st['edge']+bw*(np.arange(n)+.5); f=np.arange(nf)
    # wall bands
    rect(a,fr,0,l,np.r_[y0,y0+f[:-1]*fh+sl+wh],np.r_[y0+f*fh+sl],0,lay,col) if nf>1 else rect(a,fr,0,l,y0,y0+sl,0,lay,col)
    rect(a,fr,0,l,y0+(nf-1)*fh+sl+wh,y1,0,lay,col)
    e0=np.r_[0,c+ww/2]; e1=np.r_[c-ww/2,l]; F,E=np.meshgrid(f,np.arange(n+1),indexing='ij'); F=F.ravel();E=E.ravel()
    rect(a,fr,e0[E],e1[E],y0+F*fh+sl,y0+F*fh+sl+wh,0,lay,col)
    F,C=np.meshgrid(f,np.arange(n),indexing='ij'); F=F.ravel();C=C.ravel(); s0=c[C]-ww/2; s1=c[C]+ww/2; t0=y0+F*fh+sl; t1=t0+wh
    m=len(s0); seed=rng.random(m); room=rng.choice(st['rooms'],m)
    glass(g,fr,s0,s1,t0,t1,-dep if lod==0 else -.01,ww,wh,seed,st['frame'],room)
    if lod: return
    reveal(a,fr,s0,s1,t0,t1,dep,lay,col)
    tr=st['trim']; tl=st['trimlayer']
    if st.get('sills',True): box(a,fr,s0-.08,s1+.08,t0-.09,t0,0,.09,tl,tr,'FTB')
    k=st.get('head',0)
    if k==1: box(a,fr,s0-.12,s1+.12,t1,t1+.24,0,.05,tl,tr,'FTB')
    elif k==2:  # full surround
        q=.13; box(a,fr,s0-q,s0,t0,t1,0,.045,tl,tr,'FLR'); box(a,fr,s1,s1+q,t0,t1,0,.045,tl,tr,'FLR'); box(a,fr,s0-q,s1+q,t1,t1+.2,0,.07,tl,tr,'FTB'); box(a,fr,s0-q-.05,s1+q+.05,t1+.2,t1+.28,0,.16,tl,tr,'FTB')
    if st.get('balc',0)>0:
        pat=rng.random(n)<st['balc']; idx=pat[C]&(F>=st.get('balc0',0)); b0=s0[idx]-.35; b1=s1[idx]+.35; y=t0[idx]-st['sill']+.02; D=st['bdep']
        if len(b0):
            box(a,fr,b0,b1,y-.16,y,0,D,L['concrete'],st['balcol'],'FTBLR')
            R=cx.rail; rk=st['railk']; rail(R,fr,b0,b1,y,y+1.02,D-.04,rk)
            for q0 in(b0,b1): railside(R,fr,q0,y,y+1.02,0,D-.04,rk)
            box(a,fr,b0,b1,y+1.0,y+1.05,D-.07,D-.02,L['metal'],(.05,.05,.055,1),'FTB')
def rail(mb,fr,s0,s1,t0,t1,d,kind):
    s0,s1,t0,t1,d=A(s0,s1,t0,t1,d); P=np.stack([fr.pt(s0,t0,d),fr.pt(s1,t0,d),fr.pt(s1,t1,d),fr.pt(s0,t1,d)],1); w=s1-s0;h=t1-t0;z=0*w
    mb.quads(P,fr.N,np.stack([np.stack([z,z],-1),np.stack([w,z],-1),np.stack([w,h],-1),np.stack([z,h],-1)],1),[kind,1],W)
def railside(mb,fr,s,t0,t1,d0,d1,kind):
    s,t0,t1,d0,d1=A(s,t0,t1,d0,d1); P=np.stack([fr.pt(s,t0,d0),fr.pt(s,t0,d1),fr.pt(s,t1,d1),fr.pt(s,t1,d0)],1); w=d1-d0;h=t1-t0;z=0*w
    mb.quads(P,-fr.S,np.stack([np.stack([z,z],-1),np.stack([w,z],-1),np.stack([w,h],-1),np.stack([z,h],-1)],1),[kind,1],W)
def cornice(cx,lod,fr,l,y,col,layer,size=1.0,brackets=True):
    a=cx.arch[lod]
    if lod: box(a,fr,-.3*size,l+.3*size,y,y+.6*size,0,.4*size,layer,col,'FTB'); return
    k=size; profile(a,fr,0,l,[(0,y),(.08*k,y+.02),(.08*k,y+.18*k),(.2*k,y+.24*k),(.2*k,y+.34*k),(.42*k,y+.42*k),(.46*k,y+.62*k),(0,y+.66*k)],layer,col)
    if brackets and l>2:
        n=max(2,int(l/.9)); c=np.linspace(.25,l-.25,n); box(a,fr,c-.08,c+.08,y+.02,y+.36*k,0,.3*k,layer,col,'FBLR')
def shopfront(cx,lod,fr,l,y0,h,rng,tint,base,signs):
    """ground floor retail. y0 = level, base = depth below level to reach pavement"""
    a=cx.arch[lod]; g=cx.gl[lod]; pl,pc=tint
    n=max(1,int(round(l/5.2))); bw=l/n; e=np.arange(n)*bw; pw=.45
    rect(a,fr,0,l,-base,.02,0,L['granite'],(.42,.41,.4,1))
    c=np.arange(n+1)*bw; box(a,fr,np.clip(c-pw/2,0,l),np.clip(c+pw/2,0,l),0,h,-.35,.10,pl,pc,'FLR')
    rect(a,fr,0,l,h-.45,h,0,pl,pc)
    if lod==0: profile(a,fr,0,l,[(0,h-.02),(.16,h+.02),(.2,h+.14),(.02,h+.2)],L['concrete'],pc)
    s0=e+pw/2; s1=e+bw-pw/2; sb=h-1.25
    rect(a,fr,s0,s1,0,.42,-.12,L['granite'],(.2,.2,.21,1))
    glass(g,fr,s0,s1,.42,sb,-.18,s1-s0,sb-.42,rng.random(n),rng.choice([60,61,62]),rng.choice(ROOMS_SHOP,n))
    if lod==0: box(a,fr,s0,s1,.36,.42,-.2,-.06,L['granite'],(.3,.3,.3,1),'FT'); reveal(a,fr,s0,s1,.42,sb,.18,pl,pc)
    fc=[lin(x) for x in('1d2226','2b1d18','14302a','5a1713','20304a','d8d2c4','3a3a3c','6b4a1e')][rng.integers(8)]
    box(a,fr,s0,s1,sb,h-.45,-.1,.14,L['plain'],fc,'FTB' if lod==0 else 'F')
    for i in range(n):
        if rng.random()<.82 and signs is not None:
            k=rng.integers(0,64); w=min(s1[i]-s0[i]-.3,4.9); m=(s0[i]+s1[i])/2; hh=w/8
            hh=min(hh,.62); w=hh*8; u0=(k%4)/4; v0=(k//4)/32
            P=fr.pt(np.array([m-w/2,m+w/2,m+w/2,m-w/2]),np.array([sb+.09,sb+.09,sb+.09+hh,sb+.09+hh]),np.full(4,.155))[None]
            cx.sign.quads(P,fr.N,np.array([[[u0+.002,v0+1/32-.0008],[u0+.248,v0+1/32-.0008],[u0+.248,v0+.0008],[u0+.002,v0+.0008]]]),[0,1],W)
        if lod==0 and rng.random()<.42:  # awning
            ac=[lin(x) for x in('8f1d1a','1e4d3a','20355c','b98a2e','d9d4c6','4a4a4a')][rng.integers(6)]; d=1.35; q0,q1=s0[i]+.05,s1[i]-.05; ta,tb=sb+.02,sb-.62
            P=fr.pt(np.array([q0,q1,q1,q0]),np.array([tb,tb,ta,ta]),np.array([d,d,.14,.14]))[None]; nn=fr.N*.45+fr.U*.9
            m2=int(max(4,(q1-q0)/.45)); ss=np.linspace(q0,q1,m2+1)
            for j in range(m2):
                cc=ac if j%2 else lin('e9e4d8'); r=np.array([ss[j],ss[j+1],ss[j+1],ss[j]])
                a.quads(fr.pt(r,np.array([tb,tb,ta,ta]),np.array([d,d,.14,.14]))[None],nn,np.array([[[0,0],[.4,0],[.4,1],[0,1]]]),[L['plain'],0],cc)
                a.quads(fr.pt(r,np.array([tb-.2,tb-.2,tb,tb]),np.full(4,d))[None],fr.N,np.array([[[0,0],[.4,0],[.4,.2],[0,.2]]]),[L['plain'],0],cc)
                a.quads(fr.pt(r[[1,0,3,2]],np.array([tb,tb,ta,ta]),np.array([d,d,.14,.14])-.02)[None],-nn,np.array([[[0,0],[.4,0],[.4,1],[0,1]]]),[L['plain'],0],tuple(np.array(cc)*[.6,.6,.6,1]))
def roof(cx,P,y,rng,parcol,parlay,ph=.9,rich=True):
    P=ccw(P); 
    for lod in(0,1):
        a=cx.arch[lod]; fill(P,y,a,L['bitumen'] if rng.random()<.5 else L['gravel'],(.62,.62,.62,1))
        for fr,l,i in frames(P,y):
            box(a,fr,0,l,0,ph,-.28,0,parlay,parcol,'FK'); box(a,fr,-.04,l+.04,ph,ph+.08,-.34,.06,L['concrete'],(.7,.7,.7,1),'FTBK' if lod==0 else 'FT')
    poly=Polygon(P)
    if not rich or poly.area<60: return
    c=poly.centroid; ang=math.atan2(*(P[1]-P[0])[::-1]); mnr=poly.buffer(-2.2)
    def put(w,d,h,layer,col,tries=12):
        for _ in range(tries):
            if mnr.is_empty: return None
            x0,z0,x1,z1=mnr.bounds; x,z=rng.uniform(x0,x1),rng.uniform(z0,z1)
            if mnr.contains(Point(x,z)):
                S=np.array([math.cos(ang),0,math.sin(ang)]); 
                for lod in(0,1):
                    if lod and h<1.4: continue
                    fr=Fr([x-S[0]*w/2,y,z-S[2]*w/2],S); box(cx.arch[lod],fr,0,w,0,h,-d/2,d/2,layer,col,'FKTLR')
                return x,z,ang
    if poly.area>140: put(3.2,2.8,2.6,parlay,parcol)
    for _ in range(int(min(7,poly.area/70))): put(rng.uniform(1.1,2.4),rng.uniform(.9,1.5),rng.uniform(.8,1.5),L['metal'],(.42,.43,.44,1))
    for _ in range(rng.integers(0,4)): put(.5,.5,rng.uniform(.8,1.6),L['metal'],(.3,.3,.31,1))
STY={}
def style_classic(rng):
    lay=rng.choice([0,1,2,3,4,5,5,5,8]); col=W
    if lay==5: col=lin(STUCCO[rng.integers(len(STUCCO))])
    if lay==3: col=(.9,.88,.84,1)
    tr=[(.78,.75,.69,1),(.85,.84,.8,1),(.5,.48,.45,1)][rng.integers(3)]
    return dict(layer=int(lay),col=col,edge=rng.uniform(.5,1.0),bay=rng.uniform(2.5,3.3),ww=rng.uniform(1.05,1.4),wh=rng.uniform(1.75,2.1),sill=.85,dep=.2,trim=tr,trimlayer=L['concrete'],head=int(rng.choice([1,2,2])),frame=int(rng.choice([10,11,12,13])),rooms=ROOMS_HOME,balc=rng.choice([0,0,.3,.5]),balc0=1,bdep=.9,balcol=tr,railk=0,fh=rng.uniform(3.2,3.6),cornice=rng.uniform(.9,1.5))
def style_modern(rng):
    lay=rng.choice([5,6,11,12,13,8,7]); col=W
    if lay==5: col=lin(['f1efe9','e4e2dc','cfcac0','8d9094','3c4046','d8c7ae'][rng.integers(6)])
    if lay==13: col=(1,1,1,1)
    return dict(layer=int(lay),col=col,edge=rng.uniform(.4,.8),bay=rng.uniform(3.4,4.6),ww=rng.uniform(2.3,3.2),wh=rng.uniform(1.9,2.35),sill=.45,dep=.26,trim=(.6,.6,.6,1),trimlayer=L['metal'],head=0,sills=False,frame=int(rng.choice([20,21,22])),rooms=ROOMS_HOME+[14],balc=rng.choice([.3,.5,.7]),balc0=0,bdep=1.5,balcol=(.8,.8,.79,1),railk=int(rng.choice([1,1,0])),fh=3.1,cornice=0)
def midrise(cx,P,streets,party,rng,lvl,ybase,nf,style,shop=True):
    """P footprint, streets: set of ring edges on street, party: dict edge->height of neighbour"""
    P=ccw(P); st=style; col=st['col']; gh=rng.uniform(4.1,4.7) if shop else 0; fh=st['fh']; H=gh+nf*fh
    bt=(st['layer'],col) if rng.random()<.4 else [(L['marble_black'],W),(L['granite'],(.75,.74,.73,1)),(L['travertine'],W),(L['concrete'],(.55,.55,.55,1)),(L['plain'],lin('20262b')),(L['wood'],(.8,.7,.6,1))][rng.integers(6)]
    for lod in(0,1):
        r2=np.random.default_rng(int(P[0,0]*77+P[0,1]*31)&0xffffff)
        for fr,l,i in frames(P,lvl):
            pt=party.get(i)
            if i in streets:
                if shop: shopfront(cx,lod,fr,l,0,gh,r2,bt,lvl-ybase,True)
                else: rect(cx.arch[lod],fr,0,l,ybase-lvl,0,0,L['granite'],(.5,.5,.5,1))
                window_rows(cx,fr,l,lod,r2,st,gh,nf,fh,col)
                if st['cornice']: 
                    cornice(cx,lod,fr,l,H-.1,st['trim'],st['trimlayer'],st['cornice'])
                    if lod==0: box(cx.arch[0],fr,-.05,l+.05,gh+fh-.12,gh+fh+.06,0,.08,st['trimlayer'],st['trim'],'FTB')
            else:
                if pt is not None:
                    if pt<lvl+H: rect(cx.arch[lod],fr,0,l,max(ybase-lvl,pt-lvl-1),H,0,st['layer'] if st['layer']!=5 else 5,col)
                else:
                    rect(cx.arch[lod],fr,0,l,ybase-lvl,gh,0,st['layer'],col); s2=dict(st); s2['balc']=0; s2['head']=0; s2['bay']=st['bay']*1.25; window_rows(cx,fr,l,lod,r2,s2,gh,nf,fh,col)
    roof(cx,P,lvl+H,rng,col,st['layer'])
    prism(cx.shadow,P,ybase,lvl+H+.9)
    return lvl+H+.9
def curtain(cx,fr,l,t0,t1,cw,ch,seed,style,room,d=0.):
    n=max(1,round(l/cw)); m=max(1,round((t1-t0)/ch))
    for lod in(0,1): glass(cx.gl[lod],fr,0,l,t0,t1,d,l/n,(t1-t0)/m,seed,style,room)
def facadetex(cx,fr,l,t0,t1,k,tile):
    # texture facade: uv in tiles
    P=np.stack([fr.pt(0,t0,0),fr.pt(l,t0,0),fr.pt(l,t1,0),fr.pt(0,t1,0)])[None]; bx=tile[0]/tile[2]; by=tile[1]/tile[3]
    n=max(1,round(l/bx)); m=max(1,round((t1-t0)/by)); u=n/tile[2]; v=m/tile[3]
    cx.fac.quads(P,fr.N,np.array([[[0,0],[u,0],[u,v],[0,v]]]),[k,0],W)
# layer -> (tile w, tile h, bays, floors)
FT={0:(23,21,6,6),1:(23,21,6,6),2:(23,21,6,6),3:(44,42,16,12),4:(38,42,12,12),5:(40,36,16,9),6:(34,42,8,12),7:(36,42,12,12)}
def tower(cx,P,streets,rng,lvl,ybase,hgt,zone='core'):
    P=ccw(P); poly=Polygon(P); ph=rng.uniform(8,17); cen=np.array(poly.centroid.coords[0])
    kind=rng.choice(['glass','glass','glass','tex','tex','fins'])
    pcol=[(L['granite'],(.55,.54,.53,1)),(L['marble_black'],W),(L['travertine'],W),(L['concrete'],(.7,.7,.7,1)),(L['tile_dark'],W)][rng.integers(5)]
    gsty=int(rng.choice([40,41,42,43,44,45])); r=np.random.default_rng(rng.integers(1<<30))
    # podium
    gh=5.6
    for lod in(0,1):
        r2=np.random.default_rng(5)
        a=cx.arch[lod]
        for fr,l,i in frames(P,lvl):
            rect(a,fr,0,l,ybase-lvl,.35,0,L['granite'],(.35,.35,.35,1)); n=max(1,round(l/6.5)); c=np.arange(n+1)*l/n
            box(a,fr,np.clip(c-.35,0,l),np.clip(c+.35,0,l),0,gh,-.6,.12,pcol[0],pcol[1],'FLR'); rect(a,fr,0,l,gh-.7,gh+.5,0,pcol[0],pcol[1])
            glass(cx.gl[lod],fr,c[:-1]+.35,c[1:]-.35,.35,gh-.7,-.5,l/n-.7,gh-1.05,r2.random(n),63,r2.choice([5,6,8,3,0],n))
            if lod==0: reveal(a,fr,c[:-1]+.35,c[1:]-.35,.35,gh-.7,.5,pcol[0],pcol[1])
            m=max(1,round((ph-gh-.5)/4)); glass(cx.gl[lod],fr,0,l,gh+.5,ph-.8,-.02,l/max(1,round(l/3.2)),(ph-gh-1.3)/m,.3,gsty,14); rect(a,fr,0,l,ph-.8,ph,0,pcol[0],pcol[1])
            if lod==0: box(a,fr,-.2,l+.2,ph-.25,ph+.15,0,.35,pcol[0],pcol[1],'FTB')
    roof(cx,P,lvl+ph,rng,pcol[1],pcol[0],.7,False); prism(cx.shadow,P,ybase,lvl+ph+.7)
    # shaft(s)
    k=rng.uniform(.62,.8); Q=np.array(poly.minimum_rotated_rectangle.exterior.coords)[:4]; Q=cen+(Q-Q.mean(0))*k
    if rng.random()<.35:  # chamfer
        c=[]; f=rng.uniform(.12,.22)
        for i in range(4): a_,b_,d_=Q[i-1],Q[i],Q[(i+1)%4]; c+=[b_+(a_-b_)*f,b_+(d_-b_)*f]
        Q=np.array(c)
    Q2=[q for q in Q]; Q=np.array(Q2); y=lvl+ph; left=hgt-ph; tiers=int(rng.choice([1,1,2,3])); fk=int(rng.choice(list(FT)))
    for t in range(tiers):
        h=left if t==tiers-1 else left*rng.uniform(.4,.6); left-=h; h=max(8,round(h/3.8)*3.8)
        for fr,l,i in frames(Q,y):
            if kind=='tex': facadetex(cx,fr,l,0,h,fk,FT[fk])
            else: curtain(cx,fr,l,0,h,1.6 if gsty in(40,43) else 3.0,3.8,float(r.random()),gsty,14)
            if kind=='fins':
                n=max(2,round(l/3.0)); c=np.arange(n+1)*l/n; box(cx.arch[0],fr,c-.09,c+.09,0,h+1.2,0,.55,L['metal'],(.55,.56,.58,1),'FLR')
            elif kind=='glass' and l>6:
                for lod in(0,1): box(cx.arch[lod],fr,np.array([-.02,l-.4]),np.array([.4,l+.02]),0,h+1.4,-.1,.14,L['metal'],(.5,.51,.53,1),'FLR')
        roof(cx,Q,y+h,rng,(.45,.46,.48,1),L['metal'],1.5,t==tiers-1); prism(cx.shadow,Q,y-2,y+h+1.5); y+=h
        c=Q.mean(0); Q=c+(Q-c)*rng.uniform(.7,.86)
    # crown
    if hgt>95:
        q=Q.mean(0)+(Q-Q.mean(0))*.75; h=rng.uniform(5,11)
        for fr,l,i in frames(q,y): 
            for lod in(0,1): rect(cx.arch[lod],fr,0,l,0,h,0,L['clad_ribbed'],(.5,.51,.53,1))
        for lod in(0,1): fill(q,y+h,cx.arch[lod],L['bitumen'],(.6,.6,.6,1))
        prism(cx.shadow,q,y-1,y+h); cx.inst.append(('spire',cen[0],y+h,cen[1],0,rng.uniform(.7,1.6)))
    return y
