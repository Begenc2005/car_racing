import sys; sys.path.insert(0,'/home/claude/ear'); from ear import *
for f in sys.argv[1:]:
    x,sr=load(f); P={}; n=0
    if len(x)<2*sr: x=np.concatenate([np.zeros(sr//4),x,np.zeros(2*sr-len(x))])
    for a in range(0,max(1,len(x)-sr),8*sr):
        s=x[a:a+8*sr]
        if len(s)<sr: continue
        n+=1
        for k,p in tag(s,sr,12): P[k]=P.get(k,0)+p
    print('@',f.split('/')[-1],round(len(x)/sr,1),'s',', '.join('%s %.2f'%(k,p/n) for k,p in sorted(P.items(),key=lambda q:-q[1])[:7]),flush=True)
