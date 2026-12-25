# portrait adverts (fictional brands) for bus shelters and city lights
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageEnhance
import os
F='/home/claude/assets/fonts/'; f=lambda n,s:ImageFont.truetype(F+n,s); O='/home/claude/build/decor/'; W,H=600,900
def grad(a,b):
    im=Image.new('RGB',(1,H)); 
    for y in range(H): t=y/H; im.putpixel((0,y),tuple(int(p*(1-t)+q*t) for p,q in zip(a,b)))
    return im.resize((W,H))
def car(im,cid,box,flip=False):
    c=Image.open('/home/claude/game/assets/ui/car_%s.png'%cid).convert('RGBA'); c=c.crop(c.getbbox()); 
    if flip: c=c.transpose(Image.FLIP_LEFT_RIGHT)
    w=box[2]; c=c.resize((w,int(c.height*w/c.width)),Image.LANCZOS); im.paste(c,(box[0],box[1]),c)
a=grad((14,18,30),(150,40,22)); d=ImageDraw.Draw(a); d.text((W/2,120),'VESPER GT',font=f('RussoOne-Regular.ttf',84),fill='white',anchor='mm'); d.text((W/2,190),'BY HELIX',font=f('Exo2.ttf',40),fill=(255,170,120),anchor='mm'); car(a,'vesper',(20,400,560)); d.text((W/2,790),'0 → 100   3.4 s',font=f('RussoOne-Regular.ttf',50),fill='white',anchor='mm'); d.rectangle((0,860,W,900),fill=(255,84,30)); a.save(O+'ad0.png')
b=grad((240,236,226),(222,190,150)); d=ImageDraw.Draw(b); d.text((W/2,150),'Café',font=f('Lobster-Regular.ttf',150),fill=(92,40,20),anchor='mm'); d.text((W/2,280),'Meridian',font=f('Lobster-Regular.ttf',120),fill=(150,72,34),anchor='mm'); d.ellipse((130,400,470,740),fill=(92,40,20)); d.ellipse((160,430,440,710),fill=(196,140,92)); d.ellipse((200,470,400,670),fill=(236,206,166)); d.text((W/2,820),'FRESH EVERY MORNING',font=f('Oswald.ttf',44),fill=(92,40,20),anchor='mm'); b.save(O+'ad1.png')
c=grad((8,80,110),(10,170,190)); d=ImageDraw.Draw(c); d.text((W/2,130),'LODOS',font=f('Unbounded.ttf',96),fill='white',anchor='mm'); d.text((W/2,215),'MELTEM GT · ELECTRIC',font=f('Exo2.ttf',36),fill=(190,250,255),anchor='mm'); car(c,'nocturne',(20,420,560)); d.text((W/2,800),'SILENT. FAST.',font=f('Unbounded.ttf',46),fill='white',anchor='mm'); c.save(O+'ad2.png')
print('ok')
