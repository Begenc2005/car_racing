#!/bin/bash
# mkfix.sh : baked light in build_src/gi/*.raw against the shipped world/gi/*.gi -> small world/gi/*.fix files
mkdir -p /tmp/fx; cat > /tmp/fx/a.gd <<'G'
extends SceneTree
func _init():
	for t in ["day", "golden", "overcast", "dusk", "night"]:
		var f := FileAccess.open_compressed("res://world/gi/%s.gi" % t, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var o := FileAccess.open("/tmp/fx/%s.base" % t, FileAccess.WRITE); o.store_buffer(f.get_buffer(f.get_length())); o.close()
	quit()
G
cat > /tmp/fx/b.gd <<'G'
extends SceneTree
func _init():
	for t in ["day", "golden", "overcast", "dusk", "night"]:
		var b := FileAccess.get_file_as_bytes("/tmp/fx/%s.fix" % t); var f := FileAccess.open_compressed("res://world/gi/%s.fix" % t, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_buffer(b); f.close(); print(t, " ", b.size())
	quit()
G
cd /home/claude/game; [ -f /tmp/fx/night.base ] || godot --headless --path . -s /tmp/fx/a.gd > /dev/null 2>&1; python3 - <<'P'
import numpy as np
for t in 'day golden overcast dusk night'.split():
    a=np.fromfile('/tmp/fx/%s.base'%t,np.uint8); b=np.fromfile('/home/claude/game/build_src/gi/%s.raw'%t,np.uint8); assert len(a)==len(b),(t,len(a),len(b)); n=len(a)//16*16; d=(a[:n].reshape(-1,16)!=b[:n].reshape(-1,16)).any(1)
    # close gaps of up to 4 blocks
    i=np.where(d)[0]; 
    if len(i)==0: st=en=np.zeros(0,int)
    else: g=np.where(np.diff(i)>5)[0]; st=i[np.r_[0,g+1]]; en=i[np.r_[g,len(i)-1]]+1
    if (a[n:]!=b[n:]).any(): print('tail differs')
    r=np.stack([st*16,(en-st)*16],1).astype('<i4'); data=np.concatenate([b[s:s+l] for s,l in r]) if len(r) else np.zeros(0,np.uint8)
    with open('/tmp/fx/%s.fix'%t,'wb') as f: np.array([len(r)],'<u4').tofile(f); r.tofile(f); data.tofile(f)
    print(t,'ranges',len(r),'bytes',len(data))
P
godot --headless --path . -s /tmp/fx/b.gd 2>&1 | grep -vE "Godot|^$"; ls -la world/gi/*.fix
