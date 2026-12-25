"""Update set: data7.pck ... hold new / changed resources (<= 110 MB each), MeridianRush_update.pck all scripts and small files."""
import os
s=open('/home/claude/tools/upd.py').read(); i=s.index("i=code.index('def write(')"); exec(compile(s[:i],'u','exec')); 
for g in sorted(glob.glob('/home/claude/out/onpc/data*.pck'),key=lambda p:int(p.split('data')[-1][:-4])):
    for x in rd(g)[1]: base[x[0]]=x[3]
new=[x for x in F if base.get(x[0])!=x[3]]; K0=7+len(glob.glob('/home/claude/out/onpc/data*.pck'))
a=code.index('def write('); b=code.index('os.makedirs(out'); exec(code[a:b])
LIM=int(__import__("sys").argv[1])*1e6 if len(__import__("sys").argv)>1 and __import__("sys").argv[1].isdigit() else 24e6
O='/home/claude/out/update3/'; os.makedirs(O,exist_ok=True); [os.remove(O+f) for f in os.listdir(O)]
core=[f for f in F if f[0].endswith(('.gd','.gdc','.remap','.uid','.cfg','.bin','.binary','.gdshader','.gdshaderinc','.tscn','.tres','.json','.txt','.md5','.import')) or 'icon' in f[0] or '.godot/exported' in f[0] and f[2]<200000 or '.ttf' in f[0] or '.fontdata' in f[0] or '.glsl' in f[0]]
cs={x[0] for x in core}; rest=sorted([x for x in new if x[0] not in cs],key=lambda x:-x[2]); bins=[]
for f in rest:
    for b in bins:
        if b[0]+f[2]<=LIM: b[0]+=f[2]; b[1].append(f); break
    else: bins.append([f[2],[f]])
write(O+'MeridianRush.pck',core); write(O+'MeridianRush_update.pck',core)
for k,b in enumerate(bins): write(O+'data%d.pck'%(K0+k),b[1])
for f in sorted(os.listdir(O)): print(f,round(os.path.getsize(O+f)/1e6,1))
