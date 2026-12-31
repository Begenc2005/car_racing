class_name ReplayBar
extends Control
## Player controls under the replay: time line with the knocks marked, speed, camera, whom to follow.
const SP := [0.25, 0.5, 1.0, 2.0, 4.0]
var main; var rp: Replay; var idle := 0.0; var a := 1.0; var drag := false
func _init(m) -> void: main = m; rp = m.rp; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP; focus_mode = Control.FOCUS_ALL; set_meta("def", 1)
func _bar() -> Rect2: return Rect2(80, size.y - 92, size.x - 160, 8)
func _jump(p: Vector2) -> void: var b := _bar(); rp.rec.cur = clampf((p.x - b.position.x) / b.size.x, 0.0, 1.0) * (rp.rec.F.size() - 2)
func _seek(s: float) -> void: rp.rec.cur = clampf(rp.rec.cur + s * Recorder.HZ, 0.0, rp.rec.F.size() - 2.0); rp.at = -1
func _speed(d: int) -> void: var i := SP.find(rp.rec.speed); rp.rec.speed = SP[clampi((i if i >= 0 else 2) + d, 0, SP.size() - 1)]; Snd.ui("tick", -8.0)
func _toggle() -> void: 
	if rp.rec.at_end(): rp.rec.cur = 0.0; rp.rec.hold = false
	else: rp.rec.hold = not rp.rec.hold
	Snd.ui("click", -8.0)
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not is_instance_valid(rp): return
	if e is InputEventMouseMotion or e is InputEventKey or e is InputEventJoypadButton or e is InputEventMouseButton: idle = 0.0
	if e is InputEventMouseMotion:
		if drag: _jump(e.position)
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): rp.mouse(e.relative)
		return
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			drag = e.pressed and e.position.y > size.y - 122.0
			if drag: _jump(e.position)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: rp.off *= 0.92
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: rp.off *= 1.08
		return
	if e.is_action_pressed("ui_cancel"): main.replay_end()
	elif e.is_action_pressed("cam"): rp.next(); Snd.ui("tick", -8.0)
	elif e is InputEventKey and e.pressed:
		match e.physical_keycode:
			KEY_SPACE: if not e.echo: _toggle()
			KEY_LEFT: _seek(-3.0)
			KEY_RIGHT: _seek(3.0)
			KEY_UP: _speed(1)
			KEY_DOWN: _speed(-1)
			KEY_TAB: rp.who += 1; rp.at = -1; Snd.ui("tick", -8.0)
			_: return
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_A: _toggle()
			JOY_BUTTON_LEFT_SHOULDER: _seek(-5.0)
			JOY_BUTTON_RIGHT_SHOULDER: _seek(5.0)
			JOY_BUTTON_X: rp.who += 1; rp.at = -1
			_: return
	else: return
	get_viewport().set_input_as_handled()
func _process(dt: float) -> void:
	idle += dt
	if not is_instance_valid(rp): return
	a = move_toward(a, 0.0 if idle > 4.0 and not rp.rec.hold and not rp.rec.at_end() else 1.0, dt * 3.0); queue_redraw()
func _draw() -> void:
	if not is_instance_valid(rp) or a <= 0.01: return
	var b := _bar(); var n := float(maxi(rp.rec.F.size() - 2, 1)); var u := clampf(rp.rec.cur / n, 0.0, 1.0); draw_polygon(PackedVector2Array([Vector2(0, size.y - 230), Vector2(size.x, size.y - 230), size, Vector2(0, size.y)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.78 * a), Color(0, 0, 0, 0.78 * a)]))
	Kit.rrect(self, b, Color(1, 1, 1, 0.20 * a), 4.0); Kit.rrect(self, Rect2(b.position, Vector2(maxf(b.size.x * u, 6.0), 8)), Color(Kit.ACC2, a), 4.0); draw_circle(b.position + Vector2(b.size.x * u, 4), 9.0, Color(1, 1, 1, a), true, -1.0, true)
	for m in rp.rec.marks: draw_rect(Rect2(b.position.x + b.size.x * clampf(float(m[0]) / n, 0.0, 1.0) - 1.5, b.position.y - 7, 3, 5), Color(Kit.ACC, 0.9 * a))
	var y := b.position.y - 26.0; draw_string(Kit.num(), Vector2(b.position.x, y), "%s  /  %s" % [Kit.ftime(rp.rec.cur / Recorder.HZ + 0.001), Kit.ftime(rp.rec.length())], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, a))
	var o := Vector2(size.x * 0.5, y - 8); if rp.rec.hold or rp.rec.at_end(): draw_colored_polygon(PackedVector2Array([o + Vector2(-9, -13), o + Vector2(14, 0), o + Vector2(-9, 13)]), Color(1, 1, 1, a))
	else: draw_rect(Rect2(o + Vector2(-10, -12), Vector2(7, 24)), Color(1, 1, 1, a)); draw_rect(Rect2(o + Vector2(3, -12), Vector2(7, 24)), Color(1, 1, 1, a))
	draw_string(Kit.font(800), o + Vector2(34, 8), "×%s" % str(rp.rec.speed), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(Kit.ACC2, a)); draw_string(Kit.font(700), Vector2(size.x - 80 - 700, y), "%s   ·   %s" % [Loc.t(rp.name_()), Loc.t("you") if rp.target() == rp.race.player else String(rp.race.info[rp.target()].name)], HORIZONTAL_ALIGNMENT_RIGHT, 700, 22, Color(1, 1, 1, a))
	var h := [["Space", "rp_play"], ["← →", "rp_seek"], ["↑ ↓", "rp_speed"], [Binds.first("cam"), "k_cam"], ["Tab", "rp_who"], ["Esc", "back"]]; if Replay.CAMS[rp.ci] in ["drone", "free"]: h.insert(4, ["W A S D  Q E", "rp_fly"])
	var x := b.position.x
	for q in h: var kw := Kit.font(800).get_string_size(q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14.0; Kit.rrect(self, Rect2(x, size.y - 58, kw, 22), Color(0.9, 0.92, 0.95, 0.9 * a), 4.0); draw_string(Kit.font(800), Vector2(x + 7, size.y - 42), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.05, 0.06, 0.08, a)); var t := Loc.t(q[1]); draw_string(Kit.font(600), Vector2(x + kw + 8, size.y - 41), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.85 * a)); x += kw + 8 + Kit.font(600).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 26.0
