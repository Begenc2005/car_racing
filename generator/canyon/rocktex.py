# real rock faces (photogrammetry, see tools/cliffort.py) made to repeat without a seam: near 7 m, middle 16 m, whole mountain side 430 m
import cv2,numpy as np
O='/home/claude/build/cliff/'; S='/home/claude/game/build_src/land/tex/'
def cut(C,ov):
    """C: ov x n cost, returns 0..1 mask along the cheapest path"""
    E=C.copy(); n=E.shape[1]
    for j in range(1,n): p=E[:,j-1]; m=np.minimum(p,np.minimum(np.r_[1e9,p[:-1]],np.r_[p[1:],1e9])); E[:,j]+=m
    i=int(E[:,-1].argmin()); P=np.zeros(n,int); P[-1]=i
    for j in range(n-2,-1,-1): lo=max(i-1,0); i=lo+int(E[lo:i+2,j].argmin()); P[j]=i
    return P
def tile(X,g,ov):
    """X h w c float, g h w guide; the last ov rows / columns are laid over the first"""
    for ax in(0,1):
        if ax: X=X.transpose(1,0,2); g=g.T
        a,b=X[:ov],X[-ov:]; ga,gb=g[:ov],g[-ov:]; C=cv2.GaussianBlur((ga-gb)**2,(0,0),2)+((a[...,:3]-b[...,:3])**2).sum(2)*2; P=cut(C.astype(np.float64)+1e-4,ov); r=np.arange(ov)[:,None]; m=np.clip((r-P[None])/14.+.5,0,1)[...,None].astype(np.float32)   # 0 above the path: old end, 1 below: own start
        t=b*(1-m)+a*m; X=np.concatenate([t,X[ov:-ov]],0); g=X[...,3]
        if ax: X=X.transpose(1,0,2)
    return X
def make(nm,box,out,flat,mean,gain,desat,rough):
    c=cv2.imread(O+'ort_%s_c.png'%nm,-1); n=cv2.imread(O+'ort_%s_n.png'%nm,-1); z=cv2.imread(O+'ort_%s_z.png'%nm,-1); z=(z if z.ndim==2 else z[...,0]).astype(np.float32)/65535; x0,y0,s=box
    sl=np.s_[y0:y0+s,x0:x0+s]; al=c[sl][...,3]; print(nm,'hole',float((al<250).mean())); a=(c[sl][...,:3].astype(np.float32)/255)**2.2; nn=n[sl][...,:3][...,::-1].astype(np.float32)/255*2-1; z=z[sl]
    hs=cv2.GaussianBlur(z,(0,0),s*.035,borderType=cv2.BORDER_REFLECT); h=z-hs; h/=h.std()*5+1e-6; cv=np.clip(.80+h*1.4,.25,1)   # relief without the large form
    l=a@np.float32([.1,.6,.3]); lo=cv2.GaussianBlur(l,(0,0),s*flat,borderType=cv2.BORDER_REFLECT); a*=((l.mean()/lo)**.85)[...,None]
    nn=nn-cv2.GaussianBlur(nn,(0,0),s*(.05 if out=='t10' else .10),borderType=cv2.BORDER_REFLECT)*.9; X=np.dstack([a,np.clip(.5+h,0,1),nn[...,0],nn[...,1],cv]).astype(np.float32); X=tile(X,X[...,3].copy(),int(s*.14)); X=cv2.resize(X[...,:4],(2048,2048),interpolation=cv2.INTER_AREA if X.shape[0]>2048 else cv2.INTER_CUBIC),cv2.resize(X[...,4:],(2048,2048),interpolation=cv2.INTER_AREA if X.shape[0]>2048 else cv2.INTER_CUBIC); A,B=X
    a=np.clip(A[...,:3],0,1); l=(a@np.float32([.1,.6,.3]))[...,None]; a=l+(a-l)*(1-desat); a*=mean/ (a@np.float32([.1,.6,.3])).mean(); a=np.clip((a/mean)**gain*mean,0,1); nx,ny=np.clip(B[...,0]*1.15,-1,1),np.clip(B[...,1]*1.15,-1,1); R=np.clip(rough+(l[...,0]/l.mean()-1)*-.08,.4,1)
    cv2.imwrite(S+out+'_a.png',np.dstack([np.clip(a**(1/2.2)*255,0,255),np.clip(A[...,3]*255,0,255)]).astype(np.uint8)); cv2.imwrite(S+out+'_n.png',np.clip(np.dstack([R*255,ny*127.5+127.5,nx*127.5+127.5,np.clip(B[...,2],0,1)*255]),0,255).astype(np.uint8)); print(out,'lin',a.reshape(-1,3).mean(0)[::-1].round(3))
make('near',(0,190,1660),'t04',.16,.150,1.0,.15,.86); make('mid',(30,420,1420),'t05',.20,.150,1.0,.10,.86); make('far',(110,0,2010),'t10',.30,.165,1.05,.05,.88)
if __name__=='__main__':
    P=[]
    for i in(4,5,10):
        a=cv2.imread(S+'t%02d_a.png'%i)[...,:3]; a=cv2.resize(a,(512,512),interpolation=cv2.INTER_AREA); n=cv2.resize(cv2.imread(S+'t%02d_n.png'%i),(512,512),interpolation=cv2.INTER_AREA)[...,:3]; P.append(np.vstack([np.tile(a,(2,1,1))[:768],cv2.resize(n,(512,512))])); P[-1]=np.hstack([P[-1],np.vstack([np.tile(a,(2,1,1))[:768],a])])[:,:760]
    cv2.imwrite('/tmp/t.jpg',np.hstack(P))
