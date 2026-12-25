import json,gzip,sys,os,time,urllib.request,urllib.error
P=json.load(gzip.open('/home/claude/assets/meta/object-paths.json.gz')); D={x['uid']:x for x in json.load(open('/home/claude/assets/meta/objfilt.json'))}; SK={x['uid']:x for x in json.load(open('/home/claude/assets/meta/sk_props.json'))}
out=sys.argv[1]; os.makedirs(out,exist_ok=True); LOG='/home/claude/assets/meta/prop_credits.json'; C=json.load(open(LOG)) if os.path.exists(LOG) else {}
for p in sys.argv[2:]:
    u=([k for k in SK if k.startswith(p)] or [k for k in D if k.startswith(p)] or [''])[0]
    if u not in P: print(p,'NOT FOUND'); continue
    f=f'{out}/{p}.glb'; x=D.get(u) or SK[u]
    for t in range(8):
        if os.path.exists(f): break
        try: urllib.request.urlretrieve('https://huggingface.co/datasets/allenai/objaverse/resolve/main/'+P[u],f+'.t'); os.rename(f+'.t',f)
        except urllib.error.HTTPError as e: time.sleep(20 if e.code==429 else 3)
        except Exception as e: time.sleep(3)
    C[p]=dict(uid=u,name=x['name'],user=x['user'],lic=x['lic']); json.dump(C,open(LOG,'w'))
    print(p,os.path.getsize(f)//1024 if os.path.exists(f) else 'FAIL',x['lic'],x['f'],x['user'],x['name'],sep=' | ',flush=True)
