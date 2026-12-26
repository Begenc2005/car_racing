"""Cut-off corners between two rows of houses: a narrow house front of their own, a hand's breadth in front of the plain wall."""
import json,numpy as np
from scipy.spatial import cKDTree
G='/home/claude/game/data/'
def find(F,M):
    F=np.array(F,float); w=np.array([M[int(k)]['w'] for k in F[:,0]]); ev=np.array([M[int(k)]['eave'] for k in F[:,0]]); A=F[:,[1,3]]; S=F[:,[4,5]]; B=A+S*(w*F[:,6])[:,None]; t=cKDTree(A); d,i=t.query(B,k=8); cr=lambda a,b:a[0]*b[1]-a[1]*b[0]; L=[]
    for q in range(len(F)):
        if any(dd<.3 and j!=q for dd,j in zip(d[q],i[q])): continue
        for dd,j in zip(d[q],i[q]):
            if j==q or not 1.5<dd<7.5: continue
            c=(A[j]-B[q])/dd; a1=np.degrees(np.arctan2(cr(S[q],c),S[q]@c)); a2=np.degrees(np.arctan2(cr(c,S[j]),c@S[j]))
            if abs(a1)<80 and abs(a2)<80 and np.sign(a1)==np.sign(a2) and abs(a1)>12: L.append((q,int(j),float(dd),float(a1),float(a2),B[q],c,(ev[q]+F[q,2],ev[j]+F[j,2]),(F[q,2],F[j,2]))); break
    return L
if __name__=='__main__':
    F=json.load(open(G+'fronts.json')); M=json.load(open(G+'fronts_meta.json')); L=find(F,M); print(len(L)); l=np.array([x[2] for x in L]); print(np.round(np.percentile(l,[0,10,50,90,100]),2)); 
    for x in L[:10]: print(x[0],x[1],np.round(x[2:5],1),np.round(x[7],1),np.round(x[8],1), M[int(F[x[0]][0])]['name'],M[int(F[x[1]][0])]['name'])
    base='/home/claude/build/fronts_base.json'
    import os,shutil
    if not os.path.exists(base): shutil.copy(G+'fronts.json',base)
    F=json.load(open(base)); L=find(F,M); K=[m['name'] for m in M].index('rowb'); m=M[K]; n=0
    for q,j,l,a1,a2,p,c,ev,ys in L:
        if l<2.3 or l>6.2: continue
        N=np.array([-c[1],c[0]]); A=np.array(F[q][4:6]); # outward: the same side as the neighbours' fronts look to (s x up = (-sz, sx) in x,z)
        N=np.array([-c[1],c[0]]); y=max(ys); vs=float(np.clip((np.mean(ev)+.4-y)/m['eave'],.78,1.16)); off=.42; ex=.10; o=p-c*ex+N*off
        F.append([K,round(float(o[0]),4),round(float(y),4),round(float(o[1]),4),round(float(c[0]),5),round(float(c[1]),5),round((l+2*ex)/m['w'],4),0.,0.,round((q*.6180339)%1,4),int(F[q][10]),round(vs,3)]); n+=1
    json.dump(F,open(G+'fronts.json','w'),separators=(',',':')); print('corner houses',n,'fronts',len(F))
