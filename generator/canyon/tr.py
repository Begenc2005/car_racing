import json,urllib.request,urllib.parse
B='https://carto.nationalmap.gov/arcgis/rest/services/transportation/MapServer'
L=json.load(urllib.request.urlopen(B+'?f=json',timeout=60))['layers']; ids=[(l['id'],l['name']) for l in L if not l.get('subLayerIds')]; print(ids)
out=[]
for i,n in ids:
    u=B+'/%d/query?'%i+urllib.parse.urlencode(dict(where='1=1',geometry='602448,4252648,611152,4261352',geometryType='esriGeometryEnvelope',inSR=32612,outSR=32612,outFields='*',f='json',returnGeometry='true'))
    try: r=json.load(urllib.request.urlopen(u,timeout=60))
    except Exception as e: continue
    F=r.get('features',[])
    if F: print(i,n,len(F),{k:v for k,v in F[0]['attributes'].items() if v and len(str(v))<40})
    for f in F:
        if 'paths' in f['geometry']: out.append((n,f['attributes'].get('name') or f['attributes'].get('full_street_name') or f['attributes'].get('FULL_STREET_NAME') or '',f['geometry']['paths']))
json.dump(out,open('src/roads.json','w')); print(len(out),sorted({(a,b) for a,b,c in out}))
