class_name LampGlow
extends MeshInstance3D
## Halos, wet-road streaks and the light pool of one car (see lamp_glow.gdshader).
static var _me: ArrayMesh; static var _ma: ShaderMaterial; var f := Vector4.ZERO; var r := Vector4.ZERO
static func make(parent: Node3D, front: Vector3, rear: Vector3, layer := 4) -> LampGlow:
	if _me == null:
		var V := PackedVector3Array(); var U := PackedVector2Array(); var T := PackedVector2Array(); var I := PackedInt32Array()
		for k in 9:
			var o := V.size()
			for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: V.append(Vector3(c.x - 0.5, 0.5, c.y - 0.5)); U.append(c); T.append(Vector2(k, 0))
			I.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = T; A[Mesh.ARRAY_INDEX] = I; _me = ArrayMesh.new(); _me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); _me.custom_aabb = AABB(Vector3(-6, -1, -18), Vector3(12, 4, 36))
		_ma = ShaderMaterial.new(); _ma.shader = load("res://shaders/lamp_glow.gdshader"); _ma.set_shader_parameter("pool_tex", load("res://assets/fx/pool.png")); _ma.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png")); _ma.render_priority = 2
	var g := LampGlow.new(); g.mesh = _me; g.material_override = _ma; g.layers = layer; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 420.0; g.f = Vector4(front.x, front.y, front.z, -1.0); g.r = Vector4(rear.x, rear.y, rear.z, -1.0); g.visible = false; parent.add_child(g); return g
var g0 := 1.0
func power(head: float, tail: float, ground := 1.0) -> void:
	if ground != g0: g0 = ground; set_instance_shader_parameter("gnd", ground)
	visible = head > 0.01 or tail > 0.01
	if absf(head - f.w) > 0.02: f.w = head; set_instance_shader_parameter("lf", f)
	if absf(tail - r.w) > 0.02: r.w = tail; set_instance_shader_parameter("lr", r)
static func dark(night: float, wet: float) -> float: return maxf(smoothstep(0.1, 0.6, night), 0.45 * wet)
