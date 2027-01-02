# sign faces for the country roads (own drawings, own place names)
from PIL import Image,ImageDraw,ImageFont
import numpy as np,cv2,math
F='/home/claude/game/assets/fonts/'; f=lambda n,s:ImageFont.truetype(F+n+'.ttf',s)
S=2048; im=Image.new('RGB',(S,S),(128,130,132)); d=ImageDraw.Draw(im); R={}
def cell(k,x,y,w,h): R[k]=[x/S,y/S,(x+w)/S,(y+h)/S]; return x,y,w,h
RED=(178,20,24);WH=(236,236,230);BK=(16,16,18);GR=(10,84,56);BL=(16,62,134);YE=(238,178,16)
# chevrons, right and left
for k,fl in(('chr',0),('chl',1)):
    x,y,w,h=cell(k,0+fl*512,0,512,512); d.rectangle((x,y,x+w,y+h),fill=RED); t=150; pts=[(x+120,y+0),(x+120+t,y),(x+120+t+150,y+256),(x+120+t,y+512),(x+120,y+512),(x+270,y+256)]; 
    if fl: pts=[(2*x+w-a,b) for a,b in pts]
    d.polygon(pts,fill=WH)
# triangles
def tri(k,x,y,draw):
    x,y,w,h=cell(k,x,y,384,384); d.rectangle((x,y,x+w,y+h),fill=(92,94,96)); a=[(x+192,y+14),(x+374,y+340),(x+10,y+340)]; d.polygon(a,fill=RED); c=(x+192,y+231); b=[(c[0]+(p[0]-c[0])*.72,c[1]+(p[1]-c[1])*.72) for p in a]; d.polygon(b,fill=WH); draw(x,y)
def curve(sg):
    def g(x,y): p=[(x+192-sg*30,y+318),(x+192-sg*30,y+240),(x+192-sg*18,y+205),(x+192+sg*10,y+178),(x+192+sg*34,y+160)]; d.line(p,fill=BK,width=26,joint='curve'); q=(x+192+sg*50,y+148); d.polygon([(q[0]+sg*22,q[1]-16),(q[0]-sg*26,q[1]-22),(q[0]+sg*2,q[1]+34)],fill=BK)
    return g
def serp(x,y): p=[(x+192+math.sin(t*2.1)*26,y+312-t*52) for t in np.linspace(0,3.2,24)]; d.line(p,fill=BK,width=24,joint='curve')
def exc(x,y): d.polygon([(x+174,y+150),(x+210,y+150),(x+202,y+256),(x+182,y+256)],fill=BK); d.ellipse((x+174,y+272,x+210,y+308),fill=BK)
def rock(x,y): d.polygon([(x+118,y+312),(x+150,y+212),(x+186,y+180),(x+196,y+312)],fill=BK); [d.ellipse((x+a,y+b,x+a+c,y+b+c),fill=BK) for a,b,c in((214,196,22),(234,232,28),(214,276,30))]
def slip(x,y): d.rounded_rectangle((x+158,y+186,x+226,y+232),8,fill=BK); [d.line([(x+168+i*42+math.sin(t*3)*9,y+244+t*24) for t in np.linspace(0,2.8,20)],fill=BK,width=11) for i in(0,1)]
for i,(k,g) in enumerate((('cr',curve(1)),('cl',curve(-1)),('sp',serp),('ex',exc),('ro',rock))): tri(k,i*400,528,g)
tri('sl',0,928,slip)
for i,v in enumerate((40,60,80,100)):
    x,y,w,h=cell('v%d'%v,400+i*400,928,384,384); d.rectangle((x,y,x+w,y+h),fill=(92,94,96)); d.ellipse((x+8,y+8,x+376,y+376),fill=RED); d.ellipse((x+54,y+54,x+330,y+330),fill=WH); t=f('Exo2',170 if v<100 else 138); d.text((x+192,y+196),str(v),fill=BK,font=t,anchor='mm')
