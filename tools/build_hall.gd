extends SceneTree
## The pit garage: vertex data and light maps from the bake (hall/pack.py) become one scene and one packed light file.
func _init() -> void:
	var man: Array = JSON.parse_string(FileAccess.get_file_as_string("res://build_src/hall/mesh.json")); var b := FileAccess.open("res://build_src/hall/mesh.bin", FileAccess.READ); var root := Node3D.new(); root.name = "Hall"
	for e in man:
		b.seek(int(e.off)); var nv := int(e.nv); var a := []; a.resize(Mesh.ARRAY_MAX); var fl := 0
		a[Mesh.ARRAY_VERTEX] = b.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = b.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = b.get_buffer(nv * 8).to_vector2_array()
		if e.col:
			var c := b.get_buffer(nv * 16).to_float32_array(); var C := PackedColorArray(); C.resize(nv)
			for i in nv: C[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
			a[Mesh.ARRAY_COLOR] = C
		if int(e.cu) == 2: a[Mesh.ARRAY_TEX_UV2] = b.get_buffer(nv * 8).to_vector2_array()
		elif int(e.cu) == 4:
			var f := b.get_buffer(nv * 16).to_float32_array(); var h := PackedByteArray(); h.resize(nv * 8)
			for i in nv * 4: h.encode_half(i * 2, f[i])
			a[Mesh.ARRAY_CUSTOM0] = h; fl |= Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		a[Mesh.ARRAY_INDEX] = b.get_buffer(int(e.ni) * 4).to_int32_array(); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fl); m.resource_name = e.name
		var mi := MeshInstance3D.new(); mi.name = e.name; mi.mesh = m; root.add_child(mi); mi.owner = root; print(e.name, " ", nv)
	var ps := PackedScene.new(); ps.pack(root); print("save ", ResourceSaver.save(ps, "res://world/hall/hall.scn", ResourceSaver.FLAG_COMPRESS))
	var s := FileAccess.get_file_as_bytes("res://build_src/hall/light.raw"); var o := FileAccess.open_compressed("res://world/hall/light.gi", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); o.store_buffer(s); o.close(); print("light ", s.size() / 1048576.0, " MB")
	quit()
