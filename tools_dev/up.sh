#!/bin/bash
# bring helper services back after a workspace restart
swapon /swap 2>/dev/null; pgrep Xvfb >/dev/null || (setsid nohup Xvfb :7 -screen 0 1920x1080x24 >/tmp/xvfb.log 2>&1 &); sleep 1; swapon --show; pgrep -a Xvfb; df -h / | tail -1; uptime
