"""Courtyard and party walls of the old blocks: the plain boxes behind the street fronts get brick or worn plaster, windows with stone surrounds, copings, chimney stacks, roof huts and pipes."""
import pickle,json,numpy as np,os,shutil,sys
from mesh import *
from scipy.spatial import cKDTree
L=dict(brick_red=0,brick_salmon=1,brick_new=2,brick_white=3,brick_wall=4,stucco=5,concrete=6,concrete_dark=7,travertine=8,granite=9,metal=14,bitumen=15,gravel=16,plain=23,wood=24,roof_tiles=25)
if not os.path.exists('stage2_base.pkl'): shutil.copy('stage2.pkl','stage2_base.pkl')
S=pickle.load(open('stage2_base.pkl','rb')); M=S['M']; G='/home/claude/game/data/'
F=np.array([f[:7] for f in json.load(open('/home/claude/build/fronts_base.json'))]); FM=json.load(open(G+'fronts_meta.json')); fw=np.array([FM[int(k)]['w'] for k in F[:,0]])*F[:,6]; ft=np.array([FM[int(k)]['H'] for k in F[:,0]])+F[:,2]
fc=np.column_stack([F[:,1]+F[:,4]*fw/2,F[:,3]+F[:,5]*fw/2]); ftree=cKDTree(fc)
def hidden(p,y):   # is there a street front standing before this point that is higher than it
    for j in ftree.query_ball_point(p,17.):
        d=p-F[j,[1,3]]; s=d@F[j,4:6]; n=d@np.array([-F[j,5],F[j,4]])
        if -.3<s<fw[j]+.3 and -7.5<n<.5 and ft[j]>y-.2: return True
    return False
def flat(mb,fr,w,d,y,sd):   # a pane lying on the roof
    P=np.stack([fr.pt(0.,y,d/2),fr.pt(w,y,d/2),fr.pt(w,y,-d/2),fr.pt(0.,y,-d/2)])[None]; mb.quads(P,fr.U,np.array([[[0,0],[w,0],[w,d],[0,d]]]),np.array([[w,d]]),np.array([[sd,12/255.,9/255.,.9]]))
