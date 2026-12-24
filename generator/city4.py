from embreex import rtcore_scene as rtcs
from embreex.mesh_construction import TriangleMesh
import os, cv2
from multiprocessing import get_context
OUT='/home/claude/game/build_src/'; os.makedirs(OUT,exist_ok=True)
M={}   # (kind,chunk)->arrays
for k,c in chunks.items():
    for nm,mb in(('arch0',c.arch[0]),('arch1',c.arch[1]),('glass0',c.gl[0]),('glass1',c.gl[1]),('rail',c.rail),('sign',c.sign),('fac',c.fac),('shadow',c.shadow)):
        g_=mb.get(); 
        if g_: M[(nm,k)]=g_
for d,nm in((road,'road'),(decal,'decal')):
    for k,mb in d.items():
        g_=mb.get()
        if g_: M[(nm,k)]=g_
for k,mb in terrM.items(): M[('terrain',(100+k[0],100+k[1]))]=mb.get()
for nm,mb in(('COLW',COLW),('COLG',COLG),('COLB',COLB)): M[(nm,(0,0))]=mb.get()
from collections import Counter
cnt=Counter(); 
for (nm,k),g_ in M.items(): cnt[nm]+=len(g_['i'])
print('tris',dict(cnt)); print('verts',sum(len(g_['p']) for g_ in M.values()))
pickle.dump(dict(M=M,inst=inst,park_cars=park_cars,lamps=lamps,footprints=footprints,WATER=WATER,SIG=SIG,BIS=BIS),open('/home/claude/city/stage1.pkl','wb'))
print('stage1',time.process_time())
