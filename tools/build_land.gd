extends SceneTree
# Highlands: texture arrays, height field, control maps and road meshes -> engine resources
var R := OS.get_environment("REGION") if OS.get_environment("REGION") != "" else "land"; var S := "res://build_src/%s/" % R
var O := "res://world/%s/" % R
func arr(pref: String, n: int, suf: String, nrm: bool, small := false, from := 0) -> void:
	var L: Array[Image] = []; var t0 := Time.get_ticks_msec()
	for i in range(from, n):
		var im := Image.load_from_file(ProjectSettings.globalize_path(S + "tex/%s%02d_%s.png" % [pref, i, suf])); im.convert(Image.FORMAT_RGBA8); im.generate_mipmaps(false); 
		if small: im.convert(Image.FORMAT_RGB8); im.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGB)
		else: im.compress_from_channels(Image.COMPRESS_BPTC, Image.USED_CHANNELS_RGBA)
		L.append(im)
	var f := FileAccess.open_compressed(O + ("%s_%s.blk" % [pref, suf] if from == 0 else "%s_%s_%d.blk" % [pref, suf, from]), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_32(n - from); f.store_32(L[0].get_width()); f.store_32(L[0].get_format())
	for im in L: f.store_32(im.get_data().size()); f.store_buffer(im.get_data())
	f.close(); print(pref, suf, " ", L[0].get_format(), " ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
func map(src: String, n: int, fmt: int, mode: int, ch: int, out: String, mips := true) -> void:
	var t0 := Time.get_ticks_msec(); var im := Image.create_from_data(n, n, false, fmt, FileAccess.get_file_as_bytes(S + src)); if mips: im.generate_mipmaps(false)
	if mode >= 0: im.compress_from_channels(mode, ch)
	ResourceSaver.save(im, O + out, ResourceSaver.FLAG_COMPRESS); print(out, " fmt ", im.get_format(), " ", im.get_data().size() / 1048576.0, " MB ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
func own(n: Node, r: Node) -> void:
	for c in n.get_children(): c.owner = r; own(c, r)
func meshes() -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(S + "mesh.json")); var f := FileAccess.open(S + "mesh.bin", FileAccess.READ); var root := Node3D.new(); root.name = "LandRoads"; var gr := {}
	for k in ["road", "conc", "rail", "stone", "lamp", "rock", "wood"]: var g := Node3D.new(); g.name = k; root.add_child(g); gr[k] = g
	for e in J.mesh:
		f.seek(int(e.off)); var nv := int(e.nv); var a := []; a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(int(e.ni) * 4).to_int32_array()
		if e.kind == "road":      # every piece in the same space, on the same fine grid: no pinholes where two meet
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ov := Vector3(e.o[0], e.o[1], e.o[2]); e.o = [0.0, 0.0, 0.0]
			for i in V.size(): V[i] = ((V[i] + ov) * 1024.0).round() / 1024.0
			a[Mesh.ARRAY_VERTEX] = V
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = m; mi.position = Vector3(e.o[0], e.o[1], e.o[2]); gr[e.kind].add_child(mi)
		if e.kind == "road":
			var fc := PackedVector3Array(); fc.resize(a[Mesh.ARRAY_INDEX].size()); var i := 0
			for q in a[Mesh.ARRAY_INDEX]: fc[i] = a[Mesh.ARRAY_VERTEX][q]; i += 1
			var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; b.set_meta("surface", "gravel" if int(e.grav) else "road"); var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.set_faces(fc); sh.backface_collision = true; cs.shape = sh; b.add_child(cs); mi.add_child(b)
	var wb := Node3D.new(); wb.name = "walls"; root.add_child(wb)
	for e in J.coll:
		f.seek(int(e.off)); var b := StaticBody3D.new(); b.collision_layer = 1 if e.s == "ground" else 2; b.collision_mask = 0; b.set_meta("surface", e.s); var cs := CollisionShape3D.new(); var sh := ConcavePolygonShape3D.new(); sh.set_faces(f.get_buffer(int(e.n) * 12).to_vector3_array()); sh.backface_collision = true; cs.shape = sh; b.add_child(cs); wb.add_child(b)
	own(root, root); var ps := PackedScene.new(); ps.pack(root); ResourceSaver.save(ps, O + "roads.scn", ResourceSaver.FLAG_COMPRESS); print("roads.scn")
func far() -> void:
	var J: Array = JSON.parse_string(FileAccess.get_file_as_string(S + "far.json")); var f := FileAccess.open(S + "far.bin", FileAccess.READ); var root := Node3D.new(); root.name = "Ranges"
	for e in J:
		f.seek(int(e.off)); var nv := int(e.nv); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(int(e.ni) * 4).to_int32_array()
		var c := PackedColorArray(); c.resize(nv); c.fill(Color.WHITE); a[Mesh.ARRAY_COLOR] = c; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)
	own(root, root); var ps := PackedScene.new(); ps.pack(root); ResourceSaver.save(ps, O + "far.scn", ResourceSaver.FLAG_COMPRESS); print("far.scn")
func refl() -> void:
	for t in ["day", "golden", "dusk", "overcast", "night"]:
		var b := FileAccess.get_file_as_bytes(S + "refl_%s.f32" % t); var L: Array[Image] = []; var n := 128 * 128 * 12
		for i in 3: var im := Image.create_from_data(128, 128, false, Image.FORMAT_RGBF, b.slice(i * n, (i + 1) * n)); im.generate_mipmaps(false); im.convert(Image.FORMAT_RGBE9995); L.append(im)
		var x := Resource.new(); x.set_meta("im", L); ResourceSaver.save(x, O + "refl_%s.res" % t, ResourceSaver.FLAG_COMPRESS)
	print("refl")
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(O)); var w := OS.get_cmdline_user_args(); var all := w.is_empty()
	if all or "mesh" in w: meshes()
	if all or "far" in w: far(); refl(); map("tun.bin", 2048, Image.FORMAT_RG8 if R == "land" else Image.FORMAT_RGBA8, -1, 0, "tun.res", false); var mm := FileAccess.open(O + "mm.bin", FileAccess.WRITE); mm.store_buffer(FileAccess.get_file_as_bytes(S + "mm.bin")); mm.close()
	if all or "flora" in w: flora("flora_mesh")
	if all or "scan" in w: flora("scan_mesh"); arr("s", int(JSON.parse_string(FileAccess.get_file_as_string(S + "scan_mesh.json")).layers), "a", false); arr("s", int(JSON.parse_string(FileAccess.get_file_as_string(S + "scan_mesh.json")).layers), "n", true)
	if all or "cliff" in w:
		flora("cliff_mesh"); var cb := FileAccess.open(O + "cliffs.bin", FileAccess.WRITE); cb.store_buffer(FileAccess.get_file_as_bytes(S + "cliffs.bin")); cb.close()
		if not "cliffmesh" in w: arr("c", 15, "a", false); arr("c", 15, "n", true)
	if all or "struct" in w: built(); map("lampm.bin", 4096, Image.FORMAT_R8, Image.COMPRESS_S3TC, Image.USED_CHANNELS_R, "lampm.res", false)
	if all or "htex" in w: arr("h", 14, "a", false); arr("h", 14, "n", true)
	if all or "house" in w: arr("v", 22, "a", false, true); arr("v", 22, "n", true, true); arr("u", 7, "a", false); arr("u", 7, "n", true)
	if all or "place" in w: place()
	if "sil" in w: sil()
	if "near" in w: arr("x", 14, "a", false); arr("x", 14, "n", true)
	if "carve" in w: map("carve.bin", 4096, Image.FORMAT_R8, Image.COMPRESS_S3TC, Image.USED_CHANNELS_R, "carve.res", false)
	if all or "maps" in w:
		map("height.bin", 4096, Image.FORMAT_R16, -1, 0, "height.res", false); map("nrm.bin", 4096 if R == "land" else 8192, Image.FORMAT_RG8, Image.COMPRESS_S3TC, Image.USED_CHANNELS_RG, "nrm.res"); map("ctrl.bin", 4096, Image.FORMAT_RGBA8, Image.COMPRESS_BPTC, Image.USED_CHANNELS_RGBA, "ctrl.res"); map("veg.bin", 4096, Image.FORMAT_RGBA8, -1, 0, "veg.res", false)
	if all or "maps" in w or "vis" in w:
		map("vis.bin", 2048, Image.FORMAT_RGBA8, -1, 0, "vis.res")
	if "alb" in w: map("alb.bin", 8192, Image.FORMAT_RGB8, Image.COMPRESS_S3TC, Image.USED_CHANNELS_RGB, "alb.res")
	if "photo" in w: for q in ["farp", "widep"]: var im := Image.load_from_file(S + q + ".png"); im.generate_mipmaps(); im.compress(Image.COMPRESS_S3TC); ResourceSaver.save(im, O + q + ".res", ResourceSaver.FLAG_COMPRESS)
	if "h11" in w: arr("h", 12, "a", false, false, 11); arr("h", 12, "n", true, false, 11)
	if all or "shade" in w: shade()
	if all or "tex" in w:
		for q in ([["t", 11], ["r", 7], ["w", 2]] if R == "land" else [["t", 11]]): arr(q[0], q[1], "a", false); arr(q[0], q[1], "n", true)
	quit()
