class_name Wid
extends RefCounted
## Small animated widgets shared by the menu screens.
class Logo extends Control:
	var t := 0.0; var sz := 96
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func _draw() -> void:
		var f := Kit.title(); var a := clampf(t * 1.8, 0.0, 1.0); a = 1.0 - pow(1.0 - a, 3.0); var w := f.get_string_size("MERIDIAN", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string(f, Vector2(-60 * (1 - a), sz), "MERIDIAN", HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(Kit.TX, a)); var b := clampf(t * 1.8 - 0.35, 0.0, 1.0); b = 1.0 - pow(1.0 - b, 3.0)
		var y := sz * 1.18; var h := sz * 0.86; var rw := f.get_string_size("RUSH", HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * 0.72)).x + sz * 0.6; var k := h * 0.17
		draw_polygon(PackedVector2Array([Vector2(k, y), Vector2(k + rw * b, y), Vector2(rw * b, y + h), Vector2(0, y + h)]), PackedColorArray([Kit.ACC, Kit.ACC2, Kit.ACC2, Kit.ACC]))
		draw_string(f, Vector2(sz * 0.24, y + h * 0.80), "RUSH", HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * 0.72), Color(0.05, 0.03, 0.03, b))
		var x0 := rw + sz * 0.35; for i in 5: var u := clampf(b * 1.6 - i * 0.12, 0.0, 1.0); draw_line(Vector2(x0, y + h * (0.18 + i * 0.16)), Vector2(x0 + (w - x0 - i * 26.0) * u, y + h * (0.18 + i * 0.16)), Color(Kit.TX, 0.55 - i * 0.1), 3.0 - i * 0.4, true)
		var s := fmod(t, 5.0) / 0.9; if s < 1.0: var sx := lerpf(-40.0, w + 40.0, s); draw_colored_polygon(PackedVector2Array([Vector2(sx + 34, 0), Vector2(sx + 58, 0), Vector2(sx + 22, y + h), Vector2(sx - 2, y + h)]), Color(1, 1, 1, 0.13 * sin(s * PI)))
class TrackMap extends Control:
	var pts := PackedVector2Array(); var id := ""; var t := 0.0; var lw := 5.0; var rampp := PackedVector2Array(); var col := Color.WHITE
	func _init(i := "", w := 5.0) -> void: id = i; lw = w; mouse_filter = Control.MOUSE_FILTER_IGNORE; resized.connect(rebuild)
	func _ready() -> void: rebuild()
	func set_track(i: String) -> void: id = i; t = 0.0; rebuild()
	func rebuild() -> void:
		pts = PackedVector2Array(); if id == "" or size.x < 4: return
		var d: Dictionary = Track.all()[id]; var a: Array = d.c; var mn := Vector2(1e9, 1e9); var mx := -mn; var n := a.size() / 3
		for k in range(0, n, 4): var p := Vector2(a[k * 3], a[k * 3 + 2]); pts.append(p); mn = mn.min(p); mx = mx.max(p)
		var s := minf((size.x - lw * 4) / (mx.x - mn.x), (size.y - lw * 4) / (mx.y - mn.y)); var c := (mn + mx) * 0.5
		for k in pts.size(): pts[k] = (pts[k] - c) * s + size * 0.5
		pts.append(pts[0]); queue_redraw()
	func _process(dt: float) -> void: t += dt; if is_visible_in_tree(): queue_redraw()
	func _draw() -> void:
		var n := pts.size(); if n < 3: return
		var m := clampi(int(n * minf(t / 0.9, 1.0)), 2, n); draw_polyline(pts, Color(col, 0.13), lw * 2.4, true); draw_polyline(pts.slice(0, m), col, lw, true)
		var u := fmod(t * 0.11, 1.0) * (n - 1); var i := int(u); var tail := PackedVector2Array(); for k in 14: tail.append(pts[posmod(i - 13 + k, n - 1)])
		if t > 0.9: draw_polyline(tail, Kit.ACC, lw * 1.1, true); draw_circle(pts[i].lerp(pts[(i + 1) % n], u - i), lw * 1.5, Kit.ACC2, true, -1.0, true)
		var q := (pts[1] - pts[0]).normalized().orthogonal() * lw * 2.4; draw_line(pts[0] - q, pts[0] + q, Kit.CY, lw * 0.8, true)
