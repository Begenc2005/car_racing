class_name Rain
extends GPUParticles3D
## Rain streaks around the camera.
var cam: Camera3D; var vel := Vector3.ZERO; var pp := Vector3.ZERO
func _init() -> void:
	amount = 2600; lifetime = 0.62; local_coords = false; visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80)); cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; draw_order = GPUParticles3D.DRAW_ORDER_INDEX; transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY; fixed_fps = 0; interpolate = false
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(13, 5, 13); m.direction = Vector3(0.12, -1, 0.05); m.spread = 2.0; m.initial_velocity_min = 15.0; m.initial_velocity_max = 20.0; m.gravity = Vector3(0, -6, 0); process_material = m
	var q := QuadMesh.new(); q.size = Vector2(0.0055, 0.42); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.albedo_color = Color(0.75, 0.80, 0.88, 0.26); s.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; s.cull_mode = BaseMaterial3D.CULL_DISABLED; s.billboard_keep_scale = true; s.disable_receive_shadows = true; s.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; s.distance_fade_min_distance = 1.2; s.distance_fade_max_distance = 5.0; q.material = s; draw_pass_1 = q
func _process(dt: float) -> void:
	if cam == null or not emitting: return
	var p := cam.global_position; if dt > 0.0: vel = vel.lerp((p - pp) / dt, 0.2) if p.distance_to(pp) < 20.0 else Vector3.ZERO
	pp = p; global_position = p + vel * 0.42 - cam.global_basis.z * 5.0 + Vector3.UP * 5.0
