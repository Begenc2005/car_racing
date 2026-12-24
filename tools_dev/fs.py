import urllib.request,urllib.parse,re,sys,html
UA={'User-Agent':'Mozilla/5.0'}
def q(s,dmin,dmax,n=6):
    f=f'license:"Creative Commons 0" duration:[{dmin} TO {dmax}]'
    u='https://freesound.org/search/?'+urllib.parse.urlencode({'q':s,'f':f,'s':'Rating (highest first)'})
    h=urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=40).read().decode()
    ids=re.findall(r'data-sound-id="(\d+)"',h); mp=re.findall(r'data-mp3="([^"]+)"',h); ti=re.findall(r'data-title="([^"]*)"',h); du=re.findall(r'data-duration="([^"]*)"',h)
    return list(zip(ids,ti,du,mp))[:n]
for a in sys.argv[1:]:
    s,a0,a1=a.split('|'); print('##',s)
    try:
        for r in q(s,a0,a1): print('  ',r[0],html.unescape(r[1])[:60],r[2],r[3].split('/')[-1])
    except Exception as e: print(e)
