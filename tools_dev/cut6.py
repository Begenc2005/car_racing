#!/usr/bin/env python3
"""cut6.py PREFIX OUT.mp4 WIDTHxHEIGHT [crf] : joins the filmed scenes on the beat of the song, adds captions, music and the end card"""
import sys,os,subprocess
from PIL import Image,ImageDraw,ImageFont,ImageFilter
pre,out,wh=sys.argv[1:4]; crf=sys.argv[4] if len(sys.argv)>4 else '17'; W,H=map(int,wh.split('x')); M='/home/claude/mov/'; T='/tmp/cut6/'; os.makedirs(T,exist_ok=True); FD='/home/claude/game/assets/fonts/'; k=H/1440
BEAT=60/109.96; PH=.03; XF=10; FPS=60
S=[('b1',10,None,None),('b2',6,'GARAJDA İNCE AYAR','Son dişli · yaylar · diferansiyel · fren'),('b3',10,'8 × 8 KM AÇIK DÜNYA','57 km yol, 15 parkur, 16 araba'),('b4',11,'SÜRÜŞ MODLARI','M tuşu: AWD · arkadan · önden · 4x4 kilitli'),('b9',10,'ZAMAN AKAR','Yarış sürerken gün batar, hava değişir'),
   ('b5',8,'FARLAR SENDE','L aç / kapat   ·   K uzun far   ·   J dörtlü'),('b7',12,'GERİ SAR','Kaza mı yaptın? Backspace tuşunu basılı tut'),('b8',9,'TEKRAR İZLE','TV, helikopter ve drone kamerası'),('b6',11,'ISLAK GECE','Farlar ve lambalar yolda bulanık yansır'),('b10',10,'GİZLİ ARAÇ','Ýyldyrym F, yeterince yıldız toplayınca açılır'),('b11',12,None,None)]
def font(n,s): return ImageFont.truetype(FD+n,int(s*k))
def shade(im,box,r,a):   # a soft dark cloud behind the letters
    m=Image.new('L',im.size,0); ImageDraw.Draw(m).rectangle(box,fill=a); m=m.filter(ImageFilter.GaussianBlur(r*k)); im.paste((8,9,12,0),(0,0)+im.size); im.putalpha(m); return im
def cap(n,a,b):
    im=Image.new('RGBA',(W,H)); x,y=int(118*k),int((822 if n=='b2' else 730)*k); f=font('Rajdhani-Bold.ttf',92); g=font('Rajdhani-SemiBold.ttf',46); w=max(f.getlength(a),g.getlength(b)); shade(im,(0,y-40*k,x+w+30*k,y+190*k),70,150)
    d=ImageDraw.Draw(im); d.rectangle((x-34*k,y+12*k,x-24*k,y+146*k),fill=(255,176,64,255)); d.text((x,y-14*k),a,font=f,fill=(246,246,244,255)); d.text((x+2*k,y+88*k),b,font=g,fill=(222,222,220,255)); im.save(T+n+'.png')
