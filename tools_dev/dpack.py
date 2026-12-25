import cv2,numpy as np,sys,glob,os,shutil,re
B='/home/claude/build/decor/'; G='/home/claude/game/assets/decor/'
ids=sys.argv[1:] or [os.path.basename(f)[:-5] for f in glob.glob(B+'*.json')]
for c in ids:
    r=lambda k:cv2.imread(B+c+'_'+k+'.png'); b=r('base'); ao=r('ao')[...,0]; n=r('normal'); ro=r('rough')[...,0]; me=r('metal')[...,0]
    if c=='urn': g=(b.max(2).astype(int)-b.min(2)<26)&(b.max(2)>70); ao=np.where(g,np.maximum(ao,190),ao).astype('u1')
    cv2.imwrite(G+c+'_a.png',np.dstack([b,ao])); s_=np.dstack([ro,n[...,1],n[...,2],me]); cv2.imwrite(G+c+'_s.png',cv2.resize(s_,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA)); shutil.copy(B+c+'.glb',G+c+'.glb')
for k in range(3): shutil.copy(B+'ad%d.png'%k,G)
print(len(ids),'packed')
