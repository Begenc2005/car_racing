class_name Hud
extends Control
## In-race display: rpm arc, digital speed, gear, nitro bar with sweet spot, minimap, positions, score feed.
var race: Race; var l_pos: Label; var l_of: Label; var l_lap: Label; var l_time: Label; var l_best: Label; var l_mid: Label; var l_sub: Label; var l_wrong: Label; var l_info: Label; var l_fps: Label; var feed: VBoxContainer; var overlay: ColorRect; var om: ShaderMaterial; var table: Control; var sp := 0.0; var rp := 0.0; var nit := 0.0; var nglow := 0.0; var hitf := 0.0; var hint: Control; var map_pts := PackedVector2Array(); var map_c := Vector2.ZERO; var map_s := 1.0; var flash := 0.0; var fcol := Color.WHITE; var pulse := 0.0; var l_ds: Label; var lastn := 0; var roads: Array = []
var soft: GradientTexture2D
func _soft() -> GradientTexture2D:
	var g := Gradient.new(); g.set_color(0, Color(0.005, 0.008, 0.014, 0.62)); g.set_color(1, Color(0.005, 0.008, 0.014, 0.0)); g.add_point(0.62, Color(0.005, 0.008, 0.014, 0.50)); var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5); t.width = 256; t.height = 256; return t
func _init() -> void: soft = _soft(); set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
func setup(r: Race) -> void:
	race = r; overlay = ColorRect.new(); overlay.set_anchors_preset(Control.PRESET_FULL_RECT); overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE; om = ShaderMaterial.new(); om.shader = load("res://shaders/ui_speed.gdshader"); overlay.material = om; add_child(overlay); overlay.show_behind_parent = true
	var free: bool = r.cfg.mode == "free"
	l_pos = Kit.shadow(Kit.label("8", 92, Kit.TX, Kit.title())); add_child(l_pos); l_of = Kit.shadow(Kit.label("", 30, Kit.DIM, Kit.title())); add_child(l_of); l_lap = Kit.shadow(Kit.label("", 19, Kit.ACC2, Kit.font(700, true))); add_child(l_lap); l_time = Kit.shadow(Kit.label("", 38, Kit.TX, Kit.num())); add_child(l_time); l_best = Kit.shadow(Kit.label("", 17, Kit.DIM, Kit.font(600))); add_child(l_best); l_info = Kit.shadow(Kit.label("", 26, Kit.ACC2, Kit.font(800, true))); add_child(l_info)
	l_mid = Kit.shadow(Kit.label("", 170, Kit.TX, Kit.title(), HORIZONTAL_ALIGNMENT_CENTER), 0.8, 14); l_mid.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); add_child(l_mid); l_sub = Kit.shadow(Kit.label("", 34, Kit.CY, Kit.font(800, true), HORIZONTAL_ALIGNMENT_CENTER)); add_child(l_sub); l_wrong = Kit.shadow(Kit.label(Loc.t("wrong"), 54, Color(1, 0.2, 0.15), Kit.title(), HORIZONTAL_ALIGNMENT_CENTER)); add_child(l_wrong); l_wrong.visible = false; l_fps = Kit.shadow(Kit.label("", 16, Kit.DIM)); add_child(l_fps); l_ds = Kit.shadow(Kit.label("", 40, Kit.ACC2, Kit.num(), HORIZONTAL_ALIGNMENT_CENTER)); add_child(l_ds)
	feed = VBoxContainer.new(); feed.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(feed); table = Control.new(); table.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(table); table.draw.connect(_draw_table); table.visible = not free and int(r.cfg.get("opponents", 0)) > 0
	l_pos.visible = table.visible; l_of.visible = table.visible; l_lap.visible = not free; l_time.visible = not free; l_best.visible = not free
	if free:
		for l in r.world.traffic.lanes.size():
			if int(r.world.traffic.lanes[l].t) == 0: var a := PackedVector2Array(); var pl: PackedVector3Array = r.world.traffic.L[l]; for i in range(0, pl.size(), 3): a.append(Vector2(pl[i].x, pl[i].z)); a.append(Vector2(pl[pl.size() - 1].x, pl[pl.size() - 1].z)); roads.append(a)
	else:
		var mn := Vector2(1e9, 1e9); var mx := -mn
		for i in range(0, r.track.n, 3): var p := Vector2(r.track.c[i].x, r.track.c[i].z); map_pts.append(p); mn = mn.min(p); mx = mx.max(p)
		map_pts.append(map_pts[0]); map_c = (mn + mx) * 0.5; map_s = 200.0 / maxf(mx.x - mn.x, mx.y - mn.y)
	if int(Game.d.get("races", 0)) < 4: _hints()
	Game.d.races = int(Game.d.get("races", 0)) + 1
	Snd.track.connect(_track); r.event.connect(_ev); r.player.hit.connect(func(s, _p, _o): if s > 4.0: hitf = 1.0)
