import numpy as np,cv2,sys,time,urllib.request
from concurrent.futures import ThreadPoolExecutor
CE,CN=606400.,4257000.; S=4352; n=2176
def get(E0,N1,w,px):
    u='https://imagery.nationalmap.gov/arcgis/rest/services/USGSNAIPPlus/ImageServer/exportImage?bbox=%f,%f,%f,%f&bboxSR=32612&imageSR=32612&size=%d,%d&format=png&pixelType=U8&interpolation=RSP_BilinearInterpolation&f=image'%(E0,N1-w,E0+w,N1,px,px)
    for k in range(6):
        try: im=cv2.imdecode(np.frombuffer(urllib.request.urlopen(u,timeout=180).read(),np.uint8),cv2.IMREAD_UNCHANGED); assert im is not None and im.shape[0]==px; return im
        except Exception as e: print('retry',k,str(e)[:60],flush=True); time.sleep(4)
if __name__=='__main__':
    A=np.zeros((8704,8704,4),np.uint8)
    def f(ij):
        j,i=ij; im=get(CE-S+i*n,CN+S-j*n,n,n); A[j*n:(j+1)*n,i*n:(i+1)*n,:im.shape[2]]=im; return im.shape
    with ThreadPoolExecutor(4) as ex: print(set(ex.map(f,[(j,i) for j in range(4) for i in range(4)])))
    np.save('src/naip1.npy',A); print(A.reshape(-1,4).mean(0)); cv2.imwrite('/tmp/naip.jpg',cv2.resize(A[...,:3],(2000,2000),interpolation=cv2.INTER_AREA),[1,88])
