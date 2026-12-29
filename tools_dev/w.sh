#!/bin/bash
# w.sh cmd... : run a Windows program in Wine with a clean environment (display :8)
pgrep -f 'Xvfb :8' >/dev/null || { setsid nohup Xvfb :8 -screen 0 1280x800x24 >/dev/null 2>&1 & sleep 1; }
exec env -i HOME=/root PATH=/usr/bin:/bin DISPLAY=:8 WINEPREFIX=/home/claude/wp WINEDEBUG=${WD:--all} WINEDLLOVERRIDES="mscoree,mshtml=" LANG=C.UTF-8 wine "$@" 2> >(grep -v ld.so >&2)
