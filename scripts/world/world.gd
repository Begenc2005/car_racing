class_name World
extends Node3D
## Owns the city, sky, props, static colliders and the player-following reflection probe.
signal loading(p: float)
var city: Node3D; var props: Props; var env: SkyEnv; var water: MeshInstance3D; var traffic: Traffic; var probe: ReflectionProbe; var follow: Node3D; var ready_ok := false
var lamps: LampLights; var grass: Grass; var kn := {}; var _pp := Vector3(1e9, 0, 0); var q := {}; var rain_fx: GPUParticles3D; var parked_body := {}
func load_all() -> void:
	ResourceLoader.load_threaded_request("res://world/city.scn")
	for r in ["arch_alb", "arch_nrm", "arch_orm", "fac_alb", "fac_nrm", "fac_orm", "fac_emi", "rooms"]: ResourceLoader.load_threaded_request("res://world/%s.res" % r)
	var pr := []
	while ResourceLoader.load_threaded_get_status("res://world/city.scn", pr) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: loading.emit(pr[0] * 0.45 if pr.size() else 0.0); await get_tree().process_frame
	city = ResourceLoader.load_threaded_get("res://world/city.scn").instantiate()
	for r in ["arch_alb", "arch_nrm", "arch_orm", "fac_alb", "fac_nrm", "fac_orm", "fac_emi", "rooms"]:
		while ResourceLoader.load_threaded_get_status("res://world/%s.res" % r) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
		ResourceLoader.load_threaded_get("res://world/%s.res" % r)
	loading.emit(0.55); await get_tree().process_frame
	WorldMats.apply_city(city); add_child(city); loading.emit(0.68); await get_tree().process_frame
	water = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(9000, 9000); water.mesh = pm; water.material_override = WorldMats.m.water; water.position.y = 0.3; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(water)
	props = Props.new(); add_child(props); props.build(city); loading.emit(0.85); await get_tree().process_frame
	_colliders(); loading.emit(0.92); await get_tree().process_frame
	env = SkyEnv.new(); add_child(env); traffic = Traffic.new(); add_child(traffic)
	probe = ReflectionProbe.new(); probe.size = Vector3(70, 40, 70); probe.max_distance = 260.0; probe.update_mode = ReflectionProbe.UPDATE_ONCE; probe.blend_distance = 12.0; probe.origin_offset = Vector3(0, 1.0, 0); probe.enable_shadows = false; probe.cull_mask = 1; probe.mesh_lod_threshold = 6.0; add_child(probe); probe.visible = false
	lamps = LampLights.new(); add_child(lamps); grass = Grass.new(); add_child(grass); grass.visible = false
	ready_ok = true; loading.emit(1.0)

const POLE := {"lamp1": 0.13, "lamp2": 0.17, "lamp3": 0.12, "tl_arm": 0.17, "tl_pole": 0.1, "treeA": 0.24, "treeB": 0.24, "treeC": 0.3, "palm": 0.27, "pine": 0.3}
const KNOCK := {"bench": 60.0, "hydrant": 45.0, "ubox1": 90.0, "ubox2": 120.0, "bin": 14.0, "planter": 50.0, "cafe": 25.0}
var _rids: Array[RID] = []
func _colliders() -> void:
	var ps := PhysicsServer3D
	var b := ps.body_create(); ps.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC); ps.body_set_space(b, get_world_3d().space); ps.body_set_collision_layer(b, 2); ps.body_set_collision_mask(b, 0); _rids.append(b)
	for t in POLE:
		var s := ps.cylinder_shape_create(); ps.shape_set_data(s, {"radius": POLE[t], "height": 5.0}); _rids.append(s)
		for i in props.data.inst.get(t, []): ps.body_add_shape(b, s, Transform3D(Basis(), Vector3(i[0], i[1] + 2.4, i[2])))
	for i in props.parked.size():
		var mi: MeshInstance3D = props.parked[i]; var k := Vector2i(floori(mi.position.x / 40.0), floori(mi.position.z / 40.0))
		if not parked_body.has(k): parked_body[k] = []
		parked_body[k].append(i)
	for t in KNOCK:
		for i in props.data.inst.get(t, []):
			var k := Vector2i(floori(i[0] / 12.0), floori(i[2] / 12.0))
			if not kn.has(k): kn[k] = []
			kn[k].append([t, Vector3(i[0], i[1], i[2]), float(i[3]), false])
func _exit_tree() -> void:
	for r in _rids: PhysicsServer3D.free_rid(r)
