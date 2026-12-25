import cv2,numpy as np,sys,shutil,re
B='/home/claude/build/traffic/'; G='/home/claude/game/assets/cars/traffic/'
for c in sys.argv[1:]:
    S={k:cv2.imread(B+c+'_'+k+'.png') for k in('base','rough','metal','paint','light','ao')}; r=lambda x:cv2.resize(x[...,0],(1024,1024),interpolation=cv2.INTER_AREA)
    cv2.imwrite(G+c+'_a.png',np.dstack([S['base'],S['paint'][...,0]])); cv2.imwrite(G+c+'_m.png',np.dstack([r(S['metal']),r(S['rough']),r(S['ao']),r(S['light'])])); shutil.copy(B+c+'.glb',G+c+'.glb'); shutil.copy(B+c+'.json','/home/claude/game/data/traffic/'+c+'.json')
    for e in('_a.png','_m.png'):
        s=open(G+'suv'+e+'.import').read(); s=re.sub(r'uid="[^"]*"\n','',s); s=re.sub(r'(source_file=.*?)suv','\\1'+c,s); s=re.sub(r'(path[^\n]*|dest_files=[^\n]*)\n','',s); open(G+c+e+'.import','w').write(s)
    print('packed',c)
