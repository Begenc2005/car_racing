# bkget.py OUTDIR ID8... : download free BlenderKit models through the public API (same call as the add-on)
import json,urllib.request,uuid,sys,os
L=json.load(open(os.environ.get('BK','/home/claude/assets/meta/bk.json'))); out=sys.argv[1]; os.makedirs(out,exist_ok=True); kind=os.environ.get('KIND','gltf')
for p in sys.argv[2:]:
    m=[m for m in L if m['id'].startswith(p)][0]; fs=[f for f in m['files'] if f['fileType']==kind] or [f for f in m['files'] if f['fileType'] in('gltf_godot','gltf','resolution_1K','blend')]
    ext='.glb' if 'gltf' in fs[0]['fileType'] else '.blend'; o=f'{out}/{p}{ext}'
    try:
        if not os.path.exists(o):
            H={'User-Agent':'Mozilla/5.0','Accept':'application/json'}
            d=json.load(urllib.request.urlopen(urllib.request.Request(fs[0]['downloadUrl']+'?scene_uuid='+str(uuid.uuid4()),headers=H),timeout=30))
            r=urllib.request.urlopen(urllib.request.Request(d['filePath'],headers={'User-Agent':'Mozilla/5.0'}),timeout=300); open(o,'wb').write(r.read())
        print(p,fs[0]['fileType'],os.path.getsize(o)//1024,'KB |',m['license'],'|',m['author']['fullName'],'|',m['displayName'],flush=True)
    except Exception as e: print(p,'ERR',e,m['displayName'],flush=True)
