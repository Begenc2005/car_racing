#!/bin/bash
# four views inside the tunnel
cd /home/claude/tools; C=""; for i in ${IDX:-385 415 450 505}; do C="$C;unph;eval:race.player.set_global_transform(race.track.xf($i,0.0,0.10));frames:3;ph:${YAW:-0.0},0.10,6.0,62,0;frames:5;shot:t$i"; done
rm -f /tmp/ui_t*.jpg; ./live.sh "${C:1}" 400 | grep -vE "null|mem"; python3 tile.py /tmp/l.jpg 2 1200 675 $(ls /tmp/ui_t*.jpg)
