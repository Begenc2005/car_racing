class_name Screens
extends Node3D
## Big LED screens on the towers and blade signs over the pavements; hands the three nearest to the shaders so that they light the street and show in wet asphalt.
var L: Array = []; var mat := ShaderMaterial.new(); var bright := 0.0; var _t := 0.0; var _n := 0; var tex: Texture2D; var avg := {}
func setup() -> void:
	mat.shader = load("res://shaders/screen.gdshader"); tex = load("res://assets/tex/screens.png"); RenderingServer.global_shader_parameter_set("scr_tex", tex.get_rid())
	avg = JSON.parse_string(FileAccess.get_file_as_string("res://data/screens_avg.json")); var D: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/screens.json")); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_custom_format(0, SurfaceTool.CUSTOM_RG_FLOAT)
	for i in D.size():
		var e: Array = D[i]; var c := Vector3(e[0], e[1], e[2]); var n := Vector3(e[3], 0, e[4]).normalized(); var w: float = e[5]; var h: float = e[6]; var blade := int(e[7]) == 1; var tall := h > w; var s := fmod(i * 0.381966 + 0.07, 0.98) + (2.0 if tall else 0.0) + (4.0 if blade else 0.0)
		L.append([c, n, w, h, s]); var r := Vector3.UP.cross(n)
		_face(st, c, r, n, w, h, s, true)
		if blade: _face(st, c - n * 0.34, -r, -n, w, h, s, true)
		# the cabinet around it
		var o := c - n * (0.17 if blade else 0.20); var d := 0.16 if blade else 0.18; var a := w * 0.5 + 0.14; var b := h * 0.5 + 0.14
		for q in [[r, n, a, d, b], [-r, -n, a, d, b], [n, -r, d, a, b], [-n, r, d, a, b]]: _quad(st, o + q[1] * q[3], q[0], Vector3.UP, q[1], q[2], q[4])
		_quad(st, o + Vector3.UP * b, r, -n, Vector3.UP, a, d); _quad(st, o - Vector3.UP * b, r, n, Vector3.DOWN, a, d)
		if blade: for y in [-0.32, 0.32]: for q in [[n, r, Vector3.UP], [-n, r, Vector3.UP]]: for sd in [-1.0, 1.0]: _quad(st, o + Vector3.UP * h * y + r * sd * (a + 0.35) + q[0] * 0.07, Vector3.UP.cross(q[0]), Vector3.UP, q[0], 0.36, 0.09)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.name = "screens"; add_child(mi)
func _face(st: SurfaceTool, c: Vector3, r: Vector3, n: Vector3, w: float, h: float, s: float, _on: bool) -> void:
	for q in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]: st.set_normal(n); st.set_uv(Vector2(q[0] * 0.5 + 0.5, 0.5 - q[1] * 0.5)); st.set_uv2(Vector2(s, 1.0)); st.set_custom(0, Color(w * 0.5, h * 0.5, 0, 0)); st.add_vertex(c + n * 0.012 + r * w * 0.5 * q[0] + Vector3.UP * h * 0.5 * q[1])
func _quad(st: SurfaceTool, c: Vector3, r: Vector3, u: Vector3, n: Vector3, a: float, b: float) -> void:
	for q in [[-1, -1], [-1, 1], [1, 1], [-1, -1], [1, 1], [1, -1]]: st.set_normal(n); st.set_uv(Vector2.ZERO); st.set_uv2(Vector2.ZERO); st.set_custom(0, Color(0, 0, 0, 0)); st.add_vertex(c + r * a * q[0] + u * b * q[1])
func set_time(t: String, wet: bool) -> void:
	var g: float = {"day": 1.15, "golden": 1.25, "overcast": 1.35, "dusk": 1.7, "night": 2.0}[t]; mat.set_shader_parameter("gain", g); bright = {"day": 0.0, "golden": 0.0, "overcast": 0.9 if wet else 0.0, "dusk": 1.5, "night": 2.0}[t]; _n = 0
func tick(p: Vector3, dt: float) -> void:
	_t = fmod(_t + dt, 7.0 * 720.0); var rs := RenderingServer; rs.global_shader_parameter_set("scr_clock", _t); _n -= 1
	if _n > 0: return
	_n = 3
	if bright <= 0.0: rs.global_shader_parameter_set("scr_w", Vector4.ZERO); return
	var B: Array = []
	for e in L: B.append([(e[0] as Vector3).distance_to(p), e])
	B.sort_custom(func(a, b): return a[0] < b[0]); var last: float = minf(B[3][0], 230.0) if B.size() > 3 else 230.0; var w := [0.0, 0.0, 0.0]
	for i in 3:
		var e: Array = B[i][1]; var c: Vector3 = e[0]; w[i] = smoothstep(0.0, 0.30, 1.0 - B[i][0] / last); rs.global_shader_parameter_set("scr_a%d" % i, Vector4(c.x, c.y, c.z, e[4])); rs.global_shader_parameter_set("scr_b%d" % i, Vector4(e[1].x, e[1].z, e[2] * 0.5, e[3] * 0.5))
		var m: Vector3 = _mean(e[4]) * float(w[i]) * bright; rs.global_shader_parameter_set("scr_c%d" % i, m)
	rs.global_shader_parameter_set("scr_w", Vector4(w[0], w[1], w[2], bright))
## mean colour of the picture that the shader shows for this seed right now (same sums as scr_now)
func _mean(s: float) -> Vector3:
	var tall := fposmod(floorf(s * 0.5), 2.0) > 0.5; var A: Array = avg.tall if tall else avg.wide; var n := float(A.size()); var sd := s - floorf(s); var t := _t / 7.0 + sd * 9.0; var stp := 5.0 if tall else 4.0; var k := floorf(t) * stp + floorf(sd * n)
	var a: Array = A[int(fposmod(k, n))]; var b: Array = A[int(fposmod(k - stp, n))]; return Vector3(b[0], b[1], b[2]).lerp(Vector3(a[0], a[1], a[2]), clampf((t - floorf(t)) * 10.0, 0.0, 1.0))
