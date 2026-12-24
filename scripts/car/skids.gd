class_name Skids
extends MultiMeshInstance3D
## Ring buffer of tyre marks shared by every car.
const N := 1600
var idx := 0; var last := {}
func _ready() -> void:
	var q := PlaneMesh.new(); q.size = Vector2(1, 1); multimesh = MultiMesh.new(); multimesh.transform_format = MultiMesh.TRANSFORM_3D; multimesh.use_custom_data = true; multimesh.mesh = q; multimesh.instance_count = N
	for i in N: multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -100, 0)))
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/skid.gdshader"); m.render_priority = 2; material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(-1500, -50, -1500), Vector3(3000, 300, 3000)); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
func mark(key: int, p: Vector3, n: Vector3, w: float, s: float) -> void:
	if s < 0.05: last.erase(key); return
	if not last.has(key): last[key] = p; return
	var a: Vector3 = last[key]; var d := p - a; var l := d.length()
	if l > 6.0: last[key] = p; return
	if l < 0.45: return
	var z := d / l; var x := n.cross(z).normalized(); multimesh.set_instance_transform(idx, Transform3D(Basis(x * w, n, z * (l + 0.30)), (a + p) * 0.5 + n * 0.012)); multimesh.set_instance_custom_data(idx, Color(clampf(s, 0, 1), 0.30 / (l + 0.30), 0, 0)); idx = (idx + 1) % N; last[key] = p
func clear() -> void:
	for i in N: multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3(0, -100, 0)))
	last.clear()
