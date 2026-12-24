set -e
cd /home/claude/city; python3 city.py | tail -4; python3 bake.py | tail -2; python3 export.py | tail -1; cd /home/claude/game; timeout 200 godot --headless --path . --script tools/build_city.gd 2>&1 | grep -E 'pack|save'
