import sys,glob,numpy as np,cv2; sys.path.insert(0,'/home/claude/eye'); from eye import *
F=sys.argv[1:]; I=[cv2.imread(f) for f in F]
def crop(im): h,w=im.shape[:2]; return im[int(h*.12):int(h*.80),int(w*.32):int(w*.32)+int(h*.68)]
def sc(im): e=emb(im); return 100*(np.sort(TP@e)[-2:].mean()-np.sort(TG@e)[-2:].mean())
C=[crop(i).astype(np.float32)/255 for i in I]; lum=lambda x:(x@np.array([.0722,.7152,.2126],np.float32))[...,None]
rng=np.random.default_rng(1)
def grain(s): return lambda x:x+cv2.GaussianBlur(rng.normal(0,s,x.shape[:2]).astype(np.float32),(0,0),.7)[...,None]*2.2*np.sqrt(np.clip(lum(x),.02,1))
def sat(k): return lambda x:lum(x)+(x-lum(x))*k
def con(k): return lambda x:np.clip(.5+(x-.5)*k,0,1)
def gam(g): return lambda x:np.clip(x,0,1)**g
def blur(s): return lambda x:cv2.GaussianBlur(x,(0,0),s)
def lift(a): return lambda x:x*(1-a)+a
def wb(b,r): return lambda x:x*np.array([b,1,r],np.float32)
def sharp(a,s=1.2): return lambda x:x+a*(x-cv2.GaussianBlur(x,(0,0),s))
def glare(a): return lambda x:x+a*(cv2.GaussianBlur(np.maximum(x-.55,0),(0,0),40)+.5*cv2.GaussianBlur(np.maximum(x-.6,0),(0,0),10))
def toe(a): return lambda x:x*x/(x+a)*(1+a)
def shoulder(x): return 1-np.exp(-x*1.6)*(1-0) if False else np.clip(x*1.15,0,None)/(1+.15*np.clip(x*1.15,0,None)**2)
def jpg(q): return lambda x:cv2.imdecode(cv2.imencode('.jpg',np.clip(x*255,0,255).astype(np.uint8),[1,q])[1],1).astype(np.float32)/255
def seq(*f):
    def g(x):
        for a in f: x=a(x)
        return x
    return g
V={'none':lambda x:x,'grain.02':grain(.02),'grain.05':grain(.05),'sat.75':sat(.75),'sat.9':sat(.9),'sat1.15':sat(1.15),'con.85':con(.85),'con1.15':con(1.15),'con1.3':con(1.3),'gam.8':gam(.8),'gam1.2':gam(1.2),'blur.8':blur(.8),'blur1.4':blur(1.4),'lift.05':lift(.05),'warm':wb(.92,1.06),'cool':wb(1.06,.95),'sharp.5':sharp(.5),'sharp1':sharp(1.),'glare.3':glare(.3),'glare.8':glare(.8),'toe.05':toe(.05),'bright1.25':lambda x:x*1.25,'bright.8':lambda x:x*.8,'jpg50':jpg(50),'mix1':seq(sat(.85),grain(.03),lift(.02)),'mix2':seq(sat(.85),con(1.15),grain(.03))}
if __name__=='__main__':
    b=None
    for n,f in V.items():
        s=np.array([sc((np.clip(f(c),0,1)*255).astype(np.uint8)) for c in C]); b=s if b is None else b; print('%-10s %6.2f  %+.2f  '%(n,s.mean(),(s-b).mean()),' '.join('%+.1f'%q for q in s-b),flush=True)
