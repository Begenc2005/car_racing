import struct,sys,os
for f in sys.argv[1:]:
    d=open(f,'rb').read(8192); n=os.path.getsize(f); o=struct.unpack('<I',d[60:64])[0]; ns=struct.unpack('<H',d[o+6:o+8])[0]; os_=struct.unpack('<H',d[o+20:o+22])[0]; t=o+24+os_; ok=True
    for i in range(ns):
        s=d[t+i*40:t+i*40+40]; nm=s[:8].rstrip(b'\0').decode(); vs,va,rs,ro=struct.unpack('<4I',s[8:24]); bad=ro+rs>n; ok&=not bad; print('  ',nm,'raw',ro,rs,'BAD' if bad else '')
    print(f,n,'OK' if ok else 'BROKEN')
