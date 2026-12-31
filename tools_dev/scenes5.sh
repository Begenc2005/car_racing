#!/bin/bash
# scenes5.sh pre|full SCENE... : the scenes of the 5.0 film
M=$1; shift
scene(){ D=1; X=""; case $1 in
 a1) R=land; D=2; C="car:meltem;trk:lake,golden,0,0;go;sim:0.2;fly:-1850,17,-10,-1877,5,-72,-1892,8,-120,-1888,11,-121,54,320";;
 a2) R=city; D=2; X="pg:ssao=1"; C="car:kestrel;menu;open:garage;frames:20;mark:a;frames:240;mark:b";;
 a3) R=land; C="car:falcone;trk:coast,day,0,3,0;go;auto:0.8;sim:2.6;putr:0.004,9,38,0.5;sim:0.7;frames:12;mark:a;frames:250;orb:2.5,0.10,6.4,50,1.15,0.16,5.4,44,190;mark:b";;
 a4) R=land; C="car:toygar;trk:serpentine,golden,0,4;go;auto:0.8;sim:2.6;putr:0.515,6,24;sim:0.7;frames:12;mark:a;frames:246;mark:b";;
 a5) R=land; C="car:gaplan;trk:rally,day,0,3;go;auto:0.65;sim:2.6;putr:0.660,8,20,99;sim:0.7;orb:0.55,0.06,6.6,46,1.6,0.14,5.6,50,16;mark:a;orb:0.55,0.06,6.6,46,1.6,0.14,5.6,50,180;cut;frames:210;mark:b";;
 a6) R=land; C="car:samum;trk:lake,dusk,1,3,0;go;auto:0.65;sim:2.6;putr:0.608,9,28,99;sim:0.7;frames:12;mark:a;frames:360;mark:b";;
 a7) R=city; C="car:nocturne,a3121c;trk:downtown,night,1,3,0;go;auto:0.8;sim:2.6;putr:0.338,9,24,1.0;sim:0.7;frames:12;mark:a;frames:270;orb:3.5,0.09,6.2,48,2.3,0.14,5.6,46,180;mark:b";;
 a8) R=land; C="car:basilisk;trk:cliffs,day,0,3,2;go;auto:0.8;sim:2.6;putr:0.365,10,26,2.5;sim:0.7;frames:12;mark:a;frames:300;mark:b";;
 a9) R=city; C="car:yildirim;trk:grand,day,0,3,2;go;auto:0.8;sim:2.6;putr:0.500,10,40,1.0;sim:0.7;orb:0.7,0.07,6.0,44,2.4,0.16,5.4,46,16;mark:a;orb:0.7,0.07,6.0,44,2.4,0.16,5.4,46,190;cut;frames:170;mark:b";;
 a10) R=land; D=2; C="car:akhal;trk:lake,golden,0,0,0;go;auto:0.6;sim:2.6;putr:0.415,5,26,99;sim:0.7;orb:0.85,0.06,6.2,46,1.55,0.24,10.0,54,16;mark:a;orb:0.85,0.06,6.2,46,1.55,0.24,10.0,54,330;mark:b";;
 esac; }
for s in "$@"; do scene $s
 if [ $M = pre ]; then KEEP=1 PRE=${PR:-30} WH=640x360 ./film.sh p$s $R "preset:1;pg:mblur=0;pg:aa=0;pg:up=0;pg:scale=1.0;pg:aniso=1;pg:detail=1;pg:ssao=0;lang:tr;set:kocam=0;mute;seed:3;frames:2" "$C" 3000
  grep -E "MARK|sim|ERROR" /home/claude/mov/p$s.log
 else ./film.sh $s $R "preset:1;pg:up=2;pg:scale=0.5;pg:aniso=2;pg:detail=$D;pg:ssao=0;$X;lang:tr;set:kocam=0;mute;seed:3;frames:2" "$C"; fi
done; echo "SCENESDONE $*"
