import sys,glob,os
from PIL import Image,ImageDraw
fs=sys.argv[2:]; W,H=1000,562; n=len(fs); S=Image.new('RGB',(2*W,(n+1)//2*H))
for i,f in enumerate(fs):
    im=Image.open(f).convert('RGB').resize((W,H),Image.LANCZOS); ImageDraw.Draw(im).text((8,H-14),os.path.basename(f),fill=(255,255,0)); S.paste(im,(i%2*W,i//2*H))
S.save(sys.argv[1],quality=88)
