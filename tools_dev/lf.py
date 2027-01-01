import sys,os
from PIL import Image
import io
p='/home/claude/mov/%s.avi'%sys.argv[1]; n=os.path.getsize(p); f=open(p,'rb'); f.seek(max(0,n-8000000)); b=f.read(); i=b.rfind(b'\xff\xd8\xff'); k=b.rfind(b'\xff\xd8\xff',0,i); im=Image.open(io.BytesIO(b[k:i])); im.load(); im.resize((1600,900)).save('/tmp/last_s.jpg',quality=88)
