import rasterio,numpy as np,json,urllib.request,urllib.parse,sys
from rasterio.windows import from_bounds
from rasterio.merge import merge
CE,CN=606400.,4257000.; H=4096
b=(CE-H-256,CN-H-256,CE+H+256,CN+H+256)
import glob; U=sorted(glob.glob('src/tif/*.tif'))
n=int(2*(H+256)); A=np.full((n,n),np.nan,np.float32)
for u in sorted(U,key=lambda s:'WestEast' not in s):
    with rasterio.open('src/tif/'+u.split('/')[-1]) as d:
        w=from_bounds(*b,d.transform); t=d.transform; k=1
        x0=max(b[0],d.bounds.left);x1=min(b[2],d.bounds.right);y0=max(b[1],d.bounds.bottom);y1=min(b[3],d.bounds.top)
        if x0>=x1 or y0>=y1: continue
        w=from_bounds(x0,y0,x1,y1,d.transform); a=d.read(1,window=w,out_shape=(int(y1-y0),int(x1-x0))).astype(np.float32); a[a<-1000]=np.nan; a[a==d.nodata]=np.nan
        j=int(b[3]-y1); i=int(x0-b[0]); s=A[j:j+a.shape[0],i:i+a.shape[1]]; m=np.isnan(s); s[m]=a[m]; print(u[-50:],d.res,a.shape,'filled',100*(1-np.isnan(A).mean()),flush=True)
np.save('src/dem1.npy',A); print(np.nanmin(A),np.nanmax(A),np.isnan(A).sum())
