import json,sys
d=json.load(open(sys.argv[1]))
for i in sys.argv[2:]:
    for a in d:
        if a['id'].startswith(i) or a['assetBaseId'].startswith(i):
            p={}
            for q in a.get('parameters',[]) or []: p[q.get('parameterType')]=q.get('value')
            dp=a.get('dictParameters') or {}
            f={x['fileType'].replace('resolution_','r'):round((x.get('fileUploadSize') or 0)/1e6) for x in a['files'] if 'thumb' not in x['fileType']}
            print(i,a['name'][:44],'|',a['license'],'|',a['author']['fullName'],'|',dp.get('faceCount') or p.get('faceCount'),'|',dp.get('dimensionZ') or p.get('dimensionZ'),'|',f); break
