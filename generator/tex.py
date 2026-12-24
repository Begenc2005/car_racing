import cv2,numpy as np,os,glob,random,math
from PIL import Image,ImageDraw,ImageFont,ImageFilter
A='/home/claude/assets/'; B='/home/claude/game/build_src/arr/'; os.makedirs(B,exist_ok=True)
def rd(p,s=1024,g=False):
    a=cv2.imread(p,cv2.IMREAD_GRAYSCALE if g else cv2.IMREAD_COLOR); return cv2.resize(a,(s,s),interpolation=cv2.INTER_AREA) if a is not None else None
def acg(n,s=1024):
    d=sorted(glob.glob(f'{A}acg/{n}_*K-JPG'))[-1]; f=lambda k:(glob.glob(f'{d}/*_{k}.jpg') or [None])[0]
    alb=rd(f('Color'),s); nr=rd(f('NormalGL'),s); r=rd(f('Roughness'),s,True); ao=rd(f('AmbientOcclusion'),s,True) if f('AmbientOcclusion') else None; m=rd(f('Metalness'),s,True) if f('Metalness') else None; return alb,nr,r,ao,m
def ph(n,s=1024):
    d=f'{A}ph/tex/{n}/'; m=rd(d+'Metal.jpg',s,True) if os.path.exists(d+'Metal.jpg') else None
    return rd(d+'Diffuse.jpg',s),rd(d+'nor_gl.jpg',s),rd(d+'Rough.jpg',s,True),(rd(d+'AO.jpg',s,True) if os.path.exists(d+'AO.jpg') else None),m
def out(i,t,s=1024,gain=1.0,tint=(1,1,1),name='arch',rmin=0):
    alb,nr,r,ao,m=t
    alb=np.clip(alb.astype(np.float32)*gain*np.array(tint[::-1]),0,255).astype(np.uint8); ao=np.full((s,s),255,np.uint8) if ao is None else ao; m=np.zeros((s,s),np.uint8) if m is None else m; r=np.maximum(r,rmin)
    cv2.imwrite(f'{B}{name}_alb_{i:02d}.png',alb); cv2.imwrite(f'{B}{name}_nrm_{i:02d}.png',nr); cv2.imwrite(f'{B}{name}_orm_{i:02d}.png',np.dstack([m,r,ao]))
plain=(np.full((1024,1024,3),245,np.uint8),acg('Concrete046')[1],np.full((1024,1024),150,np.uint8),None,None)
def desat(t,k): 
    a=t[0].astype(np.float32); g=a.mean(2,keepdims=True); return ((g+(a-g)*k).clip(0,255).astype(np.uint8),)+t[1:]
arch=[(acg('Bricks097'),1.0),(acg('Bricks090'),1.0),(acg('Bricks059'),.9),(acg('Bricks060'),.95),(acg('Bricks074'),1.0),(acg('PaintedPlaster017'),1.22),(acg('Concrete034'),1.0),(acg('Concrete042A'),1.35),(desat(acg('Travertine009'),.7),1.0),(desat(acg('Granite005A'),.35),1.1),(acg('Marble016'),1.0),(ph('exterior_wall_cladding_03'),1.15),(ph('exterior_wall_cladding_02'),1.0),(ph('concrete_tile_facade'),1.3),(acg('Metal046A'),1.0),(ph('bitumen'),1.1),(acg('Gravel022'),.95),(desat(ph('concrete_pavement_02'),.5),1.35),(desat(ph('herringbone_pavement_03'),.6),1.5),(desat(ph('pavement_04'),.6),1.4),(desat(acg('PavingStones070'),.7),1.0),(acg('Grass004'),1.0),(acg('Asphalt025C'),1.35),(plain,1.0),(acg('Planks021'),1.0),(acg('RoofingTiles013A'),1.0),(acg('Ground054'),1.0),(acg('Rock035'),1.0)]
for i,(t,g) in enumerate(arch):
    if i==14: a=np.full((1024,1024,3),235,np.uint8); t=(a,t[1],np.full((1024,1024),95,np.uint8),None,np.full((1024,1024),200,np.uint8))
    out(i,t,gain=g)