func flora(nm: String) -> void:
	var j = JSON.parse_string(FileAccess.get_file_as_string(S + nm + ".json")); var J: Array = j.mesh if j is Dictionary else j; var f := FileAccess.open(S + nm + ".bin", FileAccess.READ)
	for e in J:
		f.seek(int(e.off)); var nv := int(e.nv); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(int(e.ni) * 4).to_int32_array()
		var PV: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var PN: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var PI_: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var sg := 0      # outside faces have to run clockwise
		for q in range(0, PI_.size(), 3): sg += 1 if (PV[PI_[q + 1]] - PV[PI_[q]]).cross(PV[PI_[q + 2]] - PV[PI_[q]]).dot(PN[PI_[q]]) > 0.0 else -1
		if sg > 0: PI_.reverse(); a[Mesh.ARRAY_INDEX] = PI_; print("turned ", e.n)
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); ResourceSaver.save(m, O + e.n + ".res", ResourceSaver.FLAG_COMPRESS); print(e.n)
func zst(src: String, out: String) -> void: var f := FileAccess.open_compressed(O + out, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_buffer(FileAccess.get_file_as_bytes(S + src)); f.close()
func place() -> void:
	zst("surf.bin", "surf.zst")
	zst("flora.bin", "flora.zst"); var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(S + "ftree.json")); var im := Image.create_from_data(int(j.w), int(j.h), false, Image.FORMAT_RGBAH, FileAccess.get_file_as_bytes(S + "ftree.bin")); ResourceSaver.save(im, O + "ftree.res", ResourceSaver.FLAG_COMPRESS)
	var ix := Image.create_empty(32, 32, false, Image.FORMAT_RGF); for i in 1024: ix.set_pixel(i % 32, i / 32, Color(j.off[i], j.cnt[i], 0))
	ResourceSaver.save(ix, O + "ftree_ix.res", ResourceSaver.FLAG_COMPRESS); map("veg.bin", 4096, Image.FORMAT_RGBA8, -1, 0, "veg.res", false)
