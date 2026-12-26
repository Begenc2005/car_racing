class_name Grass
extends MultiMeshInstance3D
## Dense 3D grass that follows the camera across the hills and verges. Placement is fully on the GPU.
var mat: ShaderMaterial; var tile := 90.0
static func blade_mesh(n: int, rad := 0.22, h0 := 0.16, h1 := 0.40, w0 := 0.009, seg := 3) -> ArrayMesh:
	var P := PackedVector3Array(); var U := PackedVector2Array(); var N := PackedVector3Array(); var I := PackedInt32Array(); var r := RandomNumberGenerator.new(); r.seed = 5
	for k in n:
		var a := r.randf() * TAU; var c := Vector3(r.randf_range(-rad, rad), 0, r.randf_range(-rad, rad)); var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-d.z, 0, d.x); var h := r.randf_range(h0, h1); var w := r.randf_range(w0, w0 * 1.8); var ben := r.randf_range(0.12, 0.50) * h1; var b := P.size()
		for j in seg:
			var f := j / float(seg); var q := c + d * ben * f * f + Vector3.UP * h * f; var ww := w * (1.0 - f * 0.55); P.append(q - s * ww); P.append(q + s * ww); U.append(Vector2(0, f)); U.append(Vector2(1, f)); N.append(Vector3.UP); N.append(Vector3.UP)
		P.append(c + d * ben + Vector3.UP * h); U.append(Vector2(0.5, 1)); N.append(Vector3.UP); 
		for j in seg - 1: var e := b + j * 2; I.append_array([e, e + 1, e + 3, e, e + 3, e + 2])
		I.append_array([b + seg * 2 - 2, b + seg * 2 - 1, b + seg * 2])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = P; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); return m
func setup(count: int, size: float) -> void:
	tile = size; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = blade_mesh(9) if count > 12000 else blade_mesh(10, 0.30, 0.13, 0.30, 0.014, 2); mm.instance_count = count; var n := int(ceil(sqrt(count))); var st := size / n; var r := RandomNumberGenerator.new(); r.seed = 9
	for i in count: mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.35)), Vector3((i % n + r.randf()) * st - size * 0.5, 0, (i / n + r.randf()) * st - size * 0.5)))
	multimesh = mm; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; custom_aabb = AABB(Vector3(-3000, -100, -3000), Vector3(6000, 600, 6000)); layers = 4
	if mat == null:
		mat = ShaderMaterial.new(); mat.shader = load("res://shaders/grass.gdshader"); mat.set_shader_parameter("hmap", ImageTexture.create_from_image(load("res://world/grass_h.res"))); mat.set_shader_parameter("hcity", ImageTexture.create_from_image(load("res://world/grass_c.res"))); mat.set_shader_parameter("noise_tex", load("res://assets/tex/noise.png")); mat.set_shader_parameter("groundmap", load("res://assets/tex/groundmap.png"))
	material_override = mat; mat.set_shader_parameter("tile", size); mat.set_shader_parameter("fade0", size * 0.30)
func _process(_d: float) -> void:
	var c := get_viewport().get_camera_3d(); if c and mat and visible: mat.set_shader_parameter("cam", c.global_position - c.global_basis.z * tile * 0.22)
