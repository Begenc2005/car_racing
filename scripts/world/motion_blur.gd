class_name MotionBlur
extends CompositorEffect
## Camera + car aware per-pixel motion blur (depth reprojection), runs as two compute passes.
var strength := 0.5; var samples := 8; var car: Node3D; var car_ext := Vector3(1.3, 1.0, 2.8); var car_ctr := Vector3(0, 0.7, 0)
var rd: RenderingDevice; var shader: RID; var pipe: RID; var shader2: RID; var pipe2: RID; var fidx := 0; var samp: RID; var buf: RID
var prev_vp := Projection(); var prev_car := Transform3D(); var has_prev := false; var car_xf := Transform3D(); var fps_scale := 1.0; var reset := false; var rivals: Array = []; var max_len := 0.042; var dbg := false
func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; access_resolved_color = true; access_resolved_depth = true; rd = RenderingServer.get_rendering_device(); RenderingServer.call_on_render_thread(_setup)
func _setup() -> void:
	if rd == null: return
	var f: RDShaderFile = load("res://shaders/motion_blur.glsl"); shader = rd.shader_create_from_spirv(f.get_spirv("blur")); shader2 = rd.shader_create_from_spirv(f.get_spirv("copy")); if not shader.is_valid() or not shader2.is_valid(): return
	pipe = rd.compute_pipeline_create(shader); pipe2 = rd.compute_pipeline_create(shader2); var s := RDSamplerState.new(); s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; samp = rd.sampler_create(s); buf = rd.uniform_buffer_create(64 * 4 + 16 * 4 + 16 * 24)
func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and rd:
		for r in [shader, shader2, samp, buf]: if r.is_valid(): rd.free_rid(r)
func _pm(a: PackedFloat32Array, m: Projection) -> void:
	for i in 4: a.append_array([m[i].x, m[i].y, m[i].z, m[i].w])
func _render_callback(_t: int, data: RenderData) -> void:
	if rd == null or not pipe.is_valid() or strength <= 0.0: return
	var rb: RenderSceneBuffersRD = data.get_render_scene_buffers(); var sd: RenderSceneDataRD = data.get_render_scene_data(); if rb == null or sd == null: return
	var sz := rb.get_internal_size(); if sz.x == 0: return
	var pj := sd.get_cam_projection(); var cx := sd.get_cam_transform(); var tz := pj * Vector4(0, 0, -10, 1); var zok := tz.z / tz.w < 0.5; var yok: bool = pj[1].y < 0.0; var fix := Projection(Vector4(1, 0, 0, 0), Vector4(0, 1.0 if yok else -1.0, 0, 0), Vector4(0, 0, 1.0 if zok else -0.5, 0), Vector4(0, 0, 0.0 if zok else 0.5, 1)); if not dbg: dbg = true; print("cam projection corrected: z ", zok, " y ", yok)
	var vp := fix * pj * Projection(cx.affine_inverse())
	if not has_prev or reset: prev_vp = vp; prev_car = car_xf; has_prev = true; reset = false
	var u := PackedFloat32Array(); _pm(u, vp.inverse()); _pm(u, prev_vp); _pm(u, Projection(car_xf.affine_inverse())); _pm(u, Projection(prev_car))
	u.append_array([car_ext.x, car_ext.y, car_ext.z, 1.0 if car else 0.0, car_ctr.x, car_ctr.y, car_ctr.z, 0.0, strength * fps_scale, float(samples), max_len, 0.0, float(sz.x), float(sz.y), float(mini(rivals.size(), 6)), fmod(fidx * 0.61803, 1.0)]); fidx = (fidx + 1) % 4096
	for k in 4:
		for i in 6:
			if i < rivals.size(): var q: Vector4 = rivals[i][k]; u.append_array([q.x, q.y, q.z, q.w])
			else: u.append_array([0.0, 0.0, 0.0, 0.0])
	var ub := u.to_byte_array(); rd.buffer_update(buf, 0, ub.size(), ub); prev_vp = vp; prev_car = car_xf
	if not rb.has_texture("mblur", "tmp"): rb.create_texture("mblur", "tmp", RenderingDevice.DATA_FORMAT_B10G11R11_UFLOAT_PACK32, RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT, RenderingDevice.TEXTURE_SAMPLES_1, sz, 1, 1, true, false)
	var col := rb.get_color_layer(0); var dep := rb.get_depth_layer(0); var tmp := rb.get_texture_slice("mblur", "tmp", 0, 0, 1, 1)
	_pass(shader, pipe, col, dep, tmp, sz)
	# copy back
	var c := u.duplicate(); c[64 + 11] = 1.0; var cb := c.to_byte_array(); rd.buffer_update(buf, 0, cb.size(), cb); _pass(shader2, pipe2, tmp, dep, col, sz)
func _pass(sh: RID, pp: RID, src: RID, dep: RID, dst: RID, sz: Vector2i) -> void:
	var a := RDUniform.new(); a.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; a.binding = 0; a.add_id(samp); a.add_id(src)
	var b := RDUniform.new(); b.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; b.binding = 1; b.add_id(samp); b.add_id(dep)
	var c := RDUniform.new(); c.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; c.binding = 2; c.add_id(dst)
	var d := RDUniform.new(); d.uniform_type = RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER; d.binding = 3; d.add_id(buf)
	var us := UniformSetCacheRD.get_cache(sh, 0, [a, b, c, d]); var l := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(l, pp); rd.compute_list_bind_uniform_set(l, us, 0); rd.compute_list_dispatch(l, (sz.x + 7) / 8, (sz.y + 7) / 8, 1); rd.compute_list_end()
