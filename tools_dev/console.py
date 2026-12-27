# the Falcone's dashboard gets working looking displays: an instrument cluster and a road map of the town (its real street net)
import json,struct,numpy as np,math,shutil,os,cairocffi as C
from PIL import Image,ImageDraw,ImageFont
G='/home/claude/game/'; F='/home/claude/build/fonts/BarlowSemiCondensed-SemiBold.ttf'; W,H=1024,512
s=C.ImageSurface(C.FORMAT_ARGB32,W,H); c=C.Context(s); c.set_source_rgb(.010,.012,.018); c.paint()
# left: cluster
cx,cy=256,262
for r,w,a in((176,3,.25),(150,26,.10)): c.arc(cx,cy,r,0,7); c.set_line_width(w); c.set_source_rgba(.55,.75,1,a); c.stroke()
a0,a1=math.radians(140),math.radians(400); k=.56; c.arc(cx,cy,150,a0,a0+(a1-a0)*k); g=C.LinearGradient(100,0,420,0); g.add_color_stop_rgb(0,.10,.55,1); g.add_color_stop_rgb(1,.35,.95,1); c.set_source(g); c.set_line_width(24); c.stroke(); c.arc(cx,cy,150,a0+(a1-a0)*.86,a1); c.set_source_rgb(1,.16,.10); c.set_line_width(24); c.stroke()
for i in range(10):
    t=a0+(a1-a0)*i/9; c.move_to(cx+math.cos(t)*172,cy+math.sin(t)*172); c.line_to(cx+math.cos(t)*186,cy+math.sin(t)*186); c.set_line_width(4); c.set_source_rgb(.9,.95,1); c.stroke()
for x,col in((26,(.2,.9,.5)),(468,(1,.7,.15))):
    for q in range(9): c.rectangle(x,110+q*34,20,24); c.set_source_rgba(*col,1 if q>2 else .18); c.fill()
# right: map
c.save(); c.rectangle(512,0,512,512); c.clip(); L=json.load(open(G+'data/lanes.json')); t=np.array(json.load(open(G+'data/tracks.json'))['downtown']['c']).reshape(-1,3); i_=20; ox,oz=t[i_,0],t[i_,2]; dx,dz=t[i_+3,0]-t[i_-3,0],t[i_+3,2]-t[i_-3,2]; sc=1.0; c.translate(768,300); c.rotate(-math.atan2(dz,dx)-math.pi/2); c.scale(sc,sc); c.translate(-ox,-oz)
for w,col in((13,(.085,.10,.14)),(8,(.24,.29,.38))):
    for l in L: p=np.array(l['p']).reshape(-1,3); c.move_to(p[0,0],p[0,2]); [c.line_to(q[0],q[2]) for q in p[1:]]; c.set_line_width(w); c.set_source_rgb(*col); c.stroke()
t=np.array(json.load(open(G+'data/tracks.json'))['downtown']['c']).reshape(-1,3); c.move_to(t[0,0],t[0,2]); [c.line_to(q[0],q[2]) for q in t[1:]]; c.close_path(); c.set_line_width(11); c.set_line_join(C.LINE_JOIN_ROUND); c.set_source_rgb(1,.42,.08); c.stroke(); c.restore()
c.move_to(768,262); c.line_to(792,336); c.line_to(768,318); c.line_to(744,336); c.close_path(); c.set_source_rgb(.3,.85,1); c.fill()
a=np.frombuffer(bytes(s.get_data()),np.uint8).reshape(H,W,4)[...,2::-1]; im=Image.fromarray(a.copy()); d=ImageDraw.Draw(im); f=lambda n:ImageFont.truetype(F,n)
d.text((256,262),'SPORT',font=f(74),fill=(240,246,255),anchor='mm'); d.text((256,330),'SCUDERI',font=f(34),fill=(120,170,220),anchor='mm'); d.rounded_rectangle((528,14,1008,84),16,fill=(16,20,30)); d.text((552,49),'↑'if 0 else '300 m',font=f(50),fill=(255,255,255),anchor='lm'); d.text((986,49),'MERIDIAN',font=f(40),fill=(255,150,60),anchor='rm'); im.save(G+'assets/tex/console.png')
fn=G+'assets/cars/hero/falcone.glb'; bk='/home/claude/build/falcone_nocon.glb'
if not os.path.exists(bk): shutil.copy(fn,bk)
b=open(bk,'rb').read(); l=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+l]); bn=b[20+l+8:]; bn+=b'\0'*(-len(bn)%4)
CT={5126:np.float32,5123:np.uint16,5125:np.uint32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def rd(i): a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); n=NC[a['type']]; return np.frombuffer(bn,CT[a['componentType']],a['count']*n,o).reshape(-1,n)
def add(arr,ct,ty,target):
    global bn; raw=arr.tobytes(); j['bufferViews'].append({'buffer':0,'byteOffset':len(bn),'byteLength':len(raw),'target':target}); bn+=raw+b'\0'*(-len(raw)%4); j['accessors'].append({'bufferView':len(j['bufferViews'])-1,'componentType':ct,'count':len(arr),'type':ty}); return len(j['accessors'])-1
me=j['meshes'][[n for n in j['nodes'] if n.get('name')=='body'][0]['mesh']]; p=[p for p in me['primitives'] if j['materials'][p['material']]['name']=='lamp_head'][0]; P=rd(p['attributes']['POSITION']); I=rd(p['indices']).reshape(-1,3); c_=P[I].mean(1)
A=(c_[:,2]>-.3)&(c_[:,0]<-.2); B=(c_[:,2]>-.3)&(c_[:,0]>=-.2); uv=np.zeros((len(P),2),np.float32); print('cluster',A.sum(),'map',B.sum())
for m,u0 in((A,0.),(B,.5)):
    v=np.unique(I[m]); q=P[v]; lo,hi=q.min(0),q.max(0); uv[v,0]=u0+.5*(q[:,0]-lo[0])/(hi[0]-lo[0]); uv[v,1]=1-(q[:,1]-lo[1])/(hi[1]-lo[1])
j['materials'].append({'name':'console'}); at=dict(p['attributes']); at['TEXCOORD_0']=add(uv,5126,'VEC2',34962); ct=j['accessors'][p['indices']]['componentType']; new=add(I[A|B].reshape(-1,1).astype(CT[ct]),ct,'SCALAR',34963); p['indices']=add(I[~(A|B)].reshape(-1,1).astype(CT[ct]),ct,'SCALAR',34963); me['primitives'].append({'attributes':at,'indices':new,'material':len(j['materials'])-1}); j['buffers'][0]['byteLength']=len(bn)
js=json.dumps(j,separators=(',',':')).encode(); js+=b' '*(-len(js)%4); open(fn,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(bn))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(bn),b'BIN\0')+bn)
