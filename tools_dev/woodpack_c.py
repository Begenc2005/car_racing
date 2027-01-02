# woodpack.py : baked trees -> build_src/wood.{bin,json}, textures, one sheet with every tree from four sides (colour; normal + shade + light from behind; light from right, left, above, viewer)
import numpy as np,json,cv2,os,shutil,sys
O='/home/claude/build/wood/out/'; G='/home/claude/game/'; CF=json.load(open('/home/claude/build/wood/cfg.json')); M=['juniper','pinyon','oak','silver','birch','maple','pine']; import glob
import fast_simplification as fs; from scipy.spatial import cKDTree
def fixwood(m):      # second model: limbs simplified further from the first one
    z0=np.load(O+m+'_0.npz'); z=np.load(O+m+'_1.npz'); tg=CF[m]['wood'][1]; nb=int((z['c'][:,0]<.5).sum()); 
    if (z['i'].max(1)<nb).sum()<tg*1.3: return
    n0=int((z0['c'][:,0]<.5).sum()); I0=z0['i'][z0['i'].max(1)<n0]; 
    for ag in(5,7,9):
        p,i=fs.simplify(z0['p'][:n0].astype('f4'),I0.astype('i4'),target_count=tg,agg=ag)
        if len(i)<tg*1.4: break
    j=cKDTree(z0['p'][:n0]).query(p)[1]; q={}
    for k in('p','n','u','c','v'): q[k]=np.concatenate([p if k=='p' else z0[k][:n0][j],z[k][nb:]]).astype('f4')
    q['i']=np.concatenate([i,z['i'][z['i'].min(1)>=nb]-nb+len(p)]).astype('i4'); np.savez(O+m+'_1.npz',**q); print('wood',m,len(i))
e8=lambda a:(np.clip(a,0,1)*255+.5).astype('u1')
f=open(G+'build_src/wood_c.bin','wb'); man=[]
for m in M[:2]:
    if not os.path.exists(O+m+'_1.npz'): print('missing',m); continue
    fixwood(m)
    for l in(0,1):
        z=np.load(O+m+'_%d.npz'%l); nv=len(z['p']); I=z['i'][:,::-1]; v=z['v']; man.append(dict(name=m,lod=l,off=f.tell(),nv=nv,ni=I.size)); f.write(z['p'].astype('<f4').tobytes()); f.write(z['n'].astype('<f4').tobytes()); f.write(z['u'].astype('<f4').tobytes()); f.write(np.stack([v[:,4],z['c'][:,2]],1).astype('<f4').tobytes()); f.write(e8(z['c']).tobytes()); f.write(e8(v[:,:4]).tobytes()); f.write(I.astype('<i4').tobytes())
    if '--mesh' not in sys.argv:
        [cv2.imwrite(G+'assets/tex/w_%s%s.png'%(m,q),cv2.resize(cv2.imread(O+m+q+'.png',-1),(2048,2048),interpolation=cv2.INTER_AREA)) for q in('','_d')]
        b=cv2.imdecode(np.fromfile('/home/claude/assets/ph/tex/bark_brown_02/Diffuse.jpg' if os.path.exists('/home/claude/assets/ph/tex/bark_brown_02/Diffuse.jpg') else sorted(glob.glob('/home/claude/build/wood/'+CF[m]['bark']))[0],'u1'),1); b=np.clip(cv2.resize(b,(1024,1024),interpolation=cv2.INTER_AREA).astype('f4')*CF[m].get('barkgain',1.),0,255); cv2.imwrite(G+'assets/tex/w_%s_bark.jpg'%m,b.astype('u1'),[1,93])
json.dump(man,open(G+'build_src/wood_c.json','w'))
C=np.zeros((5*512,8*256,4),'u1'); N=np.zeros_like(C); V=np.zeros_like(C); size=[]
old=cv2.imread('/home/claude/build/land_trees_old.png',-1); on=cv2.imread('/home/claude/build/land_trees_n_old.png',-1)
for i,m in enumerate(M+['cypress','palm']):
    for v in range(4):
        x=((i*4+v)%8)*256; y=((i*4+v)//8)*512
        if m in M:
            if not os.path.exists(O+m+'_far0.npz'): continue
            z=np.load(O+m+'_far%d.npz'%v); c=np.dstack([e8(np.clip(z['c'],0,1)**(1/2.2)),e8(z['a']*1.12)]); n=np.dstack([e8(z['n']),e8(z['ao']),e8(z['v'][...,4])]); q=e8(z['v'][...,:4])
        else:
            k=5 if m=='cypress' else 6; w=v&1; c=old[w*512:(w+1)*512,k*256:(k+1)*256][...,[2,1,0,3]].copy(); n0=on[w*512:(w+1)*512,k*256:(k+1)*256]; n0=n0[...,2::-1]; a=n0[...,2]/255.; nx=n0[...,0]/127.5-1; ny=n0[...,1]/127.5-1; n=np.dstack([n0[...,:2],n0[...,2],e8(a*.35)]); q=np.dstack([e8(a*(.55+.45*nx)),e8(a*(.55-.45*nx)),e8(a*(.75+.25*ny)),e8(a*.85)])
            if v>1: c=c[:,::-1]; n=n[:,::-1].copy(); n[...,0]=255-n[...,0]; q=q[:,::-1][...,[1,0,2,3]]
        C[y:y+512,x:x+256]=c; N[y:y+512,x:x+256]=n; V[y:y+512,x:x+256]=q
    size.append(json.load(open(O+m+'.json'))['S'] if m in M and os.path.exists(O+m+'.json') else {'cypress':11.4,'palm':14.0}.get(m,17.))
for a,nm in((C,''),(N,'_n'),(V,'_v')): cv2.imwrite(G+'assets/tex/wood_far_c%s.png'%nm,a[...,[2,1,0,3]])
print('sizes',[round(s,2) for s in size],'meshes',[(e['name'],e['lod'],e['nv'],e['ni']//3) for e in man]); json.dump(dict(size=size,crown={m:json.load(open(O+m+'.json'))['crown'] for m in M if os.path.exists(O+m+'.json')}),open(G+'data/wood_c.json','w'))