## raw copies of the models, for the shadow baker
func sil() -> void:
	for n in ["land/spruce_0", "land/spruceb_0", "props/linden_0", "props/acer_0", "props/treeC_0", "land/cypress_0", "props/palm_0", "props/pine_0", "land/boulder_1", "land/nboulder02_1", "land/nboulder04_1", "land/nboulder05_1", "land/rockmossseta_1", "land/rockmosssetb_1", "land/rockmosssetc_1", "land/rock07_1", "land/deadtreetrunk_1", "land/treestump_1", "land/shrub02a_0", "land/shrub02b_0"]:
		var a: Array = load("res://world/%s.res" % n).surface_get_arrays(0); var f := FileAccess.open("/tmp/sil_%s.bin" % n.get_file(), FileAccess.WRITE); f.store_32(a[Mesh.ARRAY_VERTEX].size()); f.store_32(a[Mesh.ARRAY_INDEX].size()); f.store_buffer(a[Mesh.ARRAY_VERTEX].to_byte_array()); f.store_buffer(a[Mesh.ARRAY_TEX_UV].to_byte_array()); f.store_buffer(a[Mesh.ARRAY_COLOR].to_byte_array()); f.store_buffer(a[Mesh.ARRAY_INDEX].to_byte_array()); f.close()
## sun over the relief and shade of the woods, 2 m; fine shade tiles beside the roads
func shade() -> void:
	for t in ["day", "golden", "dusk", "overcast", "night"]:
		map("sunw_%s.bin" % t, 4096, Image.FORMAT_RG8, Image.COMPRESS_S3TC, Image.USED_CHANNELS_RG, "sun_%s.res" % t, false)
		if t == "overcast": continue
		var b := FileAccess.get_file_as_bytes(S + "tiles_%s.bin" % t); var rows := b.decode_u32(0); var ix := Image.create_from_data(265, 265, false, Image.FORMAT_RG8, b.slice(4, 4 + 265 * 265 * 2)); var im := Image.create_from_data(8192, rows * 128, false, Image.FORMAT_R8, b.slice(4 + 265 * 265 * 2)); im.compress_from_channels(Image.COMPRESS_S3TC, Image.USED_CHANNELS_R)
		var r := Resource.new(); r.set_meta("ix", ix); r.set_meta("im", im); r.set_meta("rows", rows); ResourceSaver.save(r, O + "shade_%s.res" % t, ResourceSaver.FLAG_COMPRESS); print("shade ", t, " ", rows, " fmt ", im.get_format(), " ", im.get_data().size() / 1048576.0)
func built() -> void:
	var J: Array = JSON.parse_string(FileAccess.get_file_as_string(S + "struct.json")).mesh; var f := FileAccess.open(S + "struct.bin", FileAccess.READ); var root := Node3D.new(); root.name = "Built"
	for g in ["near", "mid", "far"]: var n := Node3D.new(); n.name = g; root.add_child(n)
	for e in J:
		f.seek(int(e.off)); var nv := int(e.nv); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_NORMAL] = f.get_buffer(nv * 12).to_vector3_array(); a[Mesh.ARRAY_TEX_UV] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(nv * 8).to_vector2_array(); a[Mesh.ARRAY_COLOR] = f.get_buffer(nv * 16).to_color_array(); a[Mesh.ARRAY_INDEX] = f.get_buffer(int(e.ni) * 4).to_int32_array()
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		if e.has("o"): var mi := MeshInstance3D.new(); mi.mesh = m; mi.position = Vector3(e.o[0], e.o[1], e.o[2]); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.get_node(String(e.g)).add_child(mi)
		else: ResourceSaver.save(m, O + "b_" + String(e.n) + ".res", ResourceSaver.FLAG_COMPRESS)
	own(root, root); var ps := PackedScene.new(); ps.pack(root); ResourceSaver.save(ps, O + "built.scn", ResourceSaver.FLAG_COMPRESS); print("built.scn")
