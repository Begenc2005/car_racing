import numpy as np,pickle,json,cv2
from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
import mod2; from mod2 import simp,LAY,TX,TN,tex,MID
D=pickle.load(open('modl.pkl','rb')); O='/home/claude/game/build_src/'; f=open(O+'fronts.bin','wb'); man=[]
def comp(I,n): g=coo_matrix((np.ones(len(I)*2),(np.r_[I[:,0],I[:,1]],np.r_[I[:,1],I[:,2]])),shape=(n,n)); return connected_components(g,directed=False)[1]
def put(name,lod,p,n,uv,uv2,c,I,t=None):
    I=I[:,[0,2,1]].astype('<i4'); u,inv=np.unique(I,return_inverse=True); I=inv.reshape(-1,3).astype('<i4'); p,n,uv,uv2,c=[a[u] for a in(p,n,uv,uv2,c)]; t=t[u] if t is not None else None
    e=dict(name=name,lod=lod,off=f.tell(),nv=len(p),ni=len(I)*3,tan=t is not None)
    for a in(p,n,uv,uv2,c)+((t,) if t is not None else ()): f.write(a.astype('<f4').tobytes())
    f.write(I.tobytes()); man.append(e); return len(I)
for i,(k,d) in enumerate(D.items()):
    a=d['l0']; p,n,uv,lay,fl,ao,T,hs,I,wall=[a[q] for q in('p','n','uv','lay','fl','ao','t','hs','I','wall')]; wall=np.isin(np.round(lay).astype(int),np.flatnonzero(mod2.isw))
    # surfaces that are inside out in the source: give them an outward side
    import sys; sys.path.append('/tmp'); from ras import shot; px=20.; v1=shot(p,I,np.arange(len(I)),((1,0,0),(0,1,0),(0,0,1)),int(d['w']*px),int(d['H']*px),px,center=(d['w']/2,d['H']/2,0),cull=False,number=False)[1]; v=v1[v1>=0]; g=np.cross(p[I[:,1]]-p[I[:,0]],p[I[:,2]]-p[I[:,0]]); bk=np.unique(v[(g[v,2]<0)&np.isin(np.round(lay[I[v,0]]).astype(int),[0,1,2,3,7,8])])
    if len(bk): J=I[bk]; u,iv=np.unique(J,return_inverse=True); b=len(p); p=np.concatenate([p,p[u]]); n=np.concatenate([n,-n[u]]); uv=np.concatenate([uv,uv[u]]); lay=np.r_[lay,lay[u]]; fl=np.r_[fl,fl[u]]; ao=np.r_[ao,np.maximum(ao[u],.45)]; T=np.concatenate([T,T[u]]); hs=np.r_[hs,-hs[u]]; I=np.concatenate([I,iv.reshape(-1,3)[:,[0,2,1]]+b]); print('inside out',k,len(bk)); wall=np.isin(np.round(lay).astype(int),np.flatnonzero(mod2.isw))
    if False:    # the source has no front wall between the ground floor windows: build it, with the openings left free
        import cv2; q=20.; W_,H_=int(d['w']*q),int(d['H']*q); v1=shot(p,I,np.arange(len(I)),((1,0,0),(0,1,0),(0,0,1)),W_,H_,q,center=(d['w']/2,d['H']/2,0),cull=True,number=False)[1]; z=np.where(v1>=0,p[I[np.maximum(v1,0)]][...,2].mean(-1),-9.); yy=(H_-.5-np.arange(H_))/q; M=((z<-1.6)&(yy[:,None]>1.5)&(yy[:,None]<6.8)).astype(np.uint8); M=cv2.dilate(M,np.ones((5,5),np.uint8)); up=z[(yy>8)&(yy<14)]; z0=float(np.median(up[up>-1.]))
        R_=[]; M2=M.copy()
        while M2.any():
            r0,c0=np.argwhere(M2)[0]; c1=c0
            while c1<W_ and M2[r0,c1]: c1+=1
            r1=r0
            while r1<H_ and M2[r1,c0:c1].all(): r1+=1
            M2[r0:r1,c0:c1]=0; R_.append((c0/q,c1/q,(H_-r1)/q,(H_-r0)/q))
        b=len(p); Q=np.array([[[x0,y0,z0],[x1,y0,z0],[x1,y1,z0],[x0,y1,z0]] for x0,x1,y0,y1 in R_]).reshape(-1,3); m_=len(Q); p=np.concatenate([p,Q]); n=np.concatenate([n,np.tile([0,0,1.],(m_,1))]); uv=np.concatenate([uv,np.column_stack([Q[:,0]*.42,-Q[:,1]*.42])]); lay=np.r_[lay,np.full(m_,1.)]; fl=np.r_[fl,np.zeros(m_)]; ao=np.r_[ao,np.full(m_,.8)]; T=np.concatenate([T,np.tile([1.,0,0],(m_,1))]); hs=np.r_[hs,np.full(m_,hs[np.round(lay[:len(hs)]).astype(int)==1][0])]; I=np.concatenate([I,np.concatenate([np.array([[0,1,2],[0,2,3]])+b+4*i for i in range(len(R_))])]); wall=np.isin(np.round(lay).astype(int),np.flatnonzero(mod2.isw)); print('wall filled',k,len(R_),'at',round(z0,2))
    c=comp(I,len(p)); mn=np.full((c.max()+1,2),1e9); np.minimum.at(mn,c,uv); uv=uv-np.floor(mn[c]); uv2=np.column_stack([lay,fl]); col=np.column_stack([ao,wall*1.,0*ao,0*ao+1]); cap=(np.abs(n[:,0])>.9999)&(ao==.85)&(np.round(lay)==1); tt=np.column_stack([T,np.where(cap,hs,-hs)])
    n0=put(k,0,p,n,uv,uv2,col,I,tt)
    at=np.column_stack([n,uv,lay,fl]); J=simp(p,at,[.12,.12,.12,.12,.12,20,20],I,max(5200,min(12000,int(620*d['w']))),.06); n1=put(k,1,p,n,uv,uv2,col,J,tt)
    r=[]
    for lod,q in((2,d['l1']),(3,d['l2']),(4,d['l3'])): m=len(q['p']); r.append(put(k,lod,q['p'],q['n'],q['uv'],np.column_stack([np.full(m,i),q['cap']]),np.ones((m,4)),q['I']))
    print(k,n0,n1,r,'uvmax %.0f'%np.abs(uv).max())