key=lambda p:tuple(np.round(p*50).astype(int)); W4=lambda *c:(*c,1.); n_w=n_c=0; ncore=0; tris0=0
STONE=(.62,.60,.56,1); CONC=(.60,.59,.57,1)
for k in [k for k in M if k[0]=='arch0']:
    g=M[k]; i=g['i']; l=np.round(g['w'][i[:,0],0]).astype(int); c0=g['c'][i[:,0],:3]; roof=(l==16)&(np.abs(c0[:,0]-.7)<.01)&(np.abs(c0[:,2]-.7)<.01)
    if not roof.any(): continue
    ri=i[roof]; par={}
    def f_(a):
        while par[a]!=a: a=par[a]
        return a
    ks=[[key(g['p'][q]) for q in t] for t in ri]
    for t in ks:
        for a in t: par.setdefault(a,a)
        for a in t[1:]: par[f_(a)]=f_(t[0])
    comp={}
    for t,q in zip(ks,ri): comp.setdefault(f_(t[0]),[]).append(q)
    # wall quads: four consecutive vertices, top edge on a roof outline
    nq=len(g['p'])//1; vk={a:f_(a) for a in par}
    cand=np.flatnonzero(np.abs(g['n'][:-3,1])<.01); walls={}; done=set()
    byv={}
    tri_first=i[:,0]
    for a in np.unique(i[(np.abs(g['n'][i[:,0],1])<.01)][:,0]):
        if a+3>=len(g['p']) or a in done: continue
        p=g['p'][a:a+4]
        if abs(p[2,1]-p[3,1])>.01 or p[2,1]-p[0,1]<1.: continue
        k2,k3=key(p[2]),key(p[3])
        if k2 in vk and k3 in vk and vk[k2]==vk[k3] and abs(g['u'][a+2,1]-g['u'][a+1,1]-(p[2,1]-p[1,1]))<.05: walls.setdefault(vk[k2],[]).append(a); done.add(a)
    m0,m1,g0,g1=MB(),MB(),MB(),MB()
    for cid,tr in comp.items():
        wl=walls.get(cid,[]); 
        if not wl: continue
        ncore+=1; p0=g['p'][wl[0]]; rng=np.random.default_rng(int(abs(p0[0]*131+p0[2]*977+p0[1]*13)*10)%2**31)
        top=float(g['p'][tr[0][0],1]); T=g['p'][np.array(tr)]; cen=T.mean((0,1)); area=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1).sum()/2
        lay=int(round(float(g['w'][wl[0],0]))); col=g['c'][wl[0],:3].copy()
        if lay==5:   # worn plaster instead of one flat bright colour; every second house shows its bricks
            if rng.random()<.5: lay=int(rng.choice([4,1,0,3],p=[.4,.3,.2,.1])); col=np.array([.92,.90,.88])*rng.uniform(.8,1.)
            else: gr=col.mean(); col=(col*.62+gr*.38)*rng.uniform(.66,.86)
        style=int(rng.choice([10,11,12],p=[.6,.15,.25])); fh=float(rng.uniform(3.15,3.5)); ww=float(rng.uniform(.95,1.25)); wh=float(rng.uniform(1.45,1.8)); lay_s=int(rng.choice([8,6,9],p=[.5,.3,.2])); cs_=np.array(STONE[:3])*rng.uniform(.8,1.1)
        for a in wl:
            p=g['p'][a:a+4]; u=g['u'][a:a+4]; t0,t1=float(u[0,1]),float(u[2,1]); le=float(np.linalg.norm(p[1]-p[0])); O=p[0]-np.array([0,t0,0]); fr=Fr(O,p[1]-p[0])
            if fr.N@g['n'][a]<0: continue
            for gg,vv in((g,a),):
                gg['w'][vv:vv+4,0]=lay; gg['c'][vv:vv+4,:3]=col
            if le<.6: continue
            c4=(*col,.95); s4=(*cs_,.95)
            # coping along the roof edge: a low parapet with an overhanging stone
            for mb in(m0,m1): box(mb,fr,0,le,t1-.02,t1+.55,-.28,0.,lay,c4,'FK')
            box(m0,fr,-.05,le+.05,t1+.55,t1+.66,-.34,.07,lay_s,s4,'FKTB'); box(m1,fr,0,le,t1+.55,t1+.66,-.34,.05,lay_s,s4,'FT')
            # string course at the lowest visible floor
            if le<3.2: continue
            blank=rng.random()<.22; nc=max(1,int(le/rng.uniform(2.9,3.9))); xc=(np.arange(nc)+.5)*le/nc; fl=np.arange(t1-.55-wh,t0-.5,-fh); X=[];Y=[]
            for x in xc:
                if rng.random()<(.75 if blank else .10): continue
                for y in fl:
                    q=O+fr.S*x
                    if rng.random()<.05 or hidden(q[[0,2]],O[1]+y+wh): continue
                    X.append(x);Y.append(y)
            X=np.array(X);Y=np.array(Y); n_w+=len(X)
            if len(X):
                h=ww/2; sd=rng.random(len(X)); rm=rng.choice([9,10,11,12,13],len(X)); glass(g0,fr,X-h,X+h,Y,Y+wh,.015,ww,wh,sd,style,rm,.9); glass(g1,fr,X-h,X+h,Y,Y+wh,.03,ww,wh,sd,style,rm,.9)
                box(m0,fr,X-h-.16,X+h+.16,Y-.12,Y,0,.16,lay_s,s4,'FTBLR'); box(m0,fr,X-h-.12,X+h+.12,Y+wh,Y+wh+.18,0,.10,lay_s,s4,'FB'); box(m0,fr,X-h-.12,X-h,Y,Y+wh,0,.09,lay_s,s4,'FR'); box(m0,fr,X+h,X+h+.12,Y,Y+wh,0,.09,lay_s,s4,'FL')
            # rainwater pipe with its hopper, chimney breast on the blank walls
            if le>7:
                x=float(rng.choice([.35,le-.35])); box(m0,fr,x-.055,x+.055,t0,t1-.35,.03,.14,L['metal'],(.42,.43,.44,.9),'FLR'); box(m0,fr,x-.14,x+.14,t1-.35,t1-.05,.0,.24,L['metal'],(.42,.43,.44,.9),'FLRB')
            if (blank and le>4) or (le>9 and rng.random()<.35):
                x=float(rng.uniform(1.6,le-1.6)); w=float(rng.uniform(.6,1.1)); hh=float(rng.uniform(1.6,2.6)); bl=lay if lay in(0,1,2,3,4) else int(rng.choice([0,4])); bc=(.88,.86,.84,.95)
                for mb in(m0,m1): box(mb,fr,x-w,x+w,t1+.0,t1+hh,-.62,.0 if not blank else .22,bl,bc,'FKLRT')
                if blank: box(m0,fr,x-w,x+w,t0,t1,0,.22,bl,bc,'FLR')
                box(m0,fr,x-w-.07,x+w+.07,t1+hh-.22,t1+hh,-.69,.07 if not blank else .29,lay_s,s4,'FKLRTB'); n_c+=1
                for q in np.linspace(x-w+.28,x+w-.28,max(2,int(w*2/.5))): box(m0,fr,q-.12,q+.12,t1+hh,t1+hh+.42,-.43,-.19,L['roof_tiles'],(.80,.46,.32,.95),'FKLRT')
        # things standing on the flat roof
        if area>70:
            P2=T.reshape(-1,3)[:,[0,2]]; w0=max(wl,key=lambda a:np.linalg.norm(g['p'][a+1]-g['p'][a])); s=g['p'][w0+1]-g['p'][w0]; s/=np.linalg.norm(s); tri2=T[:,:,[0,2]]
            def inside(q):
                for t in tri2:
                    d=[(t[(j+1)%3,0]-t[j,0])*(q[1]-t[j,1])-(t[(j+1)%3,1]-t[j,1])*(q[0]-t[j,0]) for j in range(3)]
                    if min(d)>=0 or max(d)<=0: return True
                return False
            used=[]
            for w,d,h,kind in((3.0,4.6,2.5,'hut'),(1.9,1.1,1.25,'ac'),(1.2,1.6,.5,'sky'),(1.9,1.1,1.25,'ac'),(1.2,1.6,.5,'sky'),(1.2,1.6,.5,'sky')):
                if kind!='hut' and rng.random()<.35: continue
                for _ in range(14):
                    j=int(rng.integers(len(tri2))); r=rng.random(3)**1.; r/=r.sum(); q=(tri2[j]*r[:,None]).sum(0); e=np.cross(s,[0,1,0])[[0,2]]; s2=s[[0,2]]
                    if any(np.hypot(*(q-u[0]))<(u[1]+max(w,d))*.62+.5 for u in used): continue
                    if all(inside(q+s2*a*(w/2+.9)+e*b*(d/2+.9)) for a in(-1,1) for b in(-1,1)): break
                else: continue
                used.append((q,max(w,d))); fr=Fr(np.array([q[0],top,q[1]])-s*w/2,s); a4={'hut':(lay if lay!=5 else 5,(*col,.95)),'ac':(L['metal'],(.74,.75,.75,.9)),'sky':(L['metal'],(.35,.36,.37,.9))}[kind]
                for mb in((m0,m1) if kind=='hut' else (m0,)): box(mb,fr,0,w,0,h,-d/2,d/2,a4[0],a4[1],'FKLRT')
                if kind=='hut': box(m0,fr,-.12,w+.12,h,h+.14,-d/2-.12,d/2+.12,lay_s,s4,'FKLRTB'); box(m0,fr,w*.5-.48,w*.5+.48,0,2.05,d/2,d/2+.05,L['wood'],(.42,.40,.36,.9),'FLRT')
                if kind=='ac': box(m0,fr,.12,w-.12,.15,h-.15,d/2,d/2+.02,L['metal'],(.16,.17,.18,.8),'FLRT'); box(m0,fr,.3,w-.3,h,h+.10,-d*.3,d*.3,L['metal'],(.22,.23,.24,.8),'FKLRT')
                if kind=='sky':
                    sd_=rng.random()
                    for gb in(g0,g1): flat(gb,fr,w,d,h+.01,sd_)
    for nm,mb in(('arch0',m0),('arch1',m1),('glass0',g0),('glass1',g1)):
        a=mb.get(); kk=(nm,k[1])
        if a is None: continue
        tris0+=len(a['i']) if nm[-1]=='0' else 0
        if kk not in M: M[kk]=a; continue
        b=M[kk]; o=len(b['p']); 
        for q in 'pnuwc': b[q]=np.concatenate([b[q],a[q]])
        b['i']=np.concatenate([b['i'],a['i']+o])
    # far model: same wall colours as near
    if ('arch1',k[1]) in M:
        b=M[('arch1',k[1])]; t=cKDTree(b['p']) if len(b['p']) else None
        for cid,wl in walls.items():
            for a in wl:
                j=[q for q in t.query_ball_point(g['p'][a],.03) if q+3<len(b['p']) and np.abs(b['p'][q:q+4]-g['p'][a:a+4]).max()<.05]
                for q in j: b['w'][q:q+4,0]=g['w'][a,0]; b['c'][q:q+4,:3]=g['c'][a,:3]
