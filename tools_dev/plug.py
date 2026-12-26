# black inner volume for each hero car: closes see-through openings in the bumpers and gives the car an underbody
import json,sys,numpy as np,trimesh
from scipy import ndimage as nd
from skimage import measure
import fast_simplification as fs
H='/home/claude/game/'; h=.025
for c in sys.argv[1:]:
    m=json.load(open(H+f'data/hero/{c}.json')); s=trimesh.load(H+f'assets/cars/hero/{c}.glb',process=False); P=[]
    for n in s.graph.nodes_geometry:
        X,g=s.graph[n]
        if not (n.startswith('body') ) or n.startswith('bodyglass'): continue
        t=trimesh.Trimesh(trimesh.transform_points(s.geometry[g].vertices,X),s.geometry[g].faces,process=False); k=int(t.area/(h*h)*5)+100; P.append(trimesh.sample.sample_surface(t,min(k,900000))[0])
    P=np.concatenate(P); lo=P.min(0)-4*h; lo[1]=0; hi=P.max(0)+4*h; N=np.ceil((hi-lo)/h).astype(int); O=np.zeros(N,bool); i=((P-lo)/h).astype(int); i=i[((i>=0)&(i<N)).all(1)]; O[tuple(i.T)]=1
    cnt=np.zeros(N,np.uint8)
    for ax in range(3):
        a=np.maximum.accumulate(O,ax); b=np.flip(np.maximum.accumulate(np.flip(O,ax),ax),ax); cnt+=a.astype(np.uint8)+b.astype(np.uint8)
    S=(cnt>=4)&np.flip(np.maximum.accumulate(np.flip(O,1),1),1); S=nd.binary_closing(S,iterations=2)
    # hull seen from the sides and above, so that an open intake does not eat into it
    S=nd.binary_opening(S,iterations=2); D=nd.distance_transform_edt(S)*h; E=D>(0.13 if c=='solaris' else 0.085); E&=~((np.arange(N[2])*h+lo[2])<-1.86)[None,None,:] if c=='solaris' else True
    X,Y,Z=np.meshgrid(*[lo[a]+(np.arange(N[a])+.5)*h for a in range(3)],indexing='ij'); W=m['wheels']; zf=-W['FL'][1]; zr=-W['RL'][1]; rf,rr=m['rf'],m['rr']; xf=abs(W['FL'][0]); xr=abs(W['RL'][0])
    belt=0.60
    hw=np.abs(P[:,0]).max(); keep=((Z<zf+.30)&(Y<np.where(np.abs(X)>hw*.5,0.47,0.66)))|((Z>zr-.10)&(Y<np.where(np.abs(X)>hw*.5,0.50,0.60)))|(Y<0.27)
    E&=keep; E&=(Y>0.13)
    for z0,r,x0,w in((zf,rf,xf,m['wf']),(zr,rr,xr,m['wr'])): E&=~((((Z-z0)**2+(Y-r)**2)<(r+.09)**2)&(np.abs(X)>x0-w/2-.07))
    E|=E[::-1]&False; E=nd.binary_opening(E,iterations=1); L,k=nd.label(E)
    if k>1: sz=nd.sum(E,L,range(1,k+1)); E=np.isin(L,[q+1 for q in range(k) if sz[q]>400])
    f=nd.gaussian_filter(np.pad(E,2).astype(np.float32),1.0); v,fa,_,_=measure.marching_cubes(f,.5); v=(v-2+.5)*h+lo
    v,fa=fs.simplify(v.astype(np.float32),fa.astype(np.int32),target_count=2600); fa=fa[:,::-1] if trimesh.Trimesh(v,fa,process=False).volume<0 else fa
    open(H+f'assets/cars/plug/{c}.obj','w').write(''.join('v %.3f %.3f %.3f\n'%tuple(q) for q in v)+'s 1\n'+''.join('f %d %d %d\n'%tuple(q+1) for q in fa)); print(c,len(v),len(fa),v.min(0).round(2),v.max(0).round(2),'body',P.min(0).round(2),P.max(0).round(2),flush=True)
