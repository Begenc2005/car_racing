extends SceneTree
const KEEP := {"vulcan": [0.775, 1.035, 1.20, -0.42, -0.10]}      # mirrors that stand so close to the window that they look like part of the shell
# cockpits: packed parts -> scene, and the outside of the car as the driver sees it (no windows, nothing inside)
const S := "res://build_src/cab/"; const O := "res://assets/cars/cab/"
func own(n: Node, r: Node) -> void:
	for c in n.get_children(): c.owner = r; own(c, r)
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(O)); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/cab"))
	var w := OS.get_cmdline_user_args()
	if "tex" in w: tex()
	for id in w:
		if id != "tex": cab(id)
	quit()
func tex() -> void:
	for suf in ["a", "n"]:
		var L: Array[Image] = []
		for i in 9: var im := Image.load_from_file(ProjectSettings.globalize_path(S + "tex/k%02d_%s.png" % [i, suf])); im.convert(Image.FORMAT_RGBA8); im.resize(1024, 1024, Image.INTERPOLATE_LANCZOS); im.generate_mipmaps(suf == "n"); im.compress_from_channels(Image.COMPRESS_BPTC, Image.USED_CHANNELS_RGBA); L.append(im)
		var f := FileAccess.open_compressed(O + "k_%s.blk" % suf, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_32(9); f.store_32(1024); f.store_32(L[0].get_format())
		for im in L: f.store_32(im.get_data().size()); f.store_buffer(im.get_data())
		f.close(); print("cab tex ", suf)
func cab(id: String) -> void:
	var f := FileAccess.open(S + id + ".bin", FileAccess.READ); var h: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8()); var base := f.get_position(); var root := Node3D.new(); root.name = "Cab"; var tr := 0
	for p in h.parts:
		f.seek(base + int(p.off)); var nv := int(p.nv); var v := f.get_buffer(nv * 15 * 4).to_float32_array(); var ix := f.get_buffer(int(p.ni) * 4).to_int32_array(); ix.reverse(); var P := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var K := PackedColorArray(); var C := PackedByteArray(); P.resize(nv); N.resize(nv); U.resize(nv); K.resize(nv); C.resize(nv * 4)
		for i in nv:
			var o := i * 15; P[i] = Vector3(v[o], v[o + 1], v[o + 2]); N[i] = Vector3(v[o + 3], v[o + 4], v[o + 5]); U[i] = Vector2(v[o + 6], v[o + 7]); K[i] = Color(sqrt(v[o + 8]), sqrt(v[o + 9]), sqrt(v[o + 10]), v[o + 14]); C[i * 4] = int(v[o + 11]); C[i * 4 + 1] = clampi(int(v[o + 12] * 255.0), 0, 255); C[i * 4 + 2] = clampi(int(v[o + 13] * 255.0), 0, 255)
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_COLOR] = K; a[Mesh.ARRAY_CUSTOM0] = C; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if p.name != "glass" else 0)); tr += ix.size() / 3
		var mi := MeshInstance3D.new(); mi.name = p.name; mi.mesh = m; root.add_child(mi); var R: Array = p.R; mi.transform = Transform3D(Basis(Vector3(R[0], R[3], R[6]), Vector3(R[1], R[4], R[7]), Vector3(R[2], R[5], R[8])), Vector3(p.c[0], p.c[1], p.c[2]))
	# the outside
	var nz := int(h.nz); var nt := int(h.nth); var q := FileAccess.get_file_as_bytes(S + id + "_r.bin").to_float32_array(); var src: Node = (load("res://assets/cars/hero/%s.glb" % CarVisual.body_of(id)) as PackedScene).instantiate(); var ext := ArrayMesh.new(); var kept := 0; var lost := 0; var z0: float = h.z0; var ax: float = h.ax; var belt: float = h.belt
	var st: Array = [src]
	if h.open: st.clear()
	while not st.is_empty():
		var n: Node = st.pop_back(); st.append_array(n.get_children())
		if not n is MeshInstance3D or not String(n.name).split("_0")[0].split(".")[0] in ["body", "bodyglass"]: continue
		for s in n.mesh.get_surface_count():
			var mt: Material = n.mesh.surface_get_material(s); var nm := (mt.resource_name if mt else "").split(".")[0]; var gl := nm.begins_with("glass"); var a: Array = n.mesh.surface_get_arrays(s); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var J := PackedInt32Array()
			if "interior" in nm or nm in ["dash", "console"]: lost += I.size() / 3; continue
			for i in range(0, I.size(), 3):
				var c := (V[I[i]] + V[I[i + 1]] + V[I[i + 2]]) / 3.0; var zi := int((c.z - z0) / 0.01); var drop := false
				if zi >= 0 and zi < nz:
					var an := rad_to_deg(atan2(c.y - ax, c.x)); if an < -90.0: an += 360.0
					var ti := int((an - float(h.a0)) / float(h.da)); var rho := Vector2(c.x, c.y - ax).length()
					if ti >= 0 and ti < nt: var r := q[zi * nt + ti]; var k := q[nz * nt + zi * nt + ti]; drop = (gl and c.y > belt - 0.22 and rho > r - 0.12) or (rho < r - (0.016 if c.y > belt else 0.045) and c.z > float(h.zb) - 0.02) or (k > 0.5 and rho > r - 0.05 and rho < r + 0.07)
					elif absf(c.x) < 0.7 and c.z > float(h.zb) + 0.1: drop = true
				if not drop and not gl and not nm in ["paint", "paint2"] and c.z > float(h.zb) - 0.14 and c.z < float(h.zb) + 0.45 and absf(c.x) < 0.62 and c.y > float(h.yb) - 0.035: drop = true      # its painted-on wipers
				if drop and KEEP.has(id): var kb: Array = KEEP[id]; if absf(c.x) > kb[0] and c.y > kb[1] and c.y < kb[2] and c.z > kb[3] and c.z < kb[4]: drop = false
				if drop: lost += 1
				else: J.append_array([I[i], I[i + 1], I[i + 2]]); kept += 1
			if J.is_empty(): continue
			# only what is still used
			var mp := {}; var K := PackedInt32Array(); var b := []; b.resize(Mesh.ARRAY_MAX); for i in J: if not mp.has(i): mp[i] = mp.size()
			for i in J: K.append(mp[i])
			var ks: Array = mp.keys()
			for t in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
				if a[t] == null or a[t].size() == 0: continue
				var d = a[t].duplicate(); d.resize(ks.size()); for i in ks.size(): d[i] = a[t][ks[i]]
				b[t] = d
			if a[Mesh.ARRAY_TANGENT] != null and a[Mesh.ARRAY_TANGENT].size(): var d := PackedFloat32Array(); d.resize(ks.size() * 4); for i in ks.size(): for e in 4: d[i * 4 + e] = a[Mesh.ARRAY_TANGENT][ks[i] * 4 + e]
			if a[Mesh.ARRAY_TANGENT] != null and a[Mesh.ARRAY_TANGENT].size(): var d2 := PackedFloat32Array(); d2.resize(ks.size() * 4); for i in ks.size(): for e in 4: d2[i * 4 + e] = a[Mesh.ARRAY_TANGENT][ks[i] * 4 + e]; b[Mesh.ARRAY_TANGENT] = d2
			b[Mesh.ARRAY_INDEX] = K; ext.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); var sm := StandardMaterial3D.new(); sm.resource_name = mt.resource_name if mt else ""; ext.surface_set_material(ext.get_surface_count() - 1, sm)
	src.free()
	if not h.open: var e := MeshInstance3D.new(); e.name = "ext"; e.mesh = ext; root.add_child(e)
	own(root, root); var ps := PackedScene.new(); ps.pack(root); ResourceSaver.save(ps, O + id + ".scn", ResourceSaver.FLAG_COMPRESS); root.free(); h.erase("parts"); var jf := FileAccess.open("res://data/cab/%s.json" % id, FileAccess.WRITE); jf.store_string(JSON.stringify(h)); jf.close(); print("cab ", id, " tris ", tr, " outside ", kept, " of ", kept + lost)
