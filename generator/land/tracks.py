# circuits and traffic lanes on the country roads
import numpy as np,json,pickle,math,sys
from scipy.ndimage import gaussian_filter1d
src=open('/home/claude/city/tracks.py').read(); left=lambda v:np.stack([v[...,1],-v[...,0]],-1)
a=src.index('from scipy.optimize import minimize'); b=src.index("R={\n 'marina'"); exec(src[a:b])
def bez(p0,d0,p1,d1,n):
    L=np.hypot(*(p1-p0)); c=.42*L if np.dot(d0,d1)<.9 else .33*L; t=np.linspace(0,1,n)[:,None]; a,b,c_,d=p0,p0+d0*c*1.25,p1-d1*c*1.25,p1; return (1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t*t*c_+t**3*d
X=pickle.load(open('out/roads.pkl','rb')); ENDS=X['ENDS']; CL=X['CL']; R=X['X']; M=pickle.load(open('out/mesh.pkl','rb')); TR=M['TRIM']; CON=M['CON']; EID={e:i for i,e in enumerate(R)}
class Ed:
    def __init__(s,n): q=R[n]; s.n=n; s.p=q['p']; s.z=q['z']; s.hw=q['hw']; s.c=q['c']; s.d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(s.p,axis=0),axis=1))]; s.L=s.d[-1]; s.t=np.gradient(s.p,axis=0); s.t/=np.linalg.norm(s.t,axis=1,keepdims=True); s.k=q['k']; s.bank=q['bank']; s.st=q['st']
    def at(s,x): return np.column_stack([np.interp(x,s.d,s.p[:,0]),np.interp(x,s.d,s.p[:,1])])
    def y(s,x): return np.interp(x,s.d,s.z)
    def tan(s,x): t=np.column_stack([np.interp(x,s.d,s.t[:,0]),np.interp(x,s.d,s.t[:,1])]); return t/np.linalg.norm(t,axis=1,keepdims=True)
    def pos(s,x,u): x=np.asarray(x,float); q=s.at(x)+left(s.tan(x))*np.asarray(u,float)[...,None]*1.; return np.column_stack([q[:,0],s.y(x)+np.interp(x,s.d,s.bank)*np.asarray(u)*0,q[:,1]])