class Stat extends Control:
	var label := ""; var v := 0.0; var nv := 0.0; var k := 0.0; var kn := 0.0
	func _init(l := "", w := 380.0) -> void: label = l; custom_minimum_size = Vector2(w, 44); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func put(a: float, b := -1.0) -> void: v = a; nv = b if b >= 0.0 else a
	func _process(dt: float) -> void: k = lerpf(k, v, 1.0 - exp(-dt * 7.0)); kn = lerpf(kn, nv, 1.0 - exp(-dt * 7.0)); if absf(k - v) + absf(kn - nv) > 0.0005: queue_redraw()
	func _draw() -> void:
		var w := size.x; draw_string(Kit.font(600), Vector2(0, 17), label, HORIZONTAL_ALIGNMENT_LEFT, w, 17, Kit.DIM); draw_string(Kit.num(), Vector2(0, 18), str(int(round(maxf(k, kn) * 1000))), HORIZONTAL_ALIGNMENT_RIGHT, w, 19, Kit.TX if kn <= k + 0.001 else Color(0.35, 1.0, 0.6))
		var n := 28; var g := 3.0; var bw := (w - g * (n - 1)) / n
		for i in n: var u := (i + 0.5) / n; var c: Color = Kit.ACC.lerp(Kit.ACC2, u / maxf(k, 0.01)) if u < k else (Color(0.35, 1.0, 0.6) if u < kn else Color(1, 1, 1, 0.10)); draw_colored_polygon(PackedVector2Array([Vector2(i * (bw + g) + 3, 26), Vector2(i * (bw + g) + bw + 3, 26), Vector2(i * (bw + g) + bw, 38), Vector2(i * (bw + g), 38)]), c)
