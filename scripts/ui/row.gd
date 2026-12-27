class_name Row
extends Control
## Option row: label + value, changed with left/right, mouse arrows or dragging (slider).
signal changed(v)
var label := ""; var opts: Array = []; var idx := 0; var slider := false; var val := 0.0; var lo := 0.0; var hi := 1.0; var stepv := 0.05; var fmt := "%d%%"; var mulv := 100.0; var k := 0.0; var drag := false
static func option(l: String, o: Array, i: int, cb: Callable, w := 760.0) -> Row: var r := Row.new(); r.label = l; r.opts = o; r.idx = clampi(i, 0, o.size() - 1); r.custom_minimum_size = Vector2(w, 46); r.changed.connect(cb); return r
static func slide(l: String, v: float, a: float, b: float, st: float, cb: Callable, f := "%d%%", m := 100.0, w := 760.0) -> Row: var r := Row.new(); r.label = l; r.slider = true; r.val = v; r.lo = a; r.hi = b; r.stepv = st; r.fmt = f; r.mulv = m; r.custom_minimum_size = Vector2(w, 46); r.changed.connect(cb); return r
func _ready() -> void: focus_mode = Control.FOCUS_ALL; mouse_filter = Control.MOUSE_FILTER_PASS; mouse_entered.connect(grab_focus); focus_entered.connect(func(): Snd.ui("hover", -10.0, 1.2))
func _process(dt: float) -> void: var t := 1.0 if has_focus() else 0.0; if absf(k - t) > 0.002: k = lerpf(k, t, 1.0 - exp(-dt * 16.0)); queue_redraw()
func move(d: int) -> void:
	if slider: val = clampf(snappedf(val + d * stepv, stepv), lo, hi); changed.emit(val)
	else: idx = posmod(idx + d, opts.size()); changed.emit(idx)
	Snd.ui("tick", -8.0, 1.0 + 0.1 * d); queue_redraw()
func _gui_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_left", true): move(-1); accept_event()
	elif e.is_action_pressed("ui_right", true): move(1); accept_event()
	elif e.is_action_pressed("ui_accept") and not slider: move(1); accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var x0 := size.x * 0.5; if slider: drag = e.position.x > x0; _drag(e.position.x)
			elif e.position.x > x0: move(-1 if e.position.x < size.x * 0.75 else 1)
		else: drag = false
		accept_event()
	elif e is InputEventMouseMotion and drag: _drag(e.position.x)
func _drag(x: float) -> void:
	if not drag: return
	var a := size.x * 0.52; var b := size.x - 100.0; val = clampf(snappedf(lerpf(lo, hi, (x - a) / (b - a)), stepv), lo, hi); changed.emit(val); queue_redraw()
func _draw() -> void:
	var w := size.x; var h := size.y; Kit.rrect(self, Rect2(0, 1, w, h - 2), Color(1, 1, 1, 0.045), 7.0); Kit.beam(self, Rect2(0, 2, w, h - 4), k * 0.8, 4.0); var y := h * 0.5 + 7; draw_string(Kit.font(600), Vector2(18 + 6 * k, y), label, HORIZONTAL_ALIGNMENT_LEFT, w * 0.5, 20, Kit.TX.lerp(Color.WHITE, k))
	if slider:
		var a := w * 0.52; var b := w - 100.0; var u := (val - lo) / (hi - lo); Kit.rrect(self, Rect2(a, h * 0.5 - 3, b - a, 6), Color(1, 1, 1, 0.17), 3.0); Kit.rrect(self, Rect2(a, h * 0.5 - 3, maxf((b - a) * u, 6.0), 6), Kit.ACC2, 3.0); draw_circle(Vector2(a + (b - a) * u, h * 0.5), 7 + 2 * k, Color.WHITE, true, -1.0, true); draw_string(Kit.font(700), Vector2(w - 84, y), fmt % (val * mulv), HORIZONTAL_ALIGNMENT_RIGHT, 70, 19, Kit.TX)
	else:
		var a := w * 0.52; draw_string(Kit.font(700), Vector2(a + 34, y), str(opts[idx]), HORIZONTAL_ALIGNMENT_CENTER, w - a - 68, 20, Kit.TX.lerp(Kit.ACC2, k * 0.6)); var m := h * 0.5
		for s in [-1, 1]: var x: float = a + 16 if s < 0 else w - 16; draw_colored_polygon(PackedVector2Array([Vector2(x - 5 * s, m - 8), Vector2(x + 6 * s, m), Vector2(x - 5 * s, m + 8)]), Color(1, 1, 1, 0.35 + 0.65 * k))
