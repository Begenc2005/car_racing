import subprocess,json,glob,os,cv2,numpy as np
O='/home/claude/game/assets/cars/shadow/'
for b in sorted(glob.glob('*.bin')):
    n=b[:-4]
    if n[:2]=='t_': s=json.load(open('/home/claude/game/data/traffic/%s.json'%n[2:]))['size']; W,L=s[0]+1.4,s[1]+1.6
    else: W,L=3.6,6.8
    print(subprocess.run(['./ao',b,n+'.pgm',str(W),str(L)],capture_output=True,text=True).stdout.strip()); im=cv2.imread(n+'.pgm',0); im=cv2.GaussianBlur(im,(3,3),.7); cv2.imwrite(O+n+'.png',im)
