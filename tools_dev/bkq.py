# bkq.py OUT.json query... : search free BlenderKit models
import json,sys,urllib.request,urllib.parse,time
seen={}
for q in sys.argv[2:]:
    for pg in (1,2):
        u="https://www.blenderkit.com/api/v1/search/?query="+urllib.parse.quote(q)+"+asset_type:model+is_free:true+order:-score&page_size=100&page=%d"%pg
        try: d=json.load(urllib.request.urlopen(urllib.request.Request(u,headers={"User-Agent":"Mozilla/5.0"}),timeout=40))
        except Exception as e: print(q,pg,e,file=sys.stderr); break
        for r in d.get("results",[]): r['_q']=q; seen.setdefault(r["id"],r)
        if not d.get("next"): break
        time.sleep(.2)
json.dump(list(seen.values()),open(sys.argv[1],"w")); print(len(seen))