## now playing: slides in over the minimap whenever a new song starts
var songl: Control
func _track(t: String, by: String) -> void:
	if is_instance_valid(songl): songl.queue_free()
	var b := Control.new(); songl = b; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(b); b.position = Vector2(52, size.y - 336); var bar := ColorRect.new(); bar.color = Kit.ACC; b.add_child(bar); Kit.place(bar, 0, 4, 3, 40); var a := Kit.shadow(Kit.label(t, 20, Kit.TX, Kit.font(800, true))); b.add_child(a); a.position = Vector2(14, 0); var c := Kit.shadow(Kit.label(by, 15, Kit.DIM, Kit.font(600))); b.add_child(c); c.position = Vector2(14, 25)
	b.modulate.a = 0.0; b.position.x = -160.0; var tw := b.create_tween(); tw.tween_interval(1.0); tw.tween_property(b, "position:x", 52.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.parallel().tween_property(b, "modulate:a", 1.0, 0.4); tw.tween_interval(4.5); tw.tween_property(b, "modulate:a", 0.0, 0.6); tw.tween_callback(b.queue_free)
## key reminders during the first few races
func _hints() -> void:
	var pad := not Input.get_connected_joypads().is_empty(); hint = VBoxContainer.new(); hint.alignment = BoxContainer.ALIGNMENT_CENTER; hint.add_theme_constant_override("separation", 8); hint.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(hint); var row: HBoxContainer; var n := 0
	for k in [["RT" if pad else "W", "k_acc"], ["LT" if pad else "S", "k_brk"], ["LS" if pad else "A  D", "k_steer"], ["X" if pad else "Space", "k_drift"], ["A" if pad else "Shift", "k_nitro"], ["Y" if pad else "C", "k_cam"], ["Back" if pad else "R", "k_reset"]]:
		if n == 0: row = HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 10); row.mouse_filter = Control.MOUSE_FILTER_IGNORE; hint.add_child(row)
		n += 1; var p := PanelContainer.new(); var b := StyleBoxFlat.new(); b.bg_color = Color(0.9, 0.92, 0.95, 0.92); b.set_corner_radius_all(4); b.content_margin_left = 6; b.content_margin_right = 6; b.content_margin_top = 0; b.content_margin_bottom = 1; p.add_theme_stylebox_override("panel", b); p.add_child(Kit.label(k[0], 13, Color(0.05, 0.06, 0.08), Kit.font(800))); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(p); var l := Kit.shadow(Kit.label(Loc.t(k[1]), 14, Kit.TX, Kit.font(600))); row.add_child(l); var g := Control.new(); g.custom_minimum_size.x = 10; g.mouse_filter = Control.MOUSE_FILTER_IGNORE; row.add_child(g)
	var tw := hint.create_tween(); tw.tween_interval(11.0); tw.tween_property(hint, "modulate:a", 0.0, 1.2); tw.tween_callback(hint.queue_free)
func _layout() -> void:
	if hint and is_instance_valid(hint): hint.position = Vector2((size.x - hint.size.x) * 0.5, size.y - 128.0)
	var s := size; var pw := l_pos.get_minimum_size().x; l_pos.size.x = pw; l_pos.position = Vector2(60, 17); l_of.position = Vector2(60 + pw + 6, 72); var rx := s.x - 280.0; l_lap.position = Vector2(rx + 18, 34); l_time.position = Vector2(rx + 18, 56); l_best.position = Vector2(rx + 18, 100); l_info.position = Vector2(rx, 146)
	l_mid.size = Vector2(s.x, 220); l_mid.position = Vector2(0, s.y * 0.20); l_mid.pivot_offset = l_mid.size * 0.5; l_sub.size = Vector2(s.x, 44); l_sub.position = Vector2(0, s.y * 0.15); l_wrong.size = Vector2(s.x, 70); l_wrong.position = Vector2(0, s.y * 0.30); feed.position = Vector2(s.x - 448, s.y - 520); feed.custom_minimum_size.x = 400; table.position = Vector2(48, 144); l_fps.position = Vector2(12, 4); l_ds.size = Vector2(s.x, 50); l_ds.position = Vector2(0, s.y * 0.235)