# delineator post faces: black band with a reflector
x,y,w,h=cell('de',1056,0,128,512); d.rectangle((x,y,x+w,y+h),fill=(222,222,216)); d.polygon([(x,y+120),(x+w,y+60),(x+w,y+220),(x,y+280)],fill=(20,20,22)); d.rounded_rectangle((x+42,y+110,x+86,y+230),8,fill=(225,120,20))
x,y,w,h=cell('de2',1200,0,128,512); d.rectangle((x,y,x+w,y+h),fill=(222,222,216)); d.polygon([(x,y+120),(x+w,y+60),(x+w,y+220),(x,y+280)],fill=(20,20,22)); d.rounded_rectangle((x+42,y+110,x+86,y+230),8,fill=(235,235,235))
# tunnel plate
x,y,w,h=cell('tu',1344,0,384,384); d.rectangle((x,y,x+w,y+h),fill=BL); d.rectangle((x+14,y+14,x+w-14,y+h-14),outline=WH,width=9); d.pieslice((x+72,y+76,x+312,y+440),180,360,fill=WH); d.rectangle((x+72,y+256,x+312,y+322),fill=WH); d.pieslice((x+116,y+124,x+268,y+400),180,360,fill=(20,24,30)); d.rectangle((x+116,y+260,x+268,y+322),fill=(20,24,30)); d.polygon([(x+180,y+322),(x+188,y+230),(x+196,y+230),(x+204,y+322)],fill=WH)
R['plain']=[1800/S,20/S,1830/S,50/S]; d.rectangle((1760,0,1860,100),fill=(120,122,124))
im1=im
# direction boards on a second sheet
NAMES=dict(A1='Northgate',Y1='Mesa Fork',T1='Tunnel Head',A2='Trailhead',A3='Windy Point',A4='South Rim',W1='Junction Flat',C0='Bridge Camp',W2='Pale Bench',S1='Wash Crossing',N1='Copper Landing',P0='Low Bridge',P1='Low Bridge',P2='Swan Bend',B1='River Camp',E1='Eastwatch',E2='Mudstone',D1='Dry Fork',D3='Highgate',G2='Junction Flat',F1='The Fin',F2='Bridge Camp',H1='Eagle Mesa',H2='Dry Fork',M0='Old Mine',M3='Wash Crossing',X1='River',Y2='Mesa Fork',Y3='Mesa Fork',J1='Bridge Camp',J2='Junction Flat',J3='Dry Fork')
BO={}
def boards(L):
    """L: list of (key,[(name,km,arrow)]) -> second sheet"""
    im=Image.new('RGB',(S,S),(110,112,114)); d=ImageDraw.Draw(im); W,H=408,160; q_=.60; 
    for i,(k,rows,col) in enumerate(L):
        x,y=(i%5)*(W+1),(i//5)*(H+0); 
        if y+H>S: print('no room',k); break
        c={'G':GR,'B':BL,'W':(232,232,226)}[col]; t=WH if col!='W' else BK; d.rectangle((x,y,x+W,y+H),fill=t); d.rounded_rectangle((x+4,y+4,x+W-4,y+H-4),10,fill=c); BO[k]=[x/S,y/S,(x+W)/S,(y+H)/S]; n=len(rows); fs={1:58,2:46,3:36}[n]
        for j,(nm,km,ar) in enumerate(rows):
            cy=y+H*(j+.5)/n if n>1 else y+H/2; cy=y+11+(H-22)*(j+.5)/n; ax=x+35; r=fs*.36; a={'s':-90,'l':180,'r':0,'sl':-135,'sr':-45}[ar]; co,si=math.cos(math.radians(a)),math.sin(math.radians(a)); P=lambda u,v:(ax+(u*co-v*si)*r,cy+(u*si+v*co)*r); d.line([P(-1.1,0),P(.6,0)],fill=t,width=int(fs*.15)); d.polygon([P(1.25,0),P(.25,-.75),P(.25,.75)],fill=t)
            ft=f('Exo2',fs); 
            while d.textlength(nm,font=ft)>W-130-(38 if km else 0): fs-=2; ft=f('Exo2',fs)
            d.text((x+68,cy-1),nm,fill=t,font=ft,anchor='lm'); 
            if km: d.text((x+W-18,cy-1),str(km),fill=t,font=ft,anchor='rm')
    return im
def save(im,i,O='/home/claude/game/build_src/canyon/tex/'):
    a=np.array(im)[...,::-1]; a=cv2.resize(a,(1024*2,1024*2)); n=np.dstack([np.full((S,S),110,np.uint8),np.full((S,S),128,np.uint8),np.full((S,S),128,np.uint8),np.full((S,S),255,np.uint8)]); cv2.imwrite(O+'h%02d_a.png'%i,np.dstack([a,np.full((S,S),128,np.uint8)])); cv2.imwrite(O+'h%02d_n.png'%i,n)
