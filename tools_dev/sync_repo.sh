#!/bin/bash
# mirror the project into the git clone
R=/home/claude/car_racing; cd $R || exit 1
find . -mindepth 1 -maxdepth 1 ! -name .git ! -name README.md ! -name CREDITS.md ! -name .gitignore ! -name docs ! -name .github -exec rm -rf {} +
cd /home/claude/game && tar cf - --exclude=.godot --exclude=build_src --exclude='assets/tex/tG*' --exclude='assets/tex/tH*' --exclude='assets/tex/trees_far2*' --exclude='world/props/linden_*' --exclude='world/props/acer_*' --exclude=override.cfg --exclude='assets/cars/hero/kestrel*' --exclude='assets/cars/hero/vulcan*' --exclude='assets/cars/hero/meltem*' --exclude='assets/cars/plug/kestrel*' --exclude='assets/cars/plug/vulcan*' --exclude='assets/cars/plug/meltem*' --exclude='assets/audio/pro' . | tar xf - -C $R
mkdir -p $R/generator $R/tools_dev; cp /home/claude/city/*.py $R/generator/; cp /home/claude/tools/*.py /home/claude/tools/*.sh $R/tools_dev/; mkdir -p $R/generator/hall; cp /home/claude/hall/*.py $R/generator/hall/; cp -r /home/claude/game/build_src/*.json $R/generator/ 2>/dev/null; touch $R/generator/.gdignore $R/tools_dev/.gdignore
