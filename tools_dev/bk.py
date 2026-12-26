import json,sys,urllib.request,urllib.parse,time
seen={}
for q in ["supercar","sports car","concept car","hypercar","race car","car","coupe","gt car","electric car","futuristic car","roadster","muscle car","vehicle car","prototype racing car","luxury car","lowpoly car interior","automobile"]:
    for pg in range(1,6):
        u="https://www.blenderkit.com/api/v1/search/?query="+urllib.parse.quote(q)+"+asset_type:model+is_free:true+order:-score&page_size=100&page=%d"%pg
        try: d=json.load(urllib.request.urlopen(urllib.request.Request(u,headers={"User-Agent":"Mozilla/5.0"}),timeout=40))
        except Exception as e: print(q,pg,e,file=sys.stderr); break
        for r in d.get("results",[]):
            seen.setdefault(r["id"],r)
        if not d.get("next"): break
        time.sleep(.3)
json.dump(list(seen.values()),open(sys.argv[1],"w"))
print(len(seen))
