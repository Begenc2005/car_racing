import re,sys
ev=None
for l in open(sys.argv[1]):
    if l.startswith('EVENT'): ev=l.split(' limit')[0].strip()
    m=re.match(r'FINISH (\d+) t=([\d.]+) best=([\d.]+) knock=(\d+) score=(\d+) resp=(\[.*?\]\]|\[\]) wrecks=(\d+) TELE=(\d+) (\[[^\]]*\])',l)
    if m: print(ev,'| place',m[1],'t',m[2],'best',m[3],'kn',m[4],'sc',m[5],'resp',m[6].count('],')+(m[6]!='[]'),'wr',m[7],'tele',m[8],m[9][:120])
    if 'TIMEOUT' in l or 'ERROR' in l: print(ev,l[:200])
