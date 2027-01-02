import numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates
d=np.load('src/dem1.npy',mmap_mode='r')[:8704,:8704]; p=np.load('src/naip1.npy',mmap_mode='r')
from scipy.ndimage import distance_transform_edt
def b(a): a=np.asarray(a,np.float32); return np.nanmean(a.reshape(544,16,544,16),(1,3))
h=b(d); i=distance_transform_edt(~np.isfinite(h),return_distances=False,return_indices=True); h=h[i[0],i[1]]; g=[b(p[...,c]) for c in range(4)]; lum=(g[0]+g[1]+g[2])/3; L=np.log(np.maximum(lum,4)); L-=gaussian_filter(L,20)
gz,gx=np.gradient(h,16.); n=np.stack([-gx,np.ones_like(gx),-gz],-1); n/=np.linalg.norm(n,axis=-1,keepdims=True)
Y,X=np.mgrid[0:544,0:544].astype(np.float32)
def vis(az,el):
    sx,sz=np.sin(az),-np.cos(az); t=np.tan(el); o=np.ones_like(h)
    for k in range(1,34): r=k*1.; q=map_coordinates(h,[Y+sz*r,X+sx*r],order=1,mode='nearest'); o=np.minimum(o,np.clip((h+r*16*t-q)/6+.5,0,1))
    return o
B=[]
for az in range(100,261,20):
    for el in (30,40,50,60,70):
        a,e=np.radians(az),np.radians(el); s=np.array([np.sin(a)*np.cos(e),np.sin(e),-np.cos(a)*np.cos(e)]); I=np.maximum(n@s,0)*vis(a,e)+.25; l=np.log(I); l-=gaussian_filter(l,20); B.append((np.corrcoef(l.ravel(),L.ravel())[0,1],az,el))
B.sort(); print(B[-6:]); c,az0,el0=B[-1]; B=[]
for az in range(az0-15,az0+16,5):
    for el in range(el0-9,el0+10,3):
        a,e=np.radians(az),np.radians(el); s=np.array([np.sin(a)*np.cos(e),np.sin(e),-np.cos(a)*np.cos(e)]); I=np.maximum(n@s,0)*vis(a,e)+.25; l=np.log(I); l-=gaussian_filter(l,20); B.append((np.corrcoef(l.ravel(),L.ravel())[0,1],az,el))
B.sort(); print(B[-5:])
