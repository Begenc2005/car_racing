class_name Rain
extends CanvasLayer
## Rain seen from the moving camera, plus drops on the lens. Drawn after motion blur, so streaks stay crisp.
var cam: Camera3D; var emitting := false; var amount := 1.0; var lens := 1.0; var vel := Vector3.ZERO; var pp := Vector3.ZERO; var mat := ShaderMaterial.new(); var trav := 0.0; var k := 0.0; var inside := false
func _init() -> void:
	layer = -1; var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; mat.shader = load("res://shaders/ui_rain.gdshader"); r.material = mat; add_child(r); visible = false
func _process(dt: float) -> void:
	if cam == null or not visible: k = 0.0; return
	var p := cam.global_position; if dt > 0.0: vel = vel.lerp((p - pp) / dt, 1.0 - exp(-dt * 8.0)) if p.distance_to(pp) < 20.0 else Vector3.ZERO
	pp = p; k = move_toward(k, 1.0, dt * 2.5); var rel := Vector3(1.1, -9.0, 0.5) - vel * 0.8; var sp := rel.length(); trav = fposmod(trav + sp * dt, 640.0 * 5.0)
	var ax := cam.global_basis.orthonormalized().inverse() * (rel / sp); var vs := cam.get_viewport().get_visible_rect().size; var ty := tan(deg_to_rad(cam.fov) * 0.5)
	mat.set_shader_parameter("ax", ax); mat.set_shader_parameter("len", clampf(sp * 0.021, 0.2, 1.1)); mat.set_shader_parameter("trav", trav); mat.set_shader_parameter("tanf", Vector2(ty * vs.x / vs.y, ty)); mat.set_shader_parameter("rain", 0.0 if inside else k * amount); mat.set_shader_parameter("lens", 0.0 if inside else lens * k * smoothstep(0.1, 0.6, amount))
