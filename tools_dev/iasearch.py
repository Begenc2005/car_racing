import sys,json,subprocess,urllib.parse
def q(s,n=12):
    u='https://archive.org/advancedsearch.php?q='+urllib.parse.quote(s)+'&fl%5B%5D=identifier&fl%5B%5D=title&fl%5B%5D=creator&fl%5B%5D=licenseurl&fl%5B%5D=downloads&sort%5B%5D=downloads+desc&rows='+str(n)+'&output=json'
    o=subprocess.run(['curl','-sS','-m','40',u],capture_output=True,text=True).stdout
    try: D=json.loads(o)['response']['docs']
    except Exception as e: print('ERR',o[:100]); return
    for d in D: print(d.get('downloads'),'|',d['identifier'][:70],'|',str(d.get('creator'))[:36],'|',str(d.get('title'))[:60],'|',str(d.get('licenseurl')).replace('http://creativecommons.org/licenses/','').replace('https://creativecommons.org/licenses/',''))
    print('---')
for a in sys.argv[1:]: s,_,n=a.partition('@@'); print('#',s); q(s,int(n or 12))
