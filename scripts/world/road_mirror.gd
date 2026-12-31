class_name RoadMirror
extends Node
## Cars mirrored in wet asphalt. A second, small camera looks at the cars alone from below the road, as if the road were
## a mirror; the road and its markings blend that picture in (car_mirror in lit.gdshaderinc).
const PROPS := 64
const BIT := 6 | PROPS         # what it sees: cars (2), traffic (4), lamps, signals and barriers (64)
var main; var vp: SubViewport; var mc: Camera3D; var n := Vector3.UP; var d := 0.0; var on := false; var k := 0.4; var last := Vector3(1e9, 0, 0); var hits := RainHits.new(); var env: Environment
func _ready() -> void:
	process_priority = 40; process_mode = Node.PROCESS_MODE_ALWAYS
	vp = SubViewport.new(); vp.size = Vector2i(64, 36); vp.transparent_bg = true; vp.use_hdr_2d = true; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.positional_shadow_atlas_size = 0; vp.mesh_lod_threshold = 3.0; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.handle_input_locally = false; vp.gui_disable_input = true; add_child(vp)
	mc = Camera3D.new(); mc.cull_mask = BIT; mc.near = 0.15; mc.far = 170.0; mc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; mc.environment = e; env = e; vp.add_child(mc); mc.current = true
	add_child(hits); RenderingServer.global_shader_parameter_set("mir_tex", vp.get_texture().get_rid())
func quality(p: int) -> void: hits.set_count([1100, 1500, 2200, 3200, 1500][p]); k = [0.34, 0.45, 0.55, 0.75, 0.45][p]; vp.mesh_lod_threshold = [4.0, 2.0, 1.5, 1.0, 2.0][p]; mc.far = [130.0, 170.0, 220.0, 300.0, 170.0][p]
func _off() -> void:
	if not on: return
	on = false; hits.visible = false; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; RenderingServer.global_shader_parameter_set("mir_p", Vector4.ZERO)
## the plane of the road around the car, a little ahead of it
func _plane(dt: float) -> bool:
	var p := Vector3.ZERO; var m := Vector3.UP; var P: Vehicle = main.race.player if main.race and is_instance_valid(main.race.player) else null
	if P and P.is_inside_tree():
		var c := P.cpoint; p = (c[0] + c[1] + c[2] + c[3]) * 0.25; m = Vector3.ZERO
		if P.grounded > 2: for q in 4: m += P.cnormal[q]
		else:
			p = P.global_position + Vector3.DOWN * maxf(P.vis.air, 0.0); m = P.vis.air_n if P.vis.air >= 0.0 else Vector3.UP
		m = m.normalized() if m.length() > 0.1 else Vector3.UP
		var T: Track = main.race.track
		if T:      # looking along the road: the chord to a point ahead fits the cars in front better than the spot under the car
			var i: Dictionary = main.race.info.get(P, {})
			if i.has("f") and main.cam.mode != ChaseCam.M.COCKPIT:
				var f: float = i.f; var a := T.at(f); var b := T.at(f + 24.0 / T.step * (-1.0 if main.cam.look_back else 1.0)); var u := (b - a).normalized(); if absf(u.y) < 0.2: m = (m + (Vector3.UP - u * u.y).normalized() * 2.0).normalized()
	elif is_instance_valid(main.mcar) and main.mcar: p = main.mcar.global_position; m = main.mcar.global_basis.y
	else: return false
	if m.y < 0.8: m = Vector3.UP
	if p.distance_to(last) > 30.0: n = m
	last = p; n = n.lerp(m, 1.0 - exp(-dt * 5.0)).normalized(); d = n.dot(p); return true
func _process(dt: float) -> void:
	var c: Camera3D = main.cam; var w: World = main.world; var hall: bool = main.show_room.visible and main.show_room.ready_
	if c == null or w == null or not c.current or not hall and (main.busy or not w.visible or w.env == null or w.env.lvl < 0.3 or not _plane(dt)): _off(); return
	if hall: n = Vector3.UP; d = 0.0
	mc.environment = main.show_room.mir_env if hall else env; hits.visible = not hall and on and w.env.rain
	var t := c.global_transform; var h := n.dot(t.origin) - d
	if h < 0.1: _off(); return
	var W := Vector2(get_viewport().get_visible_rect().size); var H := maxi(int(float(get_window().size.y) * (maxf(k, 0.45) if hall else k) * (clampf(main.dyn_scale / float(Game.g("scale")), 0.5, 1.0) if main.dyn_scale > 0.0 else 1.0)), 32); var s := Vector2i(int(round(H * W.x / W.y)), H)
	if vp.size != s: vp.size = s
	if not on: on = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mc.fov = c.fov; mc.keep_aspect = c.keep_aspect; mc.h_offset = c.h_offset; mc.v_offset = -c.v_offset
	mc.global_transform = Transform3D(Basis(_r(t.basis.x), -_r(t.basis.y), _r(t.basis.z)), t.origin - n * 2.0 * h)
	RenderingServer.global_shader_parameter_set("mir_p", Vector4(n.x, n.y, n.z, d)); RenderingServer.global_shader_parameter_set("mir_h", h)
	var pc: Node3D = main.race.player if main.race and is_instance_valid(main.race.player) else (main.mcar if is_instance_valid(main.mcar) else null)
	if pc and pc.is_inside_tree(): var x: Transform3D = pc.shown() if pc is Vehicle else pc.get_global_transform_interpolated(); var f := Vector2(x.basis.z.x, x.basis.z.z).normalized(); RenderingServer.global_shader_parameter_set("mir_c", Vector4(x.origin.x, x.origin.z, f.x, f.y))
func _r(v: Vector3) -> Vector3: return v - n * 2.0 * n.dot(v)
