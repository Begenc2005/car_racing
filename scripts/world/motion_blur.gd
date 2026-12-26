class_name MotionBlur
extends CompositorEffect
## Per-pixel motion blur from depth reprojection: near things smear over what is behind them, the player's car stays sharp, rivals blur by their own movement.
var strength := 0.5; var samples := 8; var car: Node3D; var car_ext := Vector3(1.3, 1.0, 2.8); var car_ctr := Vector3(0, 0.7, 0)
var rd: RenderingDevice; var shader: RID; var pipe: RID; var shader2: RID; var pipe2: RID; var fidx := 0; var samp: RID; var buf: RID
var prev_clip := Projection(); var prev_o := Vector3.ZERO; var has_prev := false; var _rel := Vector3.ZERO; var _fw := Vector3.FORWARD; var car_xf := Transform3D(); var fps_scale := 1.0; var reset := false; var rivals: Array = []; var max_len := 0.042; var dbg := false
func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; access_resolved_color = true; access_resolved_depth = true; rd = RenderingServer.get_rendering_device(); RenderingServer.call_on_render_thread(_setup)
func _setup() -> void:
	if rd == null: return
	var f: RDShaderFile = load("res://shaders/motion_blur.glsl"); shader = rd.shader_create_from_spirv(f.get_spirv("blur")); shader2 = rd.shader_create_from_spirv(f.get_spirv("copy")); if not shader.is_valid() or not shader2.is_valid(): return
	pipe = rd.compute_pipeline_create(shader); pipe2 = rd.compute_pipeline_create(shader2); var s := RDSamplerState.new(); s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; samp = rd.sampler_create(s); buf = rd.uniform_buffer_create(64 * 4 + 16 * 4 + 16 * 30)
func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and rd:
		for r in [shader, shader2, samp, buf]: if r.is_valid(): rd.free_rid(r)
func _pm(a: PackedFloat32Array, m: Projection) -> void:
	for i in 4: a.append_array([m[i].x, m[i].y, m[i].z, m[i].w])
static func shift(o: Vector3) -> Projection: return Projection(Transform3D(Basis(), o))
## screen rectangle (uv) of an oriented box, grown by the longest streak
func _rect(clip: Projection, x: Transform3D, c: Vector3, e: Vector3, o: Vector3) -> Vector4:
	var lo := Vector2(9, 9); var hi := Vector2(-9, -9)
	for i in 8:
		var p := x * (c + Vector3(e.x if i & 1 else -e.x, e.y if i & 2 else -e.y, e.z if i & 4 else -e.z)) - o; var q := clip * Vector4(p.x, p.y, p.z, 1.0)
		if q.w < 0.05: return Vector4(-1, -1, 2, 2)
		var s := Vector2(q.x / q.w * 0.5 + 0.5, q.y / q.w * 0.5 + 0.5); lo = lo.min(s); hi = hi.max(s)
	return Vector4(lo.x - max_len, lo.y - max_len * 1.8, hi.x + max_len, hi.y + max_len * 1.8)
