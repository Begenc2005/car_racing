import numpy as np,math,json,sys
sys.argv=['x']
from net import *
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter1d
src=open('/home/claude/city/city.py').read(); a=src.index('# ---------- expressway profiles'); b=src.index('def nrm_grid'); CF=.015
N=build(); exec(src[a:b].replace("epos=","epos=") )
def epos(e,s,u): 
    p=e.P.at(s); v=e.P.tan(s); q=p+left(v)*np.asarray(u,float)[...,None]; return np.stack([q[...,0],ey(e,s,u),q[...,1]],-1)
EI={}
for e in N.edges: EI[(e.a,e.b)]=(e,True); EI[(e.b,e.a)]=(e,False)
def Y(p): return H(p[...,0],p[...,1])-.12
def carr(e,fwd):
    """centre offset (left +, in travel direction) and half width of raceable carriageway"""
    t=T[e.t]
    if t['med']: lo=t['med']/2+(.35 if e.t!='EX' else .15); hi=t['hw']-.35; return -(lo+hi)/2,(hi-lo)/2
    return 0.,t['hw']-(t['park'] or 0)-.25
def bez(p0,d0,p1,d1,n):
    L=np.hypot(*(p1-p0)); c=.42*L if np.dot(d0,d1)<.9 else .33*L; t=np.linspace(0,1,n)[:,None]; a,b,c_,d=p0,p0+d0*c*1.25,p1-d1*c*1.25,p1; return (1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t*t*c_+t**3*d
def route(seq,loop=True):
    P=[];W_=[];Yv=[];J=[]; m=len(seq); segs=[]
    for i in range(m if loop else m-1):
        a,b=seq[i],seq[(i+1)%m]; e,f=EI[(a,b)]; segs.append((e,f,a,b))
    for i,(e,f,a,b) in enumerate(segs):
        ta=N.trim[(e.id,f)]; tb=N.trim[(e.id,not f)]; s=np.arange(ta,e.L-tb,4.0); u,w=carr(e,f); st=s if f else e.L-s; uu=np.full(len(s),u if f else -u); p=epos(e,st,uu); P.append(p[:,[0,2]]); Yv.append(p[:,1]); W_.append(np.full(len(s),w))
        if i<len(segs)-1 or loop:
            e2,f2,_,_=segs[(i+1)%len(segs)]; t2=N.trim[(e2.id,f2)]; u2,w2=carr(e2,f2); s1=e.L-tb; s1=s1 if f else tb; p1=epos(e,np.array(s1),np.array(u if f else -u)); v1=e.P.tan(np.array(s1))*(1 if f else -1); s2=t2 if f2 else e2.L-t2; p2=epos(e2,np.array(s2),np.array(u2 if f2 else -u2)); v2=e2.P.tan(np.array(s2))*(1 if f2 else -1)
            n=max(5,int(np.hypot(*(p2-p1)[[0,2]])/4)); q=bez(p1[[0,2]],v1,p2[[0,2]],v2,n+2)[1:-1]; P.append(q); g=np.linspace(0,1,n+2)[1:-1]; Yv.append(Y(q)); W_.append((w+(w2-w)*g)*(1+.55*np.sin(g*np.pi)*(np.dot(v1,v2)<.8))); J.append((sum(len(x) for x in P)-n//2,b,e.id,f,e2.id,f2))
    P=np.vstack(P);Yv=np.concatenate(Yv);W_=np.concatenate(W_)
    # resample 3 m
    Q=np.vstack([P,P[:1]]) if loop else P; YQ=np.r_[Yv,Yv[0]] if loop else Yv; WQ=np.r_[W_,W_[0]] if loop else W_
    d=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))]; n=int(d[-1]/3); s=np.linspace(0,d[-1],n,endpoint=not loop); C=np.stack([np.interp(s,d,Q[:,k]) for k in(0,1)],-1); md='wrap' if loop else 'nearest'
    C=gaussian_filter1d(C,1.2,axis=0,mode=md); yy=gaussian_filter1d(np.interp(s,d,YQ),1.0,mode=md); w=np.interp(s,d,WQ); w=gaussian_filter1d(w,2,mode=md); return C,yy,w,d[-1],[(float(d[min(j[0],len(d)-1)]),)+j[1:] for j in J]
