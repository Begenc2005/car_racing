#!/bin/bash
# live.sh start "[cmds]" WxH | live.sh "cmds" [timeout]
if [ "$1" = start ]; then export MR_REGION=${MR_REGION:-land}; pkill -f 'scenes/main.tscn' ; rm -f /tmp/mr_cmd /tmp/live.log; export MR_LIVE=1 MR_TEST="${2:-frames:1}"; setsid nohup /home/claude/tools/run.sh res://scenes/main.tscn ${3:-1280x720} 7200 4000 > /tmp/live.log 2>&1 & exit; fi
n=$(grep -c READY /tmp/live.log); echo "$1" > /tmp/mr_cmd.t; mv /tmp/mr_cmd.t /tmp/mr_cmd; L=$(wc -l < /tmp/live.log)
for i in $(seq ${2:-280}); do sleep 1; [ $(grep -c READY /tmp/live.log) -gt $n ] && break; pgrep -f 'scenes/main.tscn' >/dev/null || { echo DEAD; break; }; done
tail -n +$((L+1)) /tmp/live.log | head -60 | grep -vE "READY|WARNING: Nodes with|^If you want|^ +(at: _set_size|GDScript back|\[)"; free -m | awk 'NR==2{print "mem used",$3}'
