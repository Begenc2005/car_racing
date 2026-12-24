#!/bin/bash
# tour.sh PRESET WxH SCALE "track:tod:wet:i,i,i ..."  -> /tmp/ui_v<track>_<i>.jpg
C="eval:0"; for q in $4; do IFS=: read t o w l <<< "$q"; C="$C;qk:track=$t;qk:dir=0;qk:time=$o;qk:wet=$w;quick;go;eval:get_viewport().set('scaling_3d_scale',$3)"; for i in ${l//,/ }; do C="$C;eval:race.player.place(race.track.xf($i,0,0.06), 45);frames:10;shot:v${t}_$i"; done; C="$C;menu"; done
/home/claude/tools/cap.sh $1 "$C" $2
