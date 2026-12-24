class_name SkButton
extends Button
## Slanted button with animated accent fill.
var k := 0.0; var skew := 14.0; var label := ""; var sub := ""; var big := 24; var on := false; var accent := Kit.ACC; var align := 0; var icon_col = null; var press := 0.0; var base_a := 0.55
static func make(t: String, w := 320.0, h := 58.0, sz := 24, cb = null) -> SkButton:
	var b := SkButton.new(); b.label = t; b.custom_minimum_size = Vector2(w, h); b.size = Vector2(w, h); b.big = sz
	if cb: b.pressed.connect(cb)
	return b
func _ready() -> void:
	flat = true; focus_mode = Control.FOCUS_ALL; for s in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(func(): if not disabled: grab_focus()); focus_entered.connect(func(): Snd.ui("hover", -8.0, 1.2)); pressed.connect(func(): press = 1.0; Snd.ui("click", -6.0))
func _process(dt: float) -> void:
	var t := 1.0 if (has_focus() or on) and not disabled else 0.0; if absf(k - t) > 0.001 or press > 0.0: k = lerpf(k, t, 1.0 - exp(-dt * 16.0)); press = move_toward(press, 0.0, dt * 5.0); queue_redraw()
func _draw() -> void:
	var w := size.x; var h := size.y; var s := skew; var poly := func(x0: float, x1: float) -> PackedVector2Array: return PackedVector2Array([Vector2(x0 + s, 0), Vector2(x1 + s, 0), Vector2(x1, h), Vector2(x0, h)])
	draw_colored_polygon(poly.call(0.0, w - s), Color(0.045, 0.055, 0.08, base_a + 0.12 * k)); if k > 0.01:
		var a: PackedVector2Array = poly.call(0.0, maxf((w - s) * k, 1.0)); draw_polygon(a, PackedColorArray([accent, accent.lerp(Kit.ACC2, 0.7 * k), accent.lerp(Kit.ACC2, 0.7 * k), accent]))
	draw_polyline(PackedVector2Array([Vector2(s, 0), Vector2(w, 0), Vector2(w - s, h), Vector2(0, h), Vector2(s, 0)]), Color(1, 1, 1, 0.10 + 0.35 * k), 1.0, true)
	if press > 0.0: draw_colored_polygon(poly.call(0.0, w - s), Color(1, 1, 1, press * 0.35))
	var f := Kit.font(700, true); var c := Kit.TX if not disabled else Color(1, 1, 1, 0.3); var y := h * 0.5 + big * 0.35 - (9 if sub != "" else 0); var x := 26.0 + 8.0 * k if align == 0 else 0.0
	if icon_col != null: draw_rect(Rect2(20, h * 0.5 - 9, 18, 18), icon_col); x += 24.0
	draw_string(f, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT if align == 0 else HORIZONTAL_ALIGNMENT_CENTER, w - 20 if align == 0 else w, big, c)
	if sub != "": draw_string(Kit.font(500), Vector2(x, y + big * 0.86), sub, HORIZONTAL_ALIGNMENT_LEFT, w - 30, int(big * 0.62), Color(1, 1, 1, 0.72))
