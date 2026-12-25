"""Where the new street and harbour props stand -> game/data/decor.json {id:[[x,y,z,yaw,scale],...]}"""
import sys,json,math,numpy as np
sys.path.insert(0,'/home/claude/city')
src=open('/home/claude/city/city.py').read(); a=src.index('# ---------- expressway profiles'); b=src.index('def nrm_grid')
from net import *; from scipy.interpolate import PchipInterpolator; from scipy.spatial import cKDTree
N=build(); CF=.015; CB=.16; exec(src[a:b])
exec(src[src.index('def zone(c):'):src.index('def zone(c):')+src[src.index('def zone(c):'):].index('\n\n') if '\n\n' in src[src.index('def zone(c):'):] else None]) if False else None
def zone(c):
    x,z=c
    if abs(x-20)<330 and -230<z<235: return 'core'
    if x<-260 and z<-40: return 'old'
    if x>280 and z>60: return 'marina'
    return 'mid'
G='/home/claude/game/data/'; I=json.load(open(G+'instances.json')); TR=json.load(open(G+'tracks.json')); rng=np.random.default_rng(77); D={}
occ=[]   # x,z,y,r of everything that already stands around
RAD={'treeA':.7,'treeB':.7,'treeC':.7,'palm':.6,'pine':.7,'lamp1':.35,'lamp2':.4,'lamp3':.4,'tl_arm':.45,'tl_pole':.4,'bench':1.2,'hydrant':.5,'ubox1':.8,'ubox2':.9,'bin':.6,'planter':1.0,'cafe':1.6}
for k,L in I['inst'].items():
    if k in RAD: occ+=[(q[0],q[2],q[1],RAD[k]) for q in L]
