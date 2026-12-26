import json,re,sys
R=re.compile(sys.argv[1],re.I); X=re.compile(sys.argv[2],re.I) if len(sys.argv)>2 else None
S=set()
for it in ('alexander-kopeikin-moscow-ambience', 'sonniss-gdc-2015-game-audio-bundle-normalized', 'sonniss-gdc-2016-game-audio-bundle-normalized', 'sonniss-gdc-2017-game-audio-bundle-normalized', 'sonniss-gdc-2018-game-audio-bundle-normalized', 'sonniss-gdc-2019-game-audio-bundle-normalized', 'sonniss-gdc-2020-game-audio-bundle-normalized', 'sonniss-gdc-2023-game-audio-bundle-normalized', 'sonniss-gdc-2024-game-audio-bundle-normalized', 'sonniss-gdc-2026-game-audio-bundle-normalized', 'game-audio-monthly', 'gameaudiogdc-part1through7'):
    d=json.load(open('/home/claude/assets/meta/snd/'+it+'.json'))
    for x in d['files']:
        n=x['name']
        if x.get('source')!='original' or not n.lower().endswith(('.wav','.flac')): continue
        b='/'.join(n.split('/')[-2:]); k=re.sub(r'[^a-z0-9]','',b.lower().rsplit('.',1)[0])
        if k in S or not R.search(b) or (X and X.search(b)): continue
        S.add(k); L=x.get('length'); print((re.search(r'20\d\d|part.*',it) or re.search('^....',it)).group(),'|',b[:170],'|',round(float(x['size'])/1e6,1),'MB',L)
