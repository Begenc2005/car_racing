# walls -> what the graphics card eats directly: 16 bit places inside the box, 8 bit light, three levels of detail, one zstd block per 64 m
import numpy as np,zstandard as zs,json,os,glob
O='/home/claude/game/world/canyon/'; b=np.memmap('/home/claude/canyon/out/skin.bin','u1','r'); VT=np.dtype([('p','<f4',3),('n','i1',4),('c','u1',4)])
for q in glob.glob(O+'skin_*.bin'): os.remove(q)
RD=np.fromfile('/home/claude/canyon/out/rd.bin','<f4').reshape(4096,4096); o=0; C=zs.ZstdCompressor(level=15); idx=[]; part=0; pos=0; F=open(O+'skin_0.bin','wb'); tot=0; raw=0
while o<len(b):
    ci,nv,n0,n1,n2=[int(x) for x in np.frombuffer(b[o:o+20].tobytes(),'<i4')]; o+=20; v=np.frombuffer(b[o:o+nv*20].tobytes(),VT); o+=nv*20; I=[]
    for n in (n0,n1,n2): I.append(np.frombuffer(b[o:o+n*4].tobytes(),'<u4')); o+=n*4
    assert nv<65536,nv
    p=v['p']; lo=p.min(0)-.01; hi=p.max(0)+.01; q=np.zeros((nv,4),'<u2'); q[:,:3]=np.clip((p-lo)/(hi-lo)*65535+.5,0,65535); a=np.zeros((nv,8),'u1'); a[:,:4]=v['c']; n=v['n'].astype(np.float32); a[:,4:7]=np.clip(n[:,:3]+127.5,0,255); a[:,7]=np.clip(n[:,3]*2,0,255)
    # what a car can touch
    t=I[1].reshape(-1,3); c=p[t].mean(1); r=RD[np.clip(((c[:,2]+4096)/2).astype(int),0,4095),np.clip(((c[:,0]+4096)/2).astype(int),0,4095)]; t=t[r<16]; t=t[:,[0,1,2]]; f=p[t].astype('<f4').tobytes()
    d=q.tobytes()+a.tobytes()+b''.join(i.astype('<u2').tobytes() for i in I); z=C.compress(d); zf=C.compress(f) if len(f) else b''
    if pos+len(z)+len(zf)>90e6: F.close(); part+=1; pos=0; F=open(O+'skin_%d.bin'%part,'wb')
    F.write(z); F.write(zf); idx.append([ci,part,pos,len(z),len(d),nv,n0,n1,n2,len(zf),len(f)]+[round(float(x),4) for x in (*lo,*(hi-lo))]); pos+=len(z)+len(zf); tot+=len(z)+len(zf); raw+=len(d)
F.close(); json.dump({'c':idx},open('/home/claude/game/data/canyon_skin.json','w'),separators=(',',':')); print(len(idx),'pieces',round(tot/1e6),'MB, raw',round(raw/1e6),'parts',part+1)
import subprocess; subprocess.run(['python3','/home/claude/canyon/skincut.py'])
