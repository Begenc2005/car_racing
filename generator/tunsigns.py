from PIL import Image,ImageDraw,ImageFont,ImageFilter; import numpy as np,random
SS=3; N=1024; im=Image.new('RGB',(N*SS,N*SS),(0,0,0)); d=ImageDraw.Draw(im); FB='/home/claude/game/assets/fonts/'
import os,glob
f=[x for x in glob.glob(FB+'*') if x.lower().endswith(('.ttf','.otf'))]; print(f)
def font(sz):
    q=ImageFont.truetype(FB+'Exo2.ttf',int(sz*SS)); q.set_variation_by_axes([680]); return q
def font_old(sz):
    c=[x for x in f if 'bold' in x.lower()] or f
    return ImageFont.truetype(sorted(c)[0],int(sz*SS))
def R(x,y,w,h,c,r=0): d.rounded_rectangle([x*SS,y*SS,(x+w)*SS,(y+h)*SS],r*SS,fill=c)
def P(p,c): d.polygon([(x*SS,y*SS) for x,y in p],fill=c)
def TX(x,y,t,sz,c,a='mm'): d.text((x*SS,y*SS),t,font=font(sz),fill=c,anchor=a)
W=(236,240,236); GR=(0,118,62); BL=(12,62,150); RD=(188,16,14)
# SOS telephone
R(0,0,256,256,W); R(10,10,236,236,BL,16); TX(128,196,'SOS',84,W)
d.arc([(58)*SS,(28)*SS,(198)*SS,(148)*SS],200,340,fill=W,width=24*SS); R(44,72,44,40,W,10); R(168,72,44,40,W,10); R(92,92,72,46,W,12); 
for i in range(3):
    for j in range(2): R(104+i*18,102+j*16,11,9,BL,2)
# extinguisher
R(256,0,256,256,W); R(266,10,236,236,RD,16); R(360,86,60,128,W,20); R(378,62,24,30,W,4); P([(396,60),(446,44),(446,60),(400,74)],W); d.line([(384*SS,74*SS),(340*SS,96*SS),(334*SS,160*SS)],fill=W,width=10*SS)
# exit with arrow
R(512,0,512,256,W); R(520,8,496,240,GR,14); TX(690,128,'EXIT',128,W); P([(860,128),(930,62),(930,100),(996,100),(996,156),(930,156),(930,194)],W)
# distances
R(0,256,512,256,W); R(8,264,496,240,GR,14)
for y,t,l in((324,'140 m',True),(444,'260 m',False)):
    TX(290 if l else 222,y,t,86,W)
    if l: P([(34,y),(88,y-46),(88,y-18),(150,y-18),(150,y+18),(88,y+18),(88,y+46)],W)
    else: P([(478,y),(424,y-46),(424,y-18),(362,y-18),(362,y+18),(424,y+18),(424,y+46)],W)
R(28,381,456,5,W)
# LED lane signals: rows of single lamps
im2=Image.new('L',(256,256)); e=ImageDraw.Draw(im2); e.polygon([(108,24),(148,24),(148,140),(196,140),(128,232),(60,140),(108,140)],fill=255)
im3=Image.new('L',(256,256)); e=ImageDraw.Draw(im3); e.line([(44,44),(212,212)],fill=255,width=34); e.line([(212,44),(44,212)],fill=255,width=34)
for q,x0,c in((im2,512,(20,255,90)),(im3,768,(255,26,12))):
    a=np.array(q); R(x0,256,256,256,(4,4,5))
    for i in range(32):
        for j in range(32):
            x,y=i*8+4,j*8+4; on=a[y,x]>128; cc=c if on else (9,9,10); r=2.9 if on else 1.8; d.ellipse([(x0+x-r)*SS,(256+y-r)*SS,(x0+x+r)*SS,(256+y+r)*SS],fill=cc)
# green steel door
R(0,512,256,512,(30,34,32)); R(6,518,244,506,(8,92,58)); R(14,526,228,498,(10,104,66)); R(126,526,4,498,(4,50,34))
for x in(36,150): R(x,556,70,150,(16,24,22),4); R(x+4,560,62,142,(150,176,170),3)
for x in(98,146): R(x,790,12,64,(170,172,170),4)
R(20,770,216,14,(168,170,168),3); TX(70,900,'P',60,(230,235,230)) if False else None
for x in(24,136): R(x,940,96,60,(9,96,60),3)
TX(128,742,'PUSH',26,W)
# emergency cabinet: phone on the left, extinguishers on the right
R(256,512,256,512,(150,14,10)); R(262,518,244,500,(176,18,13),4); R(382,522,3,492,(90,8,6))
R(270,530,106,70,W,4); TX(323,565,'SOS',40,BL); R(276,620,94,210,(20,20,22),6); R(286,632,74,120,(36,37,40),4); R(300,644,20,96,(14,14,15),8); 
for i in range(3):
    for j in range(4): R(328+i*10,650+j*12,7,8,(180,182,184),1)
R(296,770,54,44,(196,150,20),6)
R(392,530,106,70,W,4); TX(445,566,'FIRE',36,RD); R(396,620,98,330,(26,28,30),6); R(402,626,86,318,(64,72,76),4)
for x in(410,450): R(x,690,30,170,(196,22,14),12); R(x+9,668,12,26,(24,24,26),3); R(x-2,664,34,8,(20,20,22),2); R(x+3,745,24,50,(225,225,215),2)
P([(402,626),(440,626),(402,720)],(96,106,110)); R(372,740,6,60,(200,200,198),2); R(388,740,6,60,(200,200,198),2)
a=np.array(im.resize((N,N),Image.LANCZOS)).astype(np.float32)
# grime on the painted fronts
rng=np.random.default_rng(2); import cv2
g=cv2.GaussianBlur(rng.normal(size=(512,512)).astype(np.float32),(0,0),14); g/=np.abs(g).max(); st=cv2.GaussianBlur(rng.normal(size=(512,512)).astype(np.float32),(0,0),sigmaX=2,sigmaY=60); st/=np.abs(st).max(); ramp=np.linspace(0,1,512)[:,None]**3
a[512:,:512]*=np.clip(1-.16*np.maximum(g,0)-.35*np.maximum(st,0)-.30*ramp,0,1)[...,None]
Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save('/home/claude/game/assets/tex/tunnel.png'); Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save('/tmp/c.png')
