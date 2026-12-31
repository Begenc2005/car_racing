#!/bin/bash
# film.sh NAME REGION PRESETCMDS "cmds" [timeout] : one filmed scene with game sound -> mov/NAME.mov (between MARK a and MARK b)
export MR_REGION=$2 GALLIVM_PERF=$PERF; [ -n "$LPW" ] && export LP_NATIVE_VECTOR_WIDTH=$LPW; F=${FR:-60}; n=$1; M=/home/claude/mov; cd /home/claude/tools; s=$(date +%T); ./movie.sh $n ${WH:-2560x1440} $F "$3;$4" ${5:-28800}
a=$(grep "MARK a" $M/$n.log | head -1 | awk '{print $3}'); b=$(grep "MARK b" $M/$n.log | tail -1 | awk '{print $3}')
[ -n "$b" ] && ffmpeg -v error -y -i $M/$n.avi -vf "select='gte(n,$a)*lt(n,$b)',setpts=N/$F/TB,scale=out_color_matrix=bt709:out_range=tv" -af "atrim=start=$(python3 -c "print($a/$F)"):end=$(python3 -c "print($b/$F)"),asetpts=N/SR/TB" -r $F -c:v libx264 -crf 12 -preset veryfast -pix_fmt yuv420p -colorspace bt709 -color_primaries bt709 -color_trc bt709 -c:a pcm_s16le $M/$n.tmp.mov && mv $M/$n.tmp.mov $M/$n.mov && [ -z "$KEEP" ] && rm -f $M/$n.avi
echo "$n $a $b $s $(date +%T)" >> $M/film5.log
