# adverts for the big LED screens: own photographs of the game's cars and drawn products, all brands invented -> one sheet, 9 wide + 16 tall pictures
import cairocffi as C,numpy as np,math,cv2
from PIL import Image,ImageDraw,ImageFont,ImageFilter
SH='/home/claude/build/shots/ui_'; B='/home/claude/build/fonts/'; A='/home/claude/assets/fonts/'; G='/home/claude/game/assets/fonts/'; O='/usr/share/fonts/truetype/google-fonts/ofl/'
FT=dict(rus=G+'RussoOne-Regular.ttf',tek=G+'Tektur.ttf',exo=A+'Exo2.ttf',bar=B+'BarlowSemiCondensed-SemiBold.ttf',beb=A+'BebasNeue-Regular.ttf',lob=A+'Lobster-Regular.ttf',pla=A+'PlayfairDisplay.ttf',mon=A+'Montserrat.ttf',neo=B+'Monoton-Regular.ttf',rig=B+'Righteous-Regular.ttf',syn=B+'Syncopate-Bold.ttf',cin=B+'Cinzel%5Bwght%5D.ttf',poi=B+'PoiretOne-Regular.ttf',ant=O+'anton/Anton-Regular.ttf')
def F(k,s,w=None):
    f=ImageFont.truetype(FT[k],int(s))
    if w:
        try: f.set_variation_by_axes([w])
        except Exception: pass
    return f
W,H=1280,720; TW,TH=480,960
def photo(n,x,y,w,size,gain=1.0,sat=1.08):
    a=cv2.imread(SH+n+'.jpg'); sw,sh=size; h=int(w*sh/sw); x=min(max(x,0),1920-w); y=min(max(y,0),1080-h); a=a[y:y+h,x:x+w]; a=cv2.resize(a,size,interpolation=cv2.INTER_AREA if w>sw else cv2.INTER_CUBIC); h_=cv2.cvtColor(a,cv2.COLOR_BGR2HSV).astype(np.float32); h_[...,1]=np.clip(h_[...,1]*sat,0,255); h_[...,2]=np.clip(h_[...,2]*gain,0,255); a=cv2.cvtColor(h_.astype(np.uint8),cv2.COLOR_HSV2RGB); return Image.fromarray(a)
def shade(im,side,k,col=(6,8,14),ln=.6):
    w,h=im.size; g=np.linspace(1,0,int((w if side in 'lr' else h)*ln)); g=(g*g*(3-2*g))*k; m=np.zeros((h,w),np.float32)
    if side=='l': m[:,:len(g)]=g
    elif side=='r': m[:,w-len(g):]=g[::-1]
    elif side=='t': m[:len(g)]=g[:,None]
    else: m[h-len(g):]=g[::-1][:,None]
    return Image.composite(Image.new('RGB',im.size,col),im,Image.fromarray((m*255).astype(np.uint8)))
def T(im,x,y,t,f,fill='white',anchor='lm',sp=0,glow=None,shadow=None):
    if glow:
        l=Image.new('RGB',im.size,0); T(l,x,y,t,f,glow,anchor,sp); a=np.asarray(im).astype(np.int32)
        for r,k in((26,1.1),(9,.9),(3,.6)): a=a+(np.asarray(l.filter(ImageFilter.GaussianBlur(r))).astype(np.float32)*k).astype(np.int32)
        im.paste(Image.fromarray(np.clip(a,0,255).astype(np.uint8)))
    d=ImageDraw.Draw(im)
    if shadow: T(im,x+shadow,y+shadow,t,f,(0,0,0),anchor,sp)
    if sp==0: d.text((x,y),t,font=f,fill=fill,anchor=anchor); return
    ws=[f.getlength(c)+sp for c in t]; tw=sum(ws)-sp; x0=x-(tw/2 if anchor[0]=='m' else tw if anchor[0]=='r' else 0)
    for c,w in zip(t,ws): d.text((x0,y),c,font=f,fill=fill,anchor='l'+anchor[1]); x0+=w
def vec(size,fn,base=None):
    s=C.ImageSurface(C.FORMAT_ARGB32,*size); c=C.Context(s); fn(c); a=np.frombuffer(bytes(s.get_data()),np.uint8).reshape(size[1],size[0],4).astype(np.float32); al=a[...,3:]/255; rgb=a[...,2::-1]; b=np.asarray(base).astype(np.float32) if base is not None else 0; return Image.fromarray(np.clip(rgb+b*(1-al),0,255).astype(np.uint8))
