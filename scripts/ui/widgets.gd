class_name Wid
extends RefCounted
## Small animated widgets shared by the menu screens.
const ICONS := ["flag", "trophy", "car", "roadplus", "wrench", "gear", "info", "power", "coin", "star", "lock", "palette", "camera", "chevron", "pad", "keys", "helmet", "nitro", "gauge", "route", "bars", "key"]
static var _ic: Texture2D
static func ico(c: CanvasItem, kind: String, p: Vector2, s: float, col := Color.WHITE) -> void:
	if _ic == null: _ic = load("res://assets/ui/icons.png")
	var i := ICONS.find(kind); if i >= 0: c.draw_texture_rect_region(_ic, Rect2(p - Vector2(s, s) * 0.6, Vector2(s, s) * 1.2), Rect2((i % 8) * 96, (i / 8) * 96, 96, 96), col)
## the mark of the game: a road running into an M, split by a stroke of light
static func mark(c: CanvasItem, o: Vector2, s: float, k := 1.0) -> void:
	var P := func(a: Array) -> PackedVector2Array: return PackedVector2Array(a.map(func(q): return o + Vector2(q[0], q[1]) * s))
	var w := Color(0.93, 0.92, 0.90, k); var g := Color(0.62, 0.61, 0.60, k)
	c.draw_polygon(P.call([[0.10, 0.92], [0.30, 0.10], [0.44, 0.10], [0.27, 0.92]]), PackedColorArray([g, w, w, g])); c.draw_polygon(P.call([[0.40, 0.10], [0.54, 0.10], [0.60, 0.56], [0.50, 0.72]]), PackedColorArray([w, w, g, g])); c.draw_polygon(P.call([[0.52, 0.70], [0.80, 0.10], [0.96, 0.10], [0.80, 0.92], [0.64, 0.92], [0.73, 0.46], [0.56, 0.80]]), PackedColorArray([w, w, w, g, g, w, w]))
	for q in [[0.055, 0.16], [0.030, 0.30], [0.0, 1.0]]: var d: float = q[0]; c.draw_polygon(P.call([[-0.06 - d, 0.80 + d], [1.10 + d, 0.02 - d], [1.10 + d, 0.10 + d], [0.02 + d, 0.88 + d]]), PackedColorArray([Color(Kit.ACC, 0.0), Color(Kit.ACC2, q[1] * k), Color(Kit.ACC, q[1] * k), Color(Kit.ACC, 0.0)]))
## one line of the main menu: icon, word, amber light and an arrow when chosen
class MenuItem extends Button:
	var label := ""; var ic := ""; var k := 0.0; var press := 0.0; var small := false
	func _init(t: String, i: String, w: float, h: float, cb: Callable, sm := false) -> void:
		label = t; ic = i; small = sm; flat = true; focus_mode = Control.FOCUS_ALL; custom_minimum_size = Vector2(w, h); size = Vector2(w, h); for s in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
		pressed.connect(cb)
	func _ready() -> void: mouse_entered.connect(grab_focus); focus_entered.connect(func(): Snd.ui("hover", -8.0, 1.2)); pressed.connect(func(): press = 1.0; Snd.ui("click", -6.0))
	func _process(dt: float) -> void: var t := 1.0 if has_focus() else 0.0; if absf(k - t) > 0.001 or press > 0.0 or k > 0.5: k = lerpf(k, t, 1.0 - exp(-dt * 14.0)); press = move_toward(press, 0.0, dt * 4.0); queue_redraw()
	func _draw() -> void:
		var w := size.x; var h := size.y; Kit.beam(self, Rect2(0, 1, w, h - 2), k * (0.93 + 0.07 * sin(Time.get_ticks_msec() * 0.003)), 6.0); if press > 0.0: draw_rect(Rect2(0, 0, w, h), Color(Kit.ACC2, press * 0.25))
		var sz := 22 if small else 29; Wid.ico(self, ic, Vector2(48, h * 0.5), 27.0 if small else 33.0, Color(0.66, 0.67, 0.68).lerp(Kit.ACC2, k)); var f := Kit.font(700 if not small else 600); var t := label; while sz > 14 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w - 118: sz -= 1
		draw_string(f, Vector2(82 + 3 * k, h * 0.5 + sz * 0.37), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.86, 0.865, 0.87).lerp(Color.WHITE, k)); if k > 0.05: Wid.ico(self, "chevron", Vector2(w - 28 + 4 * k, h * 0.5), 36.0, Color(Kit.ACC2, k))
