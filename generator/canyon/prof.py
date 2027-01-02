# vertical profile: follow the ground, limited grades and crest radii, equal heights at the nodes; then decide what is bridge, tunnel, cut or fill; banking
import numpy as np,pickle
from scipy.sparse import diags,csc_matrix
from scipy.sparse.linalg import spsolve
from shape import D,GM,HW,VC,HS,H,ter,curv
from scipy.ndimage import gaussian_filter1d,label
from net import SP
d=pickle.load(open('out/xy.pkl','rb')); X,N,ENDS,CL=d['X'],d['N'],d['ENDS'],d['CL']; DS=3.0
HM=ter(np.zeros((1,2)))
PIN=('P0',)
zn={k:max(float(ter(v[None])[0]),3.2) for k,v in N.items()}
lake=np.array
LOW=dict(b0=11.,tb=11.)
zn['P0']=28.
def solve(n,zn,it=40):
    x=X[n]; p=x['p']; m=len(p); c=x['c']; g=np.maximum(ter(p),2.6); a=np.gradient(p,axis=0); nn=np.stack([a[:,1],-a[:,0]],1)/np.linalg.norm(a,axis=1)[:,None]; w=np.full(m,1.); w[x['f']>0]=.003
    if c=='B' or n in('b0','tb','s1b','d1b','n1a','x1a'): s=np.linspace(0,1,m); g=zn[ENDS[n][0]]*(1-s)+zn[ENDS[n][1]]*s; g=np.maximum(g,LOW.get(n,-9)); w[:]=.05
    if n in SP: v=SP[n]; s=np.r_[0,np.cumsum(np.hypot(*np.diff(v[:,:2],axis=0).T))]; g=.5*g+.5*np.interp(np.linspace(0,1,m),s/s[-1],v[:,2])
    k=8; e0,e1=ENDS[n]; g=g.copy(); g[:k]=zn[e0]; g[m-k:]=zn[e1]; w[:k]=1e4; w[m-k:]=1e4; lam=np.full(m-2,{'B':4e5,'K':2500,'F':1800,'M':300,'G':200,'T':110,'L':2500,'S':60,'R':3e5}[c]); mu=np.zeros(m-1); t=np.zeros(m-1); D1=diags([-1.,1.],[0,1],shape=(m-1,m)); G=GM[c]*DS; D2=D(m,2)
    for i in range(it):
        A=diags(w)+D2.T@diags(lam)@D2+D1.T@diags(mu)@D1; z=spsolve(csc_matrix(A),w*g+D1.T@(mu*t)); s=np.diff(z); bad=np.abs(s)>G*1.01; r=np.abs(np.diff(z,2))/DS**2; b2=r>1/VC[c]*1.05
        if not bad.any() and not b2.any(): break
        mu=np.where(bad,np.minimum(np.maximum(mu*2,3.),3e5),mu); t=np.where(bad,np.sign(s)*G*.97,t); lam=np.where(b2,np.minimum(lam*1.5,3e8),lam)
    return z,g,bad.sum(),b2.sum()
Z={}
for rnd in range(3):
    acc={k:[] for k in N}
    for n in X:
        z,g,b,b2=solve(n,zn); Z[n]=z
        if rnd<2: # what the road would like at its ends, without the pin
            for e,i in ((ENDS[n][0],14),(ENDS[n][1],len(z)-15)): acc[e].append(float(g[i]))
        else: s=np.abs(np.diff(z))/DS; print(n,CL[n],'z %.0f..%.0f'%(z.min(),z.max()),'grade max %.1f%%'%(100*s.max()),'bad',b,b2,'cut/fill p95 %.1f/%.1f max %.0f/%.0f'%tuple(np.r_[np.percentile(g-z,[95]),np.percentile(z-g,[95]),(g-z).max(),(z-g).max()]))
    if rnd<2:
        for k in zn:
            if k in PIN: continue
            zn[k]=max(.5*zn[k]+.5*np.mean(acc[k]),3.2)
for n in X:
    x=X[n]; p=x['p']; z=Z[n]; g=ter(p,H); m=len(p); st=np.zeros(m,int); st[z>g+6.5]=2; st[z<g-9.5]=1; st[(g<1.2)&(z>2.5)]=2
    for v,mn,gap in ((2,12,8),(1,16,10)): # drop short ones, close small gaps
        q=st==v; l,k=label(~q); 
        for i in range(1,k+1):
            r=np.where(l==i)[0]
            if len(r)<gap and r[0]>0 and r[-1]<m-1: st[r]=v
        q=st==v; l,k=label(q)
        for i in range(1,k+1):
            r=np.where(l==i)[0]
            if len(r)<mn: st[r]=0
    # a bridge is a little longer than the hole
    q=st==2; st[np.convolve(q,np.ones(5),'same')>0]=np.where(st[np.convolve(q,np.ones(5),'same')>0]==1,1,2)
    st[:10]=0; st[-10:]=0
    if x['c']=='B': st[14:-14]=np.where(z[14:-14]>g[14:-14]+5,2,st[14:-14])
    k=curv(p); k[:4]=0;k[-4:]=0; k=gaussian_filter1d(k,3); vd=dict(B=38,K=27,F=25,M=15,G=15,T=11,L=25,S=10,R=30)[x['c']]; bk=np.clip(np.abs(k)*vd*vd/9.81*.45,0,dict(B=.045,K=.06,F=.06,M=.065,G=.05,T=.04,L=.05,S=.03,R=.0)[x['c']])*np.sign(k); bk=gaussian_filter1d(bk,8); f=np.minimum(1,np.minimum(np.arange(m),np.arange(m)[::-1])/16.); bk*=f*f*(3-2*f)
    x.update(z=z,st=st,k=k,bank=bk,hw=HW[x['c']]); 
    for v,nm in((2,'bridge'),(1,'tunnel')):
        l,c=label(st==v)
        for i in range(1,c+1): r=np.where(l==i)[0]; print('  ',n,nm,'%d m'%(len(r)*3),'height %.0f'%np.abs(z[r]-g[r]).max(),'at %.0f %.0f'%tuple(p[r[len(r)//2]]))
pickle.dump(dict(X=X,N=N,ENDS=ENDS,CL=CL,zn=zn),open('out/roads.pkl','wb')); print({k:round(v,1) for k,v in zn.items()}); print('total km',sum(len(x['p']) for x in X.values())*3/1000)

from scipy.spatial import cKDTree
al=[(n,i) for n in X for i in range(len(X[n]['p']))]; P=np.array([X[n]['p'][i] for n,i in al]); T=cKDTree(P); seen=set()
for a,b in T.query_pairs(9.0):
    (n,i),(m,j)=al[a],al[b]
    if n==m and abs(i-j)<25: continue
    if n!=m:
        q=X[n]['p'][i]; 
        if min(np.linalg.norm(q-v) for v in N.values())<75: continue
    dz=abs(X[n]['z'][i]-X[m]['z'][j]); key=(n,m,i//30)
    if key in seen: continue
    seen.add(key); print('CROSS' if dz<6.5 else 'over ',n,m,'at',np.round(X[n]['p'][i]),'dz %.1f'%dz)