def lin(c,x0,y0,x1,y1,st):
    g=C.LinearGradient(x0,y0,x1,y1)
    for p,*q in st: g.add_color_stop_rgba(p,*[v/255 for v in q[:3]],q[3] if len(q)>3 else 1)
    c.set_source(g)
def rad(c,x,y,r,st,fx=None,fy=None):
    g=C.RadialGradient(fx if fx is not None else x,fy if fy is not None else y,0,x,y,r)
    for p,*q in st: g.add_color_stop_rgba(p,*[v/255 for v in q[:3]],q[3] if len(q)>3 else 1)
    c.set_source(g)
def rr(c,x,y,w,h,r): c.new_sub_path(); c.arc(x+w-r,y+r,r,-math.pi/2,0); c.arc(x+w-r,y+h-r,r,0,math.pi/2); c.arc(x+r,y+h-r,r,math.pi/2,math.pi); c.arc(x+r,y+r,r,math.pi,1.5*math.pi); c.close_path()
def can(c,x,y,w,h,ca,cb):
    """aluminium can, seen from the front"""
    c.save(); e=w*.10
    def body(): c.new_path(); c.move_to(x-w/2,y-h*.42); c.line_to(x-w/2,y+h*.43); c.curve_to(x-w/2,y+h*.47,x-w*.42,y+h*.5,x-w*.38,y+h*.5); c.curve_to(x-w*.2,y+h*.5+e,x+w*.2,y+h*.5+e,x+w*.38,y+h*.5); c.curve_to(x+w*.42,y+h*.5,x+w/2,y+h*.47,x+w/2,y+h*.43); c.line_to(x+w/2,y-h*.42); c.curve_to(x+w/2,y-h*.46,x+w*.41,y-h*.48,x+w*.40,y-h*.5); c.line_to(x-w*.40,y-h*.5); c.curve_to(x-w*.41,y-h*.48,x-w/2,y-h*.46,x-w/2,y-h*.42); c.close_path()
    body(); lin(c,x,y-h/2,x,y+h/2,[(0,*ca),(1,*cb)]); c.fill(); c.save(); body(); c.clip()
    for k in range(5): c.move_to(x-w,y+h*(.62-.16*k)); c.curve_to(x-w*.2,y+h*(.32-.16*k),x+w*.1,y+h*(.75-.16*k),x+w,y+h*(.28-.16*k)); c.set_line_width(h*.022); c.set_source_rgba(1,1,1,.10+.05*k); c.stroke()
    lin(c,x-w/2,0,x+w/2,0,[(0,0,0,0,.62),(.10,0,0,0,.18),(.20,255,255,255,.50),(.30,255,255,255,.10),(.55,0,0,0,0),(.80,0,0,0,.28),(.92,255,255,255,.20),(1,0,0,0,.55)]); c.paint(); c.restore()
    c.save(); c.translate(x,y-h*.505); c.scale(1,.17); c.arc(0,0,w*.40,0,7); c.restore(); lin(c,x-w*.4,0,x+w*.4,0,[(0,120,125,130),(.3,235,238,240),(.6,150,155,160),(1,205,208,212)]); c.fill_preserve(); c.set_source_rgba(.25,.27,.3,1); c.set_line_width(2); c.stroke(); c.restore()
    r=np.random.default_rng(4)
    for _ in range(170):
        px,py=x+r.uniform(-.47,.47)*w,y+r.uniform(-.44,.46)*h; q=r.uniform(.6,1)**6*w*.028+1.2; c.arc(px,py,q,0,7); rad(c,px,py,q,[(0,255,255,255,.05),(.7,255,255,255,.16),(1,0,0,0,.28)]); c.fill(); c.arc(px-q*.3,py-q*.35,q*.28,0,7); c.set_source_rgba(1,1,1,.8); c.fill()
