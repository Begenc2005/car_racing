extends Node
## Loads an optional update pack placed next to the executable before anything else starts.
func _init() -> void:
	if not OS.has_feature("template"): return
	var b := OS.get_executable_path().get_base_dir()
	for i in range(1, 40):
		var q := b.path_join("data%d.pck" % i)
		if not FileAccess.file_exists(q): break
		ProjectSettings.load_resource_pack(q, true)
	var p := OS.get_executable_path().get_base_dir().path_join("MeridianRush_update.pck")
	if FileAccess.file_exists(p): print("update pack: ", ProjectSettings.load_resource_pack(p, true))
