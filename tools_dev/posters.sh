#!/bin/bash
S='preset:0;still:1;menu;eval:Game.d.cars.merge({"falcone":{"up":[2.0,1.0,3.0,0.0]},"basilisk":{"up":[2.0,1.0,3.0,0.0]},"vesper":{"up":[2.0,1.0,3.0,0.0]},"solaris":{"up":[2.0,1.0,3.0,0.0]},"nocturne":{"up":[2.0,1.0,3.0,0.0]},"akhal":{"up":[2.0,1.0,3.0,0.0]},"meltem":{"up":[2.0,1.0,3.0,0.0]},"sovereign":{"up":[2.0,1.0,3.0,0.0]}})'
sh(){ echo "ph:0.55,0.13,6.6,50,0.25;shot:p_$1a;ph:2.55,0.08,6.0,44,0.3;shot:p_$1b;ph:-0.5,0.20,7.5,55,0.15;shot:p_$1c;unph"; }
run(){ # name track time wet car t1 t2
 echo "eval:Game.d.set('car','$5');qk:track=$2;qk:time=$3;qk:wet=$4;qk:traffic=1;quick;go;eval:get_viewport().set('scaling_3d_scale',1.0);eval:world.fronts.ranges([45.0,90.0,200.0,500.0,2000.0]);eval:world.props.tree_ranges(2);auto;sim:$6;$(sh $1);sim:$7;$(sh ${1}2)"; }
for job in "$(run marina 0 1 0 falcone 9 8)" "$(run downtown 1 4 1 vesper 5 9)" "$(run oldtown 3 0 0 basilisk 7 8)" "$(run tunnel 4 0 0 meltem 22 10)" "$(run grand 5 3 0 akhal 9 16)" "$(run skybridge 2 1 0 solaris 24 9)"; do /home/claude/tools/auto.sh "$S;$job" 1152x648 900 60 | grep -E "SHOT|ERROR"; done
echo ALLDONE
