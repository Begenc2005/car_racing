import numpy as np,cv2,time,urllib.request
from naip import CE,CN
def get(svc,E0,N1,w,px,f32):
    u='%s/exportImage?bbox=%f,%f,%f,%f&bboxSR=32612&imageSR=32612&size=%d,%d&format=%s&pixelType=%s&interpolation=RSP_BilinearInterpolation&f=image'%(svc,E0,N1-w,E0+w,N1,px,px,'tiff' if f32 else 'png','F32' if f32 else 'U8')
    for k in range(6):
        try: im=cv2.imdecode(np.frombuffer(urllib.request.urlopen(u,timeout=240).read(),np.uint8),cv2.IMREAD_UNCHANGED); assert im is not None and im.shape[0]==px; return im
        except Exception as e: print('retry',k,str(e)[:80],flush=True); time.sleep(5)
D='https://elevation.nationalmap.gov/arcgis/rest/services/3DEPElevation/ImageServer'; P='https://imagery.nationalmap.gov/arcgis/rest/services/USGSNAIPPlus/ImageServer'
def grid(svc,half,px,m,f32):
    w=2*half/m; k=px//m; R=[]
    for j in range(m): R.append(np.hstack([get(svc,CE-half+i*w,CN+half-j*w,w,k,f32) for i in range(m)]))
    return np.vstack(R)
a=grid(D,16384.,4096,2,True); np.save('src/farh.npy',a.astype(np.float32)); print(a.shape,a.min(),a.max(),flush=True)
a=grid(D,65536.,1024,2,True); np.save('src/wideh.npy',a.astype(np.float32)); print(a.shape,a.min(),a.max(),flush=True)
a=grid(P,16384.,4096,4,False); np.save('src/farp.npy',a[...,:3]); print(a.shape,flush=True)
a=grid(P,65536.,2048,2,False); np.save('src/widep.npy',a[...,:3]); print(a.shape,flush=True); cv2.imwrite('/tmp/far.jpg',np.hstack([cv2.resize(np.load('src/farp.npy'),(900,900),interpolation=cv2.INTER_AREA),cv2.resize(a[...,:3],(900,900),interpolation=cv2.INTER_AREA)]))
