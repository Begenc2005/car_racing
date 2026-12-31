import sys,subprocess,re
from PIL import Image,ImageDraw
import numpy as np
n=sys.argv[1]; step=int(sys.argv[2]) if len(sys.argv)>2 else 30; cols=int(sys.argv[3]) if len(sys.argv)>3 else 4
L=open(f'/home/claude/mov/{n}.log').read(); a=int(re.findall(r'MARK a (\d+)',L)[0]); b=int(re.findall(r'MARK b (\d+)',L)[-1]); W,H=640,360
p=subprocess.Popen(['ffmpeg','-v','error','-i',f'/home/claude/mov/{n}.avi','-vf',f"select='gte(n,{a-1})*lt(n,{b+2})',scale={W}:{H}",'-vsync','0','-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE)
best={}; i=0
while True:
    d=p.stdout.read(W*H*3)
    if len(d)<W*H*3: break
    f=np.frombuffer(d,np.uint8).reshape(H,W,3); s=float(f[60:240,200:440].std()); k=i//step
    if s>best.get(k,(0,))[0]: best[k]=(s,i,f.copy())
    i+=1
ks=sorted(best); R=(len(ks)+cols-1)//cols; S=Image.new('RGB',(cols*W,R*H))
for j,k in enumerate(ks):
    im=Image.fromarray(best[k][2]); ImageDraw.Draw(im).text((8,H-16),f'{n} f{best[k][1]}',fill=(255,255,0)); S.paste(im,(j%cols*W,j//cols*H))
S.save(f'/tmp/sh_{n}.jpg',quality=85); print(i,len(ks))
