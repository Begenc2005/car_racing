cd /home/claude/game; godot --headless --path . --import 2>&1 | grep -iE 'error|fail' | grep -vE 'ALSA|snd|audio' | head -20