func pop(t: String, col := Kit.TX, sz := 170) -> void:
	l_mid.text = t; l_mid.add_theme_font_size_override("font_size", sz); l_mid.add_theme_color_override("font_color", col); l_mid.scale = Vector2.ONE * 1.7; l_mid.modulate.a = 0.0; var tw := l_mid.create_tween().set_parallel(); tw.tween_property(l_mid, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK); tw.tween_property(l_mid, "modulate:a", 1.0, 0.12); tw.chain().tween_interval(0.35); tw.chain().tween_property(l_mid, "modulate:a", 0.0, 0.3)
func note(t: String, col := Kit.CY) -> void: l_sub.text = t; l_sub.add_theme_color_override("font_color", col); l_sub.modulate.a = 1.0; var tw := l_sub.create_tween(); tw.tween_interval(1.4); tw.tween_property(l_sub, "modulate:a", 0.0, 0.5)
func _ev(k: String, d: Dictionary) -> void:
	match k:
		"count": pop(str(d.n), Kit.TX); Snd.ui("count", -3.0, [1.0, 1.0, 0.94, 0.89][clampi(int(d.n), 0, 3)])
		"go": if race.cfg.mode != "free": pop(Loc.t("go"), Kit.ACC2, 150); Snd.ui("go", -1.0)
		"lap": if d.lap <= d.of: note((Loc.t("lastlap") if d.lap == d.of and d.of > 1 else "%s %d / %d" % [Loc.up("lap"), d.lap, d.of]) + "   " + Kit.ftime(d.time), Kit.TX); Snd.ui("lap", -5.0)
		"score":
			var c := {"drift": Kit.ACC2, "near": Kit.CY, "air": Color(0.7, 0.85, 1.0), "knock": Kit.ACC}; var l := Kit.shadow(Kit.label("%s  +%s" % [Loc.up("p_" + d.kind), Kit.money(d.pts)], 25, c.get(d.kind, Kit.TX), Kit.font(800, true), HORIZONTAL_ALIGNMENT_RIGHT)); l.custom_minimum_size.x = 400; l.pivot_offset = Vector2(400, 16); feed.add_child(l); feed.move_child(l, 0); l.scale = Vector2(1.2, 1.2); var tw := l.create_tween(); tw.tween_property(l, "scale", Vector2.ONE, 0.2); tw.tween_interval(1.1); tw.tween_property(l, "modulate:a", 0.0, 0.4); tw.tween_callback(l.queue_free); if feed.get_child_count() > 4: feed.get_child(4).queue_free()
		"nitro": if d.level > 0: nglow = 1.0; note(Loc.up("n%d" % d.level), [Kit.CY, Color(0.4, 0.65, 1.0), Kit.CY, Color(0.85, 0.35, 1.0)][d.level]); flash = 0.10 * d.level; fcol = [Kit.TX, Color(0.4, 0.6, 1.0), Color(0.5, 1.0, 1.0), Color(0.9, 0.5, 1.0)][d.level]; Snd.ui("nitro%d" % d.level, -5.0 + d.level * 0.8)
		"pickup": Snd.ui("pickup", -4.0); flash = 0.08; fcol = Kit.CY
		"knockout": pop(Loc.up("m_takedown"), Kit.ACC, 96); note(d.name, Kit.TX); Snd.ui("takedown", -3.0); Snd.crash(20.0)
		"eliminated": note("%s %s" % [d.name if not d.player else Loc.t("you"), Loc.t("eliminated")], Kit.ACC); Snd.ui("elim", -3.0)
		"wreck": flash = 0.35; fcol = Color.WHITE; Snd.crash(26.0, "glass"); Snd.any("crash_h", 0.0, 0.82); Snd.play("pro/fx/groan.wav", -6.0, 0.9); Snd.ui("slow", -5.0)
		"hit": if d.s > 1.2: Snd.crash(d.s)
		"prop": var kn: String = d.get("kind", ""); var gl := kn in ["phone", "citylight", "busstop", "vending", "telbooth"]; Snd.any("glass" if gl else ("hit_soft" if kn in ["bin", "trash", "cone", "parasol", "urn", "keepright", "planter", "cafe", "beach", "tree", "bollard"] else "hit_metal"), -5.0, randf_range(0.92, 1.2)); if randf() < 0.4: Snd.any("debris", -15.0, randf_range(1.0, 1.25))
		"land": pass
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("hud.f", t0_)
func _frame(dt: float) -> void:
	if race == null or race.player == null: return
	_layout(); var v := race.player; var ms := absf(v.speed) if v.wreck_t <= 0.0 else v.linear_velocity.length(); sp = lerpf(sp, ms * (3.6 if int(Game.s.units) == 0 else 2.237), 1.0 - exp(-dt * 18.0)); rp = v.rpm / v.spec.red; nit = lerpf(nit, v.nitro, 1.0 - exp(-dt * 14.0)); nglow = move_toward(nglow, 0.0, dt * 1.5); hitf = move_toward(hitf, 0.0, dt * 3.0); flash = move_toward(flash, 0.0, dt * 1.2); pulse += dt
	var i: Dictionary = race.info[v]; om.set_shader_parameter("amount", (0.35 * v.nitro_on if v.nitro_on > 0 else 0.0) + clampf((ms - 62.0) / 40.0, 0.0, 0.5)); om.set_shader_parameter("flash", flash); om.set_shader_parameter("fcol", fcol); om.set_shader_parameter("col", CarFX.NCOL[v.nitro_on][1].lerp(Color.WHITE, 0.6) if v.nitro_on > 0 else Color(0.9, 0.95, 1.0))
	if race.cfg.mode != "free":
		if table.visible: l_pos.text = str(race.place_of(v)); l_of.text = "/ %d" % race.racers.size(); if Engine.get_process_frames() % 6 == 0: table.queue_redraw()
		if race.cfg.mode in ["race", "time"]: l_lap.text = "%s %d / %d" % [Loc.up("lap"), clampi(i.lap + 1, 1, race.laps), race.laps]; l_time.text = Kit.ftime(race.t_race) if race.t_race > 0 else "0:00.00"; l_best.text = "%s  %s" % [Loc.t("best"), Kit.ftime(i.best)]
		else: l_lap.text = Loc.up("m_" + race.cfg.mode); l_best.text = ""
		match race.cfg.mode:
			"elim": l_time.text = "%s %d" % [Loc.t("nextelim"), ceili(race.elim_t)]; l_info.text = ""
			"time": l_info.text = "%s  %s" % [Loc.t("target"), Kit.ftime(race.time_limit)]
			"drift", "takedown": l_time.text = Kit.ftime(maxf(race.time_limit - race.t_race, 0.01)); l_info.text = "%s %s / %s" % [Loc.t("score") if race.cfg.mode == "drift" else Loc.t("knocks"), Kit.money(int(race.score)) if race.cfg.mode == "drift" else str(race.knock), Kit.money(int(race.cfg.get("target", 0)))]
	l_wrong.visible = race.wrong_t > 1.0 and fmod(pulse, 0.8) < 0.55; var ds := race.drift_live(); l_ds.text = Kit.money(ds) if ds > 60 else ""; l_fps.visible = int(Game.s.showfps) == 1; if l_fps.visible and Engine.get_process_frames() % 15 == 0: l_fps.text = _perf()
	queue_redraw()
