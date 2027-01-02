# scanned rocks, logs and shrubs -> light meshes with shared texture layers
import json,numpy as np,cv2,os,meshoptimizer as mo
P='/home/claude/assets/ph/models/'; O='/home/claude/game/build_src/canyon/'
def load(m,pick=None):
    d=P+m+'/'; j=json.load(open(d+m+'.gltf')); bufs=[np.memmap(d+b['uri'],mode='r',dtype='u1') for b in j['buffers']]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; dt={5126:'f4',5125:'u4',5123:'u2',5121:'u1'}[a['componentType']]; c={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(bufs[v['buffer']],dt,a['count']*c,o).reshape(-1,c)
    R=[]
    for n in j['nodes']:
        if 'mesh' not in n: continue
        if pick and not any(q in n['name'] for q in pick): continue
        V=[];N=[];U=[];I=[];o=0
        for p in j['meshes'][n['mesh']]['primitives']:
            A=p['attributes']; v=acc(A['POSITION']).astype(np.float32); V.append(v); N.append(acc(A['NORMAL']).astype(np.float32)); U.append(acc(A['TEXCOORD_0']).astype(np.float32)); I.append(acc(p['indices']).ravel().astype(np.int64)+o); o+=len(v)
        s=np.array(n.get('scale',[1,1,1]),np.float32); R.append((n['name'],np.concatenate(V)*s,np.concatenate(N),np.concatenate(U),np.concatenate(I)))
    t={k:d+[i['uri'] for i in j['images'] if q in i['uri']][0] for k,q in(('d','diff'),('n','nor_gl')) if any(q in i['uri'] for i in j['images'])}; r=[i['uri'] for i in j['images'] if '_arm' in i['uri'] or 'rough' in i['uri']]; t['r']=d+r[0] if r else None; t['arm']=bool(r and '_arm' in r[0]); return R,t
def simp(v,n,u,i,tri,err=.6):
    if len(i)//3<=tri: return v,n,u,i
    idx=i.astype(np.uint32); dst=np.zeros_like(idx); vv=np.ascontiguousarray(v); c=mo.simplify(dst,idx,vv,target_index_count=tri*3,target_error=err)
    if c>tri*3*1.6: dst=np.zeros_like(idx); c=mo.simplify_sloppy(dst,idx,vv,target_index_count=tri*3,target_error=1.)
    q=dst[:c].astype(np.int64); w,b=np.unique(q,return_inverse=True); return v[w],n[w],u[w],b
def thin(v,n,u,i,tri,rng):
    """plants: keep whole leaves, fewer but larger"""
    T=i.reshape(-1,3); par=np.arange(len(v)); 
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    pos=np.round(v*20000).astype(np.int64); _,w=np.unique(pos,axis=0,return_inverse=True); w=w.ravel(); a=w[T]; g=coo_matrix((np.ones(len(T)*2),(np.r_[a[:,0],a[:,1]],np.r_[a[:,1],a[:,2]])),shape=(w.max()+1,)*2); k,l=connected_components(g,False); lt=l[a[:,0]]; cnt=np.bincount(lt,minlength=k); f=min(1,tri/len(T)); 
    if f>=1: return v,n,u,i
    order=rng.permutation(k); acc_=np.cumsum(cnt[order]); keep=set(order[acc_<=tri].tolist()) or {int(order[0])}; m=np.isin(lt,list(keep)); T=T[m]; s=min(f**-.36,1.55); lv=l[w]; cen=np.stack([np.bincount(lv,v[:,c],k)/np.maximum(np.bincount(lv,minlength=k),1) for c in range(3)],1)[lv]; v2=cen+(v-cen)*s; q,b=np.unique(T,return_inverse=True); return v2[q].astype(np.float32),n[q],u[q],b.ravel()
TEX=[]; J=[]; f=open(O+'scan_mesh.bin','wb'); rng=np.random.default_rng(2)
def tex(t,kind,res=1024):
    d=cv2.resize(cv2.imread(t['d'],-1),(res,res),interpolation=cv2.INTER_AREA); al=np.full((res,res),255,np.uint8)
    if d.shape[2]==4: al=d[...,3]
    af=os.path.dirname(t['n'])+'/../alpha_alpha.png'
    if kind=='plant' and os.path.exists(af):
        al=cv2.resize(cv2.imread(af,0),(res,res),interpolation=cv2.INTER_AREA); m=(al>140).astype(np.uint8); q=d[...,:3].astype(np.float32); w=cv2.erode(m,np.ones((3,3),np.uint8)).astype(np.float32); acc=q*w[...,None]; ww=w.copy()
        for r in(3,9,27): b=cv2.GaussianBlur(acc,(0,0),r); bw=cv2.GaussianBlur(ww,(0,0),r)[...,None]; q=np.where((w>0)[...,None],q,b/np.maximum(bw,1e-4)); f=(bw[...,0]>.02)&(w==0); acc=np.where(f[...,None],q,acc); ww=np.where(f,1.,ww); w=np.maximum(w,f)
        tg=dict(searsia_burchellii=(58,82,72),searsia_lucida=(54,86,70),wild_rooibos_bush=(92,122,120),didelta_spinosa=(96,132,122),othonna_cerarioides=(84,112,108)).get(os.path.basename(os.path.dirname(os.path.dirname(t['n'])))); mu=q[m>0].mean(0)
        if tg: q=np.clip(q*(np.array(tg,np.float32)/np.maximum(mu,4)),0,255)
        d=q.astype(np.uint8); print('alpha',os.path.basename(os.path.dirname(os.path.dirname(t['n']))),round(float(m.mean()),2),mu.round())
    n=cv2.resize(cv2.imread(t['n']),(res,res),interpolation=cv2.INTER_AREA); r=np.full((res,res),215,np.uint8); ao=np.full((res,res),255,np.uint8)
    if t['r']: q=cv2.resize(cv2.imread(t['r']),(res,res),interpolation=cv2.INTER_AREA); r=q[...,1]; ao=q[...,2] if t['arm'] else ao
    if kind=='rock': ao=(255*(.42+.58*(ao/255.)**.8)).astype(np.uint8)
    i=len(TEX); TEX.append(1); cv2.imwrite(O+'tex/s%02d_a.png'%i,np.dstack([d[...,:3],al])); cv2.imwrite(O+'tex/s%02d_n.png'%i,np.dstack([r,n[...,1],n[...,2],ao])); return i
def put(nm,v,n,u,i,lay,kind,lod):
    leaf=1. if kind=='plant' else 0.; h=max(v[:,1].max(),.01); c=np.column_stack([np.full(len(v),leaf),np.clip(.35+.65*v[:,1]/h,0,1) if leaf else np.ones(len(v)),np.clip(v[:,1]/h,0,1)*leaf,np.ones(len(v))]); u2=np.column_stack([np.full(len(v),float(lay)),np.zeros(len(v))]); J.append(dict(n='%s_%d'%(nm,lod),off=f.tell(),nv=len(v),ni=len(i))); [f.write(np.ascontiguousarray(x).astype(np.float32).tobytes()) for x in(v,n,u,u2,c)]; f.write(np.asarray(i).astype(np.int32).tobytes()); print(nm,lod,'tris',len(i)//3,'size',np.round(v.max(0)-v.min(0),2))
S=[('namaqualand_boulder_02',None,'rock',(1100,170)),('namaqualand_boulder_03',None,'rock',(1100,170)),('namaqualand_boulder_04',None,'rock',(1100,170)),('namaqualand_boulder_05',None,'rock',(900,150)),('namaqualand_boulder_06',None,'rock',(900,150)),('namaqualand_rocks_01',['_a'],'rock',(260,70)),('boulder_01',None,'rock',(900,160)),('rock_07',None,'rock',(500,100)),('dead_tree_trunk',None,'rock',(900,180)),('dead_tree_trunk_02',None,'rock',(1200,220)),('searsia_burchellii',['_large','_medium'],'plant',(7000,1700)),('searsia_lucida',['_a_'],'plant',(5200,1300)),('wild_rooibos_bush',['bush_a','bush_b'],'plant',(2400,800)),('didelta_spinosa',['_medium'],'plant',(3200,1100)),('othonna_cerarioides',['_c'],'plant',(2400,800)),('dry_branches_medium_01',['_a'],'rock',(700,140))]
for m,pick,kind,tr in S:
    try: R,t=load(m,pick)
    except Exception as e: print(m,'ERR',e); continue
    lay=tex(t,kind)
    for q,(nm,v,n,u,i) in enumerate(R[:3]):
        c=(v.min(0)+v.max(0))/2; v=v-np.array([c[0],v[:,1].min(),c[2]],np.float32); short=m.replace('namaqualand_','n').replace('_01','').replace('_','')+('abc'[q] if len(R)>1 else '')
        for lod in(0,1): a=(simp(v,n,u,i,tr[lod]) if kind=='rock' else thin(v,n,u,i,tr[lod],rng)); put(short,*a,lay,kind,lod)
json.dump(dict(mesh=J,layers=len(TEX)),open(O+'scan_mesh.json','w')); f.close()
