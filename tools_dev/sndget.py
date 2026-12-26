# sndget.py OUT "regex" [max]: fetch recordings of the GDC bundles (archive.org mirror) whose path matches
import json,re,sys,os,urllib.parse,subprocess,concurrent.futures as cf
O=sys.argv[1]; R=re.compile(sys.argv[2],re.I); os.makedirs(O,exist_ok=True); J=[]; S=set()
for it in ('alexander-kopeikin-moscow-ambience', 'sonniss-gdc-2015-game-audio-bundle-normalized', 'sonniss-gdc-2016-game-audio-bundle-normalized', 'sonniss-gdc-2017-game-audio-bundle-normalized', 'sonniss-gdc-2018-game-audio-bundle-normalized', 'sonniss-gdc-2019-game-audio-bundle-normalized', 'sonniss-gdc-2020-game-audio-bundle-normalized', 'sonniss-gdc-2023-game-audio-bundle-normalized', 'sonniss-gdc-2024-game-audio-bundle-normalized', 'sonniss-gdc-2026-game-audio-bundle-normalized', 'game-audio-monthly', 'gameaudiogdc-part1through7'):
    d=json.load(open('/home/claude/assets/meta/snd/'+it+'.json'))
    for x in d['files']:
        n=x['name']; b='/'.join(n.split('/')[-2:]); k=re.sub(r'[^a-z0-9]','',b.lower().rsplit('.',1)[0])
        if x.get('source')=='original' and n.lower().endswith(('.wav','.flac')) and R.search(b) and k not in S: S.add(k); J.append((it,n,int(x['size'])))
if len(sys.argv)>3: J=J[:int(sys.argv[3])]
def g(j):
    it,n,sz=j; p=O+'/'+re.sub(r'[^A-Za-z0-9._-]+','_',n.split('/')[-1])[-120:]
    if os.path.exists(p) and os.path.getsize(p)==sz: return p+' have'
    r=subprocess.run(['curl','-sS','-L','--retry','4','--retry-delay','5','-m','900','-o',p,'https://archive.org/download/'+it+'/'+urllib.parse.quote(n)],capture_output=True,text=True); ok=os.path.exists(p) and os.path.getsize(p)==sz
    return f"{'OK ' if ok else 'FAIL'} {sz/1e6:.0f}MB {p} {r.stderr[:80]}"
print(len(J),'files',round(sum(x[2] for x in J)/1e6),'MB',flush=True)
with cf.ThreadPoolExecutor(6) as ex:
    for r in ex.map(g,J): print(r,flush=True)
