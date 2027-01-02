# rock must not stand in the mouth of a tunnel: the solid faces there are taken out of the packed walls
import numpy as np,zstandard as zs,json,os
O='/home/claude/game/world/canyon/'; J='/home/claude/game/data/canyon_skin.json'; idx=json.load(open(J))['c']; tun=json.load(open('/home/claude/game/data/canyon.json'))['tun']; F={p:open(O+'skin_%d.bin'%p,'rb') for p in {e[1] for e in idx}}; D=zs.ZstdDecompressor(); C=zs.ZstdCompressor(level=12)
out=[];pos=0;part=0;G=open(O+'skin_0.tmp','wb');cut=0
for e in idx:
    f=F[e[1]]; f.seek(e[2]); z=f.read(e[3]); zf=f.read(e[9]); lo=np.array(e[11:14]); hi=lo+np.array(e[14:17])
    near=[t for t in tun if lo[0]-20<t[0]<hi[0]+20 and lo[2]-20<t[2]<hi[2]+20]
    if near and e[9]:
        q=np.frombuffer(D.decompress(zf,max_output_size=e[10]),'<f4').reshape(-1,3,3); bad=np.zeros(len(q),bool); s=np.concatenate([q,q.mean(1,keepdims=True),(q+np.roll(q,1,1))/2],1)
        for t in near: d=s-np.array(t[:3]); a=d[...,0]*t[3]+d[...,2]*t[4]; b=np.abs(-d[...,0]*t[4]+d[...,2]*t[3]); bad|=((a<9)&(a>-18)&(b<t[5]+.5)&(d[...,1]>-1)&(d[...,1]<t[6]+.5)).any(1)
        cut+=bad.sum(); q=q[~bad]; r=q.astype('<f4').tobytes(); zf=C.compress(r) if len(r) else b''; e[9]=len(zf); e[10]=len(r)
    if pos+len(z)+len(zf)>90e6: G.close(); part+=1; pos=0; G=open(O+'skin_%d.tmp'%part,'wb')
    G.write(z); G.write(zf); e[1]=part; e[2]=pos; pos+=len(z)+len(zf); out.append(e)
G.close()
for p in range(part+1): os.replace(O+'skin_%d.tmp'%p,O+'skin_%d.bin'%p)
json.dump({'c':out},open(J,'w'),separators=(',',':')); print('faces taken out',cut,'parts',part+1)
