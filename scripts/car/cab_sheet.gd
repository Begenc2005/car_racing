class_name CabSheet
extends Control
## Everything that lights up in the cockpit is drawn on one sheet: dials or instrument screen on the left, the middle screen on the right.
var h: Dictionary; var s := {"v": 0.0, "rpm": 0.0, "red": 7000.0, "gear": 1, "ev": false, "nitro": 0.5, "sig": 0, "blink": false, "haz": false, "low": false, "high": false, "abs": false, "esc": false, "hand": false, "dmg": 0.0, "temp": 85.0, "odo": 0.0, "boost": 0.0, "mode": "", "pwr": 0.0, "place": "", "lap": "", "time": 0.0, "auto": true, "mph": false}
var pts := PackedVector2Array(); var me := Vector2.ZERO; var yaw := 0.0; var clock := 21.5; var tempc := 24; var title := ""; var F: Font; var FB: Font; var W := 1536.0; var H := 768.0; var ac := Color(1.0, 0.30, 0.10); var ink := Color(0.94, 0.95, 0.97); var retro := false
func _ready() -> void:
	F = load("res://assets/fonts/Rajdhani-SemiBold.ttf") if ResourceLoader.exists("res://assets/fonts/Rajdhani-SemiBold.ttf") else ThemeDB.fallback_font; FB = load("res://assets/fonts/Rajdhani-Bold.ttf") if ResourceLoader.exists("res://assets/fonts/Rajdhani-Bold.ttf") else F
	var a: Array = h.amb; ac = Color(a[0], a[1], a[2]); ac = ac.lerp(Color.WHITE, 0.12); retro = h.clu == "retro"
func tx(p: Vector2, t: String, sz: float, c := Color.WHITE, al := 0, bold := true) -> void:
	var f := FB if bold else F; var n := maxi(int(sz), 4); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x; draw_string(f, p + Vector2([0.0, -w * 0.5, -w][al + (0 if al >= 0 else 0)], sz * 0.34), t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, c)
func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.0015, 0.0015, 0.002)); var q := H * 0.5
	match String(h.clu):
		"twin", "retro", "triple", "tach":
			_rpm(Vector2(q * 0.5, q * 0.5), q * 0.5); var c: String = h.clu
			if c == "tach": _side_l(Rect2(W * 0.25, 0, W * 0.2125, q)); _side_r(Rect2(0, q, W * 0.2125, q))
			else: _spd(Vector2(W * 0.25 + q * 0.5, q * 0.5), q * 0.5)
			if c == "twin": _info(Rect2(0, q, W * 0.0735, q * 0.5))
			elif c == "retro": _small(Vector2(q * 0.25, q * 1.25), q * 0.25, "FUEL", ["E", "1/2", "F"]); _small(Vector2(q * 0.75, q * 1.25), q * 0.25, "TEMP", ["C", "", "H"])
			elif c == "triple": _small(Vector2(q * 0.25, q * 1.25), q * 0.25, "FUEL", ["E", "1/2", "F"])
			if h.aux: _small(Vector2(q * 0.25, q * 1.75), q * 0.25, "BOOST", ["-1", "0", "1", "2"]); _small(Vector2(q * 0.75, q * 1.75), q * 0.25, "OIL", ["0", "4", "8"]); _small(Vector2(q * 1.25, q * 1.75), q * 0.25, "VOLT", ["8", "12", "16"])
		"race": _race(Rect2(0, 0, W * 0.5, H * h.rc[3]))
		_: _wide(Rect2(0, 0, W * 0.5, H * h.rc[3]))
	_mid(Rect2(W * h.rs[0], H * h.rs[1], W * h.rs[2], H * h.rs[3]))
	if h.clu == "pano": _trip(Rect2(W * 0.5, H * 0.32, W * 0.5, H * 0.295))
