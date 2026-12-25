import json,gzip,sys,os,time,urllib.request,urllib.error
P=json.load(gzip.open('/home/claude/assets/meta/object-paths.json.gz')); D={x['uid']:x for x in json.load(open('/home/claude/assets/meta/objfilt.json'))}
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
for p in sys.argv[2:]:
    u=[k for k in D if k.startswith(p)][0]; f=f'{out}/{p}.glb'; x=D[u]
    for t in range(8):
        if os.path.exists(f): break
        try: urllib.request.urlretrieve('https://huggingface.co/datasets/allenai/objaverse/resolve/main/'+P[u],f+'.t'); os.rename(f+'.t',f)
        except urllib.error.HTTPError as e: time.sleep(20 if e.code==429 else 3)
        except Exception as e: time.sleep(3)
    print(p,os.path.getsize(f)//1024 if os.path.exists(f) else 'FAIL',x['lic'],x['f'],x['user'],x['name'],x['url'],x['desc'][:170].replace('\n',' '),sep=' | ',flush=True)
