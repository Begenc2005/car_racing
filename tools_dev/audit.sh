#!/bin/bash
# audit.sh N : N chase views spread over the track of the running race -> /tmp/l.jpg
cd /home/claude/tools; N=${1:-12}; rm -f /tmp/ui_u*.jpg; ./live.sh "eval:print(race.track.n)" 60 | head -1
C=""; for i in $(seq 0 $((N-1))); do C="$C;unph;eval:race.player.set_global_transform(race.track.xf(int(float($i)/$N*float(race.track.n)),0.0,0.10));frames:3;ph:${YAW:-0.0},0.10,6.0,62,0;frames:${FR:-7};shot:u$i"; done
./live.sh "${C:1}" 560 | grep -vE "null|mem"; python3 tile.py /tmp/l.jpg ${2:-3} ${3:-850} ${4:-478} $(ls /tmp/ui_u*.jpg | sort -V)