# ---------------------------------------------------------------- round dials
const A0 := 2.356; const A1 := 7.069      # 135 to 405 degrees
func _face(c: Vector2, r: float, n: int, sub: int, red: float, lab: Callable, sz: float, a0 := A0, a1 := A1) -> void:
	var base := Color(0.007, 0.007, 0.008) if not retro else Color(0.012, 0.011, 0.010); var yel: bool = h.clu == "tach" and h.style == "super"; if yel: base = Color(0.52, 0.34, 0.015)
	var col := ink if not yel else Color(0.01, 0.01, 0.01); draw_circle(c, r, base, true, -1.0, true); draw_arc(c, r * 0.965, a0, a1, 96, col * Color(1, 1, 1, 0.5), r * 0.006, true)
	if red < 1.0: draw_arc(c, r * 0.925, lerpf(a0, a1, red), a1, 48, Color(0.80, 0.02, 0.01), r * 0.075, true)
	for i in n * sub + 1:
		var f := float(i) / (n * sub); var a := lerpf(a0, a1, f); var d := Vector2(cos(a), sin(a)); var big := i % sub == 0; var hot := f >= red - 0.001; draw_line(c + d * r * 0.965, c + d * r * (0.83 if big else 0.895), Color(1.0, 0.16, 0.08) if hot and not yel else col, r * (0.018 if big else 0.008), true)
		if big: tx(c + d * r * 0.685, lab.call(i / sub), r * sz, Color(1.0, 0.25, 0.15) if hot and not yel else col, 1)
	draw_circle(c, r * 0.5, Color(0, 0, 0, 0.10), true, -1.0, true)
func _rpm(c: Vector2, r: float) -> void:
	if s.ev: _face(c, r, 10, 4, 2.0, func(i): return str(i * 10), 0.15); tx(c + Vector2(0, r * 0.36), "POWER %", r * 0.10, ink * 0.7, 1)
	else: var n := ceili(s.red / 1000.0) + 1; _face(c, r, n, 5, s.red / (n * 1000.0), func(i): return str(i), 0.20 if n < 9 else 0.17); tx(c + Vector2(0, -r * 0.34), "x1000 /min", r * 0.085, ink * 0.65 if not (h.clu == "tach" and h.style == "super") else Color(0.02, 0.02, 0.02), 1, false)
	if h.clu in ["triple", "tach"]:
		var bx := Rect2(c + Vector2(-r * 0.34, r * 0.26), Vector2(r * 0.68, r * 0.44)); draw_style_box(_box(Color(0.004, 0.004, 0.005), r * 0.05), bx); tx(bx.position + Vector2(r * 0.50, r * 0.17), str(int(absf(s.v) * (0.621371 if s.mph else 1.0))), r * 0.27, ink, 2); tx(bx.position + Vector2(r * 0.50, r * 0.36), "mph" if s.mph else "km/h", r * 0.095, ink * 0.6, 2, false); tx(bx.position + Vector2(r * 0.60, r * 0.22), _gear(), r * 0.30, ac, 1)
	else:
		if not retro: tx(c + Vector2(0, r * 0.62), _gear(), r * 0.30, ac, 1)
	_tells(c + Vector2(0, -r * 0.16 if h.clu != "twin" else r * 0.30), r * 0.085)
func _spd(c: Vector2, r: float) -> void:
	var top: float = ceilf((h.get("vmax", 300.0) * 1.12 * (0.621 if s.mph else 1.0)) / 20.0) * 20.0; var st := 20 if top <= 260 else 40; var n := int(ceilf(top / st)); _face(c, r, n, 4 if st == 40 else 2, 2.0, func(i): return str(i * st), 0.145); tx(c + Vector2(0, -r * 0.34), "mph" if s.mph else "km/h", r * 0.10, ink * 0.65, 1, false)
	var bx := Rect2(c + Vector2(-r * 0.30, r * 0.52), Vector2(r * 0.60, r * 0.17)); draw_style_box(_box(Color(0.004, 0.004, 0.005) if not retro else Color(0.55, 0.55, 0.52), r * 0.02), bx); tx(bx.get_center(), "%06d" % int(h.get("km0", 4210) + s.odo / 1000.0), r * 0.13, ink if not retro else Color(0.01, 0.01, 0.01), 1)
	h["sp_max"] = float(n * st)
func _small(c: Vector2, r: float, t: String, L: Array) -> void:
	_face(c, r, L.size() - 1, 4, 2.0, func(i): return L[i], 0.24, deg_to_rad(150), deg_to_rad(390)); tx(c + Vector2(0, r * 0.52), t, r * 0.20, ink * 0.75, 1)
