#!/bin/bash
# landpics.sh "track time wet car f sim name" ... : three views of each spot into /tmp/lp_<name>_{a,b,c}.jpg
cd /home/claude/tools; S="still:1;menu;eval:Game.d.cars.merge({'akhal':{'up':[2.0,1.0,3.0,0.0]}})"
for j in "$@"; do set -- $j; S="$S;car:$4;trk:$1,$2,$3,${8:-3};go;auto;put:$5;eval:RS.set_render_loop_enabled(false);sim:$6;eval:RS.set_render_loop_enabled(true);eval:get_viewport().set('scaling_3d_scale',1.0);frames:6;ph:0.55,0.10,7.2,48,0.0;frames:2;shot:$7a;ph:2.55,0.08,6.8,46,0.0;frames:2;shot:$7b;ph:-0.5,0.16,8.4,56,0.0;frames:2;shot:$7c;unph"; done
timeout ${T:-1700} ./cap.sh 1 "$S" 1600x900 > /tmp/lp.log 2>&1; pkill -f scenes/main.tscn; echo PICSDONE >> /tmp/lp.log
