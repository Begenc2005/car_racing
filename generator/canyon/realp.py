import numpy as np,networkx as nx
from mapv import real
def paths(Q):
    G=nx.Graph(); 
    for a,b,q in real():
        q=np.round(q,0)
        for i in range(len(q)-1): u,v=tuple(q[i]),tuple(q[i+1]); G.add_edge(u,v,w=float(np.hypot(u[0]-v[0],u[1]-v[1])))
    V=np.array(list(G.nodes)); 
    # join ends that nearly touch
    from scipy.spatial import cKDTree
    for i,j in cKDTree(V).query_pairs(22.): u,v=tuple(V[i]),tuple(V[j]); G.has_edge(u,v) or G.add_edge(u,v,w=3*float(np.hypot(*(V[i]-V[j]))))
    T=cKDTree(V); o={}
    for n,a,b in Q:
        da,i=T.query(np.array(a)*1000); db,j=T.query(np.array(b)*1000)
        try: p=np.array(nx.shortest_path(G,tuple(V[i]),tuple(V[j]),weight='w'))
        except Exception as e: print(n,'none',da,db); continue
        o[n]=p; print(n,'ends off',round(da),round(db),'len',round(np.hypot(*np.diff(p,axis=0).T).sum()),len(p))
    return o
if __name__=='__main__':
    h=np.fromfile('out/core.bin',np.float32).reshape(4096,4096); H=lambda x,z:float(h[int((z*1000+4096)/2),int((x*1000+4096)/2)])
    for k,p in dict(C1=(.80,-.22),C1b=(.93,-.14),M1=(2.02,.52),M1b=(1.95,.2),M1c=(1.98,.35),M1d=(2.05,.45),E1=(3.05,.2),E1b=(2.85,.3),P2=(2.33,1.72),P3=(2.62,1.55),E3=(3.62,1.28),E3n=(3.42,.8),P1=(1.8,-.24),R1=(1.74,-.66),A1=(-2.28,-3.72),D2=(3.5,-2.5),D1=(2.95,-.74),N1=(.4,-1.2),W1=(-1.22,-.47),W2=(1.2,1.8),S1=(-.42,2.62)).items(): print(k,round(H(*p)),end='  ')
    print(); paths([('t1',(-2.72,-1.78),(-1.22,-.47)),('pot',(-1.22,-.47),(3.64,-.06)),('wr1',(-1.22,-.47),(.57,.05)),('wr2',(.57,.05),(1.2,1.82)),('wr3',(1.2,1.82),(-.42,2.62)),('wr4',(-.42,2.62),(2.3,3.8)),('k',(-2.45,-4.0),(-3.58,3.4)),('k2',(-2.45,-4.0),(-3.6,1.9)),('d',(3.8,-4),(3.35,-1.9))])
