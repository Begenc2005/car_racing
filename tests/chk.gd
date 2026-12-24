extends Node
func _ready():
	for d in ["car","core","race","ui","world"]:
		for f in DirAccess.get_files_at("res://scripts/" + d):
			if f.ends_with(".gd"):
				var s = load("res://scripts/%s/%s" % [d, f]); if s == null or not s.can_instantiate(): print("BAD ", d, "/", f)
	print("CHK done"); OS.kill(OS.get_process_id())
