"""Write an update pack holding every file that is new or changed compared with the packs already shipped."""
import struct,sys,os,glob
sys.argv=['x']; src='/home/claude/tools/split.py'; code=open(src).read()
def rd(path):
    d=open(path,'rb').read(); p0=0
    if d[:4]!=b'GDPC': sz=struct.unpack('<Q',d[-12:-4])[0]; p0=len(d)-12-sz
    ver,ma,mi,pa,fl=struct.unpack('<5I',d[p0+4:p0+24]); base=struct.unpack('<Q',d[p0+24:p0+32])[0]; q=p0+32; q=p0+struct.unpack('<Q',d[q:q+8])[0]; n=struct.unpack('<I',d[q:q+4])[0]; q+=4; F=[]; fb=(p0+base) if (fl&2) else base
    for _ in range(n):
        l=struct.unpack('<I',d[q:q+4])[0]; nm=d[q+4:q+4+l].rstrip(b'\0').decode(); q+=4+l; o,s=struct.unpack('<QQ',d[q:q+16]); m=d[q+16:q+32]; f=struct.unpack('<I',d[q+32:q+36])[0]; q+=36; F.append((nm,fb+o,s,m,f))
    return d,F,(ver,ma,mi,pa,fl)
base={}
for f in sorted(glob.glob('/home/claude/out/shipped/*.pck')):
    for x in rd(f)[1]: base[x[0]]=x[3]
d,F,(ver,ma,mi,pa,fl)=rd('/home/claude/out/MeridianRush.exe'); new=[x for x in F if base.get(x[0])!=x[3]]; print('changed',len(new),sum(x[2] for x in new)/1e6,'MB'); 
for x in sorted(new,key=lambda x:-x[2])[:14]: print('  ',round(x[2]/1e6,1),x[0])
i=code.index('def write('); j=code.index('os.makedirs(out'); exec(code[i:j]); BIG=('world/city.scn','world/grass_h.res','groundmap.png','instances.json')
big=[x for x in new if any(b in x[0] for b in BIG)]; small=[x for x in new if x not in big]
write('/home/claude/out/data5.pck',big); write('/mnt/user-data/outputs/MeridianRush_update.pck',small); print('big',os.path.getsize('/home/claude/out/data5.pck')/1e6,'small',os.path.getsize('/mnt/user-data/outputs/MeridianRush_update.pck')/1e6)
