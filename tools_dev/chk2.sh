#!/bin/bash
cd /home/claude/game; timeout 120 godot --headless --path . --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error|at: GDScript|SHADER ERROR|ERROR:.*shader" | head -30
cat > tests/chk.gd <<'G'
extends Node
func _ready():
	for d in ["car","core","race","ui","world"]:
		for f in DirAccess.get_files_at("res://scripts/" + d):
			if f.ends_with(".gd"):
				var s = load("res://scripts/%s/%s" % [d, f]); if s == null or not s.can_instantiate(): print("BAD ", d, "/", f)
	print("CHK done"); OS.kill(OS.get_process_id())
G
[ -f tests/chk.tscn ] || printf '[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://tests/chk.gd" id="1"]\n[node name="C" type="Node"]\nscript = ExtResource("1")\n' > tests/chk.tscn
timeout 60 godot --headless --path . res://tests/chk.tscn 2>&1 | grep -vE "ALSA|^Godot|^$|snd_" | head -${1:-40}
