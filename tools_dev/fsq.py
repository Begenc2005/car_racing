import sys,urllib.request,urllib.parse,re,html,time,json,os
F='/home/claude/assets/audio/fsq.json'; DB=json.load(open(F)) if os.path.exists(F) else {}
for q in sys.argv[1:]:
    u='https://freesound.org/search/?'+urllib.parse.urlencode({'q':q,'f':'license:"Creative Commons 0" duration:[4 TO 120]','s':'Downloads (most first)'})
    for k in range(3):
        try: t=urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'Mozilla/5.0 (X11; Linux x86_64)'}),timeout=40).read().decode(); break
        except Exception as e: t=''; time.sleep(25)
    I=re.findall(r'data-sound-id="(\d+)"',t); T=re.findall(r'data-title="([^"]*)"',t); D=re.findall(r'data-duration="([^"]*)"',t); M=re.findall(r'data-mp3="([^"]+)"',t); o=[]
    for i,n,d,m in zip(I,T,D,M):
        if i not in DB: o.append(f'{i}:{html.unescape(n)[:40]}({float(d):.0f})')
        DB[i]=[html.unescape(n),float(d),m]
    print('##',q,len(I),' | '.join(o)); time.sleep(9)
json.dump(DB,open(F,'w'))
