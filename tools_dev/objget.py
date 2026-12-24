import json,gzip,sys,os,urllib.request,concurrent.futures as cf
P=json.load(gzip.open('/home/claude/assets/meta/object-paths.json.gz'))
D={x['uid']:x for x in json.load(open('/home/claude/assets/meta/objfilt.json'))}
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
def g(p8):
    u=[k for k in D if k.startswith(p8)][0]; f=f'{out}/{p8}.glb'
    if not os.path.exists(f):
        urllib.request.urlretrieve('https://huggingface.co/datasets/allenai/objaverse/resolve/main/'+P[u],f)
    x=D[u]; return p8,os.path.getsize(f)//1024,x['lic'],x['user'],x['name'],x['url'],x['desc'][:160].replace('\n',' ')
with cf.ThreadPoolExecutor(6) as ex:
    for r in ex.map(g,sys.argv[2:]): print(*r,sep=' | ')
