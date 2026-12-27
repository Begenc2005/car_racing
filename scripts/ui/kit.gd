class_name Kit
extends RefCounted
## Look of all screens: smoked glass, warm amber, one squared typeface (Rajdhani; Cyrillic from Exo 2).
const ACC := Color(0.98, 0.60, 0.16); const ACC2 := Color(1.0, 0.70, 0.28); const CY := Color(0.55, 0.86, 1.0); const TX := Color(0.95, 0.95, 0.94); const DIM := Color(0.68, 0.69, 0.70); const BG := Color(0.082, 0.083, 0.088); const RED := Color(1.0, 0.28, 0.16)
static var _f := {}
static func font(w := 600, _it := false) -> Font:
	var k: String = "Regular" if w < 450 else ("Medium" if w < 550 else ("SemiBold" if w < 660 else "Bold")); if _f.has(k): return _f[k]
	var v := FontVariation.new(); v.base_font = load("res://assets/fonts/Rajdhani-%s.ttf" % k); v.variation_transform = Transform2D(Vector2(1.10, 0), Vector2(0, 1.10), Vector2.ZERO); v.opentype_features = {"tnum": 1}
	var c: Font = load("res://assets/fonts/Cyr-%s.ttf" % k); v.fallbacks = [c]; _f[k] = v; return v
static func title() -> Font: return font(700)
static func num() -> Font: return font(700)
static func label(t: String, sz := 20, col := TX, f: Font = null, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f if f else font()); l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col); l.horizontal_alignment = al; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func shadow(l: Label, a := 0.65, s := 6) -> Label: l.add_theme_color_override("font_outline_color", Color(0, 0, 0, a * 0.5)); l.add_theme_constant_override("outline_size", s); return l
static func glass(_skew := 0.0, a := 0.62, blur := 4.2, rad := 12.0) -> ColorRect:
	var r := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ui_glass.gdshader"); m.set_shader_parameter("tint", Color(BG.r, BG.g, BG.b, clampf(a + 0.10, 0.0, 0.92))); m.set_shader_parameter("blur", blur); m.set_shader_parameter("rad", rad); r.material = m; r.resized.connect(func(): m.set_shader_parameter("size", r.size)); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func place(c: Control, x: float, y: float, w := 0.0, h := 0.0) -> Control:
	c.position = Vector2(x, y)
	if w > 0.0: c.custom_minimum_size = Vector2(w, h); c.size = Vector2(w, h)
	return c
static var still := false
static func intro(c: CanvasItem, dx := -60.0, delay := 0.0, dur := 0.5) -> void:
	if still: return
	c.modulate.a = 0.0; var p: Vector2 = c.position; c.position.x = p.x + dx * 0.5; var t := c.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_property(c, "modulate:a", 1.0, dur).set_delay(delay); t.tween_property(c, "position:x", p.x, dur).set_delay(delay)
static func ftime(t: float) -> String: return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)] if t > 0.0 else "--:--.--"
static func money(n: int) -> String:
	var s := str(n); var o := ""
	while s.length() > 3: o = " " + s.right(3) + o; s = s.left(s.length() - 3)
	return s + o
static func star(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array(); for i in 10: var a := -PI / 2 + i * PI / 5; pts.append(p + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	c.draw_colored_polygon(pts, col)
# --- shapes
static var _sb := {}
static func rrect(c: CanvasItem, r: Rect2, col: Color, rad := 6.0, line := Color(1, 1, 1, 0), lw := 1) -> void:
	var k := "%s|%d|%s|%d" % [col.to_html(), int(rad), line.to_html(), lw]
	if not _sb.has(k):
		if _sb.size() > 400: _sb.clear()
		var s := StyleBoxFlat.new(); s.bg_color = col; s.set_corner_radius_all(int(rad)); s.corner_detail = 6; s.anti_aliasing_size = 0.8
		if line.a > 0.0: s.border_color = line; s.set_border_width_all(lw)
		_sb[k] = s
	c.draw_style_box(_sb[k], r)
## amber light from the left that fades out to the right, with bright hairlines above and below (the chosen line of a menu)
static func beam(c: CanvasItem, r: Rect2, k: float, bar := 6.0) -> void:
	if k <= 0.005: return
	var a := Color(ACC, 0.46 * k); var z := Color(ACC, 0.0); var p := r.position; var e := r.end; c.draw_polygon(PackedVector2Array([p, Vector2(e.x, p.y), e, Vector2(p.x, e.y)]), PackedColorArray([a, z, z, a])); c.draw_polygon(PackedVector2Array([p, Vector2(p.x + r.size.x * 0.4, p.y), Vector2(p.x + r.size.x * 0.4, e.y), Vector2(p.x, e.y)]), PackedColorArray([Color(ACC2, 0.20 * k), z, z, Color(ACC2, 0.20 * k)]))
	for y in [p.y, e.y]:
		for w in [[3.0, 0.22], [1.2, 0.85]]: c.draw_polygon(PackedVector2Array([Vector2(p.x, y - w[0]), Vector2(e.x, y - w[0]), Vector2(e.x, y + w[0]), Vector2(p.x, y + w[0])]), PackedColorArray([Color(ACC2, w[1] * k), z, z, Color(ACC2, w[1] * k)]))
	c.draw_rect(Rect2(p.x, p.y - 1, bar * k, r.size.y + 2), ACC2)