def watch(c,x,y,r):
    for s in(-1,1): c.move_to(x-r*.52,y+s*r*.9); c.line_to(x-r*.42,y+s*r*2.3); c.line_to(x+r*.42,y+s*r*2.3); c.line_to(x+r*.52,y+s*r*.9); c.close_path(); lin(c,x-r*.5,0,x+r*.5,0,[(0,18,16,15),(.2,58,42,32),(.5,38,28,22),(.8,60,44,34),(1,14,12,11)]); c.fill()
    for k in(-.55,0,.55): rr(c,x+r*1.02,y+k*r-r*.11,r*.24,r*.22,r*.05); lin(c,0,y+k*r-r*.1,0,y+k*r+r*.1,[(0,235,235,238),(.5,120,122,128),(1,210,212,216)]); c.fill()
    c.arc(x,y,r*1.10,0,7); g=C.LinearGradient(x-r,y-r,x+r,y+r)
    for p,v in((0,.95),(.2,.45),(.4,.9),(.6,.35),(.8,.85),(1,.4)): g.add_color_stop_rgb(p,v,v,v*1.02)
    c.set_source(g); c.fill(); c.arc(x,y,r*.98,0,7); c.set_source_rgb(.02,.025,.035); c.fill()
    for k in range(60): t=k*math.tau/60; c.move_to(x+math.cos(t)*r*.93,y+math.sin(t)*r*.93); q=.84 if k%5==0 else .89; c.line_to(x+math.cos(t)*r*q,y+math.sin(t)*r*q); c.set_line_width(r*(.028 if k%5==0 else .009)); c.set_source_rgb(.92,.93,.95); c.stroke()
    c.arc(x,y,r*.80,0,7); rad(c,x,y,r*.8,[(0,24,40,66),(.7,12,22,40),(1,5,9,18)]); c.fill()
    for k in range(12): t=k*math.tau/12; c.move_to(x+math.cos(t)*r*.76,y+math.sin(t)*r*.76); c.line_to(x+math.cos(t)*r*.62,y+math.sin(t)*r*.62); c.set_line_width(r*.045); c.set_source_rgb(.93,.94,.96); c.stroke()
    for ax,ay,h in((0,.36,2.2),(-.36,0,4.1),(.36,0,.7)):
        c.arc(x+ax*r,y+ay*r,r*.21,0,7); c.set_source_rgb(.035,.05,.085); c.fill_preserve(); c.set_source_rgb(.55,.58,.64); c.set_line_width(r*.012); c.stroke()
        for k in range(12): t=k*math.tau/12; c.move_to(x+ax*r+math.cos(t)*r*.19,y+ay*r+math.sin(t)*r*.19); c.line_to(x+ax*r+math.cos(t)*r*.16,y+ay*r+math.sin(t)*r*.16); c.set_line_width(r*.008); c.stroke()
        c.move_to(x+ax*r,y+ay*r); c.line_to(x+ax*r+math.cos(h)*r*.15,y+ay*r+math.sin(h)*r*.15); c.set_source_rgb(.95,.35,.12); c.set_line_width(r*.014); c.stroke()
    for t,l,w,col in((-2.55,.42,.05,(.96,.96,.97)),(-.52,.64,.036,(.96,.96,.97)),(1.1,.74,.012,(.98,.36,.12))): c.move_to(x-math.cos(t)*r*.12,y-math.sin(t)*r*.12); c.line_to(x+math.cos(t)*r*l,y+math.sin(t)*r*l); c.set_line_cap(C.LINE_CAP_ROUND); c.set_line_width(r*w); c.set_source_rgb(*col); c.stroke()
    c.arc(x,y,r*.045,0,7); c.set_source_rgb(.9,.9,.92); c.fill(); c.save(); c.arc(x,y,r*.97,0,7); c.clip(); c.move_to(x-r,y-r); c.line_to(x+r*.35,y-r); c.line_to(x-r*.55,y+r); c.line_to(x-r,y+r); c.close_path(); lin(c,x-r,y-r,x,y,[(0,255,255,255,.20),(1,255,255,255,.02)]); c.fill(); c.restore()
