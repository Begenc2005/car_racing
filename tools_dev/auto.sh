#!/bin/bash
# auto.sh "cmds" [WxH] [timeout] [lines]
export MR_TEST="$1"; exec /home/claude/tools/run.sh res://scenes/main.tscn ${2:-1280x720} ${3:-400} ${4:-40}
