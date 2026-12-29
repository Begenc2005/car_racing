#!/bin/bash
# pics4.sh "track time wet car f sim name" ... : all spots in as few sessions as possible, wide rear view (a), front (c), plain chase (b)
cd /home/claude/tools; export MENU= GALLIVM_PERF=nopt MR_REGION=${MR_REGION:-land}
for j in "$@"; do set -- $j
 S="car:$4;trk:$1,$2,$3,0;go;auto;put:$5;eval:RS.set_render_loop_enabled(false);sim:$6;eval:RS.set_render_loop_enabled(true);ph:${8:--0.42},0.10,7.8,58,0.0;frames:6;shot:$7a;ph:2.6,0.08,6.8,44,0.0;frames:3;shot:$7c;unph"
 if pgrep -f scenes/main.tscn >/dev/null && [ $(free -m | awk 'NR==3{print $3}') -lt 3500 ]; then ./live.sh "$S" 1500; else pkill -f scenes/main.tscn; sleep 2; CT=2400 ./cap.sh ${PRE:-1} "still:1;pg:scale=1.0;pg:up=0;pg:aniso=2;pg:detail=2;$S" ${WH:-1280x720}; fi | grep -E "SHOT|SHADER|DEAD"; echo "$(date +%T) done $7"
done; echo PICSDONE
