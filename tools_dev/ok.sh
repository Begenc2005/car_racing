#!/bin/bash
o=$(/home/claude/tools/chk2.sh 2>&1 | head -12); echo "$o"; [ "$o" = "CHK done" ]
