class_name LightStep
extends CompositorEffect
## When the light of the day changes (golden hour to dusk and so on) all its maps are exchanged within one frame. This effect measures the scene before and after, and lets the difference fade away slowly.
enum { BEFORE = 1, AFTER = 2, HOLD = 3 }
var mode := 0; var k := 0.0; var fresh := false
var rd: RenderingDevice; var s1: RID; var s2: RID; var p1: RID; var p2: RID; var samp: RID; var buf: RID
func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; access_resolved_color = true; access_resolved_depth = true; enabled = false; rd = RenderingServer.get_rendering_device(); RenderingServer.call_on_render_thread(_setup)
func _setup() -> void:
	if rd == null: return
	var f: RDShaderFile = load("res://shaders/light_step.glsl"); s1 = rd.shader_create_from_spirv(f.get_spirv("stat")); s2 = rd.shader_create_from_spirv(f.get_spirv("apply")); if not s1.is_valid() or not s2.is_valid(): return
	p1 = rd.compute_pipeline_create(s1); p2 = rd.compute_pipeline_create(s2); samp = rd.sampler_create(RDSamplerState.new()); var z := PackedByteArray(); z.resize(32); buf = rd.storage_buffer_create(32, z)
func _notification(w: int) -> void:
	if w == NOTIFICATION_PREDELETE and rd:
		for r in [s1, s2, samp, buf]: if r.is_valid(): rd.free_rid(r)
func start(m: int) -> void: mode = m; fresh = true; enabled = true; k = 1.0 if m != BEFORE else 0.0
func stop() -> void: mode = 0; enabled = false; k = 0.0
func _render_callback(_t: int, data: RenderData) -> void:
	if mode == 0 or not p2.is_valid(): return
	var rb: RenderSceneBuffersRD = data.get_render_scene_buffers(); if rb == null: return
	var sz := rb.get_internal_size(); if sz.x < 64: return
	var col := rb.get_color_layer(0); var dep := rb.get_depth_layer(0)
	if mode != HOLD: _pass(s1, p1, col, dep, sz, true); fresh = false
	if mode != BEFORE and k > 0.002: _pass(s2, p2, col, dep, sz, false)
func _pass(sh: RID, pp: RID, col: RID, dep: RID, sz: Vector2i, stat: bool) -> void:
	var a := RDUniform.new(); a.binding = 0
	if stat: a.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; a.add_id(samp); a.add_id(col)
	else: a.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; a.add_id(col)
	var b := RDUniform.new(); b.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; b.binding = 1; b.add_id(samp); b.add_id(dep)
	var c := RDUniform.new(); c.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER; c.binding = 2; c.add_id(buf)
	var pc := PackedInt32Array([sz.x, sz.y]).to_byte_array(); pc.append_array(PackedFloat32Array([float(mode), k, 1.0 if fresh else 0.0, 0.0, 0.0, 0.0]).to_byte_array())
	var us := UniformSetCacheRD.get_cache(sh, 0, [a, b, c]); var l := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(l, pp); rd.compute_list_bind_uniform_set(l, us, 0); rd.compute_list_set_push_constant(l, pc, pc.size())
	if stat: rd.compute_list_dispatch(l, 1, 1, 1)
	else: rd.compute_list_dispatch(l, (sz.x + 7) / 8, (sz.y + 7) / 8, 1)
	rd.compute_list_end()
