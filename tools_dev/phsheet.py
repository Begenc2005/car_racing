import sys,os,json,urllib.request,concurrent.futures as cf
from PIL import Image,ImageDraw
out=sys.argv[1]; cols=int(sys.argv[2]); s=int(sys.argv[3]); n=sys.argv[4:]
M={}
for f in ('ph_models','ph_tex','ph_hdri'): M.update(json.load(open(f'/home/claude/assets/meta/{f}.json')))
os.makedirs('/home/claude/assets/pht',exist_ok=True)
def g(k):
    p=f'/home/claude/assets/pht/{k}.png'
    if not os.path.exists(p):
        try: open(p,'wb').write(urllib.request.urlopen(urllib.request.Request(f'https://cdn.polyhaven.com/asset_img/thumbs/{k}.png?width=256&height=256',headers={'User-Agent':'Mozilla/5.0'}),timeout=30).read())
        except Exception as e: print(k,e); return None
    return p
with cf.ThreadPoolExecutor(6) as ex: ps=list(ex.map(g,n))
S=Image.new('RGB',(cols*s,((len(n)+cols-1)//cols)*(s+12)),(40,40,40)); D=ImageDraw.Draw(S)
for i,(k,p) in enumerate(zip(n,ps)):
    x,y=(i%cols)*s,(i//cols)*(s+12)
    if p:
        im=Image.open(p).convert('RGBA'); im.thumbnail((s,s)); S.paste(im,(x,y),im)
    D.text((x+2,y+s),k[:26]+' '+str(M[k].get('polycount','')),fill=(255,255,0))
S.save(out,quality=82)
