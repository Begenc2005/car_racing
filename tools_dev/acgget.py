import sys,os,urllib.request,zipfile,io,concurrent.futures as cf
res=sys.argv[1]
def g(k):
    d=f'/home/claude/assets/acg/{k}_{res}'
    if os.path.isdir(d): return k,'ok'
    try:
        b=urllib.request.urlopen(urllib.request.Request(f'https://ambientcg.com/get?file={k}_{res}.zip',headers={'User-Agent':'Mozilla/5.0'}),timeout=90).read()
        z=zipfile.ZipFile(io.BytesIO(b)); os.makedirs(d)
        for n in z.namelist():
            bn=os.path.basename(n)
            if bn.lower().endswith(('.jpg','.png')) and 'NormalDX' not in bn: open(os.path.join(d,bn),'wb').write(z.read(n))
        return k,'ok'
    except Exception as e: return k,str(e)
with cf.ThreadPoolExecutor(4) as ex:
    for k,r in ex.map(g,sys.argv[2:]):
        if r!='ok': print(k,r)
