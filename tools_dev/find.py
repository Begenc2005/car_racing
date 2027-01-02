import json,urllib.request,urllib.parse,sys
def J(u): return json.load(urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'Mozilla/5.0 (asset search)'}),timeout=60))
def ph(t,keys):
    r=J('https://api.polyhaven.com/assets?t='+t); return [k for k,v in r.items() if any(w in (k+' '+' '.join(v['tags']+v['categories'])) for w in keys)]
def acg(q,n=40): r=J('https://ambientcg.com/api/v2/full_json?type=Material&limit=%d&sort=Popular&q=%s'%(n,urllib.parse.quote(q))); return [a['assetId'] for a in r['foundAssets']]
def bk(q,t='model',n=20,free=True):
    r=J('https://www.blenderkit.com/api/v1/search/?query=%s+asset_type:%s%s+order:-score&page_size=%d'%(urllib.parse.quote(q),t,'+is_free:true' if free else '',n)); return [(a['name'],a['license'],a.get('assetBaseId','')[:8],next((int(float(p['value'])) for p in a.get('parameters',[]) if p.get('parameterType')=='faceCount'),0) if isinstance(a.get('parameters'),list) else a.get('dictParameters',{}).get('faceCount')) for a in r['results']]
if __name__=='__main__':
    K=('desert','sandstone','canyon','red sand','cracked','arid','dry ground'); print('PH tex',ph('textures',K)); print('PH mod',ph('models',('desert','arid','cactus','shrub','bush','dry','namaqualand','rock','boulder','cliff')))
    for q in('sandstone','sand','desert','cracked ground','cliff'): print('ACG',q,acg(q,24))
