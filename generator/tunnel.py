# the lamps in the mountain tunnel burn day and night: add their light to the baked ground map, probes and vertices
import pickle,numpy as np,shutil,os
C='/home/claude/city/'; S=pickle.load(open(C+'stage2.pkl','rb')); M=S['M']; T=[]
for k in M:
    if k[0]!='arch0': continue
    g=M[k]; w=np.round(g['w'][g['i'][:,0],0]).astype(int); t=g['p'][g['i'][w>27]]; T.append(t[t[:,:,2].mean(1)<-880])
T=np.concatenate(T); c=T.mean(1); a=np.linalg.norm(np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]),axis=1)/2; c=(c[0::2]+c[1::2])/2; a=a[0::2]+a[1::2]; print(len(c),a.mean())
LUM=17.*np.array([1.,.955,.88]); K=np.array([1.,.80,1.0,.62,.42],np.float32)
def light(P,N):
    E=np.zeros(len(P)); A=np.zeros(len(P))
    for q,ar in zip(c,a):
        d=q-P; r2=(d**2).sum(1); m=r2<45**2; r=np.sqrt(r2[m]); d=d[m]/r[:,None]; cl=np.clip(d[:,1],0,1); f=ar*cl/(np.pi*(r2[m]+.6)); E[m]+=f*np.clip((d*N[m]).sum(1),0,1); A[m]+=f*.5
    return E+A*.42   # direct light plus what floor, walls and ceiling throw back
mid=c
def inside(P):
    from scipy.spatial import cKDTree
    d,_=cKDTree(mid[:,[0,2]]).query(P[:,[0,2]]); return (d<17)&(P[:,1]<52)&(P[:,1]>41)
f=open('/home/claude/gi/in.bin','rb'); nv,nt,nq,ng,np_,nr,nl=np.fromfile(f,np.int32,7); f.seek(nv*12+nt*12+nv*4+nt*12+nt*12+nt*4,1); Pq=np.fromfile(f,np.float32,nq*3).reshape(-1,3); Nq=np.fromfile(f,np.float32,nq*3).reshape(-1,3); Pg=np.fromfile(f,np.float32,ng*3).reshape(-1,3); Pp=np.fromfile(f,np.float32,np_*3).reshape(-1,3)
for n in ('g','p','v'):
    if not os.path.exists('/home/claude/gi/out_%s0.bin'%n): shutil.copy('/home/claude/gi/out_%s.bin'%n,'/home/claude/gi/out_%s0.bin'%n)
G=np.fromfile('/home/claude/gi/out_g0.bin',np.float32).reshape(-1,5,3); s=inside(Pg); e=light(Pg[s],np.tile([0,1.,0],(s.sum(),1))); G[s]+=(e[:,None,None]*K[None,:,None]*LUM).astype(np.float32); G.tofile('/home/claude/gi/out_g.bin'); print('ground',s.sum(),(e*LUM[1]).mean())
P=np.fromfile('/home/claude/gi/out_p0.bin',np.float32).reshape(-1,5,6,3); s=inside(Pp); AX=np.array([[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]],float)
for j in range(6): e=light(Pp[s],np.tile(AX[j],(s.sum(),1))); e=np.maximum(e,.0); P[s,:,j]+=(e[:,None,None]*K[None,:,None]*LUM).astype(np.float32); print('probe',j,s.sum(),(e*LUM[1]).mean())
P.tofile('/home/claude/gi/out_p.bin')
V=np.fromfile('/home/claude/gi/out_v0.bin',np.float32).reshape(-1,5,3); s=np.zeros(len(V),bool); s[:len(Pq)]=inside(Pq)
e=light(Pq[s[:len(Pq)]],Nq[s[:len(Pq)]]); V[s]+=(e[:,None,None]*K[None,:,None]*LUM).astype(np.float32); V.tofile('/home/claude/gi/out_v.bin'); print('verts',s.sum(),(e*LUM[1]).mean(),(e*LUM[1]).max())
