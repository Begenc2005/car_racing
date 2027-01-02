# where the hidden and the built things stand: picks level ground near the roads, writes pads.npy (to be levelled by carve.py) and site.json
import numpy as np,pickle,json,math
from scipy.ndimage import gaussian_filter,maximum_filter,minimum_filter
n=4096; h=np.fromfile('out/core.bin',np.float32).reshape(n,n); rd=np.fromfile('out/rd.bin',np.float32).reshape(n,n); d=pickle.load(open('out/roads.pkl','rb')); X=d['X']; N=d['N']
H=lambda x,z:float(h[int(np.clip((z+4096)/2,0,n-1)),int(np.clip((x+4096)/2,0,n-1))]); RD=lambda x,z:float(rd[int(np.clip((z+4096)/2,0,n-1)),int(np.clip((x+4096)/2,0,n-1))])
def frame(e,s):
    p=X[e]['p']; z=X[e]['z']; i=int(np.clip(s/3.,1,len(p)-2)); t=p[i+1]-p[i-1]; t/=np.hypot(*t); return p[i],t,np.array([-t[1],t[0]]),float(z[i])
def rough(x,z,r):
    i,j=int((x+4096)/2),int((z+4096)/2); k=max(int(r/2),1); q=h[max(j-k,0):j+k+1,max(i-k,0):i+k+1]; return float(q.max()-q.min())
def best(c,rmin,rmax,size,road=(6,60),score=lambda x,z:0,zr=None):
    B=[]
    for r in np.arange(rmin,rmax,6.):
        for a in np.arange(0,2*np.pi,max(6./r,.05)):
            x,z=c[0]+r*np.cos(a),c[1]+r*np.sin(a)
            if max(abs(x),abs(z))>4000 or not road[0]+size*.5<RD(x,z)<road[1]+size*.5: continue
            if zr and not zr[0]<H(x,z)<zr[1]: continue
            B.append((rough(x,z,size)+score(x,z),x,z))
    B.sort(); return B[0] if B else None
S={}; PAD=[]
def pad(x,z,w,l,a): PAD.append((x,z,w,l,a))
# roadhouse at the fork on the mesa
y1=N['Y1']; p,t,r,_=frame('k1b',95); q=best(y1,40,130,26,(4,16)); S['house']=(q[1],q[2]); print('roadhouse',np.round(q,1))
# yard of the mine
T=[v for v in pickle.load(open('out/mesh.pkl','rb'))['TUN'] if v[7]=='x1a']; print('mine mouths',[np.round(v[:5],2).tolist() for v in T]); m=T[0]; q=best((m[0]+m[3]*30,m[2]+m[4]*30),8,75,17,(3,26)); S['mine']=(q[1],q[2]); print('mine yard',np.round(q,1))
# airstrip
p,t,r,_=frame('x3b',150); q=best(p,45,130,44,(18,70)); S['hangar']=(q[1],q[2]); p,t,r,_=frame('x3b',1120); S['liner']=tuple(p+r*0); print('hangar',np.round(q,1),'liner',np.round(p))
for sd in(-1,1):
    for s in(900,1000,1100): p,t,r,_=frame('x3b',s); c=p+r*sd*62; print('  liner try',sd,s,np.round(c),'rough',round(rough(c[0],c[1],56),1))
# satellite: out of sight of the gravel road
B=[]
for e in('w2','w3','s2'):
    for s in range(200,len(X[e]['p'])*3-200,120):
        p,t,r,_=frame(e,s)
        for sd in(-1,1):
            for o in(130,180,240): c=p+r*sd*o; B.append((rough(c[0],c[1],26)+(0 if RD(*c)>70 else 99)+max(0,max(abs(H(*(p+r*sd*a))-H(*(p+r*sd*(a+8)))) for a in range(6,o,8))-2.)*3+max(0,H(*c)-420)*.1,e,s,sd,o,round(c[0]),round(c[1]),round(H(*c))))
B.sort(); print('satellite',B[:5]); S['sat']=(B[0][5],B[0][6])
# monolith: in a bend of the canyon floor
B=[]
for s in range(700,len(X['x2']['p'])*3-900,30):
    p,t,r,z=frame('x2',s)
    for sd in(-1,1):
        c=p+r*sd*15.; w=p+r*sd*48; w2=p-r*sd*48; B.append((rough(c[0],c[1],6)-.05*(min(H(*w)-z,60)+min(H(*w2)-z,60))+abs(H(*c)-z)*1.5,s,sd,round(c[0]),round(c[1]),round(H(*w)-z),round(H(*w2)-z)))
B.sort(); print('monolith',B[:5]); S['mono']=(B[0][3],B[0][4])
q=best(N['X1'],8,90,9,(1.5,60),zr=(1.2,7)); print('beach camp',q,N['X1']); S['camp']=(q[1],q[2])
q=best(N['A4'],30,220,18,(5,60),score=lambda x,z:-H(x,z)*.03); print('mast',q,N['A4']); S['mast']=(q[1],q[2])

