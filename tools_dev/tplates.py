# number plates for the town's traffic: a sheet of 64 plates and two quads per car, set into the model itself (needs /tmp/tl pictures only for the positions below)
import json,struct,random,math,sys,os,shutil,numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter
G='/home/claude/game/'; B='/home/claude/build/traffic_noplate/'; F='/home/claude/build/fonts/BarlowSemiCondensed-SemiBold.ttf'
rnd=random.Random(11); LET='ABCDEFHKLMNPRSTVXYZ'; bad={'ASS','FKK','SS','SA','KKK','AH','HH','PKK','NS'}
def code():
    while 1:
        a=''.join(rnd.choice(LET) for _ in range(rnd.choice((2,3,3)))); b=''.join(rnd.choice(LET) for _ in range(2)); n='%0*d'%(rnd.choice((2,3)),rnd.randrange(3,998)%(1000))
        if a not in bad and b not in bad: return a,n[-3:],b
def fit(t,h,w):
    while ImageFont.truetype(F,int(h)).getlength(t)>w: h*=.97
    return ImageFont.truetype(F,int(h))
S=4; W,H=1024,1024; im=Image.new('RGB',(W*S//2,H*S//2),(150,150,148)); S//=2; d=ImageDraw.Draw(im); K=S
def plate(x,y,w,h,two):
    x*=K;y*=K;w*=K;h*=K; bg=(214,215,208); d.rounded_rectangle((x+2,y+2,x+w-3,y+h-3),h*.09,fill=(26,26,28)); e=max(3,int(h*.045)); d.rounded_rectangle((x+2+e,y+2+e,x+w-3-e,y+h-3-e),h*.06,fill=bg); a,n,b=code()
    bw=int(w*(.085 if not two else .16)); d.rectangle((x+3+e,y+4+e,x+bw+e,y+h-5-e),fill=(18,48,120)); f0=ImageFont.truetype(F,int(h*(.20 if not two else .15))); d.text((x+e+bw*.5+1,y+h*.76),'MRD',font=ImageFont.truetype(F,int(bw*.46)),fill=(235,235,235),anchor='mm')
    r=bw*.27
    for k in range(10): t=k*math.tau/10; cx=x+e+bw*.5+1+r*math.cos(t); cy=y+h*.33+r*math.sin(t); q=max(1.2,bw*.045); d.ellipse((cx-q,cy-q,cx+q,cy+q),fill=(240,205,40))
    if two: f=ImageFont.truetype(F,int(h*.47)); d.text((x+bw+(w-bw)*.5,y+h*.29),a,font=f,fill=(16,16,18),anchor='mm'); d.text((x+bw+(w-bw)*.5+2,y+h*.72),n+' '+b,font=fit(n+' '+b,h*.47,(w-bw)*.88),fill=(16,16,18),anchor='mm')
    else: t=a+' '+n+' '+b; f=fit(t,h*.90,(w-bw)*.88); d.text((x+bw+(w-bw)*.5+2,y+h*.52),t,font=f,fill=(16,16,18),anchor='mm')
for r in range(10):
    for c in range(4): plate(c*256,r*64,256,64,False)
for r in range(4):
    for c in range(6): plate(c*170,640+r*96,170,96,True)
im=im.resize((W,H),Image.LANCZOS); a=np.asarray(im).astype(np.float32); rg=np.random.default_rng(5); n=np.asarray(Image.fromarray((rg.random((64,64))*255).astype(np.uint8)).resize((W,H),Image.BICUBIC)).astype(np.float32)/255; n2=rg.random((H,W)); a=a*(1-.16*n[...,None])*(1-.05*n2[...,None])+np.array([6,5,3])*n[...,None]; Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(G+'assets/tex/plates_t.png')
PL={'ambulance':((317,259,'S'),(324,249,'S')),'boxpickup':((318,262,'S'),(329,238,'S')),'boxtruck':((312,262,'E'),(331,237,'E')),'bus':((319,264,'E'),(320,203,'E')),'compact95':((318,241,'S'),(321,179,'S')),'hatch':((308,237,'E'),(329,184,'E')),
 'pickup2':((326,240,'S'),(321,206,'S')),'pickup':((315,248,'S'),(259,195,'S')),'police':((214,251,'S'),(323,208,'S')),'sedan10':((310,243,'E'),(331,180,'E')),'sedan80':((216,237,'S'),(322,189,'S')),'sedan83':((311,233,'S'),(326,184,'S')),'sedan86':((381,225,'S'),(320,186,'S')),
 'suv':((307,219,'E'),(321,176,'E')),'suvhd':((317,245,'E'),(321,160,'E')),'taxi':((319,262,'S'),(322,237,'S')),'van':((318,245,'S'),(321,238,'S')),'wagon':((217,229,'S'),(320,241,'S'))}
if os.path.exists(B+'fix.json'): 
    for k,v in json.load(open(B+'fix.json')).items(): PL[k]=tuple(map(tuple,v))
def rays(o,dr,v0,e1,e2):
    """first hit of one ray, -1 if none"""
    p=np.cross(dr,e2); det=(e1*p).sum(1); ok=abs(det)>1e-12; inv=np.where(ok,1/np.where(ok,det,1),0); t0=o-v0; u=(t0*p).sum(1)*inv; q=np.cross(t0,e1); v=(q@dr)*inv; t=(e2*q).sum(1)*inv; m=ok&(u>=-1e-6)&(v>=-1e-6)&(u+v<=1+1e-6)&(t>1e-3); return t[m].min() if m.any() else -1.
os.makedirs(B,exist_ok=True)
for id_,pp in PL.items():
    fn=G+'assets/cars/traffic/%s.glb'%id_
    if not os.path.exists(B+id_+'.glb'): shutil.copy(fn,B+id_+'.glb')
    b=open(B+id_+'.glb','rb').read(); l=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+l]); bn=b[20+l+8:]; pr=j['meshes'][0]['primitives'][0]; ac=j['accessors']; CT={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
    def rd(i): a=ac[i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); n=NC[a['type']]; assert 'byteStride' not in v or v['byteStride']==n*CT[a['componentType']]().nbytes; return np.frombuffer(bn,CT[a['componentType']],a['count']*n,o).reshape(-1,n)
    at={k:rd(i) for k,i in pr['attributes'].items()}; ix=rd(pr['indices']).ravel().astype(np.int64); P=at['POSITION'].astype(np.float64); T=P[ix].reshape(-1,3,3); v0,e1,e2=T[:,0],T[:,1]-T[:,0],T[:,2]-T[:,0]
    s=json.load(open(G+'data/traffic/%s.json'%id_))['size']; nP=[];nN=[];nU=[];nC=[];nI=[]; msg=id_
    for side,(px,py,kd) in enumerate(pp):
        z=-1. if side==0 else 1.; cam=np.array([.5,.95,z*(s[1]*.5+4.2)]); tg=np.array([0,min(s[2]*.45,.8),z*s[1]*.5]); f=tg-cam; f/=np.linalg.norm(f); r=np.cross(f,[0,1,0]); r/=np.linalg.norm(r); u=np.cross(r,f); th=math.tan(math.radians(15)); dr=f+r*((px/320-1)*th*1.6)+u*((1-py/200)*th); dr/=np.linalg.norm(dr); t=rays(cam,dr,v0,e1,e2); h=cam+dr*t
        w,hh=(.52,.112) if kd=='E' else (.31,.175); cx=h[0] if abs(h[0])>.10 else 0.; cy=h[1]
        X,Y=np.meshgrid(np.linspace(-.49,.49,11)*w,np.linspace(-.49,.49,7)*hh); X=X.ravel();Y=Y.ravel(); Z=np.array([rays(np.array([cx+a,cy+b_,z*9.]),np.array([0,0,-z]),v0,e1,e2) for a,b_ in zip(X,Y)]); g=Z>0; Z=9.-Z; md=np.median(Z[g]); g&=abs(Z-md)<.09
        A=np.c_[np.ones(g.sum()),X[g],Y[g]]; wt=np.ones(g.sum())
        for _ in range(8): c0,kx,k=np.linalg.lstsq(A*wt[:,None],Z[g]*wt,rcond=None)[0]; r_=abs(Z[g]-A@[c0,kx,k]); wt=1/np.sqrt(r_+.004)
        k=float(np.clip(k,-.22,.22)); kx=float(np.clip(kx,-.35,.35)) if cx else 0.; c=np.median(Z[g]-kx*X[g]-k*Y[g]); rs=Z[g]-(c+kx*X[g]+k*Y[g]); rs=rs[rs<.045]; c+=max(rs.max(),0)+.004
        n=np.array([-kx,-k,1.]); n/=np.linalg.norm(n); rt=np.array([1.,0,kx]); rt/=np.linalg.norm(rt); up=np.cross(n,rt); msg+=' %s x%.2f y%.2f z%.2f k%.2f %.2f push%.3f'%(kd,cx,cy,c,kx,k,max(rs.max(),0))
        base=len(P)+len(nP); m=lambda v:np.array([v[0],v[1],v[2]*z]); o0=np.array([cx,cy,c])
        for sx,sy in ((-1,-1),(1,-1),(1,1),(-1,1)):
            q=o0+rt*sx*w*.5+up*sy*hh*.5; nP.append(m(q)); nN.append(m(n)); lu=(sx*z+1)*.5; nU.append([(2. if kd=='E' else 4.)+.001+.998*lu,(1-sy)*.5]); nC.append([1,1,0,1])
        nI+=[base,base+1,base+2,base,base+2,base+3] if z>0 else [base,base+2,base+1,base,base+3,base+2]
    print(msg)
    ext={'POSITION':nP,'NORMAL':nN,'TEXCOORD_0':nU,'COLOR_0':nC}; out=b''; bv=[]; 
    for k,i in pr['attributes'].items():
        a=at[k]; e=np.array(ext[k],np.float64); e=e[:,:a.shape[1]]; e=(e*65535).round() if a.dtype==np.uint16 else (e*255).round() if a.dtype==np.uint8 else e; q=np.vstack([a,e.astype(a.dtype)]); ac[i]['count']=len(q); ac[i]['bufferView']=len(bv); ac[i].pop('byteOffset',None)
        if 'min' in ac[i]: ac[i]['min']=q.min(0).tolist(); ac[i]['max']=q.max(0).tolist()
        raw=q.tobytes(); raw+=b'\0'*(-len(raw)%4); bv.append({'buffer':0,'byteOffset':len(out),'byteLength':len(raw),'target':34962}); out+=raw
    q=np.concatenate([ix,nI]).astype(CT[ac[pr['indices']]['componentType']]); ac[pr['indices']].update(count=len(q),bufferView=len(bv)); ac[pr['indices']].pop('byteOffset',None); raw=q.tobytes(); raw+=b'\0'*(-len(raw)%4); bv.append({'buffer':0,'byteOffset':len(out),'byteLength':len(raw),'target':34963}); out+=raw
    j['bufferViews']=bv; j['buffers']=[{'byteLength':len(out)}]; js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); open(fn,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(out))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(out),b'BIN\0')+out)
