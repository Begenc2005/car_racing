# festoon lights across the narrow streets of the old town: hung between two facades, clear of trees, lamps and signs
import numpy as np,json,math,sys
sys.argv=['x']; src=open('/home/claude/city/screens.py').read(); exec(src[:src.index("UP=np.array")]); UP=np.array([0,1.,0]); out=[]; pts=[]
for k in ('oldtown','oldtown_r','downtown','grand'):
    c=TR[k]; n=len(c); tg=np.roll(c,-2,0)-np.roll(c,2,0); tg[:,1]=0; tg/=np.linalg.norm(tg,axis=1,keepdims=True); lt=np.cross(UP,tg); last=-99
    for j in range(0,n,2):
        if k in('downtown','grand') and not(c[j][0]<-330 and c[j][2]<70): continue
        if min([np.linalg.norm((c[j]-q)[[0,2]]) for q in pts] or [99])<21: continue
        for h in (10.4,9.4,11.6):
            o=c[j]+UP*h; d=cast(sc,np.array([o,o]),np.array([lt[j],-lt[j]])); 
            if d.max()>17 or d.sum()>27 or d.min()<4: continue
            a=o+lt[j]*(d[0]-.05); b=o-lt[j]*(d[1]-.05); w=d.sum(); u=np.linspace(0,1,25)[:,None]; sag=.055*w; p=a*(1-u)+b*u-UP*(4*sag*u*(1-u)); s=p[1:]-p[:-1]; l=np.linalg.norm(s,axis=1); hit=cast(sa,p[:-1][2:-2],(s/l[:,None])[2:-2]); 
            # room above and below for leaves
            nb=np.concatenate([p[3:-3]]*4); dd=np.repeat(np.array([UP,-UP,tg[j],-tg[j]]),len(p[3:-3]),0); near=cast(sa,nb,dd)
            if (hit<l[2:-2]).any() or near.min()<.5: continue
            out.append([round(float(x),3) for x in (*a,*b,sag)]); pts.append(c[j]); break
print(len(out),'garlands'); json.dump(out,open('/home/claude/game/data/garlands.json','w'))