C=np.concatenate([np.array(v['c']).reshape(-1,3) for v in TR.values()]); W=np.concatenate([np.array(v['w']) for v in TR.values()]); kt=cKDTree(C[:,[0,2]])
R={'busstop':2.1,'citylight':.8,'phone':.5,'escooter':1.0,'hotdog':1.9,'icecream':1.3,'parasol':.6,'meter':.25,'dumpster':2.3,'skip':2.0,'barrier':1.2,'jersey':1.8,'urn':.7,'statue':2.6,'lion':2.0,'clocklamp':.5,'bollard':.25,'keepright':.35,'beach':1.8,'bikes':1.5,'cone':.3}
grid={}
def gk(x,z): return (int(x//6),int(z//6))
for o in occ: grid.setdefault(gk(o[0],o[1]),[]).append(o)
def free(x,y,z,r):
    for i in range(-1,2):
        for j in range(-1,2):
            for o in grid.get((gk(x,z)[0]+i,gk(x,z)[1]+j),[]):
                if abs(o[2]-y)<4 and (o[0]-x)**2+(o[1]-z)**2<(o[3]+r)**2: return False
    for j in kt.query_ball_point([x,z],16.):
        if abs(C[j,1]-y)<6 and math.hypot(C[j,0]-x,C[j,2]-z)<W[j]+r+.15: return False
    return True
def put(k,x,y,z,yaw,s=1.0,force=False):
    k=str(k)
    r=R.get(k,1.0)
    if not force and not free(x,y,z,r): return False
    D.setdefault(k,[]).append([round(float(x),2),round(float(y),3),round(float(z),2),round(float(yaw),3),round(float(s),3)]); o=(x,z,y,r); grid.setdefault(gk(x,z),[]).append(o); return True
def pyaw(e,s,side): v=e.P.tan(np.array(s)); l=left(v)*side; return math.atan2(l[0],l[1])     # -Z of the prop looks at the road
def side_pos(e,q,off,side):
    hw=T[e.t]['hw']; p=epos(e,np.array(float(q)),np.array(side*(hw+off))); return p[0],p[1]+CF*off+CB+.02,p[2]
stops=0
for e in N.edges:
    if e.t=='EX': continue
    t=T[e.t]; a=e.trA; b=e.L-e.trB; sw=t['sw']; z=zone(e.P.at(np.array(e.L/2))); hw=t['hw']
    for side in(1,-1):
        coast=(e.t=='CO' and epos(e,np.array(e.L/2),np.array(side*hw))[2]>e.P.at(np.array(e.L/2))[1])
        # a bus shelter now and then on the big streets, on the right hand side of the traffic
        if e.t in('AV','ST','CO') and b-a>70 and rng.random()<(.75 if e.t!='ST' else .45):
            for q in (a+(b-a)*.62,a+(b-a)*.55,a+(b-a)*.7,a+(b-a)*.45):
                x,y,zz=side_pos(e,q,1.55,side)
                if put('busstop',x,y,zz,pyaw(e,q,side)): stops+=1; break
        # corners: bollards along the rounded kerb ends, clock or poster
        for s0,sg in((a+3.0,1),(b-3.0,-1)):
            if rng.random()<.62:
                for k in range(5): x,y,zz=side_pos(e,s0+sg*k*1.55,.55,side); put('bollard',x,y,zz,0)
            if z in('old','mid') and rng.random()<.30: x,y,zz=side_pos(e,s0+sg*8.5,1.0,side); put('clocklamp',x,y,zz,pyaw(e,s0+sg*8.5,side)+math.pi/2)
            elif rng.random()<.34: x,y,zz=side_pos(e,s0+sg*7.5,1.25,side); put('citylight',x,y,zz,pyaw(e,s0+sg*7.5,side)+math.pi/2)
        for q in np.arange(a+9,b-9,6.0):
            q+=rng.uniform(-.6,.6); r=rng.random(); yaw=pyaw(e,q,side); far=max(1.4,sw-1.1)
            if t['park'] and r<.42: x,y,zz=side_pos(e,q,.55,side); put('meter',x,y,zz,yaw+math.pi)
            r=rng.random()
            if r<.060: x,y,zz=side_pos(e,q,1.15,side); put('escooter',x,y,zz,yaw+math.pi/2+rng.uniform(-.2,.2))
            elif r<.105 and sw>4: x,y,zz=side_pos(e,q,1.55,side); put('bikes',x,y,zz,yaw+rng.choice([0,math.pi]))
            elif r<.125: x,y,zz=side_pos(e,q,1.0,side); put('phone',x,y,zz,yaw+math.pi)
            elif r<.160 and z=='old': x,y,zz=side_pos(e,q,far,side); put('urn',x,y,zz,yaw)
            elif r<.150 and e.t in('AV','CO') and z in('core','marina'): x,y,zz=side_pos(e,q,far-.6,side); put(rng.choice(['hotdog','icecream']),x,y,zz,yaw+math.pi/2)
            elif r<.20 and e.t=='LN': x,y,zz=side_pos(e,q,far-.1,side); put('dumpster',x,y,zz,yaw+math.pi)
    if t['med']:
        for s0 in(a+4.3,b-4.3):
            p=epos(e,np.array(s0),np.array(0.)); put('keepright',p[0],p[1]+.17,p[2],math.atan2(*(e.P.tan(np.array(s0))*(1 if s0<e.L/2 else -1))),1.0)
# parasols for the cafes
for q in I['inst'].get('cafe',[]):
    if rng.random()<.6:
        an=rng.uniform(0,6.28)
        for k in range(8):
            A=an+k*.785; x=q[0]+1.75*math.cos(A); z=q[2]+1.75*math.sin(A)
            if put('parasol',x,q[1],z,math.atan2(q[0]-x,q[2]-z)+math.pi/2): break
# ---------- promenade
co=[e for e in N.edges if e.t=='CO']; P=[]
for e in co:
    for q in np.arange(e.trA,e.L-e.trB,2.0):
        for side in(1,-1):
            p=epos(e,np.array(q),np.array(side*13.0))
            if p[2]>e.P.at(np.array(q))[1]: P.append((p[0],p[1]+CB,p[2]))
P=np.array(sorted(P)); cz=lambda x:float(np.interp(x,P[:,0],P[:,2])); cy=lambda x:float(np.interp(x,P[:,0],P[:,1])); X0,X1=P[0,0]+8,P[-1,0]-8; print('promenade x',X0,X1,'z',cz(0),'y',cy(0)); shore=lambda x:cz(x)+17.5
slope=lambda x:(cz(x+2)-cz(x-2))/4
def prom(k,x,off,rot=0.,s=1.0): 
    n=math.hypot(1,slope(x)); y=cy(x)+.18*(off/11.) ; return put(k,x-slope(x)/n*off,y,cz(x)+off/n,-math.atan(slope(x))+rot,s)
def near(k,x,off,rot):
    for d in range(0,40):
        for sg in(1,-1):
            for o2 in(off,off-1.2,off+1.2):
                if prom(k,x+sg*d*1.0,o2,rot): return x+sg*d
    print('no room for',k,x)
xs=near('statue',60.,8.8,math.pi); near('lion',xs-12,8.6,math.pi); near('lion',xs+12,8.6,math.pi); near('statue',-330.,8.8,math.pi); near('statue',420.,8.8,math.pi)
x=X0+14; k=0
while x<X1:
    m=k%14
    if m==0: prom('icecream',x,8.8,math.pi/2)
    elif m==7: prom('hotdog',x,8.6,math.pi/2)
    elif m in(3,): prom('bikes',x,7.6,0)
    elif m in(10,): prom('escooter',x,3.2,math.pi/2)
    else: prom('urn',x,6.6)
    if m in(2,8): prom('citylight',x+3,2.2,math.pi/2)
    if m in(5,12): prom('clocklamp',x+3,11.6,0)
    x+=9.0; k+=1
for c0,c1 in((-430,-250),(-120,30),(190,330),(430,540)):      # rows of deck chairs looking at the sea
    for x in np.arange(max(c0,X0+5),min(c1,X1-5),4.6):
        for off in(13.0,) if int(x)%3 else (13.0,10.2): prom('beach',x+rng.uniform(-.3,.3),off,math.pi+rng.uniform(-.25,.25))
for x in np.arange(X0+6,X1,3.0): prom('bollard',x,1.0)

# ---------- harbour: piers with moored boats, yachts at anchor
SEA=.3; D['pier']=[]; B=[]
def boat(k,x,z,yaw,s=1.0):
    if k in('speedboat','fish1','fish2'): yaw+=math.pi/2
    D.setdefault(k,[]).append([round(float(x),2),SEA,round(float(z),2),round(float(yaw),3),s])
small=['speedboat','zefiro','capecod','fish2']; LEN=dict(speedboat=11,zefiro=14,capecod=12,fish2=11.5,fish1=15,sail2=19,sail1=13,yacht=38)
for x0 in(-400,-300,-60,40,250,350,500):
    if not X0<x0<X1: continue
    z0=shore(x0)+2.0; D['pier'].append([x0,cy(x0)-.05,round(z0,2),0.0,1.0]); j=0
    for side in(-1,1):
        z=z0+7+rng.uniform(0,2)
        while z<z0+40:
            k=str(rng.choice(small)) if j%4 else str(rng.choice(['fish1','sail1'])); w=2.4+ (2.6 if k in('fish1','sail1') else 1.9); boat(k,x0+side*w,z+LEN[k]/2*0,(0 if rng.random()<.5 else math.pi)); z+=LEN[k]+2.2; j+=1
for x,z,k,yaw in((-180,470,'yacht',1.45),(150,478,'yacht',-1.7),(410,468,'yacht',1.55),(-470,520,'sail2',.6),(-330,610,'sail1',2.2),(-40,560,'sail2',2.9),(60,690,'sail1',.4),(300,600,'fish1',2.6),(520,560,'sail2',-.7),(-520,690,'fish1',1.1),(230,760,'sail2',1.9),(-160,730,'yacht',.3)): boat(k,x,z,yaw)
D['lighthouse']=[[150.0,-9.0,1080.0,.4,1.15]]
print({k:len(v) for k,v in D.items()},'bus stops',stops); json.dump(D,open(G+'decor.json','w'),separators=(',',':'))
