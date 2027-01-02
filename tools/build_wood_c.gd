extends SceneTree
func _init() -> void:
	var man: Array = JSON.parse_string(FileAccess.get_file_as_string("res://build_src/wood_c.json")); var f := FileAccess.open("res://build_src/wood_c.bin", FileAccess.READ)
	for e in man:
		f.seek(int(e.off)); var nv := int(e.nv); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array()
		var c := f.get_buffer(nv * 4); var C := PackedColorArray(); C.resize(nv); for i in nv: C[i] = Color8(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
		a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_CUSTOM0] = f.get_buffer(nv * 4); a[Mesh.ARRAY_INDEX] = f.get_buffer(int(e.ni) * 4).to_int32_array()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); ResourceSaver.save(m, "res://world/canyon/w_%s_%d.res" % [e.name, e.lod], ResourceSaver.FLAG_COMPRESS)
	print("wood ", man.size()); quit()