from scipy.optimize import minimize
def raceline(C,w,loop,car=1.2):
    n=len(C); t=np.roll(C,-1,0)-np.roll(C,1,0); t/=np.hypot(*t.T)[:,None]; nn=left(t); lim=np.maximum(w-car,.3)
    def f(o):
        P=C+nn*o[:,None]; g=np.zeros_like(P); v=0
        for h,wt in((1,1.),(3,.35)):
            D=np.roll(P,h,0)-2*P+np.roll(P,-h,0); v+=wt*(D*D).sum(); g+=wt*2*(np.roll(D,-h,0)-2*D+np.roll(D,h,0))
        T1=np.roll(P,-1,0)-P; v+=.002*(T1*T1).sum(); g+=.002*2*(np.roll(T1,1,0)-T1)
        return v,(g*nn).sum(1)
    r=minimize(f,np.zeros(n),jac=True,method='L-BFGS-B',bounds=list(zip(-lim,lim)),options=dict(maxiter=4000,maxfun=6000)); o=gaussian_filter1d(r.x,1.2,mode='wrap'); P=C+nn*o[:,None]
    a=np.roll(P,3,0);c=np.roll(P,-3,0); u_=P-a; v_=c-a; A=u_[:,0]*v_[:,1]-u_[:,1]*v_[:,0]; k=2*A/np.maximum(np.hypot(*(P-a).T)*np.hypot(*(c-P).T)*np.hypot(*(c-a).T),1e-6)
    return P,o,gaussian_filter1d(k,1.5,mode='wrap')
R={
 'marina':('Marina Sprint',[(2,6),(4,6),(6,6),(7,6),(8,6),(8,5),(8,4),(7,4),(6,4),(5,4),(4,4),(3,4),(2,4),(2,5)]),
 'downtown':('Downtown Core',[(4,2),(5,2),(6,2),(6,3),(6,4),(6,5),(5,5),(4,5),(3,5),(2,5),(2,4),(2,3),(2,2),(3,2)]),
 'skybridge':('Skybridge',[(8,6),(0,6),(2,6),(4,6),(6,6),(7,6)]),
 'oldtown':('Old Town Heights',[(1,2),(2,2),(3,2),(4,2),(4,1),(4,0),(2,0),(2,1),(1,1),(0,1),(0,2),(0,3),(0,4),(1,4),(1,3)]),
 'tunnel':('Mountain Tunnel',[(0,0),(8,0),(6,0),(5,0),(4,0),(2,0),(1,0)]),
 'grand':('Grand Meridian',[(0,6),(8,6),(8,5),(8,4),(8,3),(8,2),(8,1),(8,0),(0,0),(0,1),(0,2),(0,3),(0,4),(0,5)]),
}
out={}
for k,(nm,seq) in R.items():
    for rv in(False,True):
        q=seq[::-1] if rv else seq; C,y,w,L,J=route(q); P,o,cv=raceline(C,w,True); n=len(C)
        # start index : longest straight -> rotate so index 0 is start line
        k_=np.abs(cv); win=int(170/3); cs=np.convolve(np.r_[k_,k_[:win]],np.ones(win),'valid')[:n]; i0=(int(np.argmin(cs))+int(110/3))%n; rot=lambda a:np.roll(a,-i0,0)
        C,y,w,P,o,cv=map(rot,(C,y,w,P,o,cv)); s0=i0*L/n; J=[[round((j[0]-s0)%L,1),j[2],j[3],j[4],j[5],list(j[1])] for j in J]; J.sort()
        # barricades: legs of visited nodes not on route
        bar=[]; S_=[(q[i],q[(i+1)%len(q)]) for i in range(len(q))]; used={EI[s][0].id for s in S_}
        for nd in set(q):
            for ang,e,f,d in N.out[nd]:
                if e.id in used: continue
                t=T[e.t]; tr=N.trim[(e.id,f)]+5.5; s=tr if f else e.L-tr; hw=t['hw']; v=e.P.tan(np.array(s))*(1 if f else -1)
                for u in np.arange(-hw+.8,hw-.5,1.62): p=epos(e,np.array(s),np.array(u)); bar.append([round(float(x),2) for x in p]+[round(math.atan2(-v[0],-v[1]),3)])
        # corner boards
        chev=[]
        for i in range(0,n,1):
            if abs(cv[i])>1/40. and abs(cv[i])==np.abs(cv[max(0,i-14):i+15]).max():
                a=C[(i-9)%n]; t=C[(i-8)%n]-C[(i-11)%n]; t/=np.hypot(*t); r=1 if cv[i]<0 else -1  # turning left if cv<0 (z south)
                p=a+t*(9*3+w[i]+7); 
                for h in(-1.7,1.7): q2=p+left(t)*h; chev.append([round(float(q2[0]),2),round(float(H(q2[0],q2[1]))+.1,2),round(float(q2[1]),2),round(math.atan2(-t[0],-t[1]),3),int(r)])
        # features: ramps on long straights of wide roads, nitro pickups
        straight=np.abs(gaussian_filter1d(cv,6,mode='wrap'))<1/420.; ramps=[]; i=int(260/3)
        while i<n-int(120/3):
            if straight[(np.arange(i-12,i+45)%n)].all() and len(ramps)<4: ramps.append([i,round(float(np.random.default_rng(i).choice([-1,1])*max(w[i]-3.9,0)*.5),2)]); i+=int(520/3)
            else: i+=2
        nit=[]; r=np.random.default_rng(len(k)+rv); i=int(120/3)
        while i<n-10:
            nit.append([i,round(float(np.clip(o[i]+r.uniform(-3,3),-w[i]+1,w[i]-1)),2)]); i+=int(r.uniform(150,260)/3)
        out[k+('_r' if rv else '')]=dict(name=nm,loop=True,length=round(L,1),c=np.round(np.column_stack([C[:,0],y,C[:,1]]),2).ravel().tolist(),w=np.round(w,2).tolist(),o=np.round(o,2).tolist(),k=np.round(cv,5).tolist(),bars=bar,chev=chev,ramps=ramps,nitro=nit,junc=J)
        print(k,rv,'L %.0f'%L,'min R %.0f'%(1/np.abs(cv).max()),'bars',len(bar),'chev',len(chev),'ramps',len(ramps),'nitro',len(nit))