var pb_live := {}; var pb_pool: Array[RigidBody3D] = []
## parked cars near the action get real bodies, so they can be hit and thrown
func _parked_update(p: Vector3) -> void:
	var c := Vector2i(floori(p.x / 40.0), floori(p.z / 40.0)); var want := {}
	for x in range(-1, 2):
		for z in range(-1, 2):
			for i in parked_body.get(c + Vector2i(x, z), []): want[i] = true
	for i in pb_live.keys():
		if not want.has(i) and pb_live[i].freeze: pb_live[i].queue_free(); pb_live.erase(i)
	for i in want:
		if pb_live.has(i) or props.parked[i].has_meta("moved"): continue
		var mi: MeshInstance3D = props.parked[i]; var b := RigidBody3D.new(); b.freeze = true; b.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC; b.collision_layer = 8; b.collision_mask = 1 | 2 | 4 | 8; b.mass = 1350.0; b.set_meta("parked", mi)
		var ab := mi.mesh.get_aabb(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = ab.size * Vector3(0.92, 0.75, 0.98); cs.shape = bx; cs.position = Vector3(0, ab.size.y * 0.52, 0); b.add_child(cs); add_child(b); b.global_transform = mi.global_transform; pb_live[i] = b
func hit_parked(b: RigidBody3D, vel: Vector3) -> void:
	var mi: MeshInstance3D = b.get_meta("parked"); if not b.freeze: return
	b.freeze = false; mi.set_meta("moved", true); mi.reparent(b); b.linear_velocity = vel * 0.6 + Vector3.UP * minf(vel.length() * 0.07, 3.0); b.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-2, 2), randf_range(-1, 1)) * minf(vel.length() * 0.05, 1.5)
func _physics_process(_dt: float) -> void:
	if follow == null or not ready_ok: return
	_parked_update(follow.global_position)
	if probe.visible and follow.global_position.distance_squared_to(_pp) > float(q.get("probe_d", 24.0)) ** 2: _pp = follow.global_position; probe.global_position = _pp + Vector3.UP * 1.2
## returns knocked street furniture near a car
func knock(v: Vehicle) -> Array:
	var r := []; var p := v.global_position; var k := Vector2i(floori(p.x / 12.0), floori(p.z / 12.0))
	for x in range(-1, 2):
		for z in range(-1, 2):
			for e in kn.get(k + Vector2i(x, z), []):
				if e[3]: continue
				var l := v.global_transform.affine_inverse() * (e[1] as Vector3)
				if absf(l.x) < 1.35 and absf(l.z) < 2.7 and absf(l.y) < 1.5: e[3] = true; r.append(e)
	return r
func throw_prop(e: Array, vel: Vector3) -> void:
	var nm: String = e[0]; var pos: Vector3 = e[1]
	for c in props.get_children():
		if c is MultiMeshInstance3D and String(c.name).begins_with(nm + "_"):
			var mm: MultiMesh = c.multimesh
			for i in mm.instance_count:
				if mm.get_instance_transform(i).origin.distance_squared_to(pos) < 0.05: mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * 0.001), pos - Vector3.UP * 5)); _debris(mm.mesh, Transform3D(Basis(Vector3.UP, e[2]), pos), vel, KNOCK[nm]); return
func _debris(mesh: Mesh, x: Transform3D, vel: Vector3, m: float) -> void:
	var b := RigidBody3D.new(); b.mass = m; b.collision_layer = 0; b.collision_mask = 1 | 2; var ab := mesh.get_aabb(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = ab.size * 0.9; cs.shape = bx; cs.position = ab.get_center(); b.add_child(cs); var mi := MeshInstance3D.new(); mi.mesh = mesh; b.add_child(mi); add_child(b)
	b.global_transform = x.translated(Vector3.UP * 0.1); b.linear_velocity = vel * randf_range(0.7, 1.05) + Vector3.UP * randf_range(2.0, 5.5); b.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7)); get_tree().create_timer(6.0).timeout.connect(b.queue_free)