# a rock face behind the crack in the hill beside the west portal
z=np.array([-907,-901,-895,-889,-883,-877,-871,-865.]); t=np.array([86,91,98,102,107,108,111,107.]); k=[k for k in M if k[0]=='terrain' and np.any(np.abs(M[k]['p']-np.array([-224.8,90,-885.8])).max(1)<14)][0]; g=M[k]; P=np.stack([np.stack([np.full(7,-212.),np.full(7,58.),z[:-1]],1),np.stack([np.full(7,-212.),np.full(7,58.),z[1:]],1),np.stack([np.full(7,-212.),t[1:],z[1:]],1),np.stack([np.full(7,-212.),t[:-1],z[:-1]],1)],1); a=MB(); a.quads(P,np.array([-1.,0,0]),P[:,:,[2,1]],(0,0),(1,0,0,1)); a=a.get()
if np.cross(a['p'][a['i'][0,1]]-a['p'][a['i'][0,0]],a['p'][a['i'][0,2]]-a['p'][a['i'][0,0]])[0]>0: a['i']=a['i'][:,::-1]
o=len(g['p'])
for q in 'pnuwc': g[q]=np.concatenate([g[q],a[q].astype(g[q].dtype)])
g['i']=np.concatenate([g['i'],a['i']+o]); print('plug in',k)
pickle.dump(S,open('stage2.pkl','wb')); print('cores',ncore,'windows',n_w,'chimneys',n_c,'near tris',tris0)