func _render_callback(_t: int, data: RenderData) -> void:
	if rd == null or not pipe.is_valid() or strength <= 0.0: return
	var rb: RenderSceneBuffersRD = data.get_render_scene_buffers(); var sd: RenderSceneDataRD = data.get_render_scene_data(); if rb == null or sd == null: return
	var sz := rb.get_internal_size(); if sz.x == 0: return
	var pj := sd.get_cam_projection(); var cx := sd.get_cam_transform(); var tz := pj * Vector4(0, 0, -10, 1); var zok := tz.z / tz.w < 0.5; var yok: bool = pj[1].y < 0.0; var fix := Projection(Vector4(1, 0, 0, 0), Vector4(0, 1.0 if yok else -1.0, 0, 0), Vector4(0, 0, 1.0 if zok else -0.5, 0), Vector4(0, 0, 0.0 if zok else 0.5, 1)); if not dbg: dbg = true; print("cam projection corrected: z ", zok, " y ", yok)
	var o := cx.origin; var clip := fix * pj * Projection(Transform3D(cx.basis.inverse(), Vector3.ZERO))   # camera relative world -> clip
	var rel := o - car_xf.origin; var fw := -cx.basis.z; if rel.distance_to(_rel) > 2.5 or fw.dot(_fw) < 0.93: reset = true   # a cut to another view is not a movement
	_rel = rel; _fw = fw
	if not has_prev or reset: prev_clip = clip; prev_o = o; has_prev = true; reset = false
	var inv := clip.inverse(); var pv := prev_clip * shift(o - prev_o)
	var u := PackedFloat32Array(); _pm(u, inv); _pm(u, pv * inv); _pm(u, pv); _pm(u, Projection(Transform3D(Basis(), -car_ctr) * car_xf.affine_inverse()) * shift(o) * inv)
	var r := _rect(clip, car_xf, car_ctr, car_ext, o) if car else Vector4()
	u.append_array([car_ext.x, car_ext.y, car_ext.z, 1.0 if car else 0.0, r.x, r.y, r.z, r.w, strength * fps_scale, float(samples), max_len, 0.0, float(sz.x), float(sz.y), float(mini(rivals.size(), 6)), fmod(fidx * 0.61803, 1.0)]); fidx = (fidx + 1) % 4096
	for k in 5:
		for i in 6:
			if i < rivals.size():
				var q: Vector4 = rivals[i][mini(k, 3)]
				if k == 0: q -= Vector4(o.x, o.y, o.z, 0.0)
				elif k == 4: var c: Vector4 = rivals[i][0]; var ax: Vector4 = rivals[i][1]; var az: Vector4 = rivals[i][2]; var bx := Vector3(ax.x, ax.y, ax.z); var bz := Vector3(az.x, az.y, az.z); q = _rect(clip, Transform3D(Basis(bx, bz.cross(bx), bz), Vector3(c.x, c.y, c.z)), Vector3.ZERO, Vector3(1.1, 1.0, c.w), o)
				u.append_array([q.x, q.y, q.z, q.w])
			else: u.append_array([0.0, 0.0, 0.0, 0.0])
	var ub := u.to_byte_array(); rd.buffer_update(buf, 0, ub.size(), ub); prev_clip = clip; prev_o = o
	if not rb.has_texture("mblur", "tmp"): rb.create_texture("mblur", "tmp", RenderingDevice.DATA_FORMAT_B10G11R11_UFLOAT_PACK32, RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT, RenderingDevice.TEXTURE_SAMPLES_1, sz, 1, 1, true, false)
	var col := rb.get_color_layer(0); var dep := rb.get_depth_layer(0); var tmp := rb.get_texture_slice("mblur", "tmp", 0, 0, 1, 1)
	_pass(shader, pipe, col, dep, tmp, sz)
	# copy back
	var c2 := u.duplicate(); c2[64 + 11] = 1.0; var cb := c2.to_byte_array(); rd.buffer_update(buf, 0, cb.size(), cb); _pass(shader2, pipe2, tmp, dep, col, sz)
func _pass(sh: RID, pp: RID, src: RID, dep: RID, dst: RID, sz: Vector2i) -> void:
	var a := RDUniform.new(); a.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; a.binding = 0; a.add_id(samp); a.add_id(src)
	var b := RDUniform.new(); b.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; b.binding = 1; b.add_id(samp); b.add_id(dep)
	var c := RDUniform.new(); c.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; c.binding = 2; c.add_id(dst)
	var d := RDUniform.new(); d.uniform_type = RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER; d.binding = 3; d.add_id(buf)
	var us := UniformSetCacheRD.get_cache(sh, 0, [a, b, c, d]); var l := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(l, pp); rd.compute_list_bind_uniform_set(l, us, 0); rd.compute_list_dispatch(l, (sz.x + 7) / 8, (sz.y + 7) / 8, 1); rd.compute_list_end()
