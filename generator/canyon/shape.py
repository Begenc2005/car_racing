# from grid paths to designed roads: horizontal curves with a minimum radius, vertical profile, banking, junction nodes
import numpy as np,pickle
from scipy.sparse import diags,lil_matrix,csc_matrix,identity
from scipy.sparse.linalg import spsolve
from scipy.ndimage import gaussian_filter,map_coordinates
from net import NODES,E,CLS,HAND,SHAPE
STEP=4.0
RMIN=dict(K=60,F=50,M=15.5,G=24,B=420,T=8.,L=60,S=14.,R=400); GM=dict(K=.08,F=.085,M=.105,G=.13,B=.062,T=.145,L=.08,S=.20,R=.03); HW=dict(K=4.5,F=4.2,M=4.1,G=3.6,B=5.4,T=3.2,L=4.2,S=3.2,R=11.); VC=dict(K=900,F=750,M=420,G=300,B=6000,T=230,L=900,S=170,R=6000)
H=np.fromfile('out/core.bin',np.float32).reshape(4096,4096); HS=gaussian_filter(H,5)
def ter(p,h=HS): return map_coordinates(h,[(p[:,1]+4096)/2-.5,(p[:,0]+4096)/2-.5],order=1,mode='nearest')
def resamp(p,step=STEP,extra=None):
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p[:,:2],axis=0),axis=1))]; n=max(int(round(d[-1]/step)),4); t=np.linspace(0,d[-1],n+1); q=np.stack([np.interp(t,d,p[:,k]) for k in range(p.shape[1])],1)
    if extra is not None: # segment flags
        i=np.clip(np.searchsorted(d,t,side='right')-1,0,len(d)-2); return q,extra[i],t
    return q
def D(n,k):
    if k==2: return diags([1.,-2.,1.],[0,1,2],shape=(n-2,n))
    return diags([-1.,3.,-3.,1.],[0,1,2,3],shape=(n-3,n))
def curv(p):
    a=np.gradient(p,axis=0); b=np.gradient(a,axis=0); return (a[:,0]*b[:,1]-a[:,1]*b[:,0])/np.maximum((a**2).sum(1)**1.5,1e-6)
def smooth_xy(p,cls,fix0,fix1,lam0):
    """fix0/fix1: points that must hold at both ends (straight run out of the node)"""
    n=len(p); R=RMIN[cls]; w=np.full(n,1.0); lam=np.full(n,float(lam0)); q=p.copy(); k0,k1=len(fix0),len(fix1); q[:k0]=fix0; q[n-k1:]=fix1[::-1]; w[:k0]=1e5; w[n-k1:]=1e5; tgt=q.copy()
    for it in range(60):
        A=diags(w)+D(n,2).T@diags(lam[1:-1])@D(n,2)+D(n,3).T@diags(np.minimum(lam[1:-2],lam[2:-1])*2.0)@D(n,3); q=np.stack([spsolve(csc_matrix(A),w*tgt[:,c]) for c in (0,1)],1); k=np.abs(curv(q)); k[:3]=0;k[-3:]=0; bad=k>1/(R*1.02)
        if not bad.any(): break
        g=np.convolve(np.r_[[0]*4,(np.maximum(k*R,1)-1)*bad,[0]*4],[.3,.5,.8,1,1,1,.8,.5,.3],'valid'); lam*=1+np.minimum(g*1.5,1.2); w=np.where(w<1e4,w/(1+np.minimum(g*.6,.5)),w)
        if cls=='T': lam=np.minimum(lam,9.); w=np.maximum(w,.6)
    return q,int(bad.sum()),1/max(k.max(),1e-6)
if __name__=='__main__':
    R=pickle.load(open('out/route.pkl','rb')); N={k:np.array(v)*1000. for k,v in NODES.items()}; P={}; FL={}
    CL={n:SHAPE.get(n,c) for n,c,w in E}; ENDS={n:(w[0],w[-1]) for n,c,w in E}
    for n in [q for q in R if q not in HAND]:
        q=R[n]; q=q.copy(); q[0,:2]=N[ENDS[n][0]]; q[-1,:2]=N[ENDS[n][1]]; p,f,t=resamp(q[:,:2],STEP,q[1:,2]); P[n]=p; FL[n]=f
    for n,(c,a_,b_,g_) in HAND.items():
        q=R[n][:,:2].copy(); q[0]=N[a_]; q[-1]=N[b_]; P[n]=resamp(q,STEP); FL[n]=np.zeros(len(P[n])); CL[n]=c; ENDS[n]=(a_,b_)
    PAIR={('p2','g0'),('p2','p1'),('g4','p5'),('b1','p5'),('p4','p2'),('p4','d1d'),('p1','w1'),('n1c','w1'),('n1c','t1b'),('w1','b1'),('w1','s1d'),('w2','w1'),('s1d','w2'),('s1a','k2'),('k3','s1a'),('k1c','n1a'),('k2','k1c'),('t1a','k1c'),('w3','s2'),('w3','x1b'),('t1a','t1b'),('t1b','x1a'),('k1a','k1b'),('k1b','k1c'),('g0','b0')}
    # directions at the nodes, spread apart; where a race passes the way is open
    out={}
    for n in P:
        for e in (0,1):
            p=P[n] if e==0 else P[n][::-1]; v=p[min(14,len(p)-1)]-p[0]; out[(n,e)]=np.degrees(np.arctan2(v[1],v[0]))
    for nd in N:
        k=[q for q in out if ENDS[q[0]][q[1]]==nd]; 
        for it in range(600):
            for i in range(len(k)):
                for j in range(i):
                    d=(out[k[i]]-out[k[j]]+180)%360-180; lim=124. if (k[i][0],k[j][0]) in PAIR or (k[j][0],k[i][0]) in PAIR else (62. if len(k)<4 else 56.)
                    if abs(d)<lim: s=np.sign(d) or 1; m=(lim-abs(d))*.25; wi=.25 if CL[k[i][0]] in 'HB' else 1; wj=.25 if CL[k[j][0]] in 'HB' else 1; out[k[i]]+=s*m*wi; out[k[j]]-=s*m*wj
        if len(k)==2 and not any(CL[q[0]]=='R' for q in k): # a plain change of road class: go straight through
            d=(out[k[0]]-out[k[1]]+180)%360-180; m=(180-abs(d))/2*(np.sign(d) or 1); out[k[0]]+=m; out[k[1]]-=m
    for nd in N:
        k=[q for q in out if ENDS[q[0]][q[1]]==nd]; 
        if len(k)>2: print('  node',nd,sorted((q[0],round(out[q]%360)) for q in k))
    X={}
    for n in P:
        c=CL[n]; p=P[n]; m=dict(B=8,T=4,S=4,M=5).get(c,6); u=[np.array([np.cos(np.radians(out[(n,e)])),np.sin(np.radians(out[(n,e)]))]) for e in (0,1)]; f0=np.array([p[0]+u[0]*STEP*i for i in range(m)]); f1=np.array([p[-1]+u[1]*STEP*i for i in range(m)])
        q,bad,r=smooth_xy(p,c,f0,f1,(3. if n in HAND and c!='S' else (.8 if c=='T' else dict(K=90,F=110,M=8,G=16,T=3.5,S=7)[c]))); q2,f,t=resamp(q,3.0,FL[n][:-1]); X[n]=dict(p=q2,f=f,c=c); print(n,c,'len %.0f'%t[-1],'bad',bad,'rmin %.0f'%r)
    pickle.dump(dict(X=X,N=N,ENDS=ENDS,CL=CL),open('out/xy.pkl','wb'))
