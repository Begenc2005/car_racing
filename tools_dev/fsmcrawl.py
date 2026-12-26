import re,subprocess,sys,json,html,time
def get(u): return subprocess.run(['curl','-s','-m','30','-A','Mozilla/5.0','https://www.free-stock-music.com/'+u],capture_output=True,text=True).stdout
def entries(h):
    out=[]
    for m in re.split(r"<div id='music_\d+' class='mName'>",h)[1:]:
        t=re.search(r"mTitle cut1' title='([^']*)'",m); a=re.search(r"mAuthor' title='([^']*)'",m); p=re.search(r"src='(/music/[^']+?\.mp3)'",m); d=re.search(r"durationCont'>([\d:]+)<",m); tg=re.findall(r"<a href='([^']+?)\.html'>[^<]+</a>",(re.search(r"addLinksShort'>(.*?)</div>",m,re.S) or [0,''])[1])
        if t and p: out.append(dict(t=html.unescape(t[1]),a=html.unescape(a[1]) if a else '',p=p[1],d=d[1] if d else '',tags=tg,pick='Editor' in m,cid='Content ID free' in m))
    return out
if __name__=='__main__':
    D={}
    if sys.argv[1]=='cats': print(sorted(set(re.findall(r"href='([^']+?)\.html'",get('categories-moods'))))); sys.exit()
    for c in sys.argv[2:]:
        for pg in range(1,8):
            h=get(c+('.html' if pg==1 else f'.page-{pg}.html')); E=entries(h)
            if not E: h=get(c+f'-page-{pg}.html'); E=entries(h)
            new=[e for e in E if e['p'] not in D]
            for e in new: e['cat']=c; D[e['p']]=e
            if pg==1: links=re.findall(r"href='([^']*page[^']*)'",h); print(c,len(E),links[:3],flush=True)
            if not new: break
    json.dump(list(D.values()),open(sys.argv[1],'w'),indent=0); print(len(D))
