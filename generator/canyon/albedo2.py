import numpy as np,cv2
n=8704; A=np.load('/tmp/aux.npy',mmap_mode='r'); q=np.load('/tmp/K.npy'); K=q[:3]; s1=q[4]; p=np.load('src/naip1.npy',mmap_mode='r'); lin=lambda a:np.where(a<.04045,a/12.92,((a+.055)/1.055)**2.4); lut=lin(np.arange(256)/255.).astype(np.float32); out=np.zeros((n,n,3),np.uint8); mg=320; ref=None
def part(z0,z1,x0,x1):
    sl=(slice(z0,z1),slice(x0,x1)); direct,sky,up=[np.asarray(A[i][sl],np.float32)/255 for i in range(3)]; M=[]; H,W=direct.shape
    for c in range(3): a=lut[p[sl+(c,)]]; E=direct+K[c]*sky; M.append((a/np.maximum(E,K[c]*.45)*(s1+K[c])).astype(np.float32))
    steep=np.clip((.86-up)/.2,0,1); good=((direct>.35)).astype(np.float32); B=lambda a,r:cv2.resize(cv2.GaussianBlur(cv2.resize(a,(W//4,H//4),interpolation=cv2.INTER_AREA),(0,0),r/4),(W,H))
    g=(M[0]+M[1]+M[2])/3; cap=.75; ws=good*(.06+steep); wf=good*(1.02-steep); sh=np.clip((.42-direct)/.25,0,1); sh=np.maximum(sh,np.clip((g/np.maximum(B(np.minimum(g,cap),40.),1e-3)-1.45)/.5,0,1)*np.clip(steep*3,0,1)); sh=cv2.GaussianBlur(sh,(0,0),1.3); iw=(1-sh)*.999+.001; gl=(B(g*sh,7.)+1e-5)/(B(sh,7.)+1e-4); gl=np.where(sh>.02,gl,B(g,7.)+1e-4); det=np.clip(g/gl,.5,1.55)**.85
    fl=[]
    for w in(ws,wf):
        w2=B(w,26.)+1e-4; w3=B(w,85.)+1e-4; near=np.clip(w2*7,0,1); fl.append([(B(np.minimum(M[c],cap)*w,26.)/w2)*near+(B(np.minimum(M[c],cap)*w,85.)/w3)*(1-near) for c in range(3)])
    st=cv2.GaussianBlur(steep,(0,0),3.)
    for c in range(3): f=(fl[0][c]*st+fl[1][c]*(1-st))*det; M[c]=M[c]*(1-sh)+(f*.88+.12*np.minimum(M[c],f*1.5))*sh
    g=(M[0]+M[1]+M[2])/3; q=cv2.GaussianBlur(np.minimum(g,.7),(0,0),5.)/np.maximum(B(np.minimum(g,.7),60.),1e-3); up_=np.clip(.80/np.maximum(q,.2),1,2.6)     # large dark patches are shade that was missed, small ones are bushes
    hue=[B(np.minimum(M[c],.7),60.)/np.maximum(B(np.minimum(g,.7),60.),1e-3) for c in range(3)]; w=np.clip((up_-1)*2.5,0,1)
    return [(M[c]*(1-w*.7)+g*hue[c]*w*.7)*up_ for c in range(3)]
m=part(3000,5400,1000,3400); ref=float(np.median((m[0]+m[1]+m[2])/3)); print('ref',ref)
for z in range(0,n,2176):
    for x in range(0,n,2176):
        z0,z1,x0,x1=max(z-mg,0),min(z+2176+mg,n),max(x-mg,0),min(x+2176+mg,n); M=part(z0,z1,x0,x1); g=(M[0]+M[1]+M[2])/3
        for c in range(3): v=np.clip((g+(M[c]-g)*1.18)/ref*.205,0,1); v=np.clip((np.where(v<.0031308,v*12.92,1.055*v**(1/2.4)-.055))*255+.5,0,255).astype(np.uint8); out[z:z+2176,x:x+2176,c]=v[z-z0:z-z0+2176,x-x0:x-x0+2176]
np.save('out/alb1.npy',out[256:-256,256:-256]); cv2.imwrite('/tmp/alb.jpg',np.hstack([cv2.resize(out,(1100,1100),interpolation=cv2.INTER_AREA),out[4100:5200,700:1800]]))
