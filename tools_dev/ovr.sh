#!/bin/bash
# ovr.sh W H : size of the filmed window
printf '[display]\nwindow/size/mode=0\nwindow/size/window_width_override=%s\nwindow/size/window_height_override=%s\n[editor]\nmovie_writer/video_quality=0.95\n' $1 $2 > /home/claude/game/override.cfg