## who is driving: helmet, level and the way to the next one, money, stars, input device and the time of day
class TopBar extends Control:
	var title := ""; var wallet := true; var T := 0.0; var pad := false; var shown := -1.0; var x := 0.0
	func _put(s: String, sz: int, col: Color) -> void: var f := Kit.font(700); x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; draw_string(f, Vector2(x, size.y * 0.5 + sz * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	func _line() -> void: x -= 18.0; draw_line(Vector2(x, size.y * 0.5 - 17), Vector2(x, size.y * 0.5 + 17), Color(1, 1, 1, 0.16), 1.0); x -= 18.0
	func _init(t := "", w := true) -> void: title = t; wallet = w; shown = float(int(Game.d.money)); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(dt: float) -> void:
		T += dt; var m := float(int(Game.d.money)); if shown < 0.0: shown = m
		var o := shown; shown = m if absf(m - shown) < 2.0 else lerpf(shown, m, 1.0 - exp(-dt * 7.0)); if T > 1.0 or o != shown: T = 0.0 if T > 1.0 else T; pad = Input.get_connected_joypads().size() > 0; queue_redraw()
	func _draw() -> void:
		var w := size.x; var h := size.y; var m := h * 0.5
		if title == "":
			draw_circle(Vector2(44, m), 23.0, Color(0.30, 0.31, 0.32), true, -1.0, true); draw_circle(Vector2(44, m), 21.0, Color(0.15, 0.155, 0.16), true, -1.0, true); draw_arc(Vector2(44, m), 23.0, 0, TAU, 40, Color(0.75, 0.76, 0.78, 0.8), 1.4, true); Wid.ico(self, "helmet", Vector2(45, m), 27.0, Kit.ACC2)
			var lv := Game.level(); draw_string(Kit.font(700), Vector2(80, m - 5), Loc.up("driver"), HORIZONTAL_ALIGNMENT_LEFT, 260, 21, Kit.TX); var tx := "%s %d" % [Loc.t("lvl"), lv[0]]; var tw := Kit.font(700).get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 14; Kit.rrect(self, Rect2(80, m + 4, tw, 18), Kit.ACC, 4.0); draw_string(Kit.font(700), Vector2(87, m + 18), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.09, 0.07, 0.04))
			Kit.rrect(self, Rect2(80 + tw + 9, m + 10, 152, 6), Color(1, 1, 1, 0.20), 3.0); Kit.rrect(self, Rect2(80 + tw + 9, m + 10, maxf(152.0 * float(lv[1]), 6.0), 6), Color(0.85, 0.85, 0.86), 3.0)
		else: Wid.mark(self, Vector2(22, m - 19), 38.0); draw_string(Kit.font(500), Vector2(76, m - 13), "MERIDIAN RUSH", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Kit.DIM); draw_string(Kit.font(700), Vector2(76, m + 21), Loc.upper(title), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Kit.TX)
		x = w - 22.0; var f := Kit.font(700); var t := Time.get_time_dict_from_system()
		_put("%02d:%02d" % [t.hour, t.minute], 24, Kit.TX); _line(); x -= 15.0; Wid.ico(self, "pad" if pad else "keys", Vector2(x, m), 25.0, Color(0.78, 0.79, 0.80)); x -= 15.0
		if wallet:
			_line(); x -= 11.0; Wid.ico(self, "star", Vector2(x, m - 1), 23.0, Kit.ACC2); x -= 19.0; _put("%d / %d" % [Game.stars_total(), Game.career.size() * 3], 24, Kit.ACC2); x -= 30.0
			x -= 13.0; draw_circle(Vector2(x, m), 13.0, Color(0.84, 0.84, 0.85), true, -1.0, true); draw_string(f, Vector2(x - 13, m + 5), "CR", HORIZONTAL_ALIGNMENT_CENTER, 26, 13, Color(0.10, 0.10, 0.11)); x -= 21.0; _put(Kit.money(int(shown)), 24, Kit.TX)
class Logo extends Control:
	var t := 0.0; var sz := 96
	func _process(dt: float) -> void: t += dt; queue_redraw()
	func _draw() -> void:
		var f := Kit.title(); var a := clampf(t * 1.6, 0.0, 1.0); a = 1.0 - pow(1.0 - a, 3.0); var b := clampf(t * 1.6 - 0.35, 0.0, 1.0); b = 1.0 - pow(1.0 - b, 3.0); Wid.mark(self, Vector2(0, sz * 0.12), sz * 1.42, a); var x := sz * 1.78; var y := sz * 0.86; var w := f.get_string_size("MERIDIAN", HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
		draw_string(f, Vector2(x + 40 * (1 - a), y), "MERIDIAN", HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(Kit.TX, a)); var r := int(sz * 0.62); var q := x; for ch in "RUSH": draw_string(Kit.font(600), Vector2(q + 60 * (1 - b), y + sz * 0.62), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, r, Color(Kit.ACC2, b)); q += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, r).x + sz * 0.30
		draw_polygon(PackedVector2Array([Vector2(q, y + sz * 0.40), Vector2(q + (x + w - q) * b, y + sz * 0.40), Vector2(q + (x + w - q) * b, y + sz * 0.42), Vector2(q, y + sz * 0.42)]), PackedColorArray([Kit.ACC2, Color(Kit.ACC, 0.0), Color(Kit.ACC, 0.0), Kit.ACC2]))
class TrackMap extends Control:
	const LOOSE := Color(0.80, 0.60, 0.36); var loose := []   # gravel sections in the colour of dust
	var pts := PackedVector2Array(); var id := ""; var t := 0.0; var lw := 5.0; var rampp := PackedVector2Array(); var col := Color.WHITE
	func _init(i := "", w := 5.0) -> void: id = i; lw = w; mouse_filter = Control.MOUSE_FILTER_IGNORE; resized.connect(rebuild)
	func _ready() -> void: rebuild()
	func set_track(i: String) -> void: id = i; t = 0.0; rebuild()
	func rebuild() -> void:
		pts = PackedVector2Array(); if id == "" or size.x < 4: return
		var d: Dictionary = Track.all()[id]; var a: Array = d.c; var mn := Vector2(1e9, 1e9); var mx := -mn; var n := a.size() / 3
		for k in range(0, n, 4): var p := Vector2(a[k * 3], a[k * 3 + 2]); pts.append(p); mn = mn.min(p); mx = mx.max(p)
		var s := minf((size.x - lw * 4) / (mx.x - mn.x), (size.y - lw * 4) / (mx.y - mn.y)); var c := (mn + mx) * 0.5
		var gs: Array = d.get("s", []); var q := PackedVector2Array(); loose = []; var run := PackedVector2Array()
		for k in pts.size():
			var p := (pts[k] - c) * s + size * 0.5; var gr := gs.size() > k * 4 and float(gs[k * 4]) > 0.5
			if q.size() > 0 and k < pts.size() - 1 and p.distance_to(q[q.size() - 1]) < maxf(2.0, lw * 0.42): continue
			q.append(p); if gr: run.append(p)
			elif run.size() > 0: run.append(p); loose.append(run); run = PackedVector2Array()
		if run.size() > 1: loose.append(run)
		pts = q; pts.append(pts[0]); queue_redraw()
	func _process(dt: float) -> void: t += dt; if is_visible_in_tree(): queue_redraw()
	func _draw() -> void:
		var n := pts.size(); if n < 3: return
		var m := clampi(int(n * minf(t / 0.9, 1.0)), 2, n); draw_polyline(pts, Color(col, 0.13), lw * 2.4, true); draw_polyline(pts.slice(0, m), col, lw, true)
		if t > 0.9: for g in loose: draw_polyline(g, LOOSE, lw * 1.05, true)
		var u := fmod(t * 0.11, 1.0) * (n - 1); var i := int(u); var tail := PackedVector2Array(); var tl := clampi(n / 14, 5, 14); for k in tl: tail.append(pts[posmod(i - tl + 1 + k, n - 1)])
		if t > 0.9: draw_polyline(tail, Kit.ACC, lw * 1.1, true); draw_circle(pts[i].lerp(pts[(i + 1) % n], u - i), lw * 1.5, Color.WHITE, true, -1.0, true)
		var q := (pts[1] - pts[0]).normalized().orthogonal() * lw * 2.4; draw_line(pts[0] - q, pts[0] + q, Kit.CY, lw * 0.8, true)
class Stat extends Control:
	var label := ""; var v := 0.0; var nv := 0.0; var k := 0.0; var kn := 0.0
	func _init(l := "", w := 380.0) -> void: label = l; custom_minimum_size = Vector2(w, 44); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func put(a: float, b := -1.0) -> void: v = a; nv = b if b >= 0.0 else a
	func _process(dt: float) -> void: k = lerpf(k, v, 1.0 - exp(-dt * 7.0)); kn = lerpf(kn, nv, 1.0 - exp(-dt * 7.0)); if absf(k - v) + absf(kn - nv) > 0.0005: queue_redraw()
	func _draw() -> void:
		var w := size.x; draw_string(Kit.font(500), Vector2(0, 18), Loc.upper(label), HORIZONTAL_ALIGNMENT_LEFT, w, 18, Color(0.80, 0.80, 0.79)); draw_string(Kit.num(), Vector2(0, 19), str(int(round(maxf(k, kn) * 100))), HORIZONTAL_ALIGNMENT_RIGHT, w, 21, Kit.TX if kn <= k + 0.001 else Color(0.45, 1.0, 0.62)); segments(self, Rect2(0, 27, w, 8), k, kn)
	static func segments(c: CanvasItem, r: Rect2, u: float, un: float) -> void:
		Kit.rrect(c, r, Color(1, 1, 1, 0.17), r.size.y * 0.5); var w := r.size.x; var g := 2.5; var split := 0.42
		for i in 4: var a := split * i / 4.0; var e := split * (i + 1) / 4.0; if u > a: c.draw_rect(Rect2(r.position.x + w * a + (g * 0.5 if i > 0 else 2.0), r.position.y, w * (minf(u, e) - a) - g, r.size.y), Color(0.86, 0.86, 0.85))
		var n := 20; for i in n: var a := split + (1.0 - split) * i / n; var e := split + (1.0 - split) * (i + 1) / n; var top := maxf(u, un); if top > a: var col := Kit.ACC2 if u > a else Color(0.45, 1.0, 0.62); c.draw_rect(Rect2(r.position.x + w * a + g * 0.5, r.position.y, w * (minf(top, e) - a) - g, r.size.y), col)
class Stars extends Control:
	var n := 0; var r := 12.0; var pop := [1.0, 1.0, 1.0]; var tot := 3
	func _init(c := 0, rad := 12.0) -> void: n = c; r = rad; custom_minimum_size = Vector2(r * 7.2, r * 2.3); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func animate(c: int) -> void:
		n = c; pop = [0.0, 0.0, 0.0]
		for i in c: var tw := create_tween(); tw.tween_interval(0.5 + i * 0.4); tw.tween_callback(func(): Snd.ui("pickup", -2.0, 0.9 + i * 0.18)); tw.tween_method(func(x): pop[i] = x; queue_redraw(), 2.4, 1.0, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	func _draw() -> void:
		for i in tot:
			var p := Vector2(r * 1.2 + i * r * 2.4, r * 1.15); Kit.star(self, p, r, Color(1, 1, 1, 0.14)); if i < n and pop[i] > 0.0: Kit.star(self, p, r * pop[i], Kit.ACC2)
class Ico extends Control:
	var kind := "coin"; var col := Color.WHITE
	func _init(k := "coin", s := 22.0, c := Color.WHITE) -> void: kind = k; col = c; custom_minimum_size = Vector2(s, s); size = Vector2(s, s); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5; var cl := col; if kind in ["coin", "star"] and col == Color.WHITE: cl = Kit.ACC2
		Wid.ico(self, kind, c, size.x, cl)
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
		var w := size.x; var h := minf(size.y, 8.0); Kit.rrect(self, Rect2(0, 0, w, h), Color(1, 1, 1, 0.16), h * 0.5); if k > 0.005: Kit.rrect(self, Rect2(0, -2, maxf(w * k, h), h + 4), Color(Kit.ACC, 0.20), h * 0.5 + 2); Kit.rrect(self, Rect2(0, 0, maxf(w * k, h), h), Kit.ACC2, h * 0.5)
class Fade extends ColorRect:
	func _init() -> void: color = Color(0.01, 0.012, 0.018, 0.0); set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func to(a: float, d := 0.3) -> void: var t := create_tween(); t.tween_property(self, "color:a", a, d); await t.finished
class Card extends Button:
	var e := {}; var st := 0; var lock := false; var k := 0.0; var map: TrackMap; var tex: Texture2D
	func _init(ev: Dictionary, s: int, l: bool) -> void:
		e = ev; st = s; lock = l; flat = true; custom_minimum_size = Vector2(278, 430); for x in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(x, StyleBoxEmpty.new())
		var p := Game.pic(e.track, e.time); if ResourceLoader.exists(p): tex = load(p)
		map = TrackMap.new(e.track, 4.0); map.position = Vector2(40, 196); map.size = Vector2(196, 112); add_child(map); if l: map.modulate.a = 0.25
	func _ready() -> void: mouse_entered.connect(grab_focus); focus_entered.connect(func(): Snd.ui("hover", -8.0, 1.2)); pressed.connect(func(): Snd.ui("click", -6.0))
	func _process(dt: float) -> void: k = lerpf(k, 1.0 if has_focus() else 0.0, 1.0 - exp(-dt * 13.0)); map.position.y = 196 - 10 * k; queue_redraw()
	func _draw() -> void:
		var o := Vector2(0, -8 * k); var w := size.x; var h := size.y; var a := 0.4 if lock else 1.0; if k > 0.02: for i in 3: Kit.rrect(self, Rect2(o, size).grow(3.0 + 5.0 * i), Color(Kit.ACC, snappedf(0.10 * k / (i + 1), 0.005)), 15.0 + 5.0 * i)
		Kit.rrect(self, Rect2(o, size), Color(Kit.BG.r, Kit.BG.g, Kit.BG.b, 0.86), 12.0)
		if tex:
			var ty := tex.get_size(); var ih := 158.0; var u := 0.5 * (w / ih) * ty.y / ty.x; var pts := PackedVector2Array(); var uv := PackedVector2Array(); var col := PackedColorArray(); var R := 12.0
			for q in [[Vector2(R, R), PI], [Vector2(w - R, R), PI * 1.5]]: for i in 7: pts.append(q[0] + Vector2.from_angle(q[1] + i * PI / 12.0) * R)
			pts.append(Vector2(w, ih)); pts.append(Vector2(0, ih))
			for i in pts.size(): var p := pts[i]; uv.append(Vector2(0.5 - u + 2.0 * u * p.x / w, p.y / ih)); var g := (0.36 if lock else 0.92) * lerpf(0.85, 1.05, p.y / ih); col.append(Color(g, g, g)); pts[i] = p + o
			draw_polygon(pts, col, uv, tex); draw_polygon(PackedVector2Array([o + Vector2(0, ih - 70), o + Vector2(w, ih - 70), o + Vector2(w, ih), o + Vector2(0, ih)]), PackedColorArray([Color(Kit.BG, 0.0), Color(Kit.BG, 0.0), Color(Kit.BG, 0.85), Color(Kit.BG, 0.85)]))
		_fit(Loc.up("m_" + e.mode), o + Vector2(20, 34), w - 40, 25, a); draw_string(Kit.font(700), o + Vector2(20, 184), Loc.t("t_" + String(e.track).trim_suffix("_r")), HORIZONTAL_ALIGNMENT_LEFT, w - 40, 24, Color(Kit.TX, a)); draw_string(Kit.font(500), o + Vector2(20, 340), "%s · %s" % [Loc.t(Game.hour(e)), Loc.t(Game.sky(e))], HORIZONTAL_ALIGNMENT_LEFT, w - 40, 19, Color(Kit.DIM, a)); draw_line(o + Vector2(20, 354), o + Vector2(w - 20, 354), Color(1, 1, 1, 0.12), 1.0)
		if lock: Wid.ico(self, "lock", o + Vector2(w * 0.5, 96), 44.0, Color(1, 1, 1, 0.75))
		for i in 3: Wid.ico(self, "star", o + Vector2(33 + i * 31, 377), 27.0, Kit.ACC2 if i < st else Color(1, 1, 1, 0.16))
		draw_string(Kit.num(), o + Vector2(20, 414), Kit.money(e.reward) + " CR", HORIZONTAL_ALIGNMENT_LEFT, w - 40, 24, Color(Kit.TX, a)); Kit.rrect(self, Rect2(o, size), Color(0, 0, 0, 0), 12.0, Color(0.85, 0.87, 0.9, 0.22).lerp(Kit.ACC2, snappedf(k, 0.05)), 1 if k < 0.5 else 2)
	func _fit(t: String, p: Vector2, mw: float, sz: int, a: float) -> void:
		var f := Kit.title()
		while sz > 13 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > mw: sz -= 1
		draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 8, Color(0, 0, 0, 0.55 * a)); draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(1, 1, 1, a))