func _gear() -> String: return "R" if s.gear < 0 else ("N" if s.gear == 0 else ("D" if s.ev else str(s.gear)))
func _box(c: Color, r: float) -> StyleBoxFlat: var b := StyleBoxFlat.new(); b.bg_color = c; b.set_corner_radius_all(int(r)); return b
## warning lamps: indicator, beam, brakes, stability
func _tells(c: Vector2, u: float) -> void:
	var L := []; if s.low: L.append("low")
	if s.high: L.append("high")
	if s.hand: L.append("hand")
	if s.esc: L.append("esc")
	if s.abs: L.append("abs")
	if s.dmg > 0.3: L.append("eng")
	for i in L.size():
		var p := c + Vector2((i - (L.size() - 1) * 0.5) * u * 2.6, 0)
		match L[i]:
			"low", "high": var g := Color(0.05, 0.75, 0.2) if L[i] == "low" else Color(0.10, 0.35, 1.0); draw_arc(p, u * 0.6, -PI * 0.5, PI * 0.5, 14, g, u * 0.18, true); draw_line(p + Vector2(0, -u * 0.6), p + Vector2(0, u * 0.6), g, u * 0.18, true); for k in 3: draw_line(p + Vector2(-u * 0.25, (k - 1) * u * 0.42), p + Vector2(-u * 0.95, (k - 1) * u * 0.42 + (u * 0.22 if L[i] == "low" else 0.0)), g, u * 0.15, true)
			"hand": draw_arc(p, u * 0.62, 0, TAU, 24, Color(0.9, 0.03, 0.02), u * 0.16, true); tx(p, "P", u * 1.0, Color(0.9, 0.03, 0.02), 1)
			"abs": draw_arc(p, u * 0.75, 0, TAU, 24, Color(0.95, 0.55, 0.0), u * 0.14, true); tx(p, "ABS", u * 0.62, Color(0.95, 0.55, 0.0), 1)
			"esc": draw_arc(p, u * 0.75, 0, TAU, 24, Color(0.95, 0.55, 0.0), u * 0.14, true); tx(p, "ESC", u * 0.58, Color(0.95, 0.55, 0.0), 1)
			"eng": draw_rect(Rect2(p - Vector2(u * 0.7, u * 0.42), Vector2(u * 1.4, u * 0.84)), Color(0.95, 0.45, 0.0), false, u * 0.16, true)
	for g in [-1, 1]:
		if s.blink and (s.haz or s.sig == g): var p := c + Vector2(g * u * 6.6, 0); draw_colored_polygon(PackedVector2Array([p + Vector2(g * u * 1.0, 0), p + Vector2(0, -u * 0.8), p + Vector2(0, -u * 0.35), p + Vector2(-g * u * 0.8, -u * 0.35), p + Vector2(-g * u * 0.8, u * 0.35), p + Vector2(0, u * 0.35), p + Vector2(0, u * 0.8)]), Color(0.05, 0.9, 0.2))
# ---------------------------------------------------------------- screens
func _info(r: Rect2) -> void:
	draw_set_transform(r.position, 0.0, Vector2(r.size.x / 100.0, r.size.y / 170.0)); draw_rect(Rect2(0, 0, 100, 170), Color(0.003, 0.003, 0.004)); tx(Vector2(50, 46), _gear(), 74, ac, 1); tx(Vector2(50, 96), str(int(absf(s.v) * (0.621371 if s.mph else 1.0))), 42, ink, 1); tx(Vector2(50, 121), "mph" if s.mph else "km/h", 15, ink * 0.6, 1, false); tx(Vector2(50, 150), "%d°C" % tempc, 17, ink * 0.8, 1, false); draw_set_transform(Vector2.ZERO)
