extends SceneTree
func _init() -> void:
	var man: Array = JSON.parse_string(FileAccess.get_file_as_string("res://build_src/props%s.json" % OS.get_environment("OUTN"))); var f := FileAccess.open("res://build_src/props%s.bin" % OS.get_environment("OUTN"), FileAccess.READ)
	DirAccess.make_dir_recursive_absolute("res://world/props")
	for e in man:
		f.seek(int(e.off)); var nv := int(e.nv); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(int(e.ni) * 4).to_int32_array()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); ResourceSaver.save(m, "res://world/props/%s_%d.res" % [e.name, e.lod], ResourceSaver.FLAG_COMPRESS)
	print("props ", man.size()); quit()
