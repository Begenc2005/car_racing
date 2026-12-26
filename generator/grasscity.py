import pickle,numpy as np
from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh
S=pickle.load(open('stage2.pkl','rb')); M=S['M']; P=[]
for k in M:
    if k[0]!='arch0': continue
    g=M[k]; w=np.round(g['w'][g['i'][:,0],0]).astype(int); q=g['p'][g['i'][w==21]]
    if len(q): P.append(q)
P=np.concatenate(P).astype(np.float32); sc=rtcs.EmbreeScene(); TriangleMesh(sc,P); X0,Z0,X1,Z1=-620.,-620.,660.,420.; c=.5; W,H=int((X1-X0)/c),int((Z1-Z0)/c)
x=X0+(np.arange(W))*c; out=np.full((H,W),-1000.,np.float32)
for j in range(H):
    o=np.column_stack([x,np.full(W,300.),np.full(W,Z0+j*c)]).astype(np.float32); d=np.tile(np.array([[0,-1,0]],np.float32),(W,1)); q=sc.run(o,d,output=1); ok=q['primID']>=0; out[j,ok]=300-q['tfar'][ok]
print(out.shape,(out>-500).sum()*c*c,'m2'); out.astype(np.float16).tofile('/tmp/gc.raw'); print(W,H)
