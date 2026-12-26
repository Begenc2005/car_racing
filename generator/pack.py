import numpy as np,pickle,json,cv2,os,sys
G='/home/claude/game/'; O=G+'build_src/gi/'; os.makedirs(O,exist_ok=True); TOD=['day','golden','overcast','dusk','night']
m=pickle.load(open('meta.pkl','rb')); nq=int(m['inv'].max())+1; v=np.fromfile('out_v.bin',np.float32).reshape(nq,5,3); R=4096
def rgbe(c):
    c=np.clip(c,0,65408).astype(np.float64); mx=np.maximum(c.max(-1),1e-9); e=np.maximum(-16,np.floor(np.log2(mx)))+16; d=2.0**(e-24); mm=np.floor(mx/d+.5); e=np.where(mm==512,e+1,e); d=2.0**(e-24); q=np.clip(np.floor(c/d[...,None]+.5),0,511).astype(np.uint32); return q[...,0]|(q[...,1]<<9)|(q[...,2]<<18)|(e.astype(np.uint32)<<27)
offs={}; 
for k,o,n in m['order']: offs['%s_%d_%d'%(k[0],k[1][0],k[1][1])]=int(o)
N=len(m['inv']); H_=(N+2047)//2048; json.dump(dict(off=offs,h=H_,refl=np.round(m['Pr'],2).tolist(),fronts=[int(q) for q in m['fronts']]),open(G+'data/gi.json','w'),separators=(',',':'))
g=np.fromfile('out_g.bin',np.float32).reshape(-1,5,3); p=np.fromfile('out_p.bin',np.float32).reshape(-1,5,6,3); r=np.fromfile('out_r.bin',np.float32).reshape(5,len(m['Pr']),128,128,3)
def fill(im,ok,it):
    im=im.copy(); ok=ok.astype(np.float32); 
    lv=[(im*ok[...,None],ok)]
    while min(lv[-1][0].shape[:2])>8: a,w=lv[-1]; lv.append((cv2.resize(a,(a.shape[1]//2,a.shape[0]//2),interpolation=cv2.INTER_AREA),cv2.resize(w,(w.shape[1]//2,w.shape[0]//2),interpolation=cv2.INTER_AREA)))
    a,w=lv[-1]; c=a/np.maximum(w,1e-6)[...,None]
    for a,w in lv[-2::-1]:
        u=cv2.resize(c,(a.shape[1],a.shape[0]),interpolation=cv2.INTER_LINEAR); k=np.clip(w*4,0,1)[...,None]; c=np.where(w[...,None]>1e-4,a/np.maximum(w,1e-4)[...,None],0)*k+u*(1-k)
    return c
import ctypes
lib=ctypes.CDLL('/home/claude/gi/bc6.so'); lib.enc.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_void_p]
def bc6(im,mips):
    im=np.ascontiguousarray(im,np.float32); out=[]
    while 1:
        h,w=im.shape[:2]; o=np.zeros(((h+3)//4)*((w+3)//4)*16,np.uint8); lib.enc(im.ctypes.data,w,h,o.ctypes.data); out.append(o)
        if not mips or (w==1 and h==1): break
        im=np.ascontiguousarray(cv2.resize(im,(max(w//2,1),max(h//2,1)),interpolation=cv2.INTER_AREA),np.float32)
    return np.concatenate(out)
for t,nm in enumerate(TOD):
    parts=[]; q=np.zeros(H_*2048,np.uint32); q[:N]=rgbe(v[:,t])[m['inv']]; parts.append(q.view(np.uint8))
    im=np.zeros((R*R,3),np.float32); im[m['gi']]=g[:,t]; im=fill(im.reshape(R,R,3),m['mask'],0); im=cv2.GaussianBlur(im,(0,0),.55); parts.append(bc6(im,True))
    for k in range(6):
        a=np.zeros((1024*1024,3),np.float32); a[m['pi']]=p[:,t,k]; ok=np.zeros(1024*1024,bool); ok[m['pi']]=True; a=fill(a.reshape(1024,1024,3),ok.reshape(1024,1024),0); parts.append(bc6(cv2.GaussianBlur(a,(0,0),.8),False))
    for k in range(len(m['Pr'])): parts.append(bc6(r[t,k],True))
    d=np.concatenate(parts); d.tofile(O+nm+'.raw'); print(nm,[len(x) for x in parts[:3]],len(parts[-1]),len(d)/1e6,flush=True)
