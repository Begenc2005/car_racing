#!/bin/bash
# cap.sh PRESET "cmds" [WxH]: start a session, wait until ready, run commands
cd /home/claude/tools; ./live.sh start "preset:$1;${MENU-menu;}lang:tr;frames:2" ${3:-1920x1080} >/dev/null 2>&1; for i in $(seq 220); do grep -qE "cam projection|ERROR: Can" /tmp/live.log && break; sleep 2; done; sleep 10
grep -q "Parse Error" /tmp/live.log && { grep "Parse Error" -A2 /tmp/live.log | head; pkill -f scenes/main.tscn; exit; }
grep -E "SHADER ERROR|SCRIPT ERROR|\(null\) \(res" /tmp/live.log | sort | uniq -c | head; ./live.sh "$2" ${CT:-560} | grep -vE "^= <null>|mem used"; grep -E "SHADER ERROR|SCRIPT ERROR|\(null\) \(res" /tmp/live.log | sort | uniq -c | head