# ---- pads and layout; local frame: u along the road, v away from it
HK=json.load(open('/home/claude/build/house2/out/size.json')); HN=['tudor','red','farm','barn','shed','half','cabin']; HS={10+i:HK[k] for i,k in enumerate(HN)}
HOUSE=[]; PROP=[]; ROWS=[]
def local(c,e):
    p=X[e]['p']; i=int(np.argmin(np.hypot(*(p-np.array(c)).T))); i=min(max(i,2),len(p)-3); t=p[i+1]-p[i-1]; t/=np.hypot(*t); r=np.array([-t[1],t[0]]); sd=1. if (np.array(c)-p[i])@r>0 else -1.; off=abs((np.array(c)-p[i])@r); return p[i],t,r*sd,off
def yaw(f): return math.atan2(f[0],f[1])      # turn about the vertical so that +z looks along f
def prop(id,P,f,y=0.,s=1.,pitch=0.,roll=0.,solid=1): PROP.append(dict(id=id,x=float(P[0]),z=float(P[1]),dy=y,a=yaw(f),s=s,p=pitch,r=roll,solid=solid))
def house(k,P,f): HOUSE.append([k,float(P[0]),float(P[1]),yaw(f)])
p,t,v,off=local(S['house'],'k1b'); C=p+v*(X['k1b']['hw']+27); pad(C[0],C[1],76,46,math.atan2(t[1],t[0])); L=lambda u,w:C+t*u+v*w
house(16,L(-4,9),-v); house(13,L(21,10),-v); house(14,L(-25,8),-v); prop('oldtank',L(33,-4),-v); prop('drums',L(12.5,4),t); prop('crate',L(13.6,1.2),t+v*.3); prop('crate',L(14.3,1.9),t-v*.2); prop('drums',L(-31.5,2),-v); prop('cart',L(-16,-9),t+v*.25); S['sign']=[*L(-2,-19),yaw(-t)]; S['lot']=[*L(6,-9),yaw(-v)]
q=best(S['mine'],0,10,10,(0,40)); m_=np.array([T[0][0],T[0][2]]); f=np.array([T[0][3],T[0][4]]); g=np.array([-f[1],f[0]]); sd=1. if (np.array(S['mine'])-m_)@g>0 else -1.; g=g*sd; C=np.array(S['mine']); pad(C[0],C[1],30,24,math.atan2(f[1],f[0])); M=lambda u,w:C+f*u+g*w
house(14,M(9,5),-g); prop('cart',M(-2,-3),f*.6+g); prop('drums',M(-9,2),-g); prop('crate',M(-6.5,3.2),f); prop('crate',M(-7.2,2.3),f+g*.4); prop('crate',M(-6.7,2.9),f-g*.3,.55); S['head']=[*M(0,7),yaw(-g)]; S['mouth']=[float(a) for a in T[0][:5]]; S['mouth2']=[float(a) for a in T[1][:5]]
p,t,v,off=local(S['hangar'],'x3b'); C=p+v*(11+34); pad(C[0],C[1],66,50,math.atan2(t[1],t[0])); L=lambda u,w:C+t*u+v*w
prop('hangar',L(0,4),-v); prop('drums',L(17,-6),-v); prop('drums',L(19.5,-5.2),-v+t*.3); prop('crate',L(-14,-15),t); prop('crate',L(-13.2,-15.6),t+v*.5); prop('mast',L(-27,10),-v,s=.42); S['windsock']=[*L(26,-22),0.]
c=np.array([-3654.,-2067.]); p,t,v,off=local(c,'x3b'); C=p+v*(11+44); pad(C[0],C[1],80,78,math.atan2(t[1],t[0])); prop('airliner',C,t*.8+v*-.6,-1.55,1.,-.012,.055); prop('crate',C-t*24,t); prop('crate',C-t*25.3+v*1.1,t+v*.4)
c=np.array(S['sat']); pad(c[0],c[1],8,8,0.); S['sat']=[*c,0.]; prop('satcrash',c,np.array([.6,.8]),-2.3,1.,1.12,.38)
p=np.array(S['mono']); pad(p[0],p[1],9,9,0.); S['mono']=[float(p[0]),float(p[1]),.35]
c=np.array(S['camp']); pad(c[0],c[1],13,11,0.); tc=c-N['X1']; tc/=np.hypot(*tc); w=np.array([-tc[1],tc[0]]); prop('tent',c+tc*3.2,-tc); prop('fire',c-tc*1.,tc,-.03,solid=0); prop('crate',c-tc*1.2+w*1.9,w); prop('crate',c+w*-2.1,tc); prop('minelamp',c-tc*1.2+w*1.9,w,.55,solid=0); S['fire']=[*(c-tc*1.),0.]
c=np.array(S['mast']); pad(c[0],c[1],16,16,0.); prop('mast',c,np.array([1.,0.])); prop('drums',c+np.array([5.5,2.]),np.array([1.,.2])); house(14,c+np.array([-7.5,4.]),np.array([1.,0.]))
np.save('out/pads.npy',np.array(PAD)); json.dump(dict(site=S,prop=PROP,house=HOUSE,size={str(k):v for k,v in HS.items()}),open('out/site.json','w'),default=float); print(len(PROP),'props',len(HOUSE),'houses',len(PAD),'pads')
