import sys,struct
b=open('/home/claude/mov/%s.avi'%sys.argv[1],'rb').read(); L=[]; i=b.find(b'movi')+4
while i+8<=len(b):
    z=struct.unpack('<I',b[i+4:i+8])[0]
    if i+8+z>len(b): break
    if b[i+8:i+11]==b'\xff\xd8\xff': L.append((i+8,i+8+z))
    i+=8+z+(z&1)
print(len(L)); k=int(sys.argv[2]) if len(sys.argv)>2 else -1; p,q=L[k]; open('/tmp/lf.jpg','wb').write(b[p:q])