func _wide(r: Rect2) -> void:
	var u := r.size.y / 100.0; var c := r.get_center(); draw_rect(r, Color(0.0035, 0.004, 0.006)); for i in 14: draw_line(Vector2(r.position.x, r.end.y - i * i * 0.35 * u), Vector2(r.end.x, r.end.y - i * i * 0.35 * u), ac * Color(1, 1, 1, 0.020), 1.0)
	var f: float = clampf(s.rpm / (ceilf(s.red / 1000.0 + 0.5) * 1000.0), 0.0, 1.0) if not s.ev else clampf(absf(s.pwr), 0.0, 1.0); var rf: float = s.red / (ceilf(s.red / 1000.0 + 0.5) * 1000.0)
	# arc of the revolutions on the left, range or boost on the right, road and speed between them
	var L := Vector2(r.position.x + 47.0 * u, c.y + 2.0 * u); var R := Vector2(r.end.x - 47.0 * u, c.y + 2.0 * u)
	draw_arc(L, 36 * u, A0, A1, 72, Color(1, 1, 1, 0.07), 6.5 * u, true); draw_arc(L, 36 * u, A0, lerpf(A0, A1, f), 72, (ac if f < rf * 0.94 else Color(1, 0.05, 0.02)), 6.5 * u, true); if not s.ev: draw_arc(L, 40.5 * u, lerpf(A0, A1, rf), A1, 24, Color(0.9, 0.03, 0.02), 1.6 * u, true)
	var n := int(ceilf(s.red / 1000.0 + 0.5)) if not s.ev else 10
	for i in n + 1: var a := lerpf(A0, A1, float(i) / n); tx(L + Vector2(cos(a), sin(a)) * 27 * u, str(i) if not s.ev else str(i * 10), 7.0 * u, ink * 0.75, 1, false)
	tx(L + Vector2(0, -1 * u), _gear(), 30 * u, ink, 1); tx(L + Vector2(0, 17 * u), ("/min" if not s.ev else "kW"), 6 * u, ink * 0.5, 1, false)
	tx(c + Vector2(0, -12 * u), str(int(absf(s.v) * (0.621371 if s.mph else 1.0))), 46 * u, ink, 1); tx(c + Vector2(0, 10 * u), "mph" if s.mph else "km/h", 8 * u, ink * 0.55, 1, false)
	var g: float = clampf(s.nitro, 0.0, 1.0); draw_arc(R, 36 * u, A0, A1, 72, Color(1, 1, 1, 0.07), 6.5 * u, true); draw_arc(R, 36 * u, A0, lerpf(A0, A1, g), 72, Color(0.08, 0.55, 1.0), 6.5 * u, true); tx(R + Vector2(0, -3 * u), "%d" % int(g * 100), 22 * u, ink, 1); tx(R + Vector2(0, 11 * u), "BOOST %", 6 * u, ink * 0.5, 1, false); tx(R + Vector2(0, 30 * u), "%d°C" % int(s.temp), 7 * u, ink * 0.7, 1, false)
	if s.ev: pass
	tx(Vector2(c.x - 34 * u, r.position.y + 7 * u), _clk(), 8 * u, ink * 0.8, 1, false); tx(Vector2(c.x + 34 * u, r.position.y + 7 * u), "%d°C" % tempc, 8 * u, ink * 0.8, 1, false); if s.mode != "": tx(Vector2(c.x, r.position.y + 7 * u), s.mode, 7.5 * u, ac, 1)
	_tells(Vector2(c.x, r.end.y - 13 * u), 4.4 * u)