def bottle(c,x,y,w,h):
    rr(c,x-w/2,y-h*.28,w,h*.78,w*.13); lin(c,x-w/2,y,x+w/2,y,[(0,120,52,10,.95),(.12,235,150,60,.92),(.30,255,214,140,.90),(.55,232,140,50,.88),(.85,190,92,24,.95),(1,96,38,8,.98)]); c.fill(); rr(c,x-w*.40,y-h*.21,w*.80,h*.62,w*.08); lin(c,x,y-h*.2,x,y+h*.4,[(0,255,230,180,.75),(.3,248,176,84,.8),(1,176,78,16,.9)]); c.fill()
    rr(c,x-w*.13,y-h*.36,w*.26,h*.09,w*.02); lin(c,x-w*.13,0,x+w*.13,0,[(0,120,92,40),(.35,250,226,160),(.6,170,130,62),(1,226,192,120)]); c.fill(); rr(c,x-w*.22,y-h*.56,w*.44,h*.21,w*.05); lin(c,x-w*.22,0,x+w*.22,0,[(0,10,8,8),(.25,92,80,74),(.4,24,20,20),(.8,58,50,46),(1,6,5,5)]); c.fill(); rr(c,x-w*.44,y-h*.26,w*.10,h*.70,w*.04); lin(c,0,y-h*.26,0,y+h*.44,[(0,255,255,255,.75),(1,255,255,255,.10)]); c.fill()
def bg(size,st,ang=90):
    a=math.radians(ang); w,h=size; return vec(size,lambda c:(lin(c,w/2-math.cos(a)*w/2,h/2-math.sin(a)*h/2,w/2+math.cos(a)*w/2,h/2+math.sin(a)*h/2,st),c.paint()))
def halo(im,x,y,r,col,k=.8): return vec(im.size,lambda c:(rad(c,x,y,r,[(0,*col,k),(.4,*col,k*.45),(1,*col,0)]),c.paint()),im)
wide=[]; tall=[]
# --- wide
a=shade(shade(photo('r7',430,300,1300,(W,H),1.06),'l',.0),'b',.92,ln=.5); T(a,64,H-150,'SOLARIS X',F('rus',118)); T(a,70,H-62,'A E T H E R      0–100   1.9 s',F('bar',44),(255,170,110)); wide.append(a)
a=shade(shade(photo('q9',330,230,1450,(W,H),1.35),'t',.75,ln=.45),'b',.8,ln=.32); T(a,W/2,92,'BORN TO RUN',F('ant',120),anchor='mm',sp=10); T(a,W/2,H-54,'GARAGUM   ·   AKHAL TK',F('bar',48),(255,196,170),'mm',4); wide.append(a)
a=shade(photo('r10',360,250,1500,(W,H),1.7),'b',.9,ln=.45); T(a,W-60,H-140,'SILENCE IS FAST',F('syn',62),anchor='rm'); T(a,W-60,H-68,'UMBRA NOCTURNE E — FULLY ELECTRIC',F('bar',42),(130,200,255),'rm'); wide.append(a)
a=shade(photo('r2',110,260,1360,(W,H),1.12),'l',.88,(40,6,2),.62); T(a,56,170,'FEEL',F('ant',150)); T(a,56,330,'THE V10',F('ant',150),(255,206,40)); T(a,60,470,'SCUDERI FALCONE',F('bar',50)); T(a,60,H-70,'8 900 rpm · 610 HP',F('bar',40),(255,206,120)); wide.append(a)
a=bg((W,H),[(0,2,26,30),(.5,0,120,110),(1,130,235,60)],20); a=halo(a,900,360,520,(200,255,120),.75); a=vec((W,H),lambda c:(can(c,930,372,250,560,(6,30,34),(20,190,120))),a); T(a,930,330,'Z',F('rus',190),anchor='mm'); T(a,930,470,'ZYPHO',F('rus',50),anchor='mm'); T(a,70,220,'ZERO',F('ant',200)); T(a,70,430,'LIMITS',F('ant',200),(200,255,90)); T(a,76,600,'ZYPHO ENERGY  ·  ICE LIME',F('bar',46)); wide.append(a)
a=bg((W,H),[(0,6,8,12),(1,26,32,46)],35); a=halo(a,900,360,520,(80,110,160),.55); a=vec((W,H),lambda c:watch(c,905,360,235),a); T(a,70,270,'ORLAN & FILS',F('cin',74,600)); T(a,72,360,'CHRONOGRAPH No. 7',F('mon',36,500),(170,190,220),sp=4); T(a,72,H-90,'TIME IS THE ONLY RIVAL',F('mon',30,500),(230,130,70),sp=5); wide.append(a)
def air():
    im=cv2.imread('/home/claude/game/assets/hdri/sky_golden.hdr',-1); h,w=im.shape[:2]; im=im[int(h*.18):int(h*.50),int(w*.30):int(w*.30)+int(h*.32*16/9)]; im=np.clip(im/(im+.55)*1.35,0,1)**(1/2.0); return Image.fromarray((np.clip(cv2.resize(im,(W,H),interpolation=cv2.INTER_CUBIC),0,1)*255).astype(np.uint8)[...,::-1].copy())
