# trafnorm.py [id..] : panel normals that were bent by the hidden edge of a door or bonnet are set straight again
import sys; A=sys.argv[1:]; sys.argv=['x']; exec(open('/home/claude/tools/gear.py').read())
import glob,shutil
D='/home/claude/game/assets/cars/traffic/'; BK='/home/claude/build/traffic_orig/'; os.makedirs(BK,exist_ok=True)
for p in sorted(glob.glob(D+'*.glb')):
    n=os.path.basename(p)
    if A and n[:-4].replace('_far','') not in A: continue
    if not os.path.exists(BK+n): shutil.copy(p,BK+n)
    g=Glb(BK+n); q=g.j['meshes'][0]['primitives'][0]; at=q['attributes']; P=np.array(g.arr(at['POSITION'])).astype(float); N0=np.array(g.arr(at['NORMAL'])).astype(float); f=np.array(g.arr(q['indices'])).reshape(-1,3)
    fn=np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]]); ar=np.linalg.norm(fn,axis=1); u=fn/np.maximum(ar,1e-14)[:,None]; key=np.round(P/2e-4).astype(np.int64); _,inv=np.unique(key,axis=0,return_inverse=True); vi=inv.ravel()[f]; o=np.argsort(vi.ravel(),kind='stable'); sv=vi.ravel()[o]; tri=o//3; st=np.r_[0,np.where(np.diff(sv))[0]+1,len(sv)]; N=np.empty((len(f)*3,3)); ca=math.cos(math.radians(36))
    for a,b in zip(st[:-1],st[1:]): T=tri[a:b]; U=u[T]; M=(U@U.T)>ca; N[o[a:b]]=(M*ar[T][None])@U
    N/=np.linalg.norm(N,axis=1)[:,None]+1e-14; C=N0[f.ravel()]; bad=(C*N).sum(1)<math.cos(math.radians(52 if '_far' in n else (15 if n.startswith('suvhd') else 26))); bad&=np.repeat(ar,3)>0; C=np.where(bad[:,None],N,C)
    k=np.concatenate([f.ravel()[:,None],np.round(C/4e-3).astype(np.int64)],1); _,ix,iv=np.unique(k,axis=0,return_index=True,return_inverse=True); src=f.ravel()[ix]; new={}
    for a,i in at.items():
        x=C[ix].astype('<f4') if a=='NORMAL' else np.array(g.arr(i))[src]; j=dict(g.j['accessors'][i]); j['count']=len(ix); g.j['accessors'].append(j); m=len(g.j['accessors'])-1; g.new[m]=(x,34962); new[a]=m
    q['attributes']=new; q['indices']=g.put(iv.ravel().astype('<u4'),'SCALAR',tgt=34963); g.save(p); print(n,'corners changed %.1f%%'%(bad.mean()*100),'area share %.1f%%'%(np.repeat(ar,3)[bad].sum()/ar.sum()/3*100),'verts',len(P),'->',len(ix))
