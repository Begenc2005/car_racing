extends RefCounted
static func go(main) -> void:
	var R := RenderingServer; print("VRAM total ", R.get_rendering_info(R.RENDERING_INFO_VIDEO_MEM_USED) / 1048576, " tex ", R.get_rendering_info(R.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576, " buf ", R.get_rendering_info(R.RENDERING_INFO_BUFFER_MEM_USED) / 1048576)
	var seen := {}; var T := []
	var st := [main]
	var add := func(t): if t is Texture and not seen.has(t.get_rid()): seen[t.get_rid()] = true; T.append(t)
	var mats := {}
	var domat := func(m): 
		if m == null or mats.has(m): return
		mats[m] = true
		if m is ShaderMaterial and m.shader: for u in m.shader.get_shader_uniform_list(): var v = m.get_shader_parameter(u.name); if v is Texture: add.call(v)
		elif m is BaseMaterial3D: for i in 12: var w = m.get_texture(i); if w: add.call(w)
	while st.size():
		var n = st.pop_back(); for c in n.get_children(true): st.append(c)
		if n is GeometryInstance3D: domat.call(n.material_override)
		if n is MeshInstance3D and n.mesh: for i in n.mesh.get_surface_count(): domat.call(n.get_active_material(i))
		if n is MultiMeshInstance3D and n.multimesh and n.multimesh.mesh: for i in n.multimesh.mesh.get_surface_count(): domat.call(n.multimesh.mesh.surface_get_material(i))
	for k in main.world.gi_tex: add.call(main.world.gi_tex[k])
	var a := []
	for t in T:
		var im = R.texture_2d_get(t.get_rid()) if t is Texture2D else null; var sz := 0
		if im: sz = im.get_data_size()
		elif t is Texture2DArray: for l in t.get_layers(): sz += t.get_layer_data(l).get_data_size()
		a.append([sz, t.resource_path, t.get_width() if t.has_method("get_width") else 0])
	a.sort_custom(func(x, y): return x[0] > y[0]); var s := 0; for q in a: s += q[0]
	print("VRAM listed ", s / 1048576, " n ", a.size()); for i in mini(40, a.size()): print("VRAM %6.1f %s %d" % [a[i][0] / 1048576.0, a[i][1], a[i][2]])
	var rd := R.get_rendering_device()
	if rd.has_method("get_driver_and_device_memory_report"): print(rd.call("get_driver_and_device_memory_report"))