print('mean alb',[int(cv2.imread(f'{B}arch_alb_{i:02d}.png').mean()) for i in range(len(arch))])
# facades 2K
for i,n in enumerate(['018','019','020','021','022','023','024','025']):
    t=acg('Facade'+n+'A',2048); out(i,t,2048,1.12,name='fac')
    d=sorted(glob.glob(f'{A}acg/Facade{n}B_*K-JPG'))[-1]; e=glob.glob(d+'/*_Emission.jpg'); cv2.imwrite(f'{B}fac_emi_{i:02d}.png',rd(e[0],1024) if e else np.zeros((1024,1024,3),np.uint8))
# interiors
R=['comfy_cafe','phone_shop','gear_store','decor_shop','warm_bar','newman_lobby','entrance_hall','warm_restaurant','bush_restaurant','hotel_room','reading_room','lythwood_room','kiara_interior','brown_photostudio_02','newman_cafeteria','art_studio']
for i,n in enumerate(R):
    h=cv2.imread(f'{A}ph/hdri/{n}_1k.hdr',cv2.IMREAD_UNCHANGED).astype(np.float32); h/=max(np.median(h.mean(2)),1e-4)*3.2; w=h/(1+h*.55); g=w.mean(2,keepdims=True); w=g+(w-g)*.9
    if n=='newman_lobby': w=g+(w-g)*.45
    cv2.imwrite(f'{B}room_{i:02d}.png',(np.clip(w,0,1)**(1/2.2)*255).astype(np.uint8))
