#!/bin/bash
# pics2.sh "track time wet car f sim name opp" ... : four views of each spot into /tmp/ui_<name>[abcd].jpg, in the live session (no garage)
cd /home/claude/tools; export MENU= GALLIVM_PERF=nopt MR_REGION=${MR_REGION:-land}
for j in "$@"; do set -- $j
 S="still:1;car:$4;trk:$1,$2,$3,${8:-0};go;auto;put:$5;eval:RS.set_render_loop_enabled(false);sim:$6;eval:RS.set_render_loop_enabled(true);frames:5;ph:0.5,0.09,6.6,46,0.0;frames:2;shot:$7a;ph:-0.5,0.09,6.6,46,0.0;frames:2;shot:$7b;ph:2.6,0.08,6.8,44,0.0;frames:2;shot:$7c;ph:-2.6,0.08,6.8,44,0.0;frames:2;shot:$7d;unph"
 if pgrep -f scenes/main.tscn >/dev/null && [ $(free -m | awk 'NR==3{print $3}') -lt 1500 ]; then ./live.sh "$S" 1500; else pkill -f scenes/main.tscn; sleep 2; CT=1500 ./cap.sh ${PRE:-1} "$S" 1600x900; fi | grep -E "SHOT|ERROR|DEAD"; echo "$(date +%T) done $7"
done; echo PICSDONE
