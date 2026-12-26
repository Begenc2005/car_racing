import sys; sys.path.insert(0,'/home/claude/ear'); from ear import *; from loud import short
for f in sys.argv[1:]:
    x,sr=sf.read(f,always_2d=True); W=5; A={}; print('==',f.split('/')[-1],'loud %.1f pk %.2f'%(short(x,sr),np.abs(x).max()))
    for a in range(0,len(x)//sr-W+1,W):
        t=tag(x[a*sr:(a+W)*sr].mean(1),sr,8); print('%3d'%a,', '.join('%s %.2f'%q for q in t))
