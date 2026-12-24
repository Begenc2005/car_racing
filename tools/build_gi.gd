extends SceneTree
## Compresses the baked light files.
func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://world/gi")
	for t in ["day", "golden", "overcast", "dusk", "night"]:
		var b := FileAccess.get_file_as_bytes("res://build_src/gi/%s.raw" % t); var f := FileAccess.open_compressed("res://world/gi/%s.gi" % t, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_buffer(b); f.close(); print(t, " ", b.size())
	quit()
