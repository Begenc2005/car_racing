class_name SunMap
extends CompositorEffect
## One high resolution shadow map of the whole track, drawn once when a race loads. Costs nothing per frame.
var rd: RenderingDevice; var shader: RID; var pipe: RID; var samp: RID; var tex: RID; var out := Texture2DRD.new(); var res := 0; var off := Vector2i(); var armed := false; var tile := 2048; var busy := false
func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_OPAQUE; access_resolved_depth = true; rd = RenderingServer.get_rendering_device(); RenderingServer.call_on_render_thread(_setup)
func _setup() -> void:
	if rd == null: return
	shader = rd.shader_create_from_spirv((load("res://shaders/depth_copy.glsl") as RDShaderFile).get_spirv()); if not shader.is_valid(): return
	pipe = rd.compute_pipeline_create(shader); samp = rd.sampler_create(RDSamplerState.new())
func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and rd:
		out.texture_rd_rid = RID()
		for r in [shader, samp, tex]: if r.is_valid(): rd.free_rid(r)
func _alloc(r: int) -> void:
	if tex.is_valid(): out.texture_rd_rid = RID(); rd.free_rid(tex)
	var f := RDTextureFormat.new(); f.width = r; f.height = r; f.format = RenderingDevice.DATA_FORMAT_R16_UNORM; f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT; tex = rd.texture_create(f, RDTextureView.new()); out.texture_rd_rid = tex; res = r
func _render_callback(_t: int, data: RenderData) -> void:
	if not armed or not pipe.is_valid(): return
	var rb: RenderSceneBuffersRD = data.get_render_scene_buffers(); if rb == null: return
	var sz := rb.get_internal_size(); if sz.x < 8: return
	var a := RDUniform.new(); a.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; a.binding = 0; a.add_id(samp); a.add_id(rb.get_depth_layer(0))
	var b := RDUniform.new(); b.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; b.binding = 1; b.add_id(tex)
	var us := UniformSetCacheRD.get_cache(shader, 0, [a, b]); var pc := PackedInt32Array([off.x, off.y, sz.x, sz.y]).to_byte_array(); var l := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(l, pipe); rd.compute_list_bind_uniform_set(l, us, 0); rd.compute_list_set_push_constant(l, pc, pc.size()); rd.compute_list_dispatch(l, (sz.x + 7) / 8, (sz.y + 7) / 8, 1); rd.compute_list_end()
## Draw the static world from the sun. box: xz region of interest. Awaits a few frames.
func capture(world: Node3D, box: Rect2, y0: float, y1: float, dir: Vector3, r: int) -> void:
	if rd == null: return
	while busy: await world.get_tree().process_frame
	busy = true
	if r != res: _alloc(r)
	var tree := world.get_tree(); var n := maxi(r / tile, 1); var bs := Basis.looking_at(-dir, Vector3.UP); var lo := Vector2(1e9, 1e9); var hi := -lo; var zlo := 1e9; var zhi := -1e9
	for i in 8:
		var p := bs.inverse() * Vector3(box.position.x + box.size.x * (i & 1), y0 if i & 2 else y1, box.position.y + box.size.y * (1 if i & 4 else 0)); lo = lo.min(Vector2(p.x, p.y)); hi = hi.max(Vector2(p.x, p.y)); zlo = minf(zlo, p.z); zhi = maxf(zhi, p.z)
	var ext := maxf(hi.x - lo.x, hi.y - lo.y); var c := (lo + hi) * 0.5; var near := 1.0; var top := zhi + 320.0; var far := top - zlo + 5.0
	var vp := SubViewport.new(); vp.size = Vector2i(r / n, r / n); vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.positional_shadow_atlas_size = 0; vp.mesh_lod_threshold = 0.5; world.add_child(vp)
	var cam := Camera3D.new(); cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = ext / n; cam.near = near; cam.far = far; cam.cull_mask = 1; var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED; cam.environment = e; var cp := Compositor.new(); cp.compositor_effects = [self]; cam.compositor = cp; vp.add_child(cam); cam.current = true
	var st := []; _ranges(world, st)
	for j in n:
		for i in n:
			off = Vector2i(i * (r / n), j * (r / n)); var px := lo.x + (hi.x - lo.x - ext) * 0.5 + ext * (i + 0.5) / n; var py := c.y + ext * 0.5 - ext * (j + 0.5) / n
			cam.global_transform = Transform3D(bs, bs * Vector3(px, py, top)); cam.reset_physics_interpolation(); if i + j == 0: await _warm(vp)
			armed = true; vp.render_target_update_mode = SubViewport.UPDATE_ONCE; await RenderingServer.frame_post_draw; await tree.process_frame; armed = false
	for q in st:
		if is_instance_valid(q[0]): q[0].visibility_range_begin = q[1]; q[0].visibility_range_end = q[2]; q[0].visible = q[3]
	busy = false
	vp.queue_free()
	var ib := bs.inverse(); var k := 1.0 / ext; var d := 1.0 / (far - near)   # world -> uv, depth from the sun
	var cx := c.x; var m := Projection(Vector4(ib.x.x * k, -ib.x.y * k, -ib.x.z * d, 0), Vector4(ib.y.x * k, -ib.y.y * k, -ib.y.z * d, 0), Vector4(ib.z.x * k, -ib.z.y * k, -ib.z.z * d, 0), Vector4(0.5 - cx * k, 0.5 + c.y * k, (top - near) * d, 1))
	RenderingServer.global_shader_parameter_set("sun_map", out.get_rid()); RenderingServer.global_shader_parameter_set("sun_mat", m); RenderingServer.global_shader_parameter_set("sun_par", Vector4(1.0, (ext / r) * 1.1 * d + 0.12 * d + 2.0 / 65535.0, (ext / r) * 0.9, 1.0 / r))
## the first frames of a new view can miss objects whose pipelines are still compiling: draw until nothing new turns up
func _warm(vp: SubViewport) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; var last := -1; var same := 0
	for i in 40:
		await RenderingServer.frame_post_draw; var c := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION) + RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE); same = same + 1 if c == last else 0; last = c
		if same >= 2: break
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
func _ranges(n: Node, st: Array) -> void:
	for c in n.get_children():
		if c.has_meta("sun"): st.append([c, c.visibility_range_begin, c.visibility_range_end, c.visible]); c.visibility_range_begin = 0.0; c.visibility_range_end = 0.0; c.visible = c.get_meta("sun"); continue
		if c is GeometryInstance3D and (c.visibility_range_end > 0.0 or c.visibility_range_begin > 0.0):
			st.append([c, c.visibility_range_begin, c.visibility_range_end, c.visible])
			if c.visibility_range_begin > 0.0: c.visible = false
			c.visibility_range_begin = 0.0; c.visibility_range_end = 0.0
		_ranges(c, st)
