import struct,sys,collections
f=open(sys.argv[1],'rb'); m,ver,ma,mi,pa=struct.unpack('<4s4I',f.read(20)); flags,=struct.unpack('<I',f.read(4)); base,=struct.unpack('<Q',f.read(8)); diroff=struct.unpack('<Q',f.read(8))[0] if ver>=3 else None
if diroff: f.seek(diroff)
else: f.read(64)
n,=struct.unpack('<I',f.read(4)); F=[]
for i in range(n):
    l,=struct.unpack('<I',f.read(4)); p=f.read(l).rstrip(b'\0').decode(); o,s=struct.unpack('<QQ',f.read(16)); f.read(16); f.read(4); F.append((s,p))
print(ver,n,sum(s for s,_ in F)/1e6)
if len(sys.argv)>2:
    for s,p in F: print(s,p)
else:
    c=collections.Counter()
    for s,p in F: c['/'.join(p.split('/')[:3])]+=s
    for k,v in c.most_common(25): print('%8.1f %s'%(v/1e6,k))
    print([p for s,p in sorted(F)[::-1][:14]]); print('unwanted',[p for s,p in F if any(w in p for w in('tests/','build_src','tools/','override','.py'))][:5])
