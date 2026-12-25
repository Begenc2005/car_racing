import json,math,random
P='/home/claude/game/data/instances.json'; d=json.load(open('/home/claude/build/instances_before_v3.json')); LEN={}
import glob,os
for f in glob.glob('/home/claude/game/data/traffic/*.json'): m=json.load(open(f)); LEN[m['id']]=m['size'][1]
C=d['cars']; rng=random.Random(5); alt={'suv':[('suvhd',.75)],'sedan80':[('wagon',.45),('sedan86',.35)],'sedan83':[('sedan86',.5)],'pickup':[('pickup2',.5),('van',.25)],'boxpickup':[('van',.45)],'sedan10':[('sedan86',.2),('suvhd',.18)],'hatch':[('suvhd',.12)]}
pos=[(c[1],c[3],c[2]) for c in C]; n={}
def fits(i,t):
    x,z,y=pos[i]; a=C[i][4]; fx,fz=math.sin(a),math.cos(a)
    for j,(u,v,w) in enumerate(pos):
        if j==i or abs(w-y)>4 or abs(u-x)>9 or abs(v-z)>9: continue
        lon=abs((u-x)*fx+(v-z)*fz); lat=abs((u-x)*fz-(v-z)*fx)
        if lat<1.7 and lon<(LEN[t]+LEN[C[j][0]])/2+.45: return False
    return True
for i,c in enumerate(C):
    r=rng.random()
    for t,p in alt.get(c[0],[]):
        if r<p:
            if fits(i,t): c[0]=t
            break
        r-=p
for c in C: n[c[0]]=n.get(c[0],0)+1
print(n); json.dump(d,open(P,'w'),separators=(',',':'))
