"""loops + tables -> game/assets/audio/pro/eng, game/data/engines.json (incl. the older free loops as fallback)"""
import json,shutil,os,glob,wave
B='/home/claude/build/snd/out/'; G='/home/claude/game/'; D=G+'assets/audio/pro/eng/'; T={}
for f in glob.glob(D+'*'): os.remove(f)
for k in ('ds3','shaker','db9','r8','m720','av12','s458','cgt','puma'):
    J=json.load(open(B+k+'.json')); J['dir']='pro/eng'; T[k]=J
    for kk in('on','off'):
        for i in range(len(J[kk]['rpm'])): shutil.copy(B+f'{k}_{kk}_{i}.wav',D)
R={"i4":[900,2250,3100,4100,5200,6200,7150],"v8":[800,2000,2850,3650,4300,5200,6230],"v10":[1000,2750,3700,4800,6000,7200,8500],"v12":[1000,2300,3300,4500,5850,7000,8550],"v6t":[1250,3420,4200,5100,6100,7100,8100],"v8t":[900,2100,3300,4300,5000,6400,8500],"ev":[1500,4000,7000,10000,13000,15500]}
for k,r in R.items():
    T[k]={'dir':'engine'}
    for kk in('on','off'):
        n=[wave.open(G+f'assets/audio/engine/{k}_{kk}_{i}.wav').getnframes() for i in range(len(r))]; sr=wave.open(G+f'assets/audio/engine/{k}_{kk}_0.wav').getframerate(); T[k][kk]={'rpm':r,'db':[round(-8+8*i/(len(r)-1),1) for i in range(len(r))],'cyc':[round(q/120*m/sr,3) for q,m in zip(r,n)],'n':n}
json.dump(T,open(G+'data/engines.json','w'),separators=(',',':')); print({k:len(v['on']['rpm']) for k,v in T.items()})
