#!/bin/bash
# shots.sh PRESET WxH "cmds" : runs detached, result in /tmp/shots.log
cd /home/claude/tools; ./live.sh start "preset:$1;menu;lang:tr;frames:2" $2 >/dev/null 2>&1; for i in $(seq 400); do grep -qE "cam projection|ERROR: Can" /tmp/live.log && break; sleep 2; done; sleep 10; ./live.sh "$3" 5400 > /tmp/shots.log 2>&1; echo FINISHED >> /tmp/shots.log
