class_name Kit
extends RefCounted
const ACC := Color(1.0, 0.31, 0.13); const ACC2 := Color(1.0, 0.62, 0.14); const CY := Color(0.18, 0.80, 0.94); const TX := Color(0.95, 0.965, 0.985); const DIM := Color(0.66, 0.71, 0.78); const BG := Color(0.03, 0.038, 0.055)
static var _f := {}
static func font(w := 600, it := false) -> Font:
	var k := "%d%s" % [w, it]; if _f.has(k): return _f[k]
	var v := FontVariation.new(); v.base_font = load("res://assets/fonts/Exo2-Italic.ttf" if it else "res://assets/fonts/Exo2.ttf"); v.variation_opentype = {"wght": w}; _f[k] = v; return v
static func title() -> Font:
	if _f.has("t"): return _f.t
	var v := FontVariation.new(); v.base_font = load("res://assets/fonts/RussoOne-Regular.ttf"); v.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.16, 1), Vector2.ZERO); _f.t = v; return v
static func num() -> Font:
	if _f.has("n"): return _f.n
	var v := FontVariation.new(); v.base_font = load("res://assets/fonts/Exo2-Italic.ttf"); v.variation_opentype = {"wght": 800}; v.opentype_features = {"tnum": 1}; _f.n = v; return v
static func label(t: String, sz := 20, col := TX, f: Font = null, al := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f if f else font()); l.add_theme_font_size_override("font_size", sz); l.add_theme_color_override("font_color", col); l.horizontal_alignment = al; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func shadow(l: Label, a := 0.65, s := 6) -> Label: l.add_theme_color_override("font_outline_color", Color(0, 0, 0, a * 0.6)); l.add_theme_constant_override("outline_size", s); return l
static func glass(skew := 0.0, a := 0.78, blur := 3.2) -> ColorRect:
	var r := ColorRect.new(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/ui_glass.gdshader"); m.set_shader_parameter("skew", skew); m.set_shader_parameter("tint", Color(BG.r, BG.g, BG.b, minf(a + 0.12, 0.92))); m.set_shader_parameter("blur", blur); r.material = m; r.resized.connect(func(): m.set_shader_parameter("size", r.size)); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func place(c: Control, x: float, y: float, w := 0.0, h := 0.0) -> Control:
	c.position = Vector2(x, y)
	if w > 0.0: c.custom_minimum_size = Vector2(w, h); c.size = Vector2(w, h)
	return c
static var still := false
static func intro(c: CanvasItem, dx := -60.0, delay := 0.0, dur := 0.45) -> void:
	if still: return
	c.modulate.a = 0.0; var p: Vector2 = c.position; c.position.x = p.x + dx; var t := c.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_property(c, "modulate:a", 1.0, dur).set_delay(delay); t.tween_property(c, "position:x", p.x, dur).set_delay(delay)
static func ftime(t: float) -> String: return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)] if t > 0.0 else "--:--.--"
static func money(n: int) -> String:
	var s := str(n); var o := ""
	while s.length() > 3: o = " " + s.right(3) + o; s = s.left(s.length() - 3)
	return s + o
static func star(c: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array(); for i in 10: var a := -PI / 2 + i * PI / 5; pts.append(p + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	c.draw_colored_polygon(pts, col)
