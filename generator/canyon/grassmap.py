# grass height in the spare channel of the crop map (run after every maps.py; place.py does the same at its end)
import numpy as np
n=4096; rdf=lambda f:np.fromfile('out/%s.bin'%f,np.float32).reshape(n,n); h=rdf('land'); rd=rdf('rd'); dens=rdf('dens'); fld=rdf('fld'); kind=np.load('out/kind.npy'); moist=np.load('out/moist.npy'); rock=np.load('out/rock.npy'); scree=np.load('out/scree.npy'); P='/home/claude/game/build_src/canyon/'
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
g=ss(.5,.12,rock)*ss(.75,.2,scree)*ss(1080,850,h)*np.where(dens>.3,.45,1.)*ss(2.6,4.2,h)*(.72+.5*moist); lk=(np.hypot((np.arange(n)[None]*2-4095+980)/800,(np.arange(n)[:,None]*2-4095+130)/440)<1.25); g*=np.where(lk,ss(27.7,28.6,h),1.)
g=np.where(fld>.35,np.choose(np.minimum(kind,4),[1,1.,.0,.12,.12]),g); g=np.clip(g,0,1); verge=.62+.38*ss(1.5,7.,rd); g=np.where(fld>.35,g,g*verge)*np.clip((rd-.7)/1.4+.5,0,1)
v=np.fromfile(P+'veg.bin',np.uint8).reshape(n,n,4); v[...,3]=(np.clip(g,0,1)*255).astype(np.uint8); v.tofile(P+'veg.bin'); print('grass',g.mean(),'verge',g[(rd>1.5)&(rd<4)].mean())
