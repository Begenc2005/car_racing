class_name Fronts
extends Node3D
## Places the town house fronts and streams their texture layers at the size the quality level asks for.
const TINT := [Color(1.0, 0.97, 0.90), Color(1.05, 0.98, 0.86), Color(0.98, 0.95, 0.90), Color(1.06, 0.95, 0.82), Color(0.93, 0.93, 0.93), Color(1.04, 1.0, 0.94), Color(1.03, 0.90, 0.80), Color(0.90, 0.94, 0.98)]
const LA := 42
var near := ShaderMaterial.new(); var far := ShaderMaterial.new(); var lod: Array = [[], [], [], [], []]; var skip := -1; var kinds := 0
func build(offs: Array) -> void:
	near.shader = load("res://shaders/front.gdshader"); far.shader = load("res://shaders/front_far.gdshader"); for q in [near, far]: q.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png"))
	var src: Node = load("res://world/fronts.scn").instantiate(); var mesh := {}
	for c: MeshInstance3D in src.get_children(): mesh[String(c.name)] = c.mesh; kinds = maxi(kinds, int(String(c.name).left(2)) + 1)
	src.free(); var F: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/fronts.json")); var M: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/fronts_meta.json"))
	for i in F.size():
		var e: Array = F[i]; var k := int(e[0]); var m: Dictionary = M[k]; var s := Vector3(e[4], 0, e[5]); var n := s.cross(Vector3.UP); var x := Transform3D(Basis(s * float(e[6]), Vector3.UP * (float(e[11]) if e.size() > 11 else 1.0), n), Vector3(e[1], e[2], e[3])); var t: Color = TINT[int(e[10])]; t.a = 0.30 + 0.3 * fposmod(float(e[9]) * 7.7, 1.0)
		for l in 5:
			var mi := MeshInstance3D.new(); mi.mesh = mesh["%02d_%d" % [k, l]]; mi.material_override = near if l < 2 else far; mi.transform = x; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.set_meta("sun", l == 2)
			mi.set_instance_shader_parameter("gi_off", int(offs[i])); mi.set_instance_shader_parameter("kind", k); mi.set_instance_shader_parameter("mit", Vector4(e[7], e[8], m.w, e[9])); mi.set_instance_shader_parameter("grd", Vector4(m.g[0], m.g[1], m.H, e[6])); mi.set_instance_shader_parameter("tint", t)
			add_child(mi); lod[l].append(mi)
func _arr(files: Array, n: int, w: int, fmt: int, drop: int) -> Texture2DArray:
	var L: Array[Image] = []; var sz := 0; var a := w
	while a >= 1: sz += maxi((a + 3) / 4, 1) ** 2 * 16; a >>= 1
	var cut := 0; a = w
	for i in drop: cut += ((a + 3) / 4) ** 2 * 16; a >>= 1
	for nm in files:
		var f := FileAccess.open_compressed("res://world/fronts_%s.blk" % nm, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		for i in n / files.size(): var b := f.get_buffer(sz); L.append(Image.create_from_data(a, a, true, fmt, b.slice(cut) if cut > 0 else b))
	var t := Texture2DArray.new(); t.create_from_images(L); return t
func textures(drop: int) -> void:
	if drop == skip: return
	skip = drop
	near.set_shader_parameter("alb", _arr(["a0", "a1"], LA, 1024, Image.FORMAT_DXT5, drop)); near.set_shader_parameter("nrm", _arr(["n"], LA, 512, Image.FORMAT_RGTC_RG, drop)); far.set_shader_parameter("b0", _arr(["b0"], kinds, 1024, Image.FORMAT_DXT5, drop)); var b1 := _arr(["b1"], kinds, 1024, Image.FORMAT_DXT5, drop); far.set_shader_parameter("b1", b1); near.set_shader_parameter("b1", b1)
## distance bands for the four levels of detail
func ranges(d: Array, cast := false) -> void:
	var a := 0.0
	for l in 5:
		var b: float = d[l]
		for mi: MeshInstance3D in lod[l]: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast and l > 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = b > a; mi.visibility_range_begin = a if b > a else 0.0; mi.visibility_range_end = b if b > a else 0.0
		a = maxf(a, b)
