#!/bin/bash
# scenes6.sh pre|full SCENE... : the scenes of the 5.1 film
cd /home/claude/tools
M=$1; shift
scene(){ D=1; X=""; S=3; case $1 in
 b1) R=land; D=2; C="car:meltem;rc:track=lake,time=golden,opponents=0,traffic=0;go;seed:3;sim:0.2;fly:-1850,17,-10,-1877,5,-72,-1892,8,-120,-1888,11,-121,54,340";;
 b2) R=city; D=2; X="pg:ssao=1"; C="car:kestrel;menu;tab:gtab=tune;open:garage;frames:20;mark:a;frames:100;car:basilisk;tab:gtab=paint;open:garage;frames:110;mark:b";;
 b3) R=land; C="car:falcone;rc:track=coast,time=day,opponents=3,traffic=0;go;seed:3;auto:0.8;sim:2.6;cut;putr:0.004,9,38,0.5;seed:3;sim:0.7;frames:12;mark:a;frames:200;orb:2.5,0.10,6.4,50,1.15,0.16,5.4,44,140;mark:b";;
 b4) R=land; C="car:gaplan;rc:track=rally,time=day,opponents=3,traffic=0;go;seed:3;auto:0.65;sim:2.6;cut;putr:0.660,8,20,99;seed:3;sim:0.7;orb:0.55,0.06,6.6,46,1.6,0.14,5.6,50,16;mark:a;orb:0.55,0.06,6.6,46,1.6,0.14,5.6,50,125;cut;frames:36;act:mode;frames:50;act:mode;frames:50;act:mode;frames:50;act:height;frames:66;mark:b";;
 b5) R=land; C="car:samum;rc:track=pinewood,time=night,opponents=3,traffic=0;go;seed:3;auto:0.7;sim:2.6;cut;putr:0.30,8,20,99;act:lamps;seed:3;sim:0.7;frames:12;mark:a;frames:46;act:lamps;frames:70;act:beam;frames:90;act:hazard;frames:70;mark:b";;
 b6) R=city; C="car:nocturne,a3121c;rc:track=downtown,time=night,wet=1,opponents=3,traffic=0;go;seed:3;auto:0.8;sim:2.6;cut;putr:0.338,9,24,1.0;seed:3;sim:0.7;frames:12;mark:a;frames:220;orb:3.5,0.09,6.2,48,2.3,0.14,5.6,46,154;mark:b";;
 b7) R=land; C="car:basilisk;rc:track=cliffs,time=day,opponents=3,traffic=0;go;seed:3;auto:0.8;sim:2.6;cut;putr:0.350,10,26,99;seed:3;sim:5;frames:12;mark:a;frames:90;eval:race.set('auto_player',null);eval:race.player.set('ai',false);key:acc;key:left;frames:105;keyup:left;keyup:acc;key:rewind;frames:95;keyup:rewind;frames:3;eval:race.player.set('ai',true);auto:0.8;frames:120;mark:b";;
 b8) R=land; C="car:toygar;rc:track=serpentine,time=golden,opponents=4,traffic=0;go;seed:3;auto:0.8;sim:2.6;cut;putr:0.515,6,24,99;seed:3;sim:9;eval:race.rec.set('cut',0);finish;frames:240;eval:replay();frames:70;eval:rp.set('ci',2);eval:race.rec.set('cur',130.0);frames:12;mark:a;frames:308;mark:b";;
 b9) R=land; C="car:vesper;rc:track=highlands,time=golden,flow=1,stage=23,opponents=3,traffic=0;go;seed:3;auto:0.7;sim:2.6;cut;putr:0.62,8,26,99;eval:climate.set('rate',3.0);seed:3;sim:0.7;frames:12;mark:a;frames:20;eval:climate.set('stage',0.0);frames:320;mark:b";;
 b10) R=city; C="car:yildirim;rc:track=grand,time=day,opponents=3,traffic=2;go;seed:3;auto:0.8;sim:2.6;cut;putr:0.500,10,40,1.0;seed:3;sim:0.7;orb:0.7,0.07,6.0,44,2.4,0.16,5.4,46,16;mark:a;orb:0.7,0.07,6.0,44,2.4,0.16,5.4,46,170;cut;frames:170;mark:b";;
 b11) R=land; D=2; C="car:akhal;rc:track=lake,time=golden,opponents=0,traffic=0;go;seed:3;auto:0.6;sim:2.6;cut;putr:0.415,5,26,99;seed:3;sim:0.7;orb:0.80,0.07,6.2,46,1.22,0.30,7.2,54,16;mark:a;orb:0.80,0.07,6.2,46,1.22,0.30,7.2,54,410;mark:b";;
 esac; }
for s in "$@"; do scene $s
 if [ $M = pre ]; then KEEP=1 PRE=${PR:-30} WH=640x360 ./film.sh p$s $R "preset:1;pg:mblur=0;pg:aa=0;pg:up=0;pg:scale=1.0;pg:aniso=1;pg:detail=1;pg:ssao=0;lang:tr;set:kocam=0;mute;seed:$S;frames:2" "$C" 3000
  grep -E "MARK|sim|ERROR" /home/claude/mov/p$s.log | cut -c1-200
 else ./film.sh $s $R "preset:1;pg:up=2;pg:scale=0.5;pg:aniso=2;pg:detail=$D;pg:ssao=0;$X;lang:tr;set:kocam=0;mute;seed:$S;frames:2" "$C"; fi
done; echo "SCENESDONE $*"
