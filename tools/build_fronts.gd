extends SceneTree
## Town house fronts: meshes plus their texture layers (raw compressed blocks, so that low settings can skip the largest mip).
func pack(f: FileAccess, pref: String, n: int, fmt: int, nrm := false) -> void:
	for i in n:
		var im := Image.load_from_file(ProjectSettings.globalize_path("res://build_src/fr/%s_%02d.png" % [pref, i])); im.convert(Image.FORMAT_RGB8 if nrm else Image.FORMAT_RGBA8); im.generate_mipmaps(false)
		if nrm: im.convert(Image.FORMAT_RG8)
		im.compress_from_channels(Image.COMPRESS_S3TC if not nrm else Image.COMPRESS_S3TC, Image.USED_CHANNELS_RG if nrm else Image.USED_CHANNELS_RGBA)
		if im.get_format() != fmt: print("!! format ", im.get_format())
		f.store_buffer(im.get_data())
	print(pref, " ", n, " ", f.get_position() / 1048576)
func _init() -> void:
	var man: Array = JSON.parse_string(FileAccess.get_file_as_string("res://build_src/fronts.json")); var b := FileAccess.open("res://build_src/fronts.bin", FileAccess.READ); var L: Array = []; var names: Array = []
	for e in man:
		b.seek(int(e.off)); var nv := int(e.nv); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = b.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = b.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = b.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_TEX_UV2] = b.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_COLOR] = b.get_buffer(nv * 16).to_color_array()
		if e.tan: a[Mesh.ARRAY_TANGENT] = b.get_buffer(nv * 16).to_float32_array()
		a[Mesh.ARRAY_INDEX] = b.get_buffer(int(e.ni) * 4).to_int32_array()
		var st := SurfaceTool.new(); st.create_from_arrays(a); st.optimize_indices_for_cache(); var m := st.commit(null, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); m.resource_name = "%s_%d" % [e.name, e.lod]
		var i := names.find(e.name); if i < 0: names.append(e.name); L.append([]); i = names.size() - 1
		L[i].append(m)
	var root := Node3D.new(); root.name = "Fronts"
	for i in L.size():
		for k in L[i].size(): var mi := MeshInstance3D.new(); mi.name = "%02d_%d" % [i, k]; mi.mesh = L[i][k]; root.add_child(mi); mi.owner = root
	var ps := PackedScene.new(); ps.pack(root); print("save ", ResourceSaver.save(ps, "res://world/fronts.scn", ResourceSaver.FLAG_COMPRESS), " ", names.size())
	if OS.get_environment("NOTEX") != "": quit(); return
	var f := FileAccess.open_compressed("res://world/fronts.tex", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	pack(f, "a", 42, Image.FORMAT_DXT5); pack(f, "n", 42, Image.FORMAT_RGTC_RG, true); pack(f, "b0", names.size(), Image.FORMAT_DXT5); pack(f, "b1", names.size(), Image.FORMAT_DXT5); f.close(); quit()