## light shafts and haze density for the current time of day
func _vfog() -> void:
	var e := env.env; if not e.volumetric_fog_enabled or env.cur == "": return
	var d: Array = {"day": [0.0010, Color(0.95, 0.97, 1.0), 0.55], "golden": [0.0042, Color(1.0, 0.93, 0.84), 0.72], "overcast": [0.0060, Color(0.95, 0.97, 1.0), 0.3], "dusk": [0.0055, Color(0.92, 0.90, 1.0), 0.6], "night": [0.0065, Color(0.90, 0.94, 1.0), 0.45]}[env.cur]
	e.volumetric_fog_density = d[0] * (1.7 if env.rain else 1.0); e.volumetric_fog_albedo = d[1]; e.volumetric_fog_anisotropy = d[2]; e.volumetric_fog_length = 190.0; e.volumetric_fog_detail_spread = 1.6; e.volumetric_fog_ambient_inject = 0.12; e.volumetric_fog_sky_affect = 0.0; e.volumetric_fog_gi_inject = 0.0; env.sun.light_volumetric_fog_energy = 1.6; e.volumetric_fog_temporal_reprojection_enabled = true
func lights_env() -> void:
	var n: float = SkyEnv.P[env.cur].night if env.cur != "" else 0.0; lamps.visible = n > 0.4; lamps.strength = n
func set_time(t: String, wet: bool) -> void: env.apply(t, wet); _vfog(); lights_env()
## ---- quality
func apply_quality(s: Dictionary) -> void:
	q = s; var e := env.env; var sun := env.sun
	var d: float = s.get("lod", 230.0)
	for g in ["arch", "glass"]:
		for n in city.get_node(g + "1").get_children(): n.visibility_range_begin = d
		for n in city.get_node(g + "0").get_children(): n.visibility_range_end = d
	for n in city.get_node("rail").get_children(): n.visibility_range_end = d
	for n in city.get_node("sign").get_children(): n.visibility_range_end = d * 2.2
	for n in city.get_node("decal").get_children(): n.visibility_range_end = d * 0.8
	sun.shadow_enabled = s.shadows > 0; var m := [DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS]; sun.directional_shadow_mode = m[s.shadows]; sun.directional_shadow_max_distance = [120.0, 190.0, 420.0, 700.0][s.shadows]
	if s.shadows == 1: sun.directional_shadow_split_1 = 0.16
	else: sun.directional_shadow_split_1 = 0.045; sun.directional_shadow_split_2 = 0.13; sun.directional_shadow_split_3 = 0.36
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096, 8192][s.shadows], true); RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][s.shadows])
	e.ssao_enabled = s.ssao > 0; e.ssao_radius = 1.6; e.ssao_intensity = 2.0; e.ssao_light_affect = 0.15
	if s.ssao > 0: RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_HIGH][s.ssao - 1], s.ssao < 2, 0.5, 2, 60.0, 180.0)
	e.ssil_enabled = s.gi > 0; e.sdfgi_enabled = s.gi > 1
	if s.gi > 1: e.sdfgi_cascades = 4; e.sdfgi_min_cell_size = 0.4; e.sdfgi_use_occlusion = true
	e.ssr_enabled = s.ssr > 0; e.ssr_max_steps = [16, 32, 64][maxi(s.ssr - 1, 0)]; e.ssr_fade_in = 0.1; e.ssr_fade_out = 2.0; e.ssr_depth_tolerance = 0.4
	e.volumetric_fog_enabled = s.vfog > 0; _vfog()
	RenderingServer.environment_set_volumetric_fog_volume_size(160 if s.vfog > 1 else 112, 128 if s.vfog > 1 else 80); RenderingServer.environment_set_volumetric_fog_filter_active(true)
	RenderingServer.environment_set_ssr_half_size(s.ssr < 3); RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH if s.gi > 0 and s.ssao > 2 else RenderingServer.ENV_SSIL_QUALITY_MEDIUM, false, 0.5, 4, 50.0, 300.0); RenderingServer.environment_glow_set_use_bicubic_upscale(s.detail > 1)
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][s.shadows])
	lamps.setup(props.data.lamps, [0, 0, 10, 26][s.get("lights", 0)], [0, 0, 0, 5][s.get("lights", 0)]); lights_env()
	var gc: int = [0, 0, 26000, 74000][s.get("grass", 0)]; grass.visible = gc > 0
	if gc > 0 and (grass.multimesh == null or grass.multimesh.instance_count != gc): grass.setup(gc, 74.0 if gc < 40000 else 120.0)
	e.glow_enabled = s.glow > 0
	probe.visible = s.probe > 0; _pp = Vector3(1e9, 0, 0)
	var tex_sh: bool = s.shadows >= 2
	for mi in props.parked: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if tex_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = [110.0, 150.0, 260.0, 520.0][s.detail]
	var tm: float = [0.35, 0.6, 1.2, 2.6][s.detail]
	for c in props.get_children():
		if c is MultiMeshInstance3D and c.name.get_slice("_", 0) in Props.SCAN: c.visibility_range_end = 85.0 * tm + 132.0