func _perf() -> String:
	var vr := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vr, true)
	return "%d FPS   CPU %.1f+%.1f ms   GPU %.1f ms   PHY %.1f ms   %d%%   %d draws   %d MB" % [Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_cpu(vr) + RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(vr), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, int(get_viewport().scaling_3d_scale * 100.0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]
func _draw_table() -> void:
	var y := 0.0; var n := 0; var lead = race.order[0] if race.order.size() else null
	for r in race.order:
		n += 1; var i: Dictionary = race.info[r]; var me: bool = i.player; var a := 0.35 if i.out else 1.0; var R := Rect2(0, y, 236, 26)
		if me: Kit.rrect(table, R.grow(3.0), Color(Kit.ACC, 0.16), 8.0); Kit.rrect(table, R, Color(Kit.ACC2, 0.95), 6.0)
		else: Kit.rrect(table, R, Color(0.05, 0.05, 0.055, 0.46), 6.0)
		var c := Color(0.08, 0.06, 0.03) if me else Color(1, 1, 1, a); table.draw_string(Kit.font(700), Vector2(6, y + 19), str(n), HORIZONTAL_ALIGNMENT_CENTER, 22, 18, c if me else Color(Kit.ACC2, a)); table.draw_string(Kit.font(700 if me else 600), Vector2(36, y + 19), Loc.up("you") if me else i.name, HORIZONTAL_ALIGNMENT_LEFT, 124, 17, c)
		var g: float = (race.info[lead].prog - i.prog) * race.track.step; table.draw_string(Kit.font(500), Vector2(150, y + 19), "" if n == 1 else ("KO" if i.out else "+%d m" % int(g)), HORIZONTAL_ALIGNMENT_RIGHT, 78, 15, Color(c, 0.80 * a)); y += 29.0
func _draw() -> void:
	if race == null or race.player == null: return
	var gl := Color(0.045, 0.045, 0.050, 0.58); var ed := Color(1, 1, 1, 0.13)
	if l_lap.visible: var rb := Rect2(size.x - 280.0, 26, 232, 106 if l_best.text != "" else 80); Kit.rrect(self, rb, gl, 12.0, ed); Kit.rrect(self, Rect2(rb.position + Vector2(0, 16), Vector2(4, 32)), Color(Kit.ACC2, 0.95), 2.0)
	if l_pos.visible:
		Kit.rrect(self, Rect2(45, 26, 242, 106), gl, 12.0, ed); var pc := Vector2(236, 79); var pr := clampf(race.info[race.player].prog / maxf(float(race.track.n * race.laps), 1.0), 0.0, 1.0) if race.cfg.mode in ["race", "time"] else -1.0
		if pr >= 0.0: draw_arc(pc, 33, 0, TAU, 64, Color(1, 1, 1, 0.13), 5.0, true); draw_arc(pc, 33, -PI * 0.5, -PI * 0.5 + TAU * pr, 64, Kit.ACC2, 5.0, true); draw_string(Kit.font(700), pc + Vector2(-33, 7), "%d%%" % int(pr * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 66, 20, Kit.TX)
	var v := race.player; var c := Vector2(size.x - 210, size.y - 190) + Vector2(randf_range(-4, 4), randf_range(-4, 4)) * hitf; var R := 132.0; var a0 := deg_to_rad(140.0); var a1 := deg_to_rad(400.0); draw_texture_rect(soft, Rect2(c - Vector2.ONE * (R + 62), Vector2.ONE * (R + 62) * 2.0), false); draw_arc(c, R, a0, a1, 96, Color(1, 1, 1, 0.16), 5.0, true); draw_arc(c, R + 9.0, a0, a1, 96, Color(1, 1, 1, 0.10), 1.5, true)
	var u := clampf(rp, 0.0, 1.02); var col := Kit.TX.lerp(Kit.ACC, smoothstep(0.72, 0.95, u)); draw_arc(c, R, a0, lerpf(a0, a1, u), 96, Color(col, 0.22), 15.0, true); draw_arc(c, R, a0, lerpf(a0, a1, u), 96, col, 7.0, true); draw_arc(c, R + 9.0, lerpf(a0, a1, 0.92), a1, 16, Color(1, 0.16, 0.10, 0.95), 3.0, true); var tip := lerpf(a0, a1, minf(u, 1.0)); draw_circle(c + Vector2(cos(tip), sin(tip)) * R, 6.5, Color.WHITE, true, -1.0, true)
	if v.spec.idle > 0.0:
		var n := int(v.spec.red / 1000.0); for i in n + 1: var a := lerpf(a0, a1, i * 1000.0 / v.spec.red); var d := Vector2(cos(a), sin(a)); draw_line(c + d * (R - 15), c + d * (R - 9), Color(1, 1, 1, 0.7), 2.0, true); draw_string(Kit.font(600), c + d * (R - 28) + Vector2(-5, 5), str(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.6))
	var s := str(int(round(sp))); draw_string(Kit.num(), c + Vector2(-110, 26), s, HORIZONTAL_ALIGNMENT_CENTER, 210, 78, Color.WHITE); draw_string(Kit.font(600), c + Vector2(-110, 50), Loc.up("km") if int(Game.s.units) == 0 else Loc.up("mph"), HORIZONTAL_ALIGNMENT_CENTER, 220, 18, Kit.DIM); var g := "R" if v.rev else ("N" if race.state == Race.S.COUNT or race.state == Race.S.INTRO else ("D" if v.spec.gears.size() == 1 else str(v.gear))); Kit.rrect(self, Rect2(c.x - 21, c.y + 64, 42, 42), Color(Kit.ACC2, 0.95), 7.0); draw_string(Kit.title(), c + Vector2(-21, 97), g, HORIZONTAL_ALIGNMENT_CENTER, 42, 34, Color(0.08, 0.06, 0.03))
	_tyres(v, Vector2(c.x - R - 84.0, c.y + 8.0))
	# nitro bar: three charges
	var bw := 420.0; var bx := size.x * 0.5 - bw * 0.5; var by := size.y - 54.0; Kit.rrect(self, Rect2(bx - 5, by - 5, bw + 10, 20), Color(0.05, 0.05, 0.055, 0.55), 10.0, Color(1, 1, 1, 0.14)); var nc: Color = [Kit.CY, Color(0.35, 0.58, 1.0), Color(0.35, 0.95, 1.0), Color(0.80, 0.35, 1.0)][v.nitro_on]; var full := v.nitro > 0.93
	if full and v.nitro_on == 0: nc = Color(0.80, 0.35, 1.0).lerp(Kit.CY, 0.5 + 0.5 * sin(pulse * 7.0))
	for i in 3:
		var x0 := bx + (bw + 4.0) * i / 3.0; var w := (bw - 8.0) / 3.0; Kit.rrect(self, Rect2(x0, by, w, 10), Color(1, 1, 1, 0.13), 5.0); var nu := clampf(nit * 3.0 - i, 0.0, 1.0)
		if nu > 0.03: Kit.rrect(self, Rect2(x0 - 2, by - 2, w * nu + 4, 14), Color(nc.r, nc.g, nc.b, snappedf(0.16 + 0.30 * nglow, 0.02)), 7.0); draw_rect(Rect2(x0 + 4, by, maxf(w * nu - 8, 1.0), 10), nc.lightened(0.12 + nglow * 0.4)); draw_circle(Vector2(x0 + 5, by + 5), 5.0, nc.lightened(0.12 + nglow * 0.4), true, -1.0, true); draw_circle(Vector2(x0 + maxf(w * nu - 5, 5.0), by + 5), 5.0, nc.lightened(0.12 + nglow * 0.4), true, -1.0, true); draw_rect(Rect2(x0 + 5, by + 1.5, maxf(w * nu - 10, 1.0), 2), Color(1, 1, 1, 0.35))
	if v.nitro_on == 1:
		var q := clampf(v.nitro_t / 1.6, 0.0, 1.0); Kit.rrect(self, Rect2(bx + bw * 0.344, by - 14.0, bw * 0.375, 5), Color(0.35, 1.0, 0.70, 0.9), 2.5); Kit.rrect(self, Rect2(bx + bw * q - 2.5, by - 19.0, 5, 15), Color.WHITE, 2.5)
	Wid.ico(self, "nitro", Vector2(bx - 24, by + 5), 24.0, nc.lightened(0.3)); draw_string(Kit.font(700), Vector2(bx, by - 16), Loc.up("hud_nitro"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, nc.lightened(0.45))
	_map()
## the four tyres: temperature as colour, white rim when they slide, blue when they float on water; what they stand on and how much of it holds
var _gs := 1.0; var _sf := ""
func _tyres(v: Vehicle, o: Vector2) -> void:
	if int(Game.s.arcade) == 0: var on := [v.abs_active, v.tcs_active, v.esc_active]; for i in 3: draw_string(Kit.font(700), Vector2(o.x - 62, o.y - 26 + i * 22), ["ABS", "TCS", "ESC"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Kit.ACC2 if on[i] else Color(1, 1, 1, 0.25))
	Kit.rrect(self, Rect2(o.x - 1, o.y - 26, 24, 62), Color(1, 1, 1, 0.07), 7.0, Color(1, 1, 1, 0.16))
	for i in 4:
		var p := o + Vector2(-13 if i % 2 == 0 else 24, -30 if i < 2 else 14); var h := clampf((float(v.temp[i]) - 50.0) / 80.0, 0.0, 1.0); var col := Color(0.30, 0.62, 1.0).lerp(Color(0.55, 0.92, 0.55), smoothstep(0.0, 0.45, h)).lerp(Color(1.0, 0.36, 0.10), smoothstep(0.55, 1.0, h)); var sl := clampf((float(v.slip[i]) - 1.0) * 0.9, 0.0, 1.0); var wt := clampf(float(v.wat[i]) / 3.0, 0.0, 1.0)
		Kit.rrect(self, Rect2(p, Vector2(11, 26)), Color(col, 0.85 if v.contact[i] else 0.25), 4.0, Color(1, 1, 1, sl) if sl > 0.05 else (Color(0.45, 0.80, 1.0, wt) if wt > 0.05 else Color(0, 0, 0, 0)))
	_gs = lerpf(_gs, v.grip_avg, 0.12); if v.grounded > 1: _sf = v.surface[2] if v.surface[2] == v.surface[3] or v.surface[2] != "road" else v.surface[3]
	var nm := ("aqua" if v.aqua > 0.25 else ("wet_r" if maxf(v.wat[0], v.wat[1]) > 0.12 else "asphalt")) if _sf in ["road", "walk", ""] else _sf; var gc := Color(1.0, 0.36, 0.10).lerp(Color(0.62, 0.95, 0.62), clampf((_gs - 0.45) / 0.5, 0.0, 1.0))
	draw_string(Kit.font(600), Vector2(o.x - 60, o.y + 62), Loc.up("s_" + nm), HORIZONTAL_ALIGNMENT_CENTER, 142, 14, Color(1, 1, 1, 0.72)); draw_string(Kit.num(), Vector2(o.x - 60, o.y + 82), "%d%%" % int(round(_gs * 100.0)), HORIZONTAL_ALIGNMENT_CENTER, 142, 19, gc)
func _map() -> void:
	var c := Vector2(160, size.y - 160); var v := race.player; draw_texture_rect(soft, Rect2(c - Vector2.ONE * 168, Vector2.ONE * 336), false); draw_arc(c, 118, 0, TAU, 96, Color(1, 1, 1, 0.20), 1.5, true); var xf := v.get_global_transform_interpolated(); var p0 := Vector2(xf.origin.x, xf.origin.z); var f := -xf.basis.z; var rot := -atan2(f.x, -f.z); var sc := 0.42; var T := func(p: Vector2) -> Vector2: return c + ((p - p0) * sc).rotated(rot)
	if race.cfg.mode == "free":
		for r in roads: _clip(r, T, c, Color(1, 1, 1, 0.5), 3.0)
	else: _clip(map_pts, T, c, Color(1, 1, 1, 0.9), 6.0)
	for c2 in race.world.traffic.cars: if c2.active and c2.dead <= 0.0: var q: Vector2 = T.call(Vector2(c2.body.global_position.x, c2.body.global_position.z)); if q.distance_to(c) < 112: draw_circle(q, 2.5, Color(1, 1, 1, 0.45), true, -1.0, true)
	for r in race.racers: if r != v and not race.info[r].out: var q: Vector2 = T.call(Vector2(r.global_position.x, r.global_position.z)); var d := q - c; if d.length() > 110: q = c + d.normalized() * 110; draw_circle(q, 5.0, Color(1.0, 0.36, 0.26), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(8, 9), c + Vector2(0, 5), c + Vector2(-8, 9)]), Kit.ACC2)
func _clip(pts: PackedVector2Array, T: Callable, c: Vector2, col: Color, w: float) -> void:
	var run := PackedVector2Array()
	for p in pts:
		var q: Vector2 = T.call(p); if q.distance_to(c) < 113.0: run.append(q)
		else: if run.size() > 1: draw_polyline(run, col, w, true); run = PackedVector2Array()
	if run.size() > 1: draw_polyline(run, col, w, true)
