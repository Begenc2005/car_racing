extends SceneTree
## Compresses the baked light files.
func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://world/gi")
	for t in ["day", "golden", "overcast", "dusk", "night"]:
		var b := FileAccess.get_file_as_bytes("res://build_src/gi/%s.raw" % t); var h := b.size() / 2
		for q in 2:
			var f := FileAccess.open_compressed("res://world/gi/%s_%s.gi" % [t, "ab"[q]], FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_buffer(b.slice(0, h) if q == 0 else b.slice(h)); f.close()
		print(t, " ", b.size())
	quit()