func _race(r: Rect2) -> void:
	draw_rect(r, Color(0.002, 0.002, 0.003)); var ful := r; var hh := minf(r.size.y, r.size.x / 2.26); r = Rect2(r.position, Vector2(r.size.x, hh)); var u := hh / 100.0
	if ful.size.y > hh * 1.2: var y := r.end.y + (ful.size.y - hh) * 0.45; tx(Vector2(r.position.x + 12 * u, y), "LAP " + (s.lap if s.lap != "" else "-"), 22 * u, ink * 0.8, 0); tx(Vector2(r.end.x - 12 * u, y), "P " + (s.place if s.place != "" else "-"), 22 * u, ac, 2)
	var n := 15; var f: float = (s.rpm / maxf(s.red, 1.0) - 0.55) / 0.43 if not s.ev else absf(s.pwr)
	for i in n: var on := f > float(i) / n; var c := Color(0.05, 0.9, 0.15) if i < 5 else (Color(0.95, 0.5, 0.0) if i < 10 else Color(0.1, 0.25, 1.0)); if f > 1.0: c = Color(0.1, 0.25, 1.0) if fmod(s.time, 0.12) < 0.06 else Color(0, 0, 0); draw_circle(Vector2(r.position.x + r.size.x * (i + 0.5) / n, r.position.y + 7 * u), 4.6 * u, c if on else Color(0.03, 0.03, 0.035), true, -1.0, true)
	var c := r.get_center(); tx(c + Vector2(0, 8 * u), _gear(), 74 * u, ink, 1); draw_rect(Rect2(c + Vector2(-26 * u, -29 * u), Vector2(52 * u, 74 * u)), ac, false, 1.2 * u, true)
	tx(Vector2(r.position.x + 44 * u, c.y - 14 * u), str(int(absf(s.v) * (0.621371 if s.mph else 1.0))), 34 * u, ink, 1); tx(Vector2(r.position.x + 44 * u, c.y + 4 * u), "mph" if s.mph else "km/h", 8 * u, ink * 0.5, 1, false); tx(Vector2(r.end.x - 44 * u, c.y - 14 * u), "%d" % int(s.rpm), 25 * u, ink, 1); tx(Vector2(r.end.x - 44 * u, c.y + 4 * u), "/min", 8 * u, ink * 0.5, 1, false)
	var g: float = clampf(s.nitro, 0.0, 1.0)
	for i in 12: draw_rect(Rect2(r.position.x + (12 + i * 5.3) * u, r.end.y - 30 * u, 4.2 * u, 12 * u), Color(0.05, 0.5, 1.0) if g > i / 12.0 else Color(0.03, 0.03, 0.04))
	tx(Vector2(r.position.x + 44 * u, r.end.y - 9 * u), "BOOST", 8 * u, ink * 0.55, 1, false); tx(Vector2(r.end.x - 44 * u, r.end.y - 24 * u), "%d°" % int(s.temp), 15 * u, Color(0.05, 0.8, 0.3) if s.temp < 108 else Color(1, 0.1, 0.05), 1); tx(Vector2(r.end.x - 44 * u, r.end.y - 9 * u), "WATER", 8 * u, ink * 0.55, 1, false); _tells(Vector2(c.x, r.end.y - 0 * u - 50 * u), 0.01)
func _side_l(r: Rect2) -> void:
	var u := r.size.x / 100.0; draw_rect(r, Color(0.003, 0.003, 0.004)); tx(r.position + Vector2(50, 16) * u, _clk(), 15 * u, ink * 0.8, 1, false); var k := [["WATER", "%d°" % int(s.temp), (s.temp - 40.0) / 90.0], ["OIL", "%d°" % int(s.temp * 1.08), (s.temp * 1.08 - 40.0) / 110.0], ["BOOST", "%d%%" % int(s.nitro * 100), s.nitro]]
	for i in 3: var y := r.position.y + (36 + i * 27) * u; tx(Vector2(r.position.x + 8 * u, y), k[i][0], 11 * u, ink * 0.55, 0, false); tx(Vector2(r.end.x - 8 * u, y), k[i][1], 15 * u, ink, 2); draw_rect(Rect2(r.position.x + 8 * u, y + 8 * u, 84 * u, 3.5 * u), Color(0.05, 0.05, 0.06)); draw_rect(Rect2(r.position.x + 8 * u, y + 8 * u, 84 * u * clampf(k[i][2], 0.02, 1.0), 3.5 * u), ac if i < 2 else Color(0.05, 0.5, 1.0))
