import json,subprocess,sys,time
P="preset:%s;still:1;menu;eval:Game.d.cars.merge({'falcone':{'up':[2.0,1.0,3.0,0.0]},'vesper':{'up':[2.0,1.0,3.0,0.0]},'solaris':{'up':[2.0,1.0,3.0,0.0]},'basilisk':{'up':[2.0,1.0,3.0,0.0]},'nocturne':{'up':[2.0,1.0,3.0,0.0]},'sovereign':{'up':[2.0,1.0,3.0,0.0]},'vulcan':{'up':[2.0,1.0,3.0,0.0]}})"
def race(tag,car,track,time,wet,sims,preset=3,d=0,extra=''):
    c=[P%preset,f"eval:Game.d.set('car','{car}')",f"qk:track={track}",f"qk:dir={d}",f"qk:time={time}",f"qk:wet={wet}","quick","go","auto"]
    for i,s in enumerate(sims): c+=[f"sim:{s}","info",f"ph:0.45,0.13,6.6,52,0.25;frames:4;shot:{tag}{i}a",f"ph:2.55,0.08,6.0,44,0.35;frames:4;shot:{tag}{i}b","unph",f"set:mb_amt=0.0;frames:3;shot:{tag}{i}c"]
    return ';'.join(c+[extra] if extra else c)
R='repos/Begenc2005/car_racing/'
def run(jobs,size='1280x720'):
    r=subprocess.run(['gh','api','-X','POST',R+'actions/workflows/render.yml/dispatches','--input','-'],input=json.dumps({'ref':'main','inputs':{'jobs':json.dumps(jobs),'size':size}}),capture_output=True,text=True); print(r.stdout,r.stderr[:500]); time.sleep(8); st()
def st():
    r=subprocess.run(['gh','api',R+'actions/runs?per_page=2','--jq','.workflow_runs[]|"\\(.id) \\(.status) \\(.conclusion) \\(.created_at)"'],capture_output=True,text=True); print(r.stdout,r.stderr[:300])
def get(run,out='/tmp/ci'):
    import os,zipfile,shutil; shutil.rmtree(out,ignore_errors=True); os.makedirs(out)
    L=json.loads(subprocess.run(['gh','api',R+f'actions/runs/{run}/artifacts?per_page=50'],capture_output=True,text=True).stdout)['artifacts']
    for a in L:
        z=f"{out}/{a['name']}.zip"; open(z,'wb').write(subprocess.run(['gh','api',R+f"actions/artifacts/{a['id']}/zip"],capture_output=True).stdout)
        try: zipfile.ZipFile(z).extractall(out)
        except Exception as e: print(a['name'],e,open(z,'rb').read()[:300])
        os.remove(z)
    print(sorted(os.listdir(out)))
