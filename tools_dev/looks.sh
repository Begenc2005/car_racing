#!/bin/bash
# looks.sh PRESET WxH "track:tod:wet" "name=x,y,z,lx,ly,lz ..."  -> /tmp/ui_<name>.jpg
IFS=: read t o w <<< "$3"; C="eval:0;qk:track=$t;qk:dir=0;qk:time=$o;qk:wet=$w;quick;go;eval:get_viewport().set('scaling_3d_scale',1.0);eval:hud.set('visible',false)"; for q in $4; do C="$C;look:${q#*=};frames:14;shot:${q%%=*}"; done
/home/claude/tools/cap.sh $1 "$C" $2