f.close(); json.dump(man,open(O+'fronts.json','w'))
import os; os.makedirs(O+'fr',exist_ok=True)
def unbrand(a): # jar and tin labels of the bakery window: colours stay, lettering goes
    f=1024/600.; bl=cv2.GaussianBlur(a[...,:3],(0,0),13)
    for x0,y0,x1,y1 in((225,100,330,186),(462,152,592,211),(488,3,512,60),(268,28,326,58),(368,12,415,50),(358,78,408,128),(494,84,540,136),(518,4,595,42)):
        x0,y0,x1,y1=[int(round(q*f)) for q in(x0,y0,x1,y1)]; a[y0:y1,x0:x1,:3]=bl[y0:y1,x0:x1]
    return a
i_=LAY.index('MASTER_Boulangerie'); TX[i_]=unbrand(TX[i_].copy())
for l in range(len(LAY)):
    a=TX[l].copy()
    if LAY[l] not in('MASTER_Forge_Metal','MASTER_Curtains','MASTER_Side_Letters'): a[...,3]=255
    else: # bleed colour under the cut-out
        m=a[...,3]<40; bl=cv2.inpaint(cv2.resize(a[...,:3],(256,256),interpolation=cv2.INTER_AREA),cv2.resize(m.astype(np.uint8),(256,256),interpolation=cv2.INTER_NEAREST),3,cv2.INPAINT_TELEA); a[m,:3]=cv2.resize(bl,(1024,1024))[m]
    cv2.imwrite(O+'fr/a_%02d.png'%l,a[...,[2,1,0,3]]); q=cv2.resize(TN[l],(512,512),interpolation=cv2.INTER_AREA); cv2.imwrite(O+'fr/n_%02d.png'%l,np.dstack([np.full((512,512),255,np.uint8),255-q[...,1],q[...,0]]))
for i,k in enumerate(D):
    for q in(0,1): os.system(f'cp out/{k}_t{q}.png {O}fr/b{q}_{i:02d}.png')
print(len(LAY),len(D))
