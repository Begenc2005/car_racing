#!/usr/bin/env python3
"""pack.py FOLDER OUTDIR [level] [part size in MB, 0 = one single setup program]
Puts every file of FOLDER (MeridianRush.exe, MeridianRush.pck) into one zstd stream and builds MeridianRush-Setup.exe."""
import sys,os,struct,subprocess,time,zstandard as Z
src,out=map(os.path.abspath,sys.argv[1:3]); lvl=int(sys.argv[3]) if len(sys.argv)>3 else 19; part=int(sys.argv[4])*1000000 if len(sys.argv)>4 else 0
H=os.path.dirname(os.path.abspath(__file__)); os.makedirs(out,exist_ok=True); assert not os.listdir(out),'output folder must be empty'
names=sorted(os.listdir(src)); sz=[os.path.getsize(os.path.join(src,n)) for n in names]; total=sum(sz)
head=b'MRPK'+struct.pack('<IQ',len(names),total)+b''.join(struct.pack('<Q64s',z,n.encode()) for n,z in zip(names,sz)); tmp='/tmp/mr_payload.zst'; t0=time.time()
P=Z.ZstdCompressionParameters.from_level(lvl,window_log=27,enable_ldm=True,write_checksum=1,threads=2,write_content_size=1); c=Z.ZstdCompressor(compression_params=P)
with open(tmp,'wb') as o, c.stream_writer(o,size=total+len(head),closefd=False) as w:
    w.write(head)
    for n in names:
        with open(os.path.join(src,n),'rb') as f:
            while b:=f.read(1<<22): w.write(b)
pz=os.path.getsize(tmp); print('payload %.1f MB -> %.1f MB in %.0f s'%(total/1e6,pz/1e6,time.time()-t0)); sizes=[]
if part and pz>part:
    k=-(-pz//part); part=-(-pz//k)
    with open(tmp,'rb') as f:
        for i in range(k): b=f.read(part); open(os.path.join(out,'MeridianRush-%d.bin'%(i+1)),'wb').write(b); sizes.append(len(b))
open(os.path.join(H,'src/files.nsh'),'w').write('!define SIZES "%s"\n!define KB_ALL %d\n'%(','.join(map(str,sizes)),total//1024+1)); exe=os.path.join(out,'MeridianRush-Setup.exe')
r=subprocess.run([H+'/nsis/linux/makensis','-V2','-INPUTCHARSET','UTF8','-DOUT='+exe,H+'/src/setup.nsi'],env=dict(os.environ,NSISDIR=H+'/nsis'),capture_output=True,text=True); print(r.stdout[-1500:],r.stderr[-1500:]); assert r.returncode==0
if not sizes:
    a=os.path.getsize(exe)
    with open(exe,'ab') as o, open(tmp,'rb') as f:
        while b:=f.read(1<<22): o.write(b)
        o.write(struct.pack('<QQ',a,pz)+b'MRPAYLD1')
for f in sorted(os.listdir(out)): print('%10.1f MB  %s'%(os.path.getsize(os.path.join(out,f))/1e6,f))
