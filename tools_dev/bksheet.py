# bksheet.py IN.json OUT.jpg "regex on category/name/tags" [max] [cols] [page]: contact sheet of thumbnails
import json,sys,re,urllib.request,concurrent.futures as cf,os,cv2,numpy as np
L=json.load(open(sys.argv[1])); rx=re.compile(sys.argv[3],re.I); mx=int(sys.argv[4]) if len(sys.argv)>4 else 60; cols=int(sys.argv[5]) if len(sys.argv)>5 else 10; pg=int(sys.argv[6]) if len(sys.argv)>6 else 0
def fc(m): p={q['parameterType']:q['value'] for q in m['parameters']}; return p.get('faceCountRender') or p.get('faceCount') or 0
S=[m for m in L if rx.search(m['category']+' '+m['name'])]; S.sort(key=lambda m:-float(m['score'])); print(len(S)); S=S[pg*mx:(pg+1)*mx]; D='/home/claude/assets/thumbs/nat/'
def get(m):
    p=D+m['id'][:8]+'.jpg'
    if not os.path.exists(p):
        try: b=urllib.request.urlopen(urllib.request.Request(m['thumbnailMiddleUrl'],headers={'User-Agent':'Mozilla/5.0'}),timeout=30).read(); a=cv2.imdecode(np.frombuffer(b,np.uint8),1); cv2.imwrite(p,cv2.resize(a,(256,256),interpolation=cv2.INTER_AREA))
        except Exception as e: return
with cf.ThreadPoolExecutor(12) as ex: list(ex.map(get,S))
R=[]
for i,m in enumerate(S):
    p=D+m['id'][:8]+'.jpg'; a=cv2.imread(p) if os.path.exists(p) else np.zeros((256,256,3),np.uint8); a=np.zeros((256,256,3),np.uint8) if a is None else a
    a=np.vstack([a,np.zeros((34,256,3),np.uint8)]); cv2.putText(a,m['id'][:8]+(' CC0' if m['license']=='cc_zero' else '')+' %dk'%(fc(m)//1000),(2,270),0,.42,(255,255,255),1,cv2.LINE_AA); cv2.putText(a,m['name'][:34],(2,285),0,.36,(170,210,255),1,cv2.LINE_AA); R.append(a)
while len(R)%cols: R.append(R[0]*0)
cv2.imwrite(sys.argv[2],np.vstack([np.hstack(R[i:i+cols]) for i in range(0,len(R),cols)]))
