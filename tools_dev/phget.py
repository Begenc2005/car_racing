import sys,os,json,urllib.request,concurrent.futures as cf
# usage: phget.py model|tex|hdri res ids...
kind,res=sys.argv[1:3]; UA={'User-Agent':'MeridianGameBuild/1.0'}
def J(u): return json.load(urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=60))
def dl(u,p):
    if os.path.exists(p): return
    os.makedirs(os.path.dirname(p),exist_ok=True)
    b=urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=180).read(); open(p,'wb').write(b)
def g(k):
    try:
        f=J(f'https://api.polyhaven.com/files/{k}')
        if kind=='model':
            r=res if res in f['gltf'] else sorted(f['gltf'])[0]
            x=f['gltf'][r]['gltf']; d=f'/home/claude/assets/ph/models/{k}'; dl(x['url'],f'{d}/{k}.gltf')
            for n,i in x['include'].items(): dl(i['url'],f'{d}/{n}')
        elif kind=='tex':
            d=f'/home/claude/assets/ph/tex/{k}'
            for m in ('Diffuse','nor_gl','Rough','AO','Displacement','arm','Metal'):
                if m in f and res in f[m]: dl(f[m][res]['jpg']['url'],f'{d}/{m}.jpg')
        else:
            dl(f['hdri'][res]['hdr']['url'],f'/home/claude/assets/ph/hdri/{k}_{res}.hdr')
        return k,'ok'
    except Exception as e: return k,repr(e)
with cf.ThreadPoolExecutor(4) as ex:
    for k,r in ex.map(g,sys.argv[3:]): print(k,r)
