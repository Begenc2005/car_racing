import gzip,json,sys,re,os,urllib.request,concurrent.futures as cf
base='https://huggingface.co/datasets/allenai/objaverse/resolve/main/metadata/000-%03d.json.gz'
kw=re.compile(r'\b(car|cars|vehicle|sedan|suv|coupe|hatchback|supercar|hypercar|sportscar|taxi|van|bus|truck|police|ambulance|pickup|minivan|traffic|street|lamp|building|skyscraper|city|road|tree|pedestrian|bench|automobile|roadster|wheel|rim|interior|cockpit|motorcycle|scooter|bollard|kiosk|billboard)\b',re.I)
def one(i):
    out=[]
    p='obj/%03d.json.gz'%i
    if not os.path.exists(p):
        for t in range(4):
            try:
                urllib.request.urlretrieve(base%i,p+'.t'); os.rename(p+'.t',p); break
            except Exception as e: err=e
        else: return i,str(err),[]
    d=json.load(gzip.open(p))
    for uid,a in d.items():
        tags=[t['name'] for t in a.get('tags',[])]
        cats=[c['name'] for c in a.get('categories',[])]
        s=' '.join([a.get('name') or '']+tags+cats)
        if kw.search(s) or 'cars-vehicles' in cats:
            th=sorted(a.get('thumbnails',{}).get('images',[]),key=lambda x:abs(x['width']-448))
            out.append(dict(uid=uid,name=a.get('name'),tags=tags,cats=cats,lic=a.get('license'),f=a.get('faceCount'),v=a.get('vertexCount'),likes=a.get('likeCount'),views=a.get('viewCount'),user=a.get('user',{}).get('username'),url=a.get('viewerUrl'),thumb=th[0]['url'] if th else None,anim=a.get('animationCount'),glb=(a.get('archives') or {}).get('glb'),desc=(a.get('description') or '')[:600],date=a.get('publishedAt')))
    return i,None,out
res=[]
with cf.ThreadPoolExecutor(6) as ex:
    for i,e,o in ex.map(one,range(160)):
        if e: print(i,e)
        res+=o
json.dump(res,open('objfilt.json','w'))
print(len(res))