json.dump(out,open('/home/claude/game/data/tracks.json','w'))
# ---------- traffic lanes
lanes=[]; idx={}
def add(P,kind,sp,**k): lanes.append(dict(p=np.round(P,2).ravel().tolist(),t=kind,v=sp,n=[],**k)); return len(lanes)-1
for e in N.edges:
    t=T[e.t]; 
    for fwd in(True,False):
        ta=N.trim[(e.id,fwd)]; tb=N.trim[(e.id,not fwd)]; s=np.arange(ta+.5,e.L-tb-4.7,7.0); s=np.r_[s,e.L-tb-4.7] if e.L-tb-4.7-s[-1]>1 else s; st=s if fwd else e.L-s
        for k in range(t['n']):
            u=-((t['med']/2+.35 if t['med'] else (.2 if e.t!='EX' else .5))+t['lw']*(k+.5)); idx[(e.id,fwd,k)]=add(epos(e,st,np.full(len(st),u if fwd else -u)),0,{'AV':14,'CO':14,'ST':12.5,'LN':10,'EX':26}[e.t],e=e.id,k=k)
for n,l in N.out.items():
    for i,(ang,e,f,d) in enumerate(l):          # e outgoing with fwd f; incoming direction = not f
        t=T[e.t]; big=len(l)>=3; grp=round(math.degrees(ang)/90)%2
        for k in range(t['n']):
            a=idx[(e.id,not f,k)]; lanes[a]['sig']=[grp,hash(n)%64] if (big and any(q[1].t in('AV','CO','ST') for q in l)) else None
            for j,(a2,e2,f2,d2) in enumerate(l):
                if j==i: continue
                t2=T[e2.t]; tn=(a2-ang-math.pi+3*math.pi)%(2*math.pi)-math.pi  # + = left turn (angles ccw)
                kind='s' if abs(tn)<math.radians(45) else ('l' if tn>0 else 'r')
                if kind=='l' and k!=0: continue
                if kind=='r' and k!=t['n']-1: continue
                k2=0 if kind=='l' else (t2['n']-1 if kind=='r' else min(k,t2['n']-1)); b=idx[(e2.id,f2,k2)]; A=np.array(lanes[a]['p']).reshape(-1,3); B=np.array(lanes[b]['p']).reshape(-1,3)
                v0=A[-1]-A[-2]; v0=v0[[0,2]]/np.hypot(*v0[[0,2]]); v1=B[1]-B[0]; v1=v1[[0,2]]/np.hypot(*v1[[0,2]]); m=max(5,int(np.hypot(*(B[0]-A[-1])[[0,2]])/4)); q=bez(A[-1][[0,2]],v0,B[0][[0,2]],v1,m); g=np.linspace(0,1,m); y=Y(q)+(A[-1][1]-Y(A[-1][[0,2]]))*(1-g)+(B[0][1]-Y(B[0][[0,2]]))*g
                c=add(np.column_stack([q[:,0],y,q[:,1]]),{'s':1,'l':2,'r':3}[kind],{'s':12,'l':7.5,'r':6.5}[kind]); lanes[a]['n'].append(c); lanes[c]['n'].append(b)
json.dump(lanes,open('/home/claude/game/data/lanes.json','w')); print('lanes',len(lanes),'dead ends',sum(1 for l in lanes if not l['n']))