def plane(c):
    c.save(); c.translate(820,300); c.rotate(-.10); c.set_source_rgba(.10,.10,.14,1)
    c.move_to(-330,10); c.curve_to(-250,-34,200,-42,300,-22); c.curve_to(350,-10,352,10,300,18); c.curve_to(180,34,-240,30,-330,10); c.close_path(); lin(c,0,-40,0,34,[(0,250,246,240),(.55,200,198,204),(1,84,84,104)]); c.fill()
    c.move_to(-320,2); c.line_to(-392,-128); c.line_to(-330,-130); c.line_to(-218,-24); c.close_path(); lin(c,-390,0,-220,0,[(0,240,92,30),(1,255,150,40)]); c.fill(); c.move_to(20,8); c.line_to(-190,196); c.line_to(-126,200); c.line_to(130,14); c.close_path(); lin(c,0,10,0,200,[(0,150,150,164),(1,226,224,226)]); c.fill(); c.move_to(40,-30); c.line_to(-40,-120); c.line_to(-4,-122); c.line_to(120,-34); c.close_path(); c.set_source_rgb(.55,.55,.62); c.fill()
    rr(c,-62,64,96,38,18); lin(c,0,64,0,102,[(0,235,235,238),(1,90,90,108)]); c.fill()
    for k in range(26): rr(c,-190+k*16,-16,8,10,3); c.set_source_rgba(.12,.16,.24,.9); c.fill()
    c.move_to(284,-22); c.line_to(322,-14); c.line_to(318,-6); c.line_to(280,-10); c.close_path(); c.fill(); c.restore()
a=shade(vec((W,H),plane,air()),'b',.72,(30,14,20),.4); T(a,64,H-128,'Meridian Airways',F('pla',96,700)); T(a,68,H-52,'THE CITY IS ONLY THE BEGINNING',F('mon',34,600),(255,214,170),sp=4); a=Image.fromarray((np.asarray(a).astype(np.float32)**1.25*(255**-.25)*np.array([.62,.68,.80])).clip(0,255).astype(np.uint8)); wide.append(a)
a=photo('s4',260,150,1400,(W,H),1.5,1.2); a=Image.blend(a,Image.new('RGB',a.size,(120,18,4)),.22); a=shade(a,'t',.85,ln=.55); T(a,W/2,120,'TONIGHT',F('ant',170),anchor='mm',sp=14,glow=(255,90,20)); T(a,W/2,250,'MERIDIAN RUSH',F('rus',64),(255,130,40),'mm',6)
d=ImageDraw.Draw(a)
for i in range(32):
    for j in range(2): d.rectangle((i*40,H-60+j*30,i*40+40,H-30+j*30),fill=(240,240,240) if (i+j)%2 else (12,12,14))