def end():
    im=Image.new('RGBA',(W,H),(7,8,11,150)); L=Image.open('/tmp/logo.png'); L=L.crop(L.getbbox()); w=int(1180*k); L=L.resize((w,int(L.height*w/L.width)),Image.LANCZOS); im.alpha_composite(L,((W-w)//2-int(20*k),int(430*k))); d=ImageDraw.Draw(im)
    for t,fn,s,y,c in [('SÜRÜM 5.1','Rajdhani-Bold.ttf',74,800,(255,176,64)),('Görüntülerin hepsi oyunun içinden','Rajdhani-SemiBold.ttf',44,905,(228,228,226)),('Müzik: Cyberpunk Renaissance, Punch Deck (CC BY 3.0)','Rajdhani-Medium.ttf',34,1310,(190,190,188))]: f=font(fn,s); d.text(((W-f.getlength(t))/2,y*k),t,font=f,fill=c+(255,))
    im.save(T+'end.png')
def title():
    im=Image.new('RGBA',(W,H)); L=Image.open('/tmp/logo.png'); L=L.crop(L.getbbox()); w=int(1180*k); L=L.resize((w,int(L.height*w/L.width)),Image.LANCZOS); y=int(500*k); shade(im,((W-w)//2,y,(W+w)//2,y+L.height),110,120); im.alpha_composite(L,((W-w)//2-int(20*k),y)); im.save(T+'title.png')
def fit(t): return round((PH+t*BEAT)*FPS)
title(); end(); I=[]; F=[]; n=0; b=0; cut=[]
for s,beats,a,c in S: cut.append(0 if b==0 else fit(b)); b+=beats
total=fit(b)+17; cut.append(total)
for i,(s,beats,a,c) in enumerate(S):
    L=cut[i+1]-cut[i]+(XF if i<len(S)-1 else 0); I+=['-i',M+pre+s+'.mov']
    got=int(subprocess.run(['ffprobe','-v','error','-count_packets','-select_streams','v','-show_entries','stream=nb_read_packets','-of','csv=p=0',M+pre+s+'.mov'],capture_output=True,text=True).stdout.strip().strip(',')); print(s,'need',L,'have',got,'' if got>=L else '<<<<<<')
    F.append(f"[{i}:v]trim=end_frame={L},setpts=N/60/TB,scale={W}:{H}:flags=lanczos+accurate_rnd+full_chroma_int,fps=60,format=yuv420p,settb=1/60,tpad=stop_mode=clone:stop={max(0,L-got)}[v{i}]"); F.append(f"[{i}:a]atrim=end={L/60},asetpts=N/SR/TB,aresample=48000,aformat=channel_layouts=stereo,apad=whole_dur={L/60}[a{i}]")
n=len(S); lv='v0'; la='a0'
for i in range(1,n): F.append(f"[{lv}][v{i}]xfade=transition=fade:duration={XF/60}:offset={cut[i]/60}[x{i}]"); F.append(f"[{la}][a{i}]acrossfade=d={XF/60}:c1=tri:c2=tri[y{i}]"); lv=f'x{i}'; la=f'y{i}'
j=n; ov=[('title.png',.7,4.4)]
for i,(s,beats,a,c) in enumerate(S):
    if a: cap(s,a,c); t0=cut[i]/60; ov.append((s+'.png',t0+.45,min(t0+4.3,cut[i+1]/60-.35)))
ov.append(('end.png',total/60-3.6,total/60+1))
for f,a,c in ov:
    I+=['-framerate','60','-i',T+f]; D=c-a; F.append(f"[{j}:v]format=rgba,loop=loop=-1:size=1:start=0,trim=duration={D},setpts=N/60/TB,fade=t=in:st=0:d=0.35:alpha=1,fade=t=out:st={D-.35}:d=0.35:alpha=1,setpts=PTS+{round(a*60)/60}/TB[o{j}]"); F.append(f"[{lv}][o{j}]overlay=0:0:format=auto:eof_action=pass[z{j}]"); lv=f'z{j}'; j+=1
I+=['-i','/home/claude/game/assets/audio/music/race16.ogg']
F.append(f"[{lv}]fade=t=in:st=0:d=0.7,fade=t=out:st={total/60-.8}:d=0.8,format=yuv420p[vo]")
F.append(f"[{j}:a]aresample=48000,atrim=end={total/60},volume=0.92,afade=t=out:st={total/60-2.6}:d=2.6[mu]"); F.append(f"[{la}]volume=0.42,afade=t=in:st=0:d=0.6,afade=t=out:st={total/60-2.0}:d=2.0[ga]"); F.append("[mu][ga]amix=inputs=2:normalize=0,alimiter=limit=0.92:level=0,loudnorm=I=-14.5:TP=-1.2:LRA=9,aresample=48000[ao]")
open(T+'graph.txt','w').write(';\n'.join(F)); print('length %.2f s, %d frames'%(total/60,total))
c=['ffmpeg','-v','error','-stats_period','30','-y']+I+['-filter_complex_script',T+'graph.txt','-map','[vo]','-map','[ao]','-t',str(total/60),'-r','60','-c:v','libx264','-preset',os.environ.get('PS','medium'),'-crf',crf,'-profile:v','high','-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-c:a','aac','-b:a','256k','-movflags','+faststart',out]
r=subprocess.run(c); sys.exit(r.returncode)