# signs
F=lambda n,s,w=None:(lambda f:(f.set_variation_by_axes([w]) if w else None,f)[1])(ImageFont.truetype(f'{A}fonts/{n}.ttf',s))
random.seed(5)
names=['CAFÉ LUNA','Sunset Deli','MERIDIAN BANK','Nova Books','KEBAB HOUSE','Çaý Öýi','Büfe Yıldız','АПТЕКА 24','Кофейня Маяк','PIXEL ARCADE','Bella Pizza','ORBIT PHONES','Atlas Hotel','GREEN MARKET','Vinyl & Co','TOKYO NOODLE','Fırın Usta','Gül Söwda','ОПТИКА','City Gym 24/7','NORTHWIND','Marina Fish','LUXE Watches','Dent & Care','AUTO PARTS','Rosa Flowers','SPEEDLINE Tyres','Berber Salonu','Книги','Ak Altyn','HARBOR GRILL','Studio Eight','PRIMO GELATO','Velvet Bar','Lokanta 34','СУПЕРМАРКЕТ','Bagt Kafe','Urban Shoes','Mono Store','ECHO AUDIO','Blue Door','Travel Desk','OLD TOWN INN','Fresh Juice','PRINT SHOP','Terzi','Кинотеатр Луч','Kitap Evi','RAMEN BAR','Sahil Balık','TechFix','Little Paris','CASA MIA','Opera Café','Pharmacy +','NEON KARAOKE','Bike Works','Toy Planet','Söwda Merkezi','ЦВЕТЫ','Mirror Beauty','Grand Bazaar','JAZZ CLUB','Point Coffee']
fs=[('Oswald',46,600),('Montserrat',42,800),('PlayfairDisplay',44,800),('Lobster-Regular',46,None),('Pacifico-Regular',38,None),('Rubik',44,700),('RussoOne-Regular',42,None),('Unbounded',36,700),('Comfortaa',40,700),('Exo2',46,800)]
pal=[((22,24,28),(255,236,200)),((130,20,22),(255,255,255)),((18,58,48),(240,225,180)),((24,38,80),(255,255,255)),((235,230,218),(30,30,32)),((40,26,20),(255,190,90)),((20,20,22),(120,220,255)),((250,190,30),(25,25,25)),((60,20,70),(255,170,230)),((240,240,240),(180,20,30))]
S=Image.new('RGBA',(2048,2048),(0,0,0,255))
for k,n in enumerate(names):
    bg,fg=random.choice(pal); c=Image.new('RGBA',(512,64),bg+(70,)); d=ImageDraw.Draw(c); fn,sz,w=random.choice(fs); f=F(fn,sz,w); bb=d.textbbox((0,0),n,font=f)
    while bb[2]-bb[0]>480: sz-=2; f=F(fn,sz,w); bb=d.textbbox((0,0),n,font=f)
    d.text((256-(bb[0]+bb[2])/2,32-(bb[1]+bb[3])/2),n,font=f,fill=fg+(255,)); 
    if random.random()<.4: d.rectangle((3,3,508,60),outline=fg+(200,),width=2)
    S.paste(c,((k%4)*512,(k//4)*64))
ads=[('AURORA','Feel the light',(12,20,50),(240,90,60)),('VOLTA ENERGY','Charge everything',(10,60,50),(180,240,60)),('MERIDIAN AIR','Every city is closer',(20,60,120),(250,200,140)),('NIMBUS PHONE 9','See further',(20,18,24),(120,90,220))]
for i,(t,sub,c0,c1) in enumerate(ads):
    y,x=np.mgrid[0:512,0:1024].astype(np.float32); g=np.clip((x/1024*.7+y/512*.5),0,1)[...,None]; im=np.array(c0)*(1-g)+np.array(c1)*g
    for j in range(5): rr=np.hypot(x-(620+j*70),y-(120+j*60)); im+=np.exp(-((rr-150-j*20)/18)**2)[...,None]*np.array([60,60,70])
    a=Image.fromarray(np.clip(im,0,255).astype(np.uint8)).convert('RGBA'); d=ImageDraw.Draw(a); d.text((50,170),t,font=F('Unbounded',74 if len(t)<10 else 58,800),fill=(255,255,255,255)); d.text((54,290),sub,font=F('Montserrat',38,500),fill=(255,255,255,255)); a.putalpha(Image.new('L',a.size,150)); S.paste(a,((i%2)*1024,1024+(i//2)*512))
os.makedirs('/home/claude/game/assets/tex',exist_ok=True); S.save('/home/claude/game/assets/tex/signs.png')
# decal atlas
D=np.zeros((2048,2048,4),np.float32); D[...,:3]=.8; c=512
rl=lambda n,k,g=False:cv2.imread(glob.glob(f'{A}acg/{n}_1K-PNG/*_{k}.png')[0],cv2.IMREAD_UNCHANGED)
wear=cv2.resize(rl('RoadLines003','Opacity') if rl('RoadLines003','Opacity').ndim==2 else rl('RoadLines003','Opacity')[...,0],(1024,1024)).astype(np.float32); wear/=wear.max()
nz=cv2.imread('/home/claude/game/assets/tex/noise.png').astype(np.float32)/255; n1=cv2.resize(nz[...,2],(512,512)); n0=nz[...,0]
grain=np.random.default_rng(1).random((512,512)).astype(np.float32); grain=cv2.GaussianBlur(grain,(0,0),1.2); grain=(grain-grain.min())/(grain.max()-grain.min())
worn=np.clip((n1*.55+grain*.45-.30)/.10,0,1)*np.clip((n0*.6+grain*.4-.24)/.08,0,1)
def put(i,j,rgb,al): D[j*c:(j+1)*c,i*c:(i+1)*c,:3]=rgb; D[j*c:(j+1)*c,i*c:(i+1)*c,3]=al
xx,yy=np.meshgrid((np.arange(512)+.5)/512,(np.arange(512)+.5)/512)
soft=lambda v,a,b,e=.008:np.clip((v-a)/e+.5,0,1)*np.clip((b-v)/e+.5,0,1)
put(0,0,np.array([.80,.80,.78]),(soft(xx,.0,.25)+soft(xx,.5,.75))*worn)
def arrow(n,fl=False):
    o=rl(n,'Opacity'); o=o if o.ndim==2 else o[...,0]; o=o.astype(np.float32); o/=max(o.max(),1); ys,xs_=np.where(o>.5); o=o[ys.min():ys.max()+1,xs_.min():xs_.max()+1]; h,w=o.shape; s=500/h; o=cv2.resize(o,(min(500,int(w*s)),500),interpolation=cv2.INTER_AREA); z=np.zeros((512,512),np.float32); x0=(512-o.shape[1])//2; z[6:506,x0:x0+o.shape[1]]=o; return z[:,::-1] if fl else z
for i,n in((1,'RoadLines013'),(2,'RoadLines012'),(3,'RoadLines014')): put(i,0,np.array([.80,.80,.78]),arrow(n)*np.clip(worn+.35,0,1))
put(0,1,np.array([.80,.80,.78]),worn*np.ones((512,512)))
for i,n in((1,'ManholeCover001'),(2,'ManholeCover006'),(3,'ManholeCover009')):
    co=cv2.resize(rl(n,'Color')[...,:3],(512,512),interpolation=cv2.INTER_AREA).astype(np.float32)/255; o=rl(n,'Opacity') if glob.glob(f'{A}acg/{n}_1K-PNG/*_Opacity.png') else np.full((1024,1024),255,np.uint8); o=o if o.ndim==2 else o[...,0]; o=cv2.resize(o.astype(np.float32)/o.max(),(512,512),interpolation=cv2.INTER_AREA); r=np.hypot(xx-.5,yy-.5); o=o*np.clip((.485-r)/.01,0,1); g=co.mean(2,keepdims=True); put(i,1,(g+(co-g)*.5)*.55,o)
# crack network via ridged noise
rg=np.random.default_rng(4)
for i in range(4):
    z=np.zeros((512,512),np.float32)
    for _ in range(3+i):
        p=np.array([rg.uniform(60,450),rg.uniform(0,40)]); a=math.pi/2+rg.uniform(-.4,.4); st=[(p,a,2.4)]
        while st:
            p,a,w=st.pop()
            for _ in range(80):
                q=p+np.array([math.cos(a),math.sin(a)])*7; cv2.line(z,tuple(int(v*8) for v in p),tuple(int(v*8) for v in q),1.,max(1,int(round(w))),cv2.LINE_AA,3); p=q; a+=rg.normal(0,.32); a+= (math.pi/2-a)*.04
                if rg.random()<.035 and w>1: st.append((p.copy(),a+rg.choice([-1,1])*rg.uniform(.5,1.2),w*.6))
                if not(0<p[0]<512 and 0<p[1]<512): break
    ed=np.minimum(np.minimum(xx,1-xx),np.minimum(yy,1-yy)); put(i,2,np.array([.035,.034,.033]),np.clip(z*.95+cv2.GaussianBlur(z,(0,0),5)*.5,0,1)*np.clip(ed/.12,0,1))
sk=(np.exp(-((xx-.16)/.055)**4)+np.exp(-((xx-.84)/.055)**4))*np.clip(yy/.25,0,1)*np.clip((1-yy)/.2,0,1)*(.55+.45*np.sin(xx*220)**2)*(.6+.4*n1); put(0,3,np.array([.02,.02,.02]),sk*.8)
r=np.hypot(xx-.5,yy-.5)+(n1-.5)*.25; put(1,3,np.array([.015,.015,.017]),np.clip((.36-r)/.2,0,1)*.75)
ch=((np.abs(xx-.5)*1.0+yy)*2.0)%1<.5; put(2,3,np.where(ch[...,None],np.array([.85,.05,.03]),np.array([.9,.9,.88])),np.ones((512,512)))
ed=np.minimum(np.minimum(xx,1-xx),np.minimum(yy,1-yy)); put(3,3,np.array([.045,.045,.047]),np.clip(ed/.006,0,1)*np.where(ed<.022,1.,.72+.2*n1))
cv2.imwrite('/home/claude/game/assets/tex/decals.png',(np.clip(D[...,[2,1,0,3]]**np.array([1/2.2,1/2.2,1/2.2,1]),0,1)*255).astype(np.uint8))
# road macro textures
for n,o in(('Asphalt025C','road_a'),):
    d=sorted(glob.glob(f'{A}acg/{n}_*K-JPG'))[-1]; cv2.imwrite(f'/home/claude/game/assets/tex/{o}_alb.jpg',cv2.imread(glob.glob(d+'/*_Color.jpg')[0])); cv2.imwrite(f'/home/claude/game/assets/tex/{o}_n.png',cv2.resize(cv2.imread(glob.glob(d+'/*_NormalGL.jpg')[0]),(1024,1024),interpolation=cv2.INTER_AREA)); print(cv2.imread(glob.glob(d+'/*_Roughness.jpg')[0],0).mean())
a=[rd(glob.glob(f'{A}acg/{n}_2K-JPG/*_Color.jpg')[0],2048) for n in('Road012B','Road013B','Road014B')]; g=[cv2.cvtColor(q,cv2.COLOR_BGR2GRAY) for q in a]; print([x.mean() for x in g]); cv2.imwrite('/home/claude/game/assets/tex/road_macro.png',np.dstack([cv2.convertScaleAbs(q,alpha=128/q.mean()) for q in g]))
print('ok')