wide.append(a)
a=bg((W,H),[(0,38,14,8),(.6,150,70,28),(1,240,176,96)],0); a=halo(a,900,380,480,(255,214,140),.85); a=vec((W,H),lambda c:bottle(c,910,400,270,520),a); T(a,910,430,'AYLA',F('cin',58,600),(92,36,8),'mm',6); T(a,74,270,'AYLA',F('cin',170,500),(255,232,200),sp=16); T(a,80,400,'eau de nuit',F('pla',62,400),(255,206,150)); T(a,80,H-90,'MERIDIAN  ·  PARIS STREET 12',F('mon',26,500),(240,190,150),sp=4); wide.append(a)
# --- tall
S=(TW,TH)
a=bg(S,[(0,2,26,30),(.55,0,120,110),(1,130,235,60)]); a=halo(a,240,520,420,(200,255,120),.8); a=vec(S,lambda c:can(c,240,560,240,540,(6,30,34),(20,190,120)),a); T(a,240,520,'Z',F('rus',180),anchor='mm'); T(a,240,660,'ZYPHO',F('rus',48),anchor='mm'); T(a,240,140,'ZERO',F('ant',150),anchor='mm'); T(a,240,900,'ICE LIME',F('bar',52),(10,50,30),'mm',6); tall.append(a)
a=bg(S,[(0,6,8,12),(1,28,34,50)]); a=halo(a,240,480,360,(80,110,160),.6); a=vec(S,lambda c:watch(c,232,480,165),a); T(a,240,86,'ORLAN',F('cin',74,600),anchor='mm',sp=6); T(a,240,892,'& FILS',F('cin',54,600),(170,190,220),'mm',6); tall.append(a)
a=bg(S,[(0,8,4,26),(1,34,6,44)])
for i,ch in enumerate('MARINA'): T(a,240,246+i*108,ch,F('rig',116),(255,250,240),'mm',glow=(255,60,110))
T(a,240,96,'HOTEL',F('rig',84),(230,250,255),'mm',4,glow=(30,150,255)); T(a,240,904,'★ ★ ★ ★ ★',ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',46),(255,220,120),'mm',glow=(255,140,20)); tall.append(a)
a=bg(S,[(0,20,2,6),(1,60,4,16)]); T(a,240,130,'CINEMA',F('neo',92),(255,240,210),'mm',glow=(255,110,20)); 
def film(c):
    for sx in(40,440):
        for k in range(20): rr(c,sx-14,20+k*48,28,26,6); c.set_source_rgba(1,.85,.6,.9); c.fill()
    c.arc(240,500,150,0,7); rad(c,240,500,150,[(0,255,244,214),(.7,250,214,150),(1,220,150,70)]); c.fill()
    for x,y,r in((190,450,26),(290,540,34),(236,580,16),(300,440,14)): c.arc(x,y,r,0,7); c.set_source_rgba(.75,.5,.25,.35); c.fill()
a=vec(S,film,a); T(a,240,500,'LUNA',F('ant',120),(70,14,10),'mm',6); T(a,240,770,'OPEN ALL',F('bar',64),(255,220,170),'mm',4); T(a,240,840,'NIGHT',F('ant',90),(255,90,50),'mm',10,glow=(255,40,10)); tall.append(a)
a=shade(shade(photo('r7',930,150,470,S,1.1),'t',.8,ln=.3),'b',.92,ln=.4); T(a,240,110,'AETHER',F('syn',50),anchor='mm',sp=4); T(a,240,800,'SOLARIS X',F('rus',72),anchor='mm'); T(a,240,880,'0–100   1.9 s',F('bar',48),(255,170,110),'mm'); tall.append(a)
a=bg(S,[(0,38,14,8),(.6,150,70,28),(1,240,176,96)]); a=halo(a,240,560,380,(255,214,140),.9); a=vec(S,lambda c:bottle(c,240,600,230,480),a); T(a,240,620,'AYLA',F('cin',50,600),(92,36,8),'mm',5); T(a,240,150,'AYLA',F('cin',126,500),(255,232,200),'mm',8); T(a,240,246,'eau de nuit',F('pla',46,400),(255,206,150),'mm'); tall.append(a)
a=bg(S,[(0,26,4,60),(1,120,10,90)]); r_=np.random.default_rng(8)
def eq(c):
    for k in range(12):
        n=int(4+12*abs(math.sin(k*.9+.6))*.8+r_.integers(0,3))
        for q in range(n): rr(c,44+k*33.5,700-q*24,24,16,4); t=q/16; c.set_source_rgb(.2+.8*t,1-.75*t,.9-.3*t); c.fill()
a=vec(S,eq,a); T(a,240,110,'RADIO',F('syn',66),anchor='mm',sp=4); T(a,240,220,'98.4',F('ant',150),(120,255,230),'mm',4,glow=(0,160,160)); T(a,240,820,'MERIDIAN FM',F('bar',58),anchor='mm',sp=3); T(a,240,892,'LOUDER.',F('bar',44),(255,180,240),'mm',6); tall.append(a)
def chart(c):
    c.move_to(30,640); y=640; r=np.random.default_rng(3); P=[]
    for k in range(22): y+=r.uniform(-52,30); P.append((30+k*20,y))
    for p in P: c.line_to(*p)
    c.set_line_width(7); c.set_line_join(C.LINE_JOIN_ROUND); c.set_source_rgb(.35,1,.6); c.stroke_preserve(); c.line_to(450,760); c.line_to(30,760); c.close_path(); lin(c,0,300,0,760,[(0,60,220,130,.5),(1,60,220,130,0)]); c.fill()
a=vec(S,chart,bg(S,[(0,4,16,36),(1,8,40,74)])); T(a,240,110,'BANK OF',F('mon',46,600),(170,200,235),'mm',4); T(a,240,178,'MERIDIAN',F('mon',72,800),anchor='mm'); T(a,240,842,'+3.8 %',F('ant',110),(110,255,160),'mm'); tall.append(a)
def cup(c):
    c.arc(240,520,205,0,7); rad(c,240,520,205,[(0,250,248,244),(.8,236,230,222),(.96,206,196,184),(1,150,136,122)],200,470); c.fill(); c.arc(240,520,150,0,7); rad(c,240,520,150,[(0,255,255,253),(.86,240,236,230),(1,196,186,174)],205,480); c.fill(); rr(c,372,490,96,60,26); c.set_source_rgb(.95,.93,.90); c.fill(); c.arc(240,520,128,0,7); rad(c,240,520,128,[(0,214,160,104),(.6,170,108,58),(.93,104,56,24),(1,66,32,12)]); c.fill()
    for k in range(5): q=100-k*19; c.new_path(); c.move_to(240,520+q*.95); c.curve_to(240-q*1.35,520+q*.1,240-q*.7,520-q*1.0,240,520-q*.35); c.curve_to(240+q*.7,520-q*1.0,240+q*1.35,520+q*.1,240,520+q*.95); c.set_line_width(7.5); c.set_source_rgba(.99,.93,.82,.95); c.stroke()
a=vec(S,cup,bg(S,[(0,54,26,12),(1,120,66,34)])); T(a,240,130,'Café',F('lob',130),(255,238,214),'mm'); T(a,240,240,'Meridian',F('lob',84),(255,196,130),'mm'); T(a,240,842,'FRESH',F('ant',84),anchor='mm',sp=6); T(a,240,908,'DAY AND NIGHT',F('bar',40),(255,214,170),'mm',3); tall.append(a)
a=shade(shade(photo('q9',540,120,480,S,1.45),'t',.8,ln=.34),'b',.9,ln=.34); T(a,240,110,'AKHAL',F('ant',130),anchor='mm',sp=6); T(a,240,214,'TK',F('ant',90),(255,150,110),'mm',6); T(a,240,884,'GARAGUM',F('syn',44),anchor='mm',sp=4); tall.append(a)
a=bg(S,[(0,8,60,190),(1,4,34,120)]); a=vec(S,lambda c:(rr(c,70,90,340,340,60),c.set_source_rgb(1,1,1),c.fill()),a); T(a,240,268,'P',F('mon',320,800),(8,50,170),'mm'); T(a,240,540,'24 H',F('ant',130),anchor='mm',sp=4)
a=vec(S,lambda c:(c.move_to(120,760),c.line_to(300,760),c.line_to(300,690),c.line_to(400,790),c.line_to(300,890),c.line_to(300,820),c.line_to(120,820),c.close_path(),c.set_source_rgb(.4,1,.5),c.fill()),a); tall.append(a)
a=bg(S,[(0,235,30,40),(1,150,4,30)]); T(a,240,180,'SALE',F('ant',190),anchor='mm',sp=4); T(a,240,480,'−50',F('ant',290),(255,236,60),'mm'); T(a,240,680,'%',F('ant',180),(255,236,60),'mm'); T(a,240,860,'NORTHWIND',F('syn',42),anchor='mm',sp=2); tall.append(a)
a=shade(shade(photo('s4',470,130,480,S,1.7,1.15),'t',.85,ln=.4),'b',.85,ln=.3); T(a,240,120,'VESPER',F('rus',92),anchor='mm'); T(a,240,210,'GT',F('rus',92),(255,80,50),'mm'); T(a,240,890,'HELIX',F('syn',56),anchor='mm',sp=6); tall.append(a)
def wheel(c):
    x,y,r=240,520,190
    for k in range(24): t=k*math.tau/24; c.move_to(x,y); c.line_to(x+math.cos(t)*r,y+math.sin(t)*r); c.set_line_width(2.5); c.set_source_rgba(.75,.85,1,.55); c.stroke()
    for q,wd in((1,9),(.82,4)): c.arc(x,y,r*q,0,7); c.set_line_width(wd); c.set_source_rgb(.92,.95,1); c.stroke()
    for k in range(12): t=k*math.tau/12; px,py=x+math.cos(t)*r,y+math.sin(t)*r+20; rr(c,px-20,py-16,40,34,12); c.set_source_rgb(*[(1,.35,.3),(1,.8,.2),(.3,.9,.6),(.35,.65,1)][k%4]); c.fill()
    for s in(-1,1): c.move_to(x,y); c.line_to(x+s*130,y+270); c.set_line_width(12); c.set_source_rgb(.8,.85,.95); c.stroke()
a=vec(S,wheel,bg(S,[(0,10,6,50),(1,90,20,110)])); T(a,240,130,'LUNA',F('neo',110),(255,250,230),'mm',glow=(255,80,160)); T(a,240,240,'PARK',F('neo',110),(230,255,255),'mm',glow=(40,140,255)); T(a,240,886,'EVERY NIGHT',F('bar',54),(255,220,240),'mm',4); tall.append(a)
a=shade(shade(photo('q1',490,150,465,S,1.35,1.15),'t',.88,(0,30,44),.42),'b',.85,(0,20,30),.3); T(a,240,120,'LODOS',F('syn',64),anchor='mm',sp=2); T(a,240,200,'MELTEM GT',F('bar',56),(140,240,255),'mm',3); T(a,240,888,'SILENT. FAST.',F('bar',54),anchor='mm',sp=2); tall.append(a)
a=bg(S,[(0,250,190,20),(1,240,120,10)]); a=vec(S,lambda c:[(rr(c,240+q*dx-w/2,520-h/2,w,h,14),c.set_source_rgb(.07,.07,.09),c.fill()) for q in(-1,1) for dx,w,h in((92,40,230),(140,34,180),(176,22,90))]+[(rr(c,150,500,180,40,8),c.set_source_rgb(.07,.07,.09),c.fill())],a); T(a,240,190,'GYM 24',F('ant',150),(18,18,22),'mm',2); T(a,240,800,'NO',F('ant',110),(18,18,22),'mm'); T(a,240,900,'EXCUSES',F('ant',84),anchor='mm',sp=4); tall.append(a)
assert len(wide)==9 and len(tall)==16,(len(wide),len(tall))
sheet=Image.new('RGB',(2048,2048))
for i,a in enumerate(wide): sheet.paste(a.resize((640,360),Image.LANCZOS),((i%3)*640,(i//3)*360))
for i,a in enumerate(tall): sheet.paste(a.resize((240,480),Image.LANCZOS),((i%8)*240,1080+(i//8)*480))
sheet.save('/home/claude/game/assets/tex/screens.png')
import json
av=lambda a:[round(float(v),4) for v in (np.asarray(a.convert('RGB').resize((60,60),Image.BOX)).astype(np.float32)/255.).__pow__(2.2).reshape(-1,3).mean(0)]
json.dump({'wide':[av(a) for a in wide],'tall':[av(a) for a in tall]},open('/home/claude/game/data/screens_avg.json','w'))
# --- posters for bus shelters and city lights
S2=(600,900)
a=shade(shade(photo('s4',420,120,640,S2,1.75,1.15),'t',.88,ln=.42),'b',.9,ln=.34); T(a,300,110,'VESPER GT',F('rus',88),anchor='mm'); T(a,300,186,'BY HELIX',F('bar',46),(255,120,80),'mm',6); T(a,300,834,'0–100   3.4 s',F('bar',58),anchor='mm',sp=2); p0=a
def cup2(c): c.save(); c.translate(300,560); c.scale(1.12,1.12); c.translate(-240,-520); cup(c); c.restore()
a=vec(S2,cup2,bg(S2,[(0,54,26,12),(1,120,66,34)])); T(a,300,128,'Café',F('lob',140),(255,238,214),'mm'); T(a,300,244,'Meridian',F('lob',92),(255,196,130),'mm'); T(a,300,848,'FRESH DAY AND NIGHT',F('bar',50),(255,226,190),'mm',3); p1=a
a=shade(shade(photo('q2',560,230,560,S2,1.45,1.15),'t',.9,(0,30,44),.44),'b',.88,(0,20,30),.32); T(a,300,118,'LODOS',F('syn',84),anchor='mm',sp=4); T(a,300,200,'MELTEM GT',F('bar',62),(140,240,255),'mm',4); T(a,300,836,'SILENT. FAST.',F('bar',64),anchor='mm',sp=3); p2=a
for i,a in enumerate((p0,p1,p2)): a.save('/home/claude/game/assets/decor/ad%d.png'%i)
Image.fromarray(np.hstack([np.asarray(q) for q in (p0,p1,p2)])).save('/tmp/c.png')