func _side_r(r: Rect2) -> void: _map(r, 0.5); var u := r.size.x / 100.0; draw_rect(Rect2(r.position, Vector2(r.size.x, 22 * u)), Color(0.003, 0.003, 0.004, 0.85)); tx(r.position + Vector2(50, 11) * u, s.place if s.place != "" else "%.1f km" % (s.odo / 1000.0), 15 * u, ink, 1)
func _clk() -> String: return "%02d:%02d" % [int(clock), int(fmod(clock, 1.0) * 60.0)]
## the middle screen: map that turns with the car, clock, climate
func _mid(r: Rect2) -> void:
	var port := r.size.x * 1.0 < r.size.y * 1.1; var u := minf(r.size.x, r.size.y) / 100.0; draw_rect(r, Color(0.0045, 0.0050, 0.0065)); var bar := 13.0 * u; var mr := Rect2(r.position + Vector2(0, bar), Vector2(r.size.x if port else r.size.x * 0.68, (r.size.y * 0.60 if port else r.size.y) - bar)); _map(mr, 1.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, bar)), Color(0.008, 0.009, 0.012)); tx(r.position + Vector2(5 * u, bar * 0.5), _clk(), 8.5 * u, ink, 0); tx(r.position + Vector2(r.size.x - 5 * u, bar * 0.5), "%d°C" % tempc, 8.5 * u, ink * 0.85, 2, false); tx(r.position + Vector2(r.size.x * 0.5, bar * 0.5), title, 7.5 * u, ink * 0.7, 1, false)
	var p := Rect2(Vector2(mr.end.x, r.position.y + bar), Vector2(r.end.x - mr.end.x, r.size.y - bar)) if not port else Rect2(Vector2(r.position.x, mr.end.y), Vector2(r.size.x, r.end.y - mr.end.y)); draw_rect(p, Color(0.007, 0.008, 0.011)); var m := 4.0 * u
	var rows := [["LAP", s.lap if s.lap != "" else "-"], ["POS", s.place if s.place != "" else "-"], ["TRIP", "%.1f km" % (s.odo / 1000.0)], ["MODE", s.mode if s.mode != "" else "AUTO"]]; var n := rows.size(); var hh := (p.size.y - m * (n + 1)) / n
	for i in n: var q := Rect2(p.position + Vector2(m, m + i * (hh + m)), Vector2(p.size.x - m * 2, hh)); draw_style_box(_box(Color(0.016, 0.018, 0.024), 3 * u), q); tx(q.position + Vector2(3.5 * u, hh * 0.26), rows[i][0], minf(5.5 * u, hh * 0.34), ink * 0.5, 0, false); tx(Vector2(q.end.x - 3.5 * u, q.position.y + hh * 0.64), String(rows[i][1]).to_upper(), minf(9.5 * u, hh * 0.55), ink if i != 3 else ac, 2)
func _trip(r: Rect2) -> void:
	var u := r.size.y / 100.0; draw_rect(r, Color(0.0045, 0.005, 0.0065)); var b := 40; var w := r.size.x / b
	for i in b: var a := 0.10 + 0.75 * absf(sin(s.time * (1.7 + (i % 7) * 0.31) + i * 0.9)) * (0.35 + 0.65 * absf(sin(i * 0.37 + s.time * 0.6))); draw_rect(Rect2(r.position.x + i * w + w * 0.2, r.end.y - 18 * u - a * 42 * u, w * 0.6, a * 42 * u), ac * Color(1, 1, 1, 0.55))
	tx(r.position + Vector2(12 * u, 18 * u), "%.1f km" % (s.odo / 1000.0), 18 * u, ink, 0); tx(Vector2(r.end.x - 12 * u, r.position.y + 18 * u), "%d°C" % tempc, 18 * u, ink * 0.8, 2, false)
func _map(r: Rect2, k: float) -> void:
	draw_rect(r, Color(0.006, 0.010, 0.012)); if pts.size() < 2: return
	var c := r.position + r.size * Vector2(0.5, 0.64); var z := r.size.y / 420.0; var ca := cos(-yaw); var sa := sin(-yaw); var L := PackedVector2Array(); var far := r.size.length() * 0.8
	for i in range(-3, 4): var g := 100.0 * z; var o := fposmod(me.x * z, g); draw_line(Vector2(c.x + i * g - o, r.position.y), Vector2(c.x + i * g - o, r.end.y), Color(1, 1, 1, 0.012), 1.0)
	for p in pts:
		var d := (p - me) * z; var q := Vector2(d.x * ca - d.y * sa, d.x * sa + d.y * ca) + c
		if q.distance_to(c) > far:
			if L.size() > 1: _road(L, r, k)
			L.clear(); continue
		L.append(q)
	if L.size() > 1: _road(L, r, k)
	var t := r.size.y * 0.035 * (1.4 if k < 1.0 else 1.0); draw_colored_polygon(PackedVector2Array([c + Vector2(0, -t * 1.3), c + Vector2(t * 0.85, t), c + Vector2(0, t * 0.5), c + Vector2(-t * 0.85, t)]), Color(1, 1, 1)); draw_circle(c, t * 2.0, Color(ac.r, ac.g, ac.b, 0.14), true, -1.0, true)
func _road(L: PackedVector2Array, r: Rect2, _k: float) -> void:
	var out := PackedVector2Array(); for p in L: if r.has_point(p): out.append(p)
	if out.size() > 1: draw_polyline(out, Color(0.16, 0.19, 0.24), r.size.y * 0.034, true); draw_polyline(out, Color(ac.r, ac.g, ac.b, 0.95), r.size.y * 0.016, true)
