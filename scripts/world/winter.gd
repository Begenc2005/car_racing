class_name Winter
extends Node3D
## The Highlands under snow: pressed snow and bare ice on the roads, flakes in the air, a low white light.
var main; var world: Land; var fl: GPUParticles3D; var mt: ShaderMaterial; var t := 0.0; var fall := 1.0; var nz := FastNoiseLite.new(); var pv := Vector3.ZERO; var vel := Vector3.ZERO
static func can(w: World) -> bool: return w is Land and Land.KEY == "land"
func setup(m, _c: Dictionary) -> Winter:
	main = m; world = m.world; process_mode = Node.PROCESS_MODE_PAUSABLE; Tyre.cold = 1.0; nz.frequency = 0.02; world.season(1.0); RenderingServer.global_shader_parameter_set("winter", Vector4(1, 1, 1, 1))
	fl = GPUParticles3D.new(); fl.amount = [500, 1100, 2200, 4200][int(Game.g("detail"))]; fl.lifetime = 5.0; fl.preprocess = 5.0; fl.local_coords = false; fl.fixed_fps = 0; fl.interpolate = false; fl.visibility_aabb = AABB(Vector3(-50, -25, -50), Vector3(100, 60, 100)); fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(22, 9, 22); pm.gravity = Vector3.ZERO; pm.direction = Vector3(0.25, -1, 0.1); pm.spread = 14.0; pm.initial_velocity_min = 1.1; pm.initial_velocity_max = 2.2; pm.turbulence_enabled = true; pm.turbulence_noise_strength = 0.7; pm.turbulence_noise_scale = 3.0; pm.scale_min = 0.5; pm.scale_max = 1.4; fl.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.030, 0.030); mt = ShaderMaterial.new(); mt.shader = load("res://shaders/flake.gdshader"); q.material = mt; fl.draw_pass_1 = q; add_child(fl); return self
func _exit_tree() -> void: stop()
func stop() -> void:
	Tyre.cold = 0.0; RenderingServer.global_shader_parameter_set("winter", Vector4.ZERO); if is_instance_valid(world): world.season(0.0)
func _process(dt: float) -> void:
	var c := get_viewport().get_camera_3d(); if c == null: return
	t += dt; var p := c.global_position; if dt > 0.0: var v := (p - pv) / dt; vel = vel.lerp(v if v.length() < 140.0 else Vector3.ZERO, 1.0 - exp(-dt * 8.0))
	pv = p; fall = clampf(0.55 + 0.9 * nz.get_noise_1d(t), 0.08, 1.0); fl.amount_ratio = fall; fl.global_position = p + vel * 1.3 + Vector3.UP * 4.0; mt.set_shader_parameter("vel", vel); mt.set_shader_parameter("lit", lerpf(1.0, 0.10, float(SkyEnv.P[world.env.cur].night)))
