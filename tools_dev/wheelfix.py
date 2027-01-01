# Gaplan and Alabay: the tyre opening was measured on the tread, so the barrel sat out under the tread and Gaplan's rim hung free in the tyre
import sys,shutil,os
sys.argv=['x']; exec(open('/home/claude/tools/gear_cars.py').read())
src=open('/home/claude/tools/gear_main.py').read(); i=src.index('rng=np.random'); j=src.index('def sink'); exec(src[i:j])
import trimesh
RI=None
for l in src.split('\n'):
    if 'RI=' in l or ' as RI' in l: exec(l); break
B='/home/claude/build/wheelfix/'; os.makedirs(B,exist_ok=True)
for cid,grow,mat in (('gaplan',1.115,'rim'),('alabay',1.0,'rim_dark')):
    if not os.path.exists(B+cid+'.glb'): shutil.copy(G+cid+'.glb',B+cid+'.glb')
    g=Glb(B+cid+'.glb'); nm=lambda q:g.j['materials'][q['material']]['name']; pr=lambda n:g.j['meshes'][g.j['nodes'][g.node(n)]['mesh']]['primitives']
    for s in 'fr':
        W=pr('wheel_'+s); ty=np.concatenate([np.asarray(g.arr(q['attributes']['POSITION']),float)[np.unique(g.arr(q['indices']))] for q in W if nm(q).startswith('tyre')]); r,t,a=polar(ty); R=float(r.min())
        def side(x,s_): k=np.abs(r-x)<.012; return float((a[k]*s_).max()*s_)
        Af=side(R+.013,1)+.0035; Ab=side(R+.013,-1)-.002; print(cid,s,'R %.3f flange %.3f..%.3f'%(R,Ab,Af))
        if grow!=1:
            for n in ('spk_'+s,'blr_'+s):
                for q in pr(n):
                    k=q['attributes']['POSITION']; P=np.array(g.arr(k),np.float32); rr=np.hypot(P[:,1],P[:,2]); f=1+(grow-1)*np.clip((rr-.030)/.05,0,1); P[:,1]*=f; P[:,2]*=f; q['attributes']['POSITION']=g.put(P,'VEC3',mm=True)
        occ=[]
        for n in ('wheel_'+s,'spk_'+s):
            for q in pr(n): occ.append((np.asarray(g.arr(q['attributes']['POSITION']),float),np.asarray(g.arr(q['indices'])).reshape(-1,3).astype(int)))
        bv,bn,bf=corner(*barrel_mesh(R,Af,Ab),40); O=RI(trimesh.Trimesh(*cat(occ+[(np.asarray(bv,float),bf)]),process=False)); c=ao(np.asarray(bv,float),np.asarray(bn,float),O)
        p=g.prim(mat,bv,bn,bf,col=c); m=g.j['meshes'][g.j['nodes'][g.node('brl_'+s)]['mesh']]
        m['primitives']=[p]
    g.save(G+cid+'.glb'); print(cid,os.path.getsize(B+cid+'.glb'),'->',os.path.getsize(G+cid+'.glb'))
