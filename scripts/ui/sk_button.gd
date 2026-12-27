class_name SkButton
extends Button
## Glass button: amber light when chosen, solid amber for the main action of a screen.
var k := 0.0; var skew := 0.0; var label := ""; var sub := ""; var big := 24; var on := false; var accent := Kit.ACC; var align := 0; var icon_col = null; var press := 0.0; var base_a := 0.55; var ic := ""; var rad := 9.0
static func make(t: String, w := 320.0, h := 58.0, sz := 24, cb = null) -> SkButton:
	var b := SkButton.new(); b.label = t; b.custom_minimum_size = Vector2(w, h); b.size = Vector2(w, h); b.big = sz
	if cb: b.pressed.connect(cb)
	return b
func _ready() -> void:
	flat = true; focus_mode = Control.FOCUS_ALL; for s in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	mouse_entered.connect(func(): if not disabled: grab_focus()); focus_entered.connect(func(): Snd.ui("hover", -8.0, 1.2)); pressed.connect(func(): press = 1.0; Snd.ui("click", -6.0))
func _process(dt: float) -> void:
	var t := 1.0 if has_focus() and not disabled else 0.0; if absf(k - t) > 0.001 or press > 0.0: k = lerpf(k, t, 1.0 - exp(-dt * 16.0)); press = move_toward(press, 0.0, dt * 5.0); queue_redraw()
func _draw() -> void:
	var w := size.x; var h := size.y; var r := Rect2(0, 0, w, h); var solid := on and align == 1 and big >= 24; var c := Kit.TX if not disabled else Color(1, 1, 1, 0.30)
	if solid:
		for i in 3: Kit.rrect(self, r.grow(4.0 + i * 5.0), Color(Kit.ACC, (0.05 + 0.07 * k) / (i + 1)), rad + 4.0 + i * 5.0)
		Kit.rrect(self, r, Kit.ACC.lerp(Kit.ACC2, 0.25 + 0.75 * k), rad, Color(1, 0.9, 0.7, 0.55)); c = Color(0.07, 0.055, 0.03)
	else:
		Kit.rrect(self, r, Color(Kit.BG.r, Kit.BG.g, Kit.BG.b, base_a + 0.20), rad, Color(0.85, 0.87, 0.9, 0.18 + 0.12 * k)); var u := maxf(k, 0.75 if on else 0.0)
		if u > 0.01: Kit.beam(self, Rect2(1, 1.5, w - 2, h - 3), u, 5.0)
	if press > 0.0: Kit.rrect(self, r, Color(1, 1, 1, snappedf(press * 0.28, 0.02)), rad)
	var f := Kit.font(700); var y := h * 0.5 + big * 0.36 - (9 if sub != "" else 0); var x := 24.0 + 4.0 * k if align == 0 else 0.0
	if ic != "": Wid.ico(self, ic, Vector2(x + big * 0.5, h * 0.5), big * 1.25, c if not (k > 0.4 and not solid) else Kit.ACC2); x += big * 1.6
	if icon_col != null: Kit.rrect(self, Rect2(20, h * 0.5 - 9, 18, 18), icon_col, 4.0); x += 24.0
	var sz := big; var mw := w - 26.0 - (x if align == 0 else 0.0); while sz > 11 and f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > mw: sz -= 1
	draw_string(f, Vector2(x, y), label, HORIZONTAL_ALIGNMENT_LEFT if align == 0 else HORIZONTAL_ALIGNMENT_CENTER, w - x if align == 0 else w, sz, c)
	if sub != "": draw_string(Kit.font(500), Vector2(x, y + big * 0.86), sub, HORIZONTAL_ALIGNMENT_LEFT if align == 0 else HORIZONTAL_ALIGNMENT_CENTER, w - 30 if align == 0 else w, int(big * 0.70), Color(c, 0.72))
