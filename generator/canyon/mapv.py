import numpy as np,cv2,json,pickle,os,sys
def base(S=1700):
    h=np.fromfile('out/core.bin',np.float32).reshape(4096,4096); gy,gx=np.gradient(h,2.); n=np.dstack([-gx,-gy,np.ones_like(h)]); n/=np.linalg.norm(n,axis=2,keepdims=True); s=np.clip(n@np.array([-.55,-.45,.70]),0,1)[...,None]; im=np.load('out/photo.npy').astype(np.float32)*(.55+.75*s)+12; im=cv2.resize(np.clip(im*1.15,0,255).astype(np.uint8),(S,S),interpolation=cv2.INTER_AREA)
    for k in range(-4,5):
        q=int((k*1000+4096)/8192*S); cv2.line(im,(q,0),(q,S),(255,255,255),1); cv2.line(im,(0,q),(S,q),(255,255,255),1); cv2.putText(im,str(k),(q+3,14),0,.5,(255,255,255),2); cv2.putText(im,str(k),(3,q-3),0,.5,(255,255,255),2)
    for lv,c in((15,(255,200,0)),(120,(0,200,0)),(250,(0,255,255)),(400,(0,140,255)),(560,(0,0,255))):
        m=(cv2.resize(h,(S,S),interpolation=cv2.INTER_AREA)>lv).astype(np.uint8); q,_=cv2.findContours(m,cv2.RETR_LIST,cv2.CHAIN_APPROX_NONE); q=[x for x in q if len(x)>90]; cv2.drawContours(im,q,-1,c,1)
    return im,lambda p:((np.asarray(p)+4096)/8192*S*8).astype(np.int32)
def real():
    R=[]
    for a,b,c in json.load(open('src/roads.json')):
        if 'label' in a or 'Trail' in a and 'Shafer Trail' not in b: continue
        for p in c: q=np.array(p); R.append((a,b,np.column_stack([q[:,0]-606400,4257000-q[:,1]])))
    return R
if __name__=='__main__':
    im,f=base()
    for a,b,q in real(): cv2.polylines(im,[f(q)],False,(255,0,255),2,cv2.LINE_AA,3)
    cv2.imwrite('/tmp/m.jpg',im,[1,88])