E={n:Ed(n) for n in R}; ends={n:ENDS[n] for n in R}; print({n:(ends[n],CL[n],round(E[n].L)) for n in R})
other=lambda n,a:ends[n][1] if ends[n][0]==a else ends[n][0]
def route(seq,start):
    """seq of edge names from node start; closed"""
    legs=[]; at=start; GR=[]
    for n in seq: f=ends[n][0]==at; assert at in ends[n],(n,at); legs.append((n,f)); at=other(n,at)
    assert at==start,(at,start); P=[];Yv=[];W=[];J=[]; m=len(legs)
    for i,(n,f) in enumerate(legs):
        e=E[n]; ta=TR[(n,0 if f else 1)]; tb=TR[(n,1 if f else 0)]; s=np.arange(ta,e.L-tb,3.); st=s if f else e.L-s; q=e.at(st); P.append(q); Yv.append(e.y(st)); W.append(np.full(len(s),e.hw-.35)); GR.append(np.full(len(s),1. if CL[n]=='G' else 0.))
        n2,f2=legs[(i+1)%m]; e2=E[n2]; k=(n,1 if f else 0,n2,0 if f2 else 1); k2=(n2,0 if f2 else 1,n,1 if f else 0); c=CON[k] if k in CON else (CON[k2][::-1] if k2 in CON else None)
        y0=e.y(e.L-tb if f else tb); y1=e2.y(TR[(n2,0 if f2 else 1)] if f2 else e2.L-TR[(n2,1)]); 
        if c is None: print('no connector',k); continue
        g=np.linspace(0,1,len(c)+2)[1:-1]; P.append(c); Yv.append(y0+(y1-y0)*g); W.append(e.hw+(e2.hw-e.hw)*g-.35); GR.append(np.full(len(c),1. if CL[n]=='G' and CL[n2]=='G' else 0.)); J.append((sum(len(x) for x in P)-len(c)//2,[0,0],EID[n],f,EID[n2],f2))
    P=np.vstack(P);Yv=np.concatenate(Yv);W=np.concatenate(W); Q=np.vstack([P,P[:1]]); d=np.r_[0,np.cumsum(np.hypot(*np.diff(Q,axis=0).T))]; print('  widest gap %.1f'%np.diff(d).max()); n=int(d[-1]/3); s=np.linspace(0,d[-1],n,endpoint=False); C=np.stack([np.interp(s,d,Q[:,k]) for k in(0,1)],-1); C=gaussian_filter1d(C,1.0,axis=0,mode='wrap'); y=gaussian_filter1d(np.interp(s,d,np.r_[Yv,Yv[0]]),1.,mode='wrap'); w=gaussian_filter1d(np.interp(s,d,np.r_[W,W[0]]),2,mode='wrap'); GR=np.concatenate(GR); route.g=(np.interp(s,d,np.r_[GR,GR[0]])>.5).astype(int); return C,y,w,d[-1],[(float(d[min(j[0],len(d)-1)]),)+j[1:] for j in J],legs
T={ # name, start node, edges
 'coast':('Coast Road','C2',['h2a','h2b','h3','v1','v2','v3','l4','r1','r2']),
 'serpentine':('Serpentine Pass','L4',['l1','n1','s1','v3']),
 'lake':('Lakeside','L4',['l1','l2','l3','l4']),
 'pinewood':('Pinewood','L2',['w1','w2','l3']),
 'cliffs':('Cliff Edge','C5',['k1','v1']),
 'summit':('High Summit','L1',['n1','t1','l2']),
 'dust':('Red Dust','R1',['g1','g3','h2a','r2']),
 'rally':('Forest Rally','L3',['r1','g1','g2','v3','l4']),
 'highlands':('Grand Highlands','C1',['h1','h2a','h2b','h3','v1','v2','s1','t1','w1','w3'])}
if __name__=='__main__':
    out={}
    for k,(nm,st,seq) in T.items():
        for rv in(False,True):
            q=seq[::-1] if rv else seq; print(k,rv); C,y,w,L,J,legs=route(q,st); P,o,cv=raceline(C,w,True); n=len(C); g=np.gradient(y)/3; k_=np.abs(cv)+np.abs(g)*.02; win=int(150/3); cs=np.convolve(np.r_[k_,k_[:win]],np.ones(win),'valid')[:n]; wd=w>4.2
            i0=(int(np.argmin(cs+(~wd)*10))+int(95/3))%n; rot=lambda a:np.roll(a,-i0,0); gr=rot(route.g); C,y,w,o,cv=map(rot,(C,y,w,o,cv)); s0=i0*L/n; J=[[round((j[0]-s0)%L,1),j[2],bool(j[3]),j[4],bool(j[5]),list(j[1])] for j in J]; J.sort()
            bar=[]; used={n_ for n_,_ in legs}; at=st; nodes=[]
            for n_ in q: nodes.append(at); at=other(n_,at)
            for nd in set(nodes):
                for n_ in R:
                    if n_ in used: continue
                    for en in(0,1):
                        if ends[n_][en]!=nd: continue
                        e=E[n_]; tr=TR[(n_,en)]+7.; s=tr if en==0 else e.L-tr; v=e.tan(np.array([s]))[0]*(1 if en==0 else -1)
                        for u in np.arange(-e.hw+.6,e.hw-.3,1.62): p=e.pos([s],[u])[0]; bar.append([round(float(x),2) for x in p]+[round(math.atan2(-v[0],-v[1]),3)])
            nit=[]; r=np.random.default_rng(len(k)+rv); i=int(150/3)
            while i<n-10: nit.append([i,round(float(np.clip(o[i]+r.uniform(-2,2),-w[i]+1,w[i]-1)),2)]); i+=int(r.uniform(240,420)/3)
            up=np.clip(np.diff(np.r_[y,y[0]]),0,None).sum(); out[k+('_r' if rv else '')]=dict(name=nm,loop=True,land=True,length=round(float(L),1),climb=round(float(up)),c=np.round(np.column_stack([C[:,0],y,C[:,1]]),2).ravel().tolist(),w=np.round(w,2).tolist(),o=np.round(o,2).tolist(),k=np.round(cv,5).tolist(),s=gr.tolist(),bars=bar,chev=[],ramps=[],nitro=nit,junc=J); print('   L %.0f minR %.0f climb %.0f grade %.3f bars %d'%(L,1/np.abs(cv).max(),up,np.abs(g).max(),len(bar)),'start',np.round(C[0]),'w',w[0])
    D=json.load(open('/home/claude/game/data/tracks.json')); D={k:v for k,v in D.items() if not v.get('land')}; D.update(out); json.dump(D,open('/home/claude/game/data/tracks.json','w'))
    # ---- lanes
    V=dict(H=22.,B=22.,K=17.,F=16.,M=9.5,G=8.); lanes=[]; idx={}
    def add(P,kind,sp,**k): lanes.append(dict(p=np.round(P,2).ravel().tolist(),t=kind,v=sp,n=[],**k)); return len(lanes)-1
    for n_,e in E.items():
        c=CL[n_]; nl=2 if c in 'HB' else 1; lw=(e.hw-.55)*2/(nl*2)
        for f in(True,False):
            ta=TR[(n_,0 if f else 1)]; tb=TR[(n_,1 if f else 0)]; step=7. if c in 'HB' else 4.; s=np.arange(ta+.5,e.L-tb-2.,step); st_=s if f else e.L-s
            for k in range(nl): u=-(lw*(k+.5)); idx[(n_,f,k)]=add(e.pos(st_,np.full(len(st_),u if f else -u)),0,V[c],e=EID[n_],k=k)
    for nd in {x for v in ends.values() for x in v}:
        arms=[(n_,en) for n_ in R for en in(0,1) if ends[n_][en]==nd]
        for n_,en in arms:
            for n2,en2 in arms:
                if (n2,en2)==(n_,en): continue
                f=en==1; f2=en2==0; na=2 if CL[n_] in 'HB' else 1; nb=2 if CL[n2] in 'HB' else 1; a0=lanes[idx[(n_,f,0)]]; 
                for k in range(na):
                    a=idx[(n_,f,k)]; A=np.array(lanes[a]['p']).reshape(-1,3); v0=A[-1]-A[-2]; v0=v0[[0,2]]/np.hypot(*v0[[0,2]]); 
                    for k2 in range(nb):
                        b=idx[(n2,f2,k2)]; B=np.array(lanes[b]['p']).reshape(-1,3); v1=B[1]-B[0]; v1=v1[[0,2]]/np.hypot(*v1[[0,2]]); cr=v0[0]*v1[1]-v0[1]*v1[0]; dt_=np.dot(v0,v1); kind='s' if dt_>.72 else ('l' if cr<0 else 'r')
                        if kind=='s' and na==nb and k!=k2: continue
                        if kind=='l' and k!=0 : continue
                        if kind=='r' and (k!=na-1 or k2!=nb-1): continue
                        m=max(5,int(np.hypot(*(B[0]-A[-1])[[0,2]])/3)); q=bez(A[-1][[0,2]],v0,B[0][[0,2]],v1,m); y=np.linspace(A[-1][1],B[0][1],m); c=add(np.column_stack([q[:,0],y,q[:,1]]),{'s':1,'l':2,'r':3}[kind],min({'s':14,'l':7.5,'r':6.5}[kind],V[CL[n_]],V[CL[n2]])); lanes[a]['n'].append(c); lanes[c]['n'].append(b)
    json.dump(lanes,open('/home/claude/game/data/land_lanes.json','w')); print('lanes',len(lanes),'dead ends',sum(1 for l in lanes if not l['n']))
