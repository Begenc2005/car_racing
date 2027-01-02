# the real canyon: 1 m laser scan (USGS 3DEP, public domain) -> 2 m heights above the river; river bed
import numpy as np,cv2,scipy.ndimage as nd
A=np.load('src/dem1.npy'); m=np.isnan(A)
if m.any(): i=nd.distance_transform_edt(m,return_distances=False,return_indices=True); A=A[tuple(i)]
P=np.load('src/naip1.npy')
A=A[:,:]; N=8704
# river: the scan is levelled there, and the photo shows water
g=np.hypot(nd.sobel(A,0),nd.sobel(A,1))/8; flat=(g<.0025)&(A<1235); flat=nd.binary_opening(flat,iterations=2); l,c=nd.label(flat); sz=np.bincount(l.ravel()); sz[0]=0; print('flat parts',np.sort(sz)[::-1][:12]); w=np.isin(l,np.where(sz>15000)[0]); w=nd.binary_closing(w,iterations=4); w=nd.binary_fill_holes(w) if False else w
print('water km2',w.sum()/1e6,'levels',A[w].min(),A[w].max())
# level of the river, spread over the whole square
s=16; lv=np.where(w,A,0); a=cv2.resize(lv.astype(np.float32),(N//s,N//s),interpolation=cv2.INTER_AREA); b=cv2.resize(w.astype(np.float32),(N//s,N//s),interpolation=cv2.INTER_AREA); pt=b>.3; v=np.where(pt,a/np.maximum(b,1e-3),0); ii=nd.distance_transform_edt(~pt,return_distances=False,return_indices=True); L=v[tuple(ii)]
for k in range(3): L=nd.gaussian_filter(L,22)
L=cv2.resize(L,(N,N),interpolation=cv2.INTER_CUBIC); print('level',L.min(),L.max()); H=A-L
d=nd.distance_transform_edt(w); bed=-np.minimum(.15+d*.11,4.5); k=np.clip(d/2,0,1); H=np.where(w,np.minimum(H,0)*0+bed,np.maximum(H,.25))
H=H[256:-256,256:-256]; w=w[256:-256,256:-256]; h=H.reshape(4096,2,4096,2).mean((1,3)).astype(np.float32); h.tofile('out/core.bin'); W=w.reshape(4096,2,4096,2).mean((1,3)).astype(np.float32); np.save('out/water.npy',W); np.save('out/level.npy',L[::64,::64]); print('heights',h.min(),h.max(),h.mean())
p=P[256:-256,256:-256,:3]; p=p.reshape(4096,2,4096,2,3).mean((1,3)).astype(np.uint8); np.save('out/photo.npy',p)