class Stars extends Control:
	var n := 0; var r := 12.0; var pop := [1.0, 1.0, 1.0]; var tot := 3
	func _init(c := 0, rad := 12.0) -> void: n = c; r = rad; custom_minimum_size = Vector2(r * 7.2, r * 2.3); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func animate(c: int) -> void:
		n = c; pop = [0.0, 0.0, 0.0]
		for i in c: var tw := create_tween(); tw.tween_interval(0.5 + i * 0.4); tw.tween_callback(func(): Snd.ui("pickup", -2.0, 0.9 + i * 0.18)); tw.tween_method(func(x): pop[i] = x; queue_redraw(), 2.4, 1.0, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	func _draw() -> void:
		for i in tot:
			var p := Vector2(r * 1.2 + i * r * 2.4, r * 1.15); Kit.star(self, p, r, Color(1, 1, 1, 0.14)); if i < n and pop[i] > 0.0: Kit.star(self, p, r * pop[i], Color(1.0, 0.78, 0.18))
class Ico extends Control:
	var kind := "coin"; var col := Color.WHITE
	func _init(k := "coin", s := 22.0, c := Color.WHITE) -> void: kind = k; col = c; custom_minimum_size = Vector2(s, s); size = Vector2(s, s); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var s := size.x; var c := size * 0.5
		match kind:
			"coin":
				var p := PackedVector2Array(); for i in 6: p.append(c + Vector2.from_angle(i * PI / 3 + PI / 6) * s * 0.5)
				draw_colored_polygon(p, Kit.ACC2)
				var q := PackedVector2Array(); for i in 7: q.append(c + Vector2.from_angle(i * PI / 3 + PI / 6) * s * 0.30)
				draw_polyline(q, Color(0.15, 0.07, 0.0), s * 0.09, true)
			"star": Kit.star(self, c, s * 0.52, Color(1.0, 0.78, 0.18))
			"lock": draw_rect(Rect2(s * 0.2, s * 0.45, s * 0.6, s * 0.45), col); draw_arc(Vector2(s * 0.5, s * 0.45), s * 0.2, PI, TAU, 16, col, s * 0.09, true)
class Swatch extends Button:
	var col := Color.WHITE; var sel := false; var k := 0.0
	func _init(c := Color.WHITE, s := 46.0) -> void: col = c; flat = true; custom_minimum_size = Vector2(s, s); for x in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(x, StyleBoxEmpty.new())
	func _ready() -> void: mouse_entered.connect(grab_focus); focus_entered.connect(func(): Snd.ui("hover", -12.0, 1.3)); pressed.connect(func(): Snd.ui("click", -8.0))
	func _process(dt: float) -> void: k = lerpf(k, 1.0 if has_focus() else 0.0, 1.0 - exp(-dt * 16.0)); queue_redraw()
	func _draw() -> void: var c := size * 0.5; var r := size.x * (0.36 + 0.07 * k); draw_circle(c, r, col, true, -1.0, true); draw_circle(c - Vector2(r, r) * 0.28, r * 0.42, Color(1, 1, 1, 0.12), true, -1.0, true); draw_arc(c, r + 2.5, 0, TAU, 36, Color(1, 1, 1, 0.15 + 0.6 * k), 1.5, true); if sel: draw_arc(c, r + 5.5, 0, TAU, 36, Kit.ACC2, 3.0, true)
class Bar extends Control:
	var v := 0.0; var k := 0.0
	func _process(dt: float) -> void: k = lerpf(k, v, 1.0 - exp(-dt * 6.0)); queue_redraw()
	func _draw() -> void:
		var w := size.x; var h := size.y; var s := h * 0.6; var p := func(a: float, b: float) -> PackedVector2Array: return PackedVector2Array([Vector2(a + s, 0), Vector2(b + s, 0), Vector2(b, h), Vector2(a, h)])
		draw_colored_polygon(p.call(0.0, w - s), Color(1, 1, 1, 0.14)); if k > 0.005: draw_polygon(p.call(0.0, (w - s) * k), PackedColorArray([Kit.ACC, Kit.ACC2, Kit.ACC2, Kit.ACC]))
class Fade extends ColorRect:
	func _init() -> void: color = Color(0.01, 0.012, 0.018, 0.0); set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func to(a: float, d := 0.3) -> void: var t := create_tween(); t.tween_property(self, "color:a", a, d); await t.finished
class Card extends Button:
	var e := {}; var st := 0; var lock := false; var k := 0.0; var map: TrackMap; var tex: Texture2D
	func _init(ev: Dictionary, s: int, l: bool) -> void:
		e = ev; st = s; lock = l; flat = true; custom_minimum_size = Vector2(278, 430); for x in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(x, StyleBoxEmpty.new())
		var p := "res://assets/ui/tr_%s.jpg" % String(e.track).trim_suffix("_r"); if ResourceLoader.exists(p): tex = load(p)
		map = TrackMap.new(e.track, 4.0); map.position = Vector2(40, 196); map.size = Vector2(196, 112); add_child(map); if l: map.modulate.a = 0.25
	func _ready() -> void: mouse_entered.connect(grab_focus); focus_entered.connect(func(): Snd.ui("hover", -8.0, 1.2)); pressed.connect(func(): Snd.ui("click", -6.0))
	func _process(dt: float) -> void: k = lerpf(k, 1.0 if has_focus() else 0.0, 1.0 - exp(-dt * 13.0)); map.position.y = 196 - 10 * k; queue_redraw()
	func _draw() -> void:
		var o := Vector2(0, -10 * k); var w := size.x; var h := size.y; var s := 16.0; var q := func(x0, x1, y0, y1) -> PackedVector2Array: return PackedVector2Array([o + Vector2(x0 + s * (1 - y0 / h), y0), o + Vector2(x1 + s * (1 - y0 / h), y0), o + Vector2(x1 + s * (1 - y1 / h), y1), o + Vector2(x0 + s * (1 - y1 / h), y1)])
		draw_colored_polygon(q.call(0.0, w - s, 0.0, h), Color(0.045, 0.055, 0.08, 0.86))
		if tex: var ty := tex.get_size(); var ih := 150.0; var u := 0.5 * (w / ih) * ty.y / ty.x; draw_polygon(q.call(0.0, w - s, 0.0, ih), PackedColorArray([Color(0.62, 0.62, 0.66), Color(0.62, 0.62, 0.66), Color(0.85, 0.85, 0.9), Color(0.85, 0.85, 0.9)]) if not lock else PackedColorArray([Color(0.3, 0.3, 0.35), Color(0.3, 0.3, 0.35), Color(0.1, 0.1, 0.12), Color(0.1, 0.1, 0.12)]), PackedVector2Array([Vector2(0.5 - u, 0), Vector2(0.5 + u, 0), Vector2(0.5 + u, 1), Vector2(0.5 - u, 1)]), tex)
		draw_polygon(q.call(0.0, 5.0 + 5.0 * k, 0.0, h), PackedColorArray([Kit.ACC2, Kit.ACC2, Kit.ACC, Kit.ACC])); var a := 0.4 if lock else 1.0; _fit(Loc.up("m_" + e.mode), o + Vector2(34, 42), w - 66, 25, a); draw_string(Kit.font(600), o + Vector2(30, 176), Loc.t("t_" + String(e.track).trim_suffix("_r")), HORIZONTAL_ALIGNMENT_LEFT, w - 50, 21, Color(Kit.TX, a)); draw_string(Kit.font(500), o + Vector2(20, 338), "%s · %s" % [Loc.t(e.time), Loc.t("rain" if e.wet else "dry")], HORIZONTAL_ALIGNMENT_LEFT, w - 40, 17, Color(Kit.DIM, a))
		for i in 3: Kit.star(self, o + Vector2(34 + i * 30, 366), 12.0, Color(1.0, 0.78, 0.18) if i < st else Color(1, 1, 1, 0.14))
		draw_string(Kit.num(), o + Vector2(14, 410), Kit.money(e.reward) + " CR", HORIZONTAL_ALIGNMENT_LEFT, w, 21, Color(Kit.ACC2, a)); var ol: PackedVector2Array = q.call(0.0, w - s, 0.0, h); ol.append(ol[0]); draw_polyline(ol, Color(1, 1, 1, 0.10 + 0.7 * k), 1.0 + k, true)
	func _fit(t: String, p: Vector2, mw: float, sz: int, a: float) -> void:
		var f := Kit.title()
		while sz > 13 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > mw: sz -= 1
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 8, Color(0, 0, 0, 0.55 * a)); draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(1, 1, 1, a))
