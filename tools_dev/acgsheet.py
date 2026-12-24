import json,glob,sys,re,os,urllib.request,concurrent.futures as cf
from PIL import Image,ImageDraw
rx=re.compile(sys.argv[1]); out=sys.argv[2]; cols=int(sys.argv[3]); s=int(sys.argv[4]) if len(sys.argv)>4 else 170
A={}
for f in glob.glob('/home/claude/assets/meta/acg_*.json'):
    for a in json.load(open(f)).get('foundAssets',[]): A[a['assetId']]=a
n=sorted(k for k in A if rx.match(k) and 'Substance' not in k)
os.makedirs('/home/claude/assets/acgt',exist_ok=True)
def g(k):
    p=f'/home/claude/assets/acgt/{k}.jpg'
    if not os.path.exists(p):
        for u in (f'https://acg-media.struffelproductions.com/file/ambientCG-Web/media/thumbnail/256-JPG-242424/{k}.jpg',f'https://ambientcg.com/media/thumbnail/256-JPG-242424/{k}.jpg'):
            try:
                open(p,'wb').write(urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'Mozilla/5.0'}),timeout=20).read()); return p
            except Exception as e: err=e
        if os.path.exists(p): os.remove(p)
        return None
    return p
with cf.ThreadPoolExecutor(6) as ex: ps=list(ex.map(g,n))
S=Image.new('RGB',(cols*s,((len(n)+cols-1)//cols)*(s+12))); D=ImageDraw.Draw(S)
for i,(k,p) in enumerate(zip(n,ps)):
    x,y=(i%cols)*s,(i//cols)*(s+12)
    if p:
        try: S.paste(Image.open(p).convert('RGB').resize((s,s)),(x,y))
        except Exception: pass
    D.text((x+2,y+s),k,fill=(255,255,0))
S.save(out,quality=80); print(len(n),sum(p is None for p in ps),S.size)
