"""Split an embedded-PCK exe into engine exe + several packs of limited size."""
import struct,sys,os,hashlib
src,out,lim=sys.argv[1],sys.argv[2],int(sys.argv[3])*1000000
d=open(src,'rb').read(); assert d[-4:]==b'GDPC'; sz=struct.unpack('<Q',d[-12:-4])[0]; p0=len(d)-12-sz; assert d[p0:p0+4]==b'GDPC'
ver,ma,mi,pa,fl=struct.unpack('<5I',d[p0+4:p0+24]); base=struct.unpack('<Q',d[p0+24:p0+32])[0]; print('pack v',ver,ma,mi,pa,'flags',fl,'base',base,'exe',p0)
q=p0+32
if ver>=3: dirb=struct.unpack('<Q',d[q:q+8])[0]; q=p0+dirb
else: q+=16*4
n=struct.unpack('<I',d[q:q+4])[0]; q+=4; F=[]
fb=(p0+base) if (fl&2) else base
for _ in range(n):
    l=struct.unpack('<I',d[q:q+4])[0]; nm=d[q+4:q+4+l].rstrip(b'\0').decode(); q+=4+l; o,s=struct.unpack('<QQ',d[q:q+16]); m=d[q+16:q+32]; f=struct.unpack('<I',d[q+32:q+36])[0]; q+=36; F.append((nm,fb+o,s,m,f))
bad=sum(hashlib.md5(d[o:o+s]).digest()!=m for nm,o,s,m,f in F); print(n,'files, md5 mismatches',bad); assert bad==0
def write(path,files):
    dirsz=4+sum(4+((len(nm.encode())+3)//4*4)+36 for nm,*_ in files); hdr=32+(8 if ver>=3 else 0)+64
    def al(x): return (x+31)//32*32
    pos=0; offs=[]
    for nm,o,s,m,f in files: offs.append(pos); pos=al(pos+s)
    if ver>=3: fbase=al(hdr); dbase=fbase+pos
    else: fbase=al(hdr+dirsz)
    with open(path,'wb') as w:
        w.write(b'GDPC'+struct.pack('<5I',ver,ma,mi,pa,fl|2)+struct.pack('<Q',fbase)+(struct.pack('<Q',dbase) if ver>=3 else b'')+b'\0'*64)
        def wd():
            w.write(struct.pack('<I',len(files)))
            for (nm,o,s,m,f),of in zip(files,offs): b=nm.encode(); b+=b'\0'*(-len(b)%4); w.write(struct.pack('<I',len(b))+b+struct.pack('<QQ',of,s)+m+struct.pack('<I',f))
        if ver<3: wd()
        w.write(b'\0'*(fbase-w.tell()))
        for (nm,o,s,m,f),of in zip(files,offs): w.seek(fbase+of); w.write(d[o:o+s])
        w.write(b'\0'*(fbase+pos-w.tell()))
        if ver>=3: wd()
os.makedirs(out,exist_ok=True)
for f in os.listdir(out): os.remove(os.path.join(out,f))
__import__('shutil').copy('/home/claude/tools/engine.exe',out+'/MeridianRush.exe')
core=[f for f in F if f[0].endswith(('.gd','.gdc','.remap','.uid','.cfg','.bin','.binary','.gdshader','.gdshaderinc','.tscn','.tres','.json','.txt','.md5','.import')) or 'icon' in f[0] or '.godot/exported' in f[0] and f[2]<200000 or '.ttf' in f[0] or '.fontdata' in f[0] or '.glsl' in f[0]]
rest=[f for f in F if f not in core]; write(out+'/MeridianRush.pck',core); rest.sort(key=lambda f:-f[2]); bins=[]
for f in rest:
    for b in bins:
        if b[0]+f[2]<=lim: b[0]+=f[2]; b[1].append(f); break
    else: bins.append([f[2],[f]])
for i,b in enumerate(bins): write(f'{out}/data{i+1}.pck',b[1])
for f in sorted(os.listdir(out)): print(f,round(os.path.getsize(out+'/'+f)/1e6,1))
