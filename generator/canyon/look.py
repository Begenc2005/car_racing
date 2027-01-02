import sys,math,urllib.request,numpy as np,cv2
from pyproj import Transformer
def img(E,N,half,px,out,zone=32612):
    u='https://imagery.nationalmap.gov/arcgis/rest/services/USGSNAIPPlus/ImageServer/exportImage?bbox=%f,%f,%f,%f&bboxSR=%d&imageSR=%d&size=%d,%d&format=jpgpng&pixelType=U8&interpolation=RSP_BilinearInterpolation&f=image'%(E-half,N-half,E+half,N+half,zone,zone,px,px)
    b=urllib.request.urlopen(u,timeout=120).read(); im=cv2.imdecode(np.frombuffer(b,np.uint8),1); cv2.imwrite(out,im,[1,90]); return im
if __name__=='__main__':
    T=Transformer.from_crs(4326,32612,always_xy=True); L=[]
    for n,la,lo in (('shafer',38.455,-109.79),('zion',37.213,-112.95),('page',36.905,-111.49),('fisher',38.72,-109.33)):
        E,N=T.transform(lo,la); im=img(E,N,4096,1100,'/tmp/c_%s.jpg'%n); cv2.putText(im,'%s %.0f %.0f'%(n,E,N),(20,40),0,1,(255,255,255),2); L.append(im)
    cv2.imwrite('/tmp/cand.jpg',np.vstack([np.hstack(L[:2]),np.hstack(L[2:])]),[1,86])
