#!/bin/bash
# bigaudit.sh OUTDIR "races" N CAR : chase views without the display over many races in one session (Low preset)
cd /home/claude/tools; O=$1; mkdir -p $O; N=${3:-6}; first=1
for r in $2; do
  if [ $first = 1 ]; then ./cap.sh 0 "car:${4:-falcone};race:$r;go;auto;sim:4;frames:6"; first=0; else ./live.sh "race:$r;go;auto;sim:4;frames:6" 560 | tail -2; fi
  FR=${FR:-7} YAW=${YAW:-0.0} ./audit.sh $N > /tmp/ba_$r.log 2>&1; for i in $(seq 0 $((N-1))); do cp /tmp/ui_u$i.jpg $O/r${r}_$i.jpg; done; echo "race $r done $(date +%T)"
done; pkill -f scenes/main.tscn; echo ALLDONE
