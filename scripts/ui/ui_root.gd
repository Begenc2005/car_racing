class_name UIRoot
extends CanvasLayer
## All menu screens. Screens are rebuilt on demand so language and size changes apply at once.
var main; var root: Control; var scr: Control; var name_ := ""; var fade: Wid.Fade; var args := []; var top: Control; var hudbox: Control; var toast: Label; var hist: Array = []; var ch := 0; var qk := {"track": 0, "dir": 0, "mode": 0, "laps": 2, "time": 1, "wet": 0, "opp": 7, "lvl": 1, "traffic": 2}; var rg := 0; var fr := {"region": 1, "time": 1, "wet": 0, "traffic": 2}; var gtab := "cars"; var stab := "g"; var gsel := ""; var gscroll := -1.0; var stats: Array = []; var ginfo := {}; var confirm := 0.0; var busy := false; var tips: Label; var bar: Wid.Bar; var binding := false
static var TR: Array = ["marina", "downtown", "skybridge", "oldtown", "tunnel", "grand", "lake", "coast", "pinewood", "serpentine", "cliffs", "summit", "dust", "rally", "highlands", "swan", "skyway", "oldtrail", "spiral", "palerim"]; const RG := ["city", "land", "canyon"]; const MD := ["race", "elim", "time", "drift", "takedown"]; const TM := ["day", "golden", "overcast", "dusk", "night"]
const PAL := ["8c0a0a", "d01515", "ff3b00", "ff7a00", "ffb400", "e8e337", "6fbf1f", "0d6b3a", "0b8f8a", "12b5e5", "1766d6", "0a2f8f", "3a1d8f", "8a2bd0", "d62c8a", "f4f4f2", "a9adb3", "5c6168", "24272c", "070708"]; const RPAL := ["9ea1a6", "d8dade", "2a2b2e", "08080a", "b08a3a", "7a4a2a", "8c0a0a", "12457a"]
func setup(m) -> UIRoot:
	main = m; layer = 10; process_mode = Node.PROCESS_MODE_ALWAYS; root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root); hudbox = Control.new(); hudbox.set_anchors_preset(Control.PRESET_FULL_RECT); hudbox.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hudbox); hudbox.process_mode = Node.PROCESS_MODE_PAUSABLE
	var f := CanvasLayer.new(); f.layer = 20; add_child(f); fade = Wid.Fade.new(); f.add_child(fade); toast = Kit.shadow(Kit.label("", 24, Kit.TX, Kit.font(700), HORIZONTAL_ALIGNMENT_CENTER)); toast.modulate.a = 0.0; f.add_child(toast); get_viewport().size_changed.connect(func(): await get_tree().process_frame; if name_ != "" and name_ != "loading": rebuild()); return self
func S() -> Vector2: return root.get_viewport_rect().size
var word := ""
func say(t: String, col := Kit.TX) -> void: toast.text = t; toast.add_theme_color_override("font_color", col); toast.position = Vector2(0, S().y - 150); toast.size = Vector2(S().x, 40); toast.modulate.a = 1.0; var tw := toast.create_tween(); tw.tween_interval(1.8); tw.tween_property(toast, "modulate:a", 0.0, 0.5)
func open(n: String, a := [], push := true) -> void:
	if push and name_ != "" and name_ not in ["loading", "splash", "lang"] and n != name_: hist.append([name_, args])
	name_ = n; args = a; rebuild()
func rebuild(keep_focus := false) -> void:
	var fi := -1; if keep_focus and scr: var fo := get_viewport().gui_get_focus_owner(); if fo and scr.is_ancestor_of(fo): fi = _foc(scr).find(fo)
	if scr:
		var o := scr; o.name = "old"
		for b in _foc(o): b.focus_mode = Control.FOCUS_NONE
		if keep_focus or Kit.still: o.visible = false; o.queue_free()
		else: var t := o.create_tween(); t.tween_property(o, "modulate:a", 0.0, 0.14); t.tween_callback(o.queue_free); o.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	scr = Control.new(); scr.set_anchors_preset(Control.PRESET_FULL_RECT); scr.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(scr); tips = null; bar = null; noanim = keep_focus; call("_s_" + name_); noanim = false
	var L := _foc(scr)
	if keep_focus and fi >= 0:
		if fi < L.size(): L[fi].grab_focus.call_deferred()
	elif L.size():
		var d: Control = L[0]
		for x in L: if x.has_meta("def"): d = x
		d.grab_focus.call_deferred()
var noanim := false
func _foc(n: Node) -> Array:
	var r := []
	for c in n.get_children():
		if c is Control and c.focus_mode == Control.FOCUS_ALL and c.visible and not (c is BaseButton and c.disabled): r.append(c)
		r.append_array(_foc(c))
	return r
func close() -> void: hist.clear(); name_ = ""; if scr: scr.queue_free(); scr = null
func back() -> void:
	Snd.ui("back", -9.0)
	if hist.is_empty(): return
	var h: Array = hist.pop_back(); name_ = h[0]; args = h[1]; rebuild()
	main.on_screen(name_)
func _input(e: InputEvent) -> void:
	if name_ == "splash" and ((e is InputEventKey and e.pressed) or (e is InputEventMouseButton and e.pressed) or (e is InputEventJoypadButton and e.pressed)): get_viewport().set_input_as_handled(); Snd.ui("whoosh"); main.after_splash(); return
	if busy: return
	if e.is_action_pressed("ui_cancel"):
		if name_ in ["career", "quick", "garage", "settings", "credits", "event", "free", "riddles"]: get_viewport().set_input_as_handled(); back()
		elif name_ == "pause": get_viewport().set_input_as_handled(); main.resume()
		elif name_ == "photo": get_viewport().set_input_as_handled(); main.photo_end()
	if name_ == "garage" and e is InputEventKey and e.pressed and not e.echo and Game.hidden(gsel):      # a word for those who know it
		word = (word + OS.get_keycode_string(e.physical_keycode).left(1)).right(8); if word == "YYLDYRYM": word = ""; Game.win(gsel); _in_say(gsel); rebuild(true); return
	if name_ == "garage" and main.show_room:
		if e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) and dragging: main.show_room.drag(e.relative)
	if name_ == "photo":
		if e is InputEventMouseMotion and dragging: main.cam.orbit += Vector2(-e.relative.x, e.relative.y) * 0.005; main.cam.orbit.y = clampf(main.cam.orbit.y, -0.02, 1.3)
	if e is InputEventMouseButton and name_ in ["garage", "photo"]:
		if e.button_index == MOUSE_BUTTON_LEFT: dragging = e.pressed and get_viewport().gui_get_hovered_control() == null
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and get_viewport().gui_get_hovered_control() == null:
			var z := -1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
			if name_ == "garage": main.show_room.zoom(z)
			else: main.cam.orbit_d = clampf(main.cam.orbit_d * (1.0 + z * 0.08), 2.6, 40.0)
var dragging := false
func _process(dt_: float) -> void: var t0_ := Time.get_ticks_usec(); _frame(dt_); Prof.add("ui_root.f", t0_)
func _frame(dt: float) -> void:
	confirm = maxf(confirm - dt, 0.0)
	if name_ == "garage" and main.show_room:
		var a := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if a.length() > 0.2: main.show_room.drag(a * dt * 420.0)
	if name_ == "photo":
		var a := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if a.length() > 0.2: main.cam.orbit += Vector2(-a.x, a.y) * dt * 1.6; main.cam.orbit.y = clampf(main.cam.orbit.y, -0.02, 1.3)
func _in(c: Control, dx := -60.0, d := 0.0) -> Control:
	if not noanim: Kit.intro(c, dx, d)
	return c
func add(c: Control, x: float, y: float, w := 0.0, h := 0.0) -> Control: scr.add_child(c); return Kit.place(c, x, y, w, h)
func _shade(l := 0.8, r := 0.0) -> void:
	var c := ColorRect.new(); c.color = Color(0.02, 0.02, 0.022, clampf((l + r) * 0.5 - 0.30, 0.0, 0.55)); c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; scr.add_child(c); scr.move_child(c, 0)
func _head(t: String, wallet := true) -> void: _bar(t, wallet)
func _bar(t := "", wallet := true) -> void:
	var g := Kit.glass(0.0, 0.58, 4.2, 13.0); add(g, 42, 32, S().x - 84, 70); var b := Wid.TopBar.new(t, wallet); add(b, 42, 32, S().x - 84, 70); _in(b, -30)
func _wallet() -> void: pass
## key hints on a dark strip along the lower edge
func _keys(a: Array) -> void:
	var s := S(); var g := Kit.glass(0.0, 0.66, 4.2, 0.0); add(g, -4, s.y - 42, s.x + 8, 60); hints(scr, a, s.x - 46.0, s.y - 21.0, true)
static func hints(p: Control, a: Array, x: float, y: float, right := false) -> void:
	var L := []; var w := 0.0
	for k in a: var bw := maxf(Kit.font(600).get_string_size(k[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0, 26.0); var tw := Kit.font(500).get_string_size(Loc.upper(k[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x; L.append([k, bw, tw]); w += bw + tw + 8.0 + 28.0
	if right: x -= w - 28.0
	for q in L: var h := Hint.new(q[0][0], Loc.upper(q[0][1]), q[1]); h.custom_minimum_size = Vector2(q[1] + 8 + q[2], 26); h.size = h.custom_minimum_size; h.position = Vector2(x, y - 13); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(h); x += q[1] + q[2] + 8.0 + 28.0
class Hint extends Control:
	var a := ""; var b := ""; var w := 0.0
	func _init(x: String, y: String, z: float) -> void: a = x; b = y; w = z
	func _draw() -> void: Kit.rrect(self, Rect2(0, 2, w, 22), Color(1, 1, 1, 0.05), 5.0, Color(0.85, 0.86, 0.87, 0.60)); draw_string(Kit.font(600), Vector2(0, 18.5), a, HORIZONTAL_ALIGNMENT_CENTER, w, 15, Color(0.90, 0.90, 0.90)); draw_string(Kit.font(500), Vector2(w + 8, 19.5), b, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.80, 0.80, 0.80))
func btn(t: String, x: float, y: float, w: float, h: float, sz: int, cb: Callable, i := 0, sub := "") -> SkButton: var b := SkButton.make(t, w, h, sz, cb); b.sub = sub; add(b, x, y, w, h); _in(b, -70, 0.05 * i); return b
func _backbtn() -> void: var b := btn(Loc.up("back"), 60, S().y - 108, 170, 50, 21, back, 0); b.set_meta("back", true)
# ------------------------------------------------------------------ boot
func _s_loading() -> void:
	var s := S(); var bg := TextureRect.new(); var p: String = args[0] if args.size() else ""; if p != "" and ResourceLoader.exists(p): bg.texture = load(p)
	var b := ColorRect.new(); b.color = Kit.BG; b.set_anchors_preset(Control.PRESET_FULL_RECT); scr.add_child(b); bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; scr.add_child(bg); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.size = s; bg.pivot_offset = s * 0.5; bg.scale = Vector2(1.12, 1.12); bg.create_tween().tween_property(bg, "scale", Vector2(1.0, 1.0), 14.0)
	var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0, Color(0, 0, 0, 0.0)); gr.set_color(1, Color(0.01, 0.012, 0.02, 0.94)); gr.add_point(0.55, Color(0.01, 0.012, 0.02, 0.15)); g.gradient = gr; g.fill_from = Vector2(0, 0); g.fill_to = Vector2(0, 1); var sh := TextureRect.new(); sh.texture = g; sh.set_anchors_preset(Control.PRESET_FULL_RECT); scr.add_child(sh)
	if args.size() < 2: var l := Wid.Logo.new(); l.sz = 84; add(l, 70, 60)
	else: add(Kit.shadow(Kit.label(Loc.upper(args[1]), 64, Kit.TX, Kit.title())), 70, s.y - 260); add(Kit.shadow(Kit.label(args[2], 26, Kit.ACC2, Kit.font(700))), 74, s.y - 180)
	bar = Wid.Bar.new(); add(bar, 70, s.y - 96, s.x - 140, 12); tips = Kit.label(Loc.t("tip%d" % (randi() % 5 + 1)), 21, Kit.TX); add(tips, 74, s.y - 68); if args.size() >= 2 and str(Game.d.get("shaders", "")) != Game.VER: tips.text = Loc.t("first"); Game.d.shaders = Game.VER
	if args.size() < 2: add(Kit.label(Loc.t("loading"), 21, Kit.DIM, null, HORIZONTAL_ALIGNMENT_RIGHT), s.x - 470, s.y - 130, 400, 28)
func _s_splash() -> void:
	var s := S(); var l := Wid.Logo.new(); l.sz = 128; add(l, s.x * 0.5 - 430, s.y * 0.26); var t := Kit.shadow(Kit.label(Loc.t("press"), 30, Kit.TX, Kit.font(700), HORIZONTAL_ALIGNMENT_CENTER)); add(t, 0, s.y * 0.80, s.x, 40); var tw := t.create_tween().set_loops(); tw.tween_property(t, "modulate:a", 0.25, 0.7); tw.tween_property(t, "modulate:a", 1.0, 0.7)
func _s_lang() -> void:
	var s := S(); _shade(0.7, 0.5); var i := 0
	for l in Loc.LANGS:
		var b := btn(Loc.NAMES[l], s.x * 0.5 - 200, s.y * 0.34 + i * 76, 400, 62, 28, _pick_lang.bind(l), i); b.align = 1; i += 1
		if l == Loc.lang: b.set_meta("def", 1)
func _pick_lang(l: String) -> void: Loc.lang = l; Game.s.lang = l; Game.d.seen = true; Game.save(); main.to_menu()
# ------------------------------------------------------------------ main menu
func _s_main() -> void:
	var s := S(); _bar(); var ph := s.y - 214.0; var g := Kit.glass(0.0, 0.62, 4.6, 13.0); add(g, 42, 138, 334, ph); _in(g, -40); var l := MenuHead.new(); add(l, 42, 138, 334, 104); _in(l, -40, 0.05)
	var L := [["quick", "flag", func(): open("quick")], ["career", "trophy", func(): open("career")], ["garage", "car", func(): _garage("cars")], ["upgrade", "wrench", func(): _garage("up")], ["free", "route", func(): open("free")], ["settings", "gear", func(): open("settings")], ["credits", "info", func(): open("credits")], ["quit", "power", func(): main.quit()]]
	var y := 254.0; var i := 0; var h := minf((ph - 116.0 - 64.0) / L.size(), 63.0)
	for a in L: var b := Wid.MenuItem.new(Loc.up(a[0]), a[1], 334, h - 3.0, a[2]); add(b, 42, y, 334, h - 3.0); _in(b, -50, 0.04 * i); b.pressed.connect(func(): main.last_menu = a[0]); y += h; i += 1; if a[0] == main.last_menu: b.set_meta("def", 1)
	var ln := ColorRect.new(); ln.color = Color(1, 1, 1, 0.13); ln.mouse_filter = Control.MOUSE_FILTER_IGNORE; add(ln, 64, 138 + ph - 56, 290, 1); hints(scr, [["↑ ↓", Loc.t("menu")]], 64, 138 + ph - 28)
	var c := CarCard.new(Game.d.car); add(c, s.x - 42 - 452, 138 + ph - 214, 452, 214); _in(c, 50, 0.12); _keys([["Enter", Loc.t("select")], ["Esc", Loc.t("back")]])
func _garage(tab: String) -> void: gsel = Game.d.car; gtab = tab; open("garage"); main.on_screen("garage")
class MenuHead extends Control:
	func _draw() -> void:
		Wid.mark(self, Vector2(24, 24), 50.0); draw_string(Kit.font(500), Vector2(92, 43), "MERIDIAN RUSH", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.74, 0.74, 0.74)); var sz := 33; var t := Loc.up("menu"); while Kit.font(700).get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 226.0: sz -= 1
		draw_string(Kit.font(700), Vector2(92, 73), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color.WHITE); draw_line(Vector2(22, 100), Vector2(size.x - 22, 100), Color(1, 1, 1, 0.13), 1.0)
## the car in the hall: name, class, engine and four numbers
class CarCard extends Control:
	var id := ""; var k := 0.0
	func _init(i: String) -> void: id = i; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready() -> void: var g := Kit.glass(0.0, 0.58, 4.4, 13.0); g.show_behind_parent = true; add_child(g); Kit.place(g, 0, 0, size.x, size.y); resized.connect(func(): Kit.place(g, 0, 0, size.x, size.y)); if Kit.still: k = 1.0
	func _process(dt: float) -> void: if k < 0.999: k = lerpf(k, 1.0, 1.0 - exp(-dt * 5.0)); queue_redraw()
	func _draw() -> void:
		var c: Dictionary = CarLibrary.CARS[id]; var o: Dictionary = Game.car_opts(id); var w := size.x; var f := Kit.font(700); var r := CarLibrary.rating(id, o.up); draw_string(f, Vector2(24, 40), Loc.upper(c.name), HORIZONTAL_ALIGNMENT_LEFT, w - 150, 31, Color.WHITE)
		var cs := "%s | %d" % [c.cls, r]; var cw := f.get_string_size(cs, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 18.0; Kit.rrect(self, Rect2(w - 22 - cw, 18, cw, 26), Color(0.84, 0.84, 0.83), 5.0); draw_string(f, Vector2(w - 13 - cw, 37), cs, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.10, 0.10, 0.10))
		draw_string(Kit.font(500), Vector2(24, 64), "%s  •  %d %s  •  %s  •  %s KG" % [Loc.upper(c.maker), UIRoot.hp(id), Loc.up("hp"), UIRoot.drive(id), Kit.money(int(c.mass))], HORIZONTAL_ALIGNMENT_LEFT, w - 48, 17, Color(0.78, 0.78, 0.77)); draw_line(Vector2(22, 78), Vector2(w - 22, 78), Color(1, 1, 1, 0.14), 1.0); var st: Array = UIRoot.st(id, o.up); var y := 103.0
		for i in 4:
			var u: float = clampf(st[i], 0.0, 1.0) * k; draw_string(Kit.font(500), Vector2(24, y), Loc.up(["s_speed", "s_accel", "s_handling", "s_nitro"][i]), HORIZONTAL_ALIGNMENT_LEFT, 140, 17, Color(0.86, 0.86, 0.85)); Wid.Stat.segments(self, Rect2(164, y - 10, w - 164 - 70, 8), u, 0.0); draw_string(f, Vector2(w - 62, y + 1), str(int(round(st[i] * 100.0))), HORIZONTAL_ALIGNMENT_RIGHT, 40, 20, Color.WHITE); y += 28.0
static func st(id: String, up: Array) -> Array: var s: Array = CarLibrary.CARS[id].stats; return [s[0] * (1.0 + 0.022 * up[0]), s[1] * (1.0 + 0.03 * up[0] + 0.01 * up[1]), s[2] * (1.0 + 0.03 * up[1] + 0.022 * up[3]), s[3] * (1.0 + 0.06 * up[2])]
static func hp(id: String) -> int:
	var b := 0.0; for q in CarLibrary.CARS[id].tq: b = maxf(b, float(q[0]) * float(q[1]) / 7127.0)
	return int(round(b))
static func drive(id: String) -> String: var x := float(CarLibrary.CARS[id].front); return "RWD" if x < 0.02 else ("FWD" if x > 0.98 else "AWD")
# ------------------------------------------------------------------ career
func _region_tabs(cur: int, cb: Callable) -> void:
	var s := S()
	for i in 3: var b := btn(Loc.up("r_" + RG[i]), 62 + i * 330, 134, 322, 52, 22, cb.bind(i), i); b.on = i == cur; b.align = 1
func _s_career() -> void:
	var s := S(); _shade(0.82, 0.55); _head(Loc.t("career")); var tot := Game.stars_total(); var x := 62.0; _region_tabs(rg, func(i): rg = i; ch = 0; rebuild(true))
	for c in 5:
		var b0 := (rg * 5 + c) * 5; var need: int = Game.career[b0].need; var lk := tot < need; var got := 0; for k in 5: got += int(Game.d.stars.get(Game.career[b0 + k].id, 0))
		var b := btn("%s %d" % [Loc.t("chapter"), c + 1], x, 200, 238, 60, 21, func(): ch = c; rebuild(true), c, ("%d / 15 ★" % got) if not lk else "%d %s" % [need, Loc.t("need_stars")]); b.on = c == ch; b.disabled = lk; x += 246
	var n := 0; var cx: float = (s.x - (5 * 278 + 4 * 14)) * 0.5; var def := false
	for k in 5:
		var e: Dictionary = Game.career[(rg * 5 + ch) * 5 + k]; var st := int(Game.d.stars.get(e.id, 0)); var lk: bool = tot < e.need; var c := Wid.Card.new(e, st, lk); c.disabled = lk; add(c, cx + k * 292, 300, 278, 430); _in(c, 90, 0.06 * n); c.pressed.connect(func(): open("event", [e])); n += 1; if st == 0 and not lk and not def: c.set_meta("def", 1); def = true
	_backbtn(); _keys([["Enter", Loc.t("select")], ["Esc", Loc.t("back")]])
# ------------------------------------------------------------------ free drive
func _s_free() -> void:
	var s := S(); _shade(0.82, 0.55); _head(Loc.t("free")); var w := (s.x - 120.0 - 48.0) / 3.0; var h := s.y * 0.40
	for i in 3:
		var c := Place.new("res://assets/ui/%s.jpg" % ["poster0", "poster1", "poster2"][i], Loc.t("r_" + RG[i]), Loc.t("r_" + RG[i] + "_d"), i == int(fr.region)); add(c, 60 + i * (w + 24), 134, w, h); _in(c, [-60, 0, 60][i], 0.05 * i); c.pressed.connect(func(): fr.region = i; rebuild(true))
	var g := Kit.glass(0.0, 0.62); add(g, 60, 134 + h + 22, 780, 224); _in(g, -60); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); add(v, 70, 134 + h + 34, 760, 200); _in(v, -60)
	v.add_child(Row.option(Loc.t("time"), (TM + ["flow"]).map(func(z): return Loc.t(z)), int(fr.time), func(i): fr.time = i)); v.add_child(Row.option(Loc.t("weather"), ["dry", "damp", "rain", "change", "storm", "winter"].map(func(z): return Loc.t(z)), int(fr.wet), func(i): fr.wet = i)); v.add_child(Row.option(Loc.t("traffic"), ["none", "low", "medium", "high"].map(func(z): return Loc.t(z)), int(fr.traffic), func(i): fr.traffic = i))
	_carbox(870, 134 + h + 22, s.x - 930); var b := btn(Loc.up("start"), s.x - 402, s.y - 130, 360, 72, 32, func(): main.start_race({"mode": "free", "track": ["marina", "lake", "skyway"][int(fr.region)], "region": RG[int(fr.region)], "time": _tm(fr.time), "flow": int(fr.time) >= TM.size(), "wx": int(fr.wet) == 3, "storm": "any" if int(fr.wet) == 4 else "", "winter": int(fr.wet) == 5, "seed": randi() % 9999, "wet": int(fr.wet) == 2, "damp": int(fr.wet) == 1, "opponents": 0, "traffic": [0, 10, 22, 34][int(fr.traffic)], "laps": 1, "reward": 0}), 3); b.on = true; b.align = 1; b.set_meta("def", 1); _backbtn()
	var rb := btn("%s   %d / %d" % [Loc.up("riddles"), Secrets.count(), Secrets.ALL.size()], s.x - 402 - 380, s.y - 130, 360, 72, 24, func(): open("riddles")); rb.align = 1
# ------------------------------------------------------------------ what has been found, and where to look for the rest
func _s_riddles() -> void:
	var s := S(); _shade(0.90, 0.62); _head("%s   %d / %d" % [Loc.t("riddles"), Secrets.count(), Secrets.ALL.size()]); var w := (s.x - 120.0 - 3 * 18.0) / 4.0; var h := (s.y - 134.0 - 120.0 - 2 * 18.0) / 3.0
	for i in Secrets.ALL.size():
		var k: String = Secrets.ALL[i]; var on := Secrets.has(k); var x := 60.0 + (i % 4) * (w + 18.0); var y := 134.0 + (i / 4) * (h + 18.0); var g := Kit.glass(0.0, 0.66 if on else 0.50, 4.2, 13.0); add(g, x, y, w, h); _in(g, 40, 0.03 * i)
		var a := Kit.shadow(Kit.label(Loc.t("sx_" + k) if on else "? ? ?", 27, Kit.ACC2 if on else Color(1, 1, 1, 0.42), Kit.title())); var b := Kit.label(Loc.t(("sd_" if on else "sh_") + k), 19, Kit.TX if on else Kit.DIM, Kit.font(500)); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add(a, x + 22, y + 16, w - 44, 36); add(b, x + 22, y + 60, w - 44, h - 76); _in(a, 40, 0.03 * i); _in(b, 40, 0.03 * i)
	var pz := Kit.label(Loc.t("r_prize_on" if Secrets.count() == Secrets.ALL.size() else "r_prize"), 20, Kit.ACC2 if Secrets.count() == Secrets.ALL.size() else Kit.DIM, Kit.font(600), HORIZONTAL_ALIGNMENT_RIGHT); add(pz, s.x - 60 - 900, s.y - 78, 900, 34)
	_backbtn(); _keys([["Esc", Loc.t("back")]])
class Place extends Button:
	var tex: Texture2D; var t := ""; var d := ""; var on := false; var k := 0.0
	func _init(p: String, a: String, b: String, o: bool) -> void:
		t = a; d = b; on = o; flat = true; if ResourceLoader.exists(p): tex = load(p)
		for x in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(x, StyleBoxEmpty.new())
	func _ready() -> void: mouse_entered.connect(grab_focus); focus_entered.connect(func(): Snd.ui("hover", -8.0, 1.2)); pressed.connect(func(): Snd.ui("click", -6.0))
	func _process(dt: float) -> void: k = lerpf(k, 1.0 if has_focus() else 0.0, 1.0 - exp(-dt * 13.0)); queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); Kit.rrect(self, r, Color(Kit.BG, 0.9), 12.0)
		if tex: var z := tex.get_size(); var u := size.x / size.y; var sw := minf(z.x, z.y * u) / (1.0 + 0.04 * k); var sh := sw / u; draw_texture_rect_region(tex, r.grow(-2.0), Rect2((z - Vector2(sw, sh)) * 0.5, Vector2(sw, sh)), Color(1, 1, 1) * (0.95 if on else 0.55 + 0.2 * k))
		draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.45), Vector2(size.x, size.y * 0.45), size, Vector2(0, size.y)]), PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.01, 0.012, 0.02, 0.88), Color(0.01, 0.012, 0.02, 0.88)]))
		draw_string(Kit.title(), Vector2(28, size.y - 62), Loc.upper(t), HORIZONTAL_ALIGNMENT_LEFT, size.x - 56, 40, Color.WHITE); draw_string(Kit.font(500), Vector2(28, size.y - 28), d, HORIZONTAL_ALIGNMENT_LEFT, size.x - 56, 21, Color(0.86, 0.87, 0.88)); Kit.rrect(self, r, Color(0, 0, 0, 0), 12.0, Kit.ACC2 if on else Color(0.85, 0.87, 0.9, 0.22 + 0.5 * k), 3 if on else 1)
func _s_event() -> void:
	var s := S(); var e: Dictionary = args[0]; var tid := String(e.track).trim_suffix("_r"); _shade(0.88, 0.45); _head(Loc.t("m_" + e.mode)); add(Kit.shadow(Kit.label(Loc.t("t_" + tid) + ("  ·  " + Loc.t("rev") if String(e.track).ends_with("_r") else ""), 30, Kit.ACC2, Kit.font(700, true))), 66, 124); add(Kit.shadow(Kit.label(Loc.t("d_" + e.mode), 22, Kit.TX)), 66, 168)
	var g := Kit.glass(24.0, 0.66); add(g, 60, 222, 640, 440); _in(g, -60, 0.05); var m := Wid.TrackMap.new(e.track, 7.0); add(m, 110, 246, 540, 330); var km: float = Track.all()[e.track].length / 1000.0; add(Kit.label("%.1f km%s     %s · %s" % [km, "   ×%d" % e.laps if e.mode in ["race", "time"] else "", Loc.t(Game.hour(e)), Loc.t(Game.sky(e))], 23, Kit.TX, Kit.font(700)), 104, 606)
	var g2 := Kit.glass(24.0, 0.66); add(g2, 740, 222, s.x - 800, 286); _in(g2, 60, 0.1); var st := int(Game.d.stars.get(e.id, 0)); var goals := []
	match e.mode:
		"race", "elim": goals = [Loc.t("goal1"), Loc.t("goal2"), Loc.t("goal3")]
		"time": goals = [Kit.ftime(e.limit * 1.75), Kit.ftime(e.limit * 1.08), Kit.ftime(e.limit)]
		"drift": goals = [Kit.money(int(e.target * 0.2)), Kit.money(int(e.target * 0.65)), Kit.money(int(e.target))]
		"takedown": goals = ["1", str(int(e.target) - 1), str(int(e.target))]
	for i in 3: var ic := Wid.Stars.new(1 if st > i else 0, 15.0); ic.tot = 1; add(ic, 784, 252 + i * 56); add(Kit.label((Loc.t("knocks") + ": " if e.mode == "takedown" else "") + goals[i], 25, Kit.TX, Kit.font(600)), 836, 250 + i * 56)
	add(Kit.label(Loc.t("reward"), 20, Kit.DIM), 786, 436); add(Kit.label(Kit.money(e.reward) + " CR", 34, Kit.ACC2, Kit.num()), 784, 456); _carbox(740, 528, s.x - 800); var b := btn(Loc.up("start"), s.x - 402, s.y - 130, 360, 72, 32, func(): main.start_race(e), 3); b.on = true; b.align = 1; b.set_meta("def", 1); _backbtn()
func _carbox(x: float, y: float, w: float) -> void:
	var g := Kit.glass(20.0, 0.66); add(g, x, y, w, 134); _in(g, 60, 0.15); var c: Dictionary = CarLibrary.CARS[Game.d.car]; var p := "res://assets/ui/car_%s.png" % Game.d.car
	if ResourceLoader.exists(p): var t := TextureRect.new(); t.texture = load(p); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; add(t, x + 14, y + 6, 250, 122)
	add(Kit.label(c.name, 28, Kit.TX, Kit.title()), x + 280, y + 18); add(Kit.label("%s  %d" % [Loc.t("rating"), CarLibrary.rating(Game.d.car, Game.car_opts(Game.d.car).up)], 21, Kit.ACC2, Kit.num()), x + 282, y + 56); btn(Loc.t("garage"), x + 278, y + 86, 210, 38, 17, func(): gsel = Game.d.car; open("garage"); main.on_screen("garage"), 2)
# ------------------------------------------------------------------ quick race
func _s_quick() -> void:
	var s := S(); _shade(0.85, 0.5); _head(Loc.t("quick")); var m := Wid.TrackMap.new("", 7.0); var km := Kit.label("", 24, Kit.TX, Kit.font(700)); var ds := Kit.label("", 21, Kit.DIM); if Secrets.has("hall") and not TR.has("mine"): TR.append("mine")
	var tid := func() -> String: return TR[qk.track] + ("_r" if qk.dir else "")
	var upd := func(): m.set_track(tid.call()); km.text = "%s   %.1f km" % [Loc.t("t_" + TR[qk.track]), Track.all()[tid.call()].length / 1000.0]; ds.text = Loc.t("d_" + MD[qk.mode])
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); var g := Kit.glass(0.0, 0.62); add(g, 60, 134, 780, 508); _in(g, -60); add(v, 70, 146, 760, 480); _in(v, -60)
	var o := func(l: String, a: Array, k: String, tr := true): v.add_child(Row.option(Loc.t(l), a.map(func(z): return Loc.t(z)) if tr else a, int(qk[k]), func(i): qk[k] = i; upd.call()))
	o.call("mode", MD.map(func(z): return "m_" + z), "mode"); o.call("track", TR.map(func(z): return "t_" + z), "track"); o.call("reverse", ["fwd", "rev"], "dir"); v.add_child(Row.option(Loc.t("laps"), ["1", "2", "3", "4", "5"], int(qk.laps) - 1, func(i): qk.laps = i + 1)); o.call("time", TM + ["flow"], "time"); o.call("weather", ["dry", "damp", "rain", "change", "storm", "winter"], "wet"); v.add_child(Row.option(Loc.t("rivals"), range(0, 8).map(func(z): return str(z)), int(qk.opp), func(i): qk.opp = i)); o.call("level", ["easy", "normal", "hard", "expert"], "lvl"); o.call("traffic", ["none", "low", "medium", "high"], "traffic")
	var g2 := Kit.glass(24.0, 0.62); add(g2, 870, 134, s.x - 930, 376); _in(g2, 60, 0.05); add(m, 910, 154, s.x - 1010, 270); add(km, 900, 432); add(ds, 900, 468); _carbox(870, 524, s.x - 930); upd.call(); var b := btn(Loc.up("start"), s.x - 402, s.y - 130, 360, 72, 32, func(): main.start_race(_quick_cfg()), 3); b.on = true; b.align = 1; _backbtn()
func _tm(i) -> String: return TM[int(i)] if int(i) < TM.size() else "day"
func _quick_cfg() -> Dictionary:
	var md: String = MD[qk.mode]; var t: String = TR[qk.track] + ("_r" if qk.dir else ""); var L: float = Track.all()[t].length; var l := int(qk.lvl); var pools := [["kestrel", "vulcan", "sovereign", "toygar", "alabay", "meltem"], ["vulcan", "meltem", "toygar", "sovereign", "nocturne", "falcone"], ["falcone", "nocturne", "vesper", "basilisk", "meltem"], ["vesper", "basilisk", "solaris", "akhal", "samum", "falcone"]]; var opp := int(qk.opp); if md in ["elim", "takedown"]: opp = maxi(opp, 3)
	if md in ["time", "drift"]: opp = 0
	var c := {"track": t, "mode": md, "time": _tm(qk.time), "flow": int(qk.time) >= TM.size(), "wx": int(qk.wet) == 3, "storm": "any" if int(qk.wet) == 4 else "", "winter": int(qk.wet) == 5, "wet": int(qk.wet) == 2, "damp": int(qk.wet) == 1, "laps": int(qk.laps) if md in ["race", "time"] else 20, "opponents": opp, "pool": pools[l], "skill": [0.2, 0.48, 0.74, 0.95][l], "ai_up": [l, l, 0, l], "traffic": [0, 7, 14, 22][int(qk.traffic)], "reward": int((900 + 1100 * l) * (L * qk.laps / 3000.0 if md in ["race", "time"] else 1.0)), "seed": randi() % 9999}
	if md == "time": c.limit = L * qk.laps / [30.0, 36.0, 42.0, 48.0][l]
	if md in ["drift", "takedown"]: c.limit = 90.0; c.target = [7000, 11000, 16000, 22000][l] if md == "drift" else [2, 3, 5, 7][l]
	return c
# ------------------------------------------------------------------ garage
func _s_garage() -> void:
	var s := S(); _head(Loc.t("garage")); var won := Game.secret(); if won != "": gsel = won; _in_say(won)
	if gsel == "": gsel = Game.d.car
	var hid := Game.hidden(gsel)
	var c: Dictionary = CarLibrary.CARS[gsel]; var own: bool = Game.d.cars.has(gsel); var o: Dictionary = Game.car_opts(gsel); main.show_room.show_car(gsel, o); var g := Kit.glass(0.0, 0.5); add(g, 60, 132, 440, 366); _in(g, -60)
	stats = []
	if hid:
		var need := int(c.secret); var got := mini(Game.stars_total(), need); add(Kit.label(Loc.t("sec"), 17, Kit.DIM, Kit.font(700)), 84, 146); add(Kit.label("? ? ?", 46, Kit.TX, Kit.title()), 80, 164); add(Kit.label("?", 40, Kit.ACC, Kit.title(), HORIZONTAL_ALIGNMENT_RIGHT), 400, 150, 80, 50)
		var tl := Kit.label(Loc.t("sec_d"), 21, Kit.TX); tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add(tl, 84, 240, 392, 130); var ic := Wid.Stars.new(1, 17.0); ic.tot = 1; add(ic, 84, 398); add(Kit.label("%d / %d" % [got, need], 34, Kit.ACC2, Kit.num()), 132, 390); var pb := Bar.new(); pb.v = float(got) / need; add(pb, 84, 452, 392, 10)
	else:
		add(Kit.label(c.maker, 17, Kit.DIM, Kit.font(700)), 84, 146); add(Kit.label(c.name, 38, Kit.TX, Kit.title()), 80, 166); var cl := Kit.label(c.cls, 40, Kit.ACC, Kit.title(), HORIZONTAL_ALIGNMENT_RIGHT); add(cl, 400, 150, 80, 50); add(Kit.label("%s  %d" % [Loc.t("rating"), CarLibrary.rating(gsel, o.up)], 22, Kit.ACC2, Kit.num()), 84, 218); var y := 258.0; stats = []; var base := _stats(gsel, o.up)
		for i in 4:
			var st := Wid.Stat.new(Loc.t(["s_speed", "s_accel", "s_handling", "s_nitro"][i]), 392); add(st, 84, y, 392, 44); st.put(base[i])
			if noanim: st.k = base[i]; st.kn = base[i]
			y += 50; stats.append(st)
		add(Kit.label("%d %s   ·   %.1f s  0–100   ·   %d kg" % [int(c.vmax * (1.0 if int(Game.s.units) == 0 else 0.6214)), Loc.t("km") if int(Game.s.units) == 0 else Loc.t("mph"), _acc(gsel, o.up), int(c.mass)], 18, Kit.DIM), 84, 462)
	var tx := s.x - 430.0
	if own:
		var k := 0
		for t in [["cars", "select"], ["up", "upgrade"], ["tune", "tune"], ["paint", "paint"]]: var b := btn(Loc.t(t[1]) if t[0] != "cars" else Loc.t("garage"), tx - 40 + k * 103, 132, 107, 44, 14, func(): gtab = t[0]; rebuild(true); main.show_room.view("front" if t[0] == "paint" else ("rear" if t[0] == "up" else ("wheel" if t[0] == "tune" else "garage"))), k); b.on = gtab == t[0]; b.align = 1; b.skew = 9; k += 1
	else: gtab = "cars"
	match gtab:
		"up":
			var ids := ["u_engine", "u_tyres", "u_nitro", "u_brakes"]
			for i in 4:
				var l := int(o.up[i]); var cost := up_cost(gsel, l); var b := btn(Loc.t(ids[i]), tx - 40, 192 + i * 76, 410, 68, 23, func(): _buy_up(i), i, ("%s CR" % Kit.money(cost)) if l < 5 else Loc.t("max")); var pip := Pips.new(); pip.n = l; b.add_child(pip); pip.position = Vector2(236, 25); pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.focus_entered.connect(func(): var u: Array = o.up.duplicate(); u[i] = mini(int(u[i]) + 1, 5); var a := _stats(gsel, o.up); var z := _stats(gsel, u); for q in 4: stats[q].put(a[q], z[q]))
		"tune":
			var gt := Kit.glass(0.0, 0.5); add(gt, tx - 40, 190, 412, 386); var tv := VBoxContainer.new(); tv.add_theme_constant_override("separation", 5); add(tv, tx - 30, 202, 392, 366); var tn: Dictionary = Game.d.cars[gsel].get("tune", {})
			for q in [["fin", 0.84, 1.20, 0.02, 1.0], ["spr", 0.70, 1.40, 0.05, 1.0], ["dif", 0.0, 1.0, 0.05, 0.0], ["bal", 0.50, 0.74, 0.01, 0.62], ["str", 0.80, 1.25, 0.05, 1.0]]:
				tv.add_child(Row.slide(Loc.t("tn_" + q[0]), float(tn.get(q[0], q[4])), q[1], q[2], q[3], _tune.bind(String(q[0])), "%d%%", 100.0, 392.0))
			var tr := SkButton.make(Loc.t("tn_reset"), 392, 42, 18, func(): Game.d.cars[gsel].erase("tune"); Game.save(); rebuild(true)); tr.align = 1; tv.add_child(tr); var tl2 := Kit.label(Loc.t("tn_help"), 15, Kit.DIM); tl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tl2.custom_minimum_size = Vector2(392, 60); tv.add_child(tl2)
		"paint":
			var gp := Kit.glass(0.0, 0.5); add(gp, tx - 40, 190, 412, 374); add(Kit.label(Loc.t("paint"), 19, Kit.DIM), tx - 20, 200); var gr := GridContainer.new(); gr.columns = 7; add(gr, tx - 26, 228)
			for h in PAL: var w := Wid.Swatch.new(Color(h), 50); w.sel = Color(h).is_equal_approx(o.paint); w.pressed.connect(func(): _cos("paint", h, gr, w)); gr.add_child(w)
			var fr := Row.option(Loc.t("finish"), range(6 if Secrets.count() == Secrets.ALL.size() else 5).map(func(z): return Loc.t("f%d" % z)), int(o.finish), func(i): _cos("finish", i), 380.0); add(fr, tx - 24, 398, 380, 46); add(Kit.label(Loc.t("rims"), 19, Kit.DIM), tx - 20, 456); var g3 := GridContainer.new(); g3.columns = 8; add(g3, tx - 26, 484)
			for h in RPAL: var w := Wid.Swatch.new(Color(h), 46); w.sel = Color(h).is_equal_approx(o.rims); w.pressed.connect(func(): _cos("rims", h, g3, w); main.show_room.view("wheel")); g3.add_child(w)
	# carousel
	var sp := CarStrip.new(); add(sp, 44, s.y - 280, s.x - 88, 172); sp.build(gsel, gscroll); sp.moved.connect(func(v): gscroll = v); _in(sp, 60)
	for b in sp.tiles: b.pressed.connect(func(): gsel = b.id; rebuild(true)); if b.id == gsel: b.set_meta("def", 1)
	_backbtn()
	if own: var b := btn(Loc.up("selected") if Game.d.car == gsel else Loc.up("select"), s.x - 402, s.y - 110, 360, 56, 26, func(): Game.d.car = gsel; Game.save(); Snd.ui("buy"); main.menu_car(); rebuild(true)); b.on = Game.d.car != gsel; b.align = 1
	elif not hid: var b := btn("%s   %s CR" % [Loc.up("buy"), Kit.money(c.price)], s.x - 402, s.y - 110, 360, 56, 26, _buy_car); b.on = true; b.align = 1
## all cars side by side; the row slides so that the one in focus is always in sight
class CarStrip extends Control:
	signal moved(v: float)
	var tiles: Array[CarTile] = []; var row := Control.new(); var cw := 0.0; var tx := 0.0; var x := 0.0; var full := 0.0
	func build(sel: String, at: float) -> void:
		clip_contents = true; add_child(row); var n := CarLibrary.ORDER.size(); var vis := size.x - 32.0; cw = maxf(vis / n, 162.0); cw = vis / floorf(vis / cw); full = cw * n; x = at; tx = at
		for i in n: var t := CarTile.new(CarLibrary.ORDER[i], CarLibrary.ORDER[i] == sel); row.add_child(t); t.position = Vector2(i * cw, 16); t.size = Vector2(cw - 8, 140); tiles.append(t); t.focus_entered.connect(func(): bring(i))
		bring(CarLibrary.ORDER.find(sel)); if at < 0.0: x = tx
		row.position.x = 16.0 - x
	func bring(i: int) -> void:
		var vis := size.x - 32.0; if i * cw - tx < cw * 0.6: tx = (i - 1) * cw
		elif (i + 1) * cw - tx > vis - cw * 0.6: tx = (i + 2) * cw - vis
		tx = clampf(tx, 0.0, maxf(full - vis, 0.0)); moved.emit(tx)
	func _process(dt: float) -> void: x = lerpf(x, tx, 1.0 - exp(-dt * 9.0)) if not Kit.still else tx; row.position.x = roundf(16.0 - x); queue_redraw()
	func _draw() -> void:
		for q in [[x > 4.0, 5.0, -1.0], [x < full - size.x + 28.0, size.x - 5.0, 1.0]]: if q[0]: draw_polyline(PackedVector2Array([Vector2(q[1] - 4.0 * q[2], 76), Vector2(q[1] + 3.0 * q[2], 86), Vector2(q[1] - 4.0 * q[2], 96)]), Kit.ACC2, 2.5, true)
class Bar extends Control:
	var v := 0.0
	func _draw() -> void: Kit.rrect(self, Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.16), 5.0); if v > 0.01: Kit.rrect(self, Rect2(0, 0, size.x * v, size.y), Kit.ACC2, 5.0)
class Pips extends Control:
	var n := 0
	func _draw() -> void: for i in 5: Kit.rrect(self, Rect2(i * 30, 2, 25, 9), Kit.ACC2 if i < n else Color(1, 1, 1, 0.18), 3.0)
class CarTile extends Button:
	var id := ""; var on := false; var k := 0.0; var tex: Texture2D
	func _init(i: String, o: bool) -> void:
		id = i; on = o; flat = true; for x in ["normal", "hover", "pressed", "focus"]: add_theme_stylebox_override(x, StyleBoxEmpty.new())
		var p := "res://assets/ui/car_%s.png" % id; if ResourceLoader.exists(p): tex = load(p)
	func _ready() -> void: mouse_entered.connect(grab_focus); focus_entered.connect(func(): Snd.ui("hover", -10.0, 1.2)); pressed.connect(func(): Snd.ui("click", -8.0))
	func _process(dt: float) -> void: k = lerpf(k, 1.0 if has_focus() else 0.0, 1.0 - exp(-dt * 14.0)); queue_redraw()
	func _draw() -> void:
		var w := size.x; var h := size.y; var own: bool = Game.d.cars.has(id); if k > 0.02: for i in 3: Kit.rrect(self, Rect2(0, 0, w, h).grow(2.0 + 4.0 * i), Color(Kit.ACC, snappedf(0.12 * k / (i + 1), 0.005)), 10.0 + 4.0 * i)
		Kit.rrect(self, Rect2(0, 0, w, h), Color(Kit.BG.r, Kit.BG.g, Kit.BG.b, snappedf(0.66 + 0.14 * k, 0.02)), 9.0, Color(0.85, 0.87, 0.9, 0.20).lerp(Kit.ACC2, snappedf(maxf(k, 0.9 if on else 0.0), 0.05)), 1 if k < 0.5 and not on else 2); if on: Kit.rrect(self, Rect2(w * 0.5 - 18, h - 5, 36, 3), Kit.ACC2, 1.5)
		if tex: var iw := w - 10; var ih := iw * tex.get_height() / tex.get_width(); draw_texture_rect(tex, Rect2(5, h * 0.47 - ih * 0.5 - 4 * k, iw, ih), false, Color.WHITE if own else (Color(0.03, 0.03, 0.035) if Game.hidden(id) else Color(0.42, 0.43, 0.45)))
		if Game.hidden(id): _secret(w, h); return
		draw_string(Kit.font(600), Vector2(10, h - 14), CarLibrary.CARS[id].name, HORIZONTAL_ALIGNMENT_LEFT, w - 16, 17, Kit.TX if own else Kit.DIM); Kit.rrect(self, Rect2(8, 8, 22, 20), Color(0.84, 0.84, 0.83) if own else Color(1, 1, 1, 0.22), 4.0); draw_string(Kit.title(), Vector2(8, 24), CarLibrary.CARS[id].cls, HORIZONTAL_ALIGNMENT_CENTER, 22, 16, Color(0.1, 0.1, 0.1) if own else Kit.TX)
		if not own: draw_string(Kit.num(), Vector2(0, 24), Kit.money(CarLibrary.CARS[id].price), HORIZONTAL_ALIGNMENT_RIGHT, w - 10, 16, Kit.ACC2)
	## the car nobody has seen yet
	func _secret(w: float, h: float) -> void:
		draw_string(Kit.title(), Vector2(0, h * 0.5 + 14), "?", HORIZONTAL_ALIGNMENT_CENTER, w, 58, Kit.ACC2.lerp(Color.WHITE, 0.25 * k)); draw_string(Kit.font(600), Vector2(10, h - 14), "? ? ?", HORIZONTAL_ALIGNMENT_LEFT, w - 16, 17, Kit.DIM)
		Kit.rrect(self, Rect2(8, 8, 22, 20), Color(1, 1, 1, 0.22), 4.0); draw_string(Kit.title(), Vector2(8, 24), "?", HORIZONTAL_ALIGNMENT_CENTER, 22, 16, Kit.TX); draw_string(Kit.num(), Vector2(0, 24), "%d / %d" % [mini(Game.stars_total(), int(CarLibrary.CARS[id].secret)), int(CarLibrary.CARS[id].secret)], HORIZONTAL_ALIGNMENT_RIGHT, w - 10, 16, Kit.ACC2)
## said once, when the secret car has just been won
func _in_say(id: String) -> void: say.call_deferred("%s — %s" % [Loc.up("sec_won"), CarLibrary.CARS[id].name], Kit.ACC2); Snd.ui("result", -4.0)
func _stats(id: String, up: Array) -> Array: return st(id, up)
const A100 := {"kestrel": 6.1, "vulcan": 6.6, "sovereign": 3.6, "toygar": 3.6, "meltem": 3.0, "nocturne": 3.0, "falcone": 4.4, "vesper": 2.9, "basilisk": 2.8, "solaris": 2.7, "akhal": 2.5, "samum": 2.4, "alabay": 4.6, "gaplan": 5.8, "jeren": 3.7, "yildirim": 2.4}
func _acc(id: String, up: Array) -> float: return A100[id] * (1.0 - 0.018 * up[0] - 0.012 * up[1])
static func up_cost(id: String, l: int) -> int: return int((800 + CarLibrary.CARS[id].price * 0.012) * (l + 1) / 50.0) * 50
func _buy_up(i: int) -> void:
	var c: Dictionary = Game.d.cars[gsel]; var up: Array = c.get("up", [0, 0, 0, 0]); var l := int(up[i]); if l >= 5: return
	var cost := up_cost(gsel, l); if int(Game.d.money) < cost: say(Loc.t("money_low"), Kit.ACC); Snd.ui("back", -5.0, 0.7); return
	Game.d.money = int(Game.d.money) - cost; up[i] = l + 1; c.up = up; Game.save(); Snd.ui("buy"); rebuild(true)
func _buy_car() -> void:
	var p: int = CarLibrary.CARS[gsel].price; if int(Game.d.money) < p: say(Loc.t("money_low"), Kit.ACC); Snd.ui("back", -5.0, 0.7); return
	Game.d.money = int(Game.d.money) - p; Game.d.cars[gsel] = {"up": [0, 0, 0, 0]}; Game.d.car = gsel; Game.save(); Snd.ui("buy"); Snd.ui("whoosh"); main.menu_car(); rebuild(true)
func _cos(k: String, v, grid = null, w = null) -> void:
	Game.d.cars[gsel][k] = v; Game.save(); main.show_room.repaint(Game.car_opts(gsel)); if gsel == Game.d.car: main.menu_car()
	if grid: for c in grid.get_children(): c.sel = c == w
# ------------------------------------------------------------------ settings
func _s_settings() -> void:
	var s := S(); _shade(0.9, 0.75); _head(Loc.t("settings"), false); var x := 62.0; var i := 0
	for t in ["g", "p", "a", "c", "l"]:
		var b := btn(Loc.t(t + "_tab"), x, 130, 220, 52, 21, func(): stab = t; rebuild(true), i); b.on = stab == t; b.align = 1; x += 228; i += 1
		if stab == t: b.set_meta("def", true)
	var g := Kit.glass(0.0, 0.62); add(g, 60, 200, 1140, s.y - 322); var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.follow_focus = true; add(sc, 74, 212, 1112, s.y - 346); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 5); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(v); var W := 1092.0; var S2 := Game.s; var G: Dictionary = Game.s.g; var OO := ["off", "on"]
	var o := func(l: String, a: Array, cur: int, cb: Callable): v.add_child(Row.option(Loc.t(l), a.map(func(z): return Loc.t(str(z))), cur, cb, W))
	var gs := func(k: String, val, cus := true): _gset(k, val, cus)
	match stab:
		"g":
			o.call("preset", ["low", "medium", "high", "ultra", "custom"], int(S2.preset), _preset)
			v.add_child(Row.slide(Loc.t("scale"), float(G.scale), 0.4, 1.0, 0.05, func(q): gs.call("scale", q), "%d%%", 100.0, W)); o.call("dyn", OO, int(S2.dyn), func(q): Game.s.dyn = q; Game.save(); main.dyn_scale = 0.0; Game.apply_view(get_viewport())); o.call("upscale", ["Bilinear", "FSR 1", "FSR 2"], int(G.up), func(q): gs.call("up", q)); o.call("aa", ["off", "FXAA", "SMAA", "TAA"], int(G.aa), func(q): gs.call("aa", q)); o.call("shadows", ["off", "low", "medium", "high"], int(G.shadows), func(q): gs.call("shadows", q)); o.call("detail", ["low", "medium", "high", "ultra"], int(G.detail), func(q): G.lod = [170.0, 230.0, 340.0, 800.0][q]; G.lodpx = [4.0, 2.0, 1.0, 0.5][q]; gs.call("detail", q)); o.call("refl", ["off", "medium", "ultra"], int(G.probe), func(q): gs.call("probe", q)); o.call("ssr", ["off", "low", "medium", "high"], int(G.ssr), func(q): gs.call("ssr", q)); o.call("ssao", ["off", "low", "medium", "high"], int(G.ssao), func(q): gs.call("ssao", q)); o.call("gi", ["off", "medium", "high"], int(G.gi), func(q): gs.call("gi", q)); o.call("vfog", ["off", "high", "ultra"], int(G.vfog), func(q): gs.call("vfog", q)); o.call("lights", ["off", "medium", "ultra"], maxi(int(G.lights) - 1, 0), func(q): gs.call("lights", q + 1 if q > 0 else 0)); o.call("grass", ["low", "medium", "ultra"], maxi(int(G.grass) - 1, 0), func(q): gs.call("grass", q + 1 if q > 0 else 0)); o.call("mblur", OO, int(G.mblur), func(q): gs.call("mblur", q, false)); v.add_child(Row.slide(Loc.t("mblur"), float(S2.mb_amt), 0.1, 1.0, 0.05, func(q): Game.s.mb_amt = q; Game.save(); main.apply_quality(), "%d%%", 100.0, W)); o.call("dof", OO, int(G.dof), func(q): gs.call("dof", q, false))
			o.call("vsync", OO, int(S2.vsync), func(q): Game.s.vsync = q; Game.save(); Game.apply_window()); v.add_child(Row.option(Loc.t("fps"), [Loc.t("off"), "30", "60", "90", "120", "144"], int(S2.fps), func(q): Game.s.fps = q; Game.save(); Game.apply_window(), W)); o.call("window", ["windowed", "full"], int(S2.full), func(q): Game.s.full = q; Game.save(); Game.apply_window()); o.call("showfps", OO, int(S2.showfps), func(q): Game.s.showfps = q; Game.save())
		"a":
			for k in ["v_master", "v_music", "v_engine", "v_sfx"]: v.add_child(Row.slide(Loc.t(k), float(S2[k]), 0.0, 1.0, 0.05, func(q): Game.s[k] = q; Game.save(); Snd.volumes(), "%d%%", 100.0, W))
		"p":
			var ap := func(k: String, q): Game.s[k] = q; Game.save(); main.apply_input()
			o.call("handling", ["sim", "sport", "arcade"], int(S2.arcade), func(q): ap.call("arcade", q)); o.call("gearbox", ["manual", "auto"], int(S2.autogear), func(q): ap.call("autogear", q)); for k in ["abs", "tcs", "esc"]: o.call(k, OO, int(S2[k]), func(q): ap.call(k, q))
			v.add_child(Row.option(Loc.t("units"), [Loc.t("km"), Loc.t("mph")], int(S2.units), func(q): ap.call("units", q), W)); v.add_child(Row.slide(Loc.t("shake"), float(S2.shake), 0.0, 1.0, 0.05, func(q): ap.call("shake", q), "%d%%", 100.0, W)); v.add_child(Row.slide(Loc.t("fov"), float(S2.fov), 50.0, 80.0, 1.0, func(q): ap.call("fov", q), "%d°", 1.0, W)); o.call("kocam", OO, int(S2.kocam), func(q): ap.call("kocam", q)); o.call("mdmg", ["off", "dm_light", "dm_real"], int(S2.get("mdmg", 1)), _mdmg); o.call("ghost", OO, int(S2.get("ghost", 1)), func(q): ap.call("ghost", q))
			var r := SkButton.make(Loc.t("reset_all"), W, 46, 19, _reset); r.skew = 0; v.add_child(r)
		"c":
			o.call("phone", OO, int(S2.get("phone", 1)), func(q): Game.s.phone = q; Game.save(); Phone.me.apply(); rebuild(true)); if Phone.allowed(): var pl := Kit.label(Loc.t("ph_on") % Phone.who if Phone.on else Loc.t("ph_hint"), 18, Kit.CY if Phone.on else Kit.DIM); pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; pl.custom_minimum_size = Vector2(W - 40, 0); v.add_child(pl)
			if not Game.s.get("phone_ok", {}).is_empty(): var fb := SkButton.make(Loc.t("ph_forget") % ", ".join(Game.s.phone_ok.values()), W, 46, 19, func(): Phone.me.forget(); rebuild(true)); fb.skew = 0; v.add_child(fb)
			for k in Binds.ACT: var ln := Binds.Line.new(k[0], k[1], W); ln.add_to_group("binds"); v.add_child(ln)
			o.call("wheel", OO, int(S2.get("wheel", 0)), func(q): Game.s.wheel = q; Game.save()); v.add_child(Row.slide(Loc.t("wh_sens"), float(S2.get("wh_sens", 1.0)), 0.5, 2.5, 0.1, func(q): Game.s.wh_sens = q; Game.save(), "%d%%", 100.0, W)); v.add_child(Row.slide(Loc.t("wh_dead"), float(S2.get("wh_dead", 0.06)), 0.0, 0.3, 0.01, func(q): Game.s.wh_dead = q; Game.save(), "%d%%", 100.0, W))
			var rb := SkButton.make(Loc.t("binds_reset"), W, 46, 19, func(): Binds.reset(); rebuild(true)); rb.skew = 0; v.add_child(rb)
		"l":
			for l in Loc.LANGS: var b := SkButton.make(Loc.NAMES[l], W, 58, 25, func(): Loc.set_lang(l); Game.s.lang = l; Game.save(); rebuild(true)); b.on = Loc.lang == l; b.skew = 0; v.add_child(b)
	for r in v.get_children(): r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_backbtn(); var fp := Kit.label("GPU: %s" % Game.gpu, 16, Kit.DIM, null, HORIZONTAL_ALIGNMENT_RIGHT); add(fp, s.x - 700, s.y - 92, 640, 24)
func _tune(z, k: String) -> void:
	var c: Dictionary = Game.d.cars[gsel]; if not c.has("tune"): c.tune = {}
	c.tune[k] = z; Game.save()
func _mdmg(q: int) -> void:
	Game.s.mdmg = q; Game.save()
	if main.race:
		for w in main.race.racers:
			w.dmg_on = q > 0; w.dmg_k = 0.42 if q < 2 else 1.0
			if q == 0: w.fix()
func _gset(k: String, val, cus: bool) -> void:
	Game.s.g[k] = val
	if cus: Game.s.preset = 4
	Game.save()
	if k in HEAVY: _apply_heavy(false)
	else: main.apply_quality()
## Settings that make the driver build a new set of pipelines: say so before the stall.
const HEAVY := ["aa", "up", "shadows", "ssr", "ssao", "gi", "vfog", "probe", "lights"]
var applying := false; var again := false
func _apply_heavy(re: bool) -> void:
	if applying: again = true; return
	applying = true; var s := S(); var o := ColorRect.new(); o.color = Color(0.01, 0.014, 0.022, 0.86); o.set_anchors_preset(Control.PRESET_FULL_RECT); o.mouse_filter = Control.MOUSE_FILTER_STOP; root.add_child(o)
	for a in [[Loc.t("applying"), 40, Kit.TX, -46.0, Kit.font(800, true)], [Loc.t("applying2"), 22, Kit.DIM, 18.0, Kit.font(500)]]: var l := Kit.label(a[0], a[1], a[2], a[4], HORIZONTAL_ALIGNMENT_CENTER); l.position = Vector2(0, s.y * 0.5 + float(a[3])); l.size = Vector2(s.x, 50); o.add_child(l)
	for i in 3: await get_tree().process_frame
	main.apply_quality()
	for i in 4: await get_tree().process_frame
	while again: again = false; main.apply_quality(); await get_tree().process_frame
	o.queue_free(); applying = false
	if re and name_ == "settings": rebuild(true)
func _preset(q: int) -> void:
	if q < 4: Game.set_preset(q); _apply_heavy(true)
	else: Game.s.preset = 4; rebuild(true)
func _reset() -> void:
	if confirm > 0.0: Game.reset_progress(); say("OK"); main.menu_car()
	else: confirm = 3.0; say(Loc.t("sure"), Kit.ACC2)
class KeyRow extends Control:
	var a := ""; var b := ""; var c := ""
	func _init(x: String, y: String, z: String, w: float) -> void: a = x; b = y; c = z; custom_minimum_size = Vector2(w, 42)
	func _draw() -> void: var w := size.x; Kit.rrect(self, Rect2(0, 1, w, 40), Color(1, 1, 1, 0.045), 7.0); draw_string(Kit.font(600), Vector2(18, 28), a, HORIZONTAL_ALIGNMENT_LEFT, w * 0.45, 20, Kit.TX); draw_string(Kit.font(700), Vector2(w * 0.5, 28), b, HORIZONTAL_ALIGNMENT_LEFT, w * 0.24, 20, Kit.ACC2); draw_string(Kit.font(700), Vector2(w * 0.76, 28), c, HORIZONTAL_ALIGNMENT_LEFT, w * 0.24, 20, Kit.CY)
func _s_credits() -> void:
	var s := S(); _shade(0.92, 0.75); _head(Loc.t("credits"), false); add(Kit.label(Loc.t("made"), 22, Kit.DIM), 68, 122); var r := RichTextLabel.new(); r.bbcode_enabled = true; r.text = FileAccess.get_file_as_string("res://data/credits.txt"); r.add_theme_font_override("normal_font", Kit.font(500)); r.add_theme_font_override("bold_font", Kit.font(800)); r.add_theme_font_size_override("normal_font_size", 20); r.add_theme_font_size_override("bold_font_size", 22); add(r, 68, 168, s.x - 136, s.y - 300); r.focus_mode = Control.FOCUS_NONE; _backbtn()
# ------------------------------------------------------------------ in race
func _s_pause() -> void:
	var s := S(); _shade(0.85, 0.35); _head(Loc.t("paused"), false); var y := 170.0; var i := 0; var free: bool = main.race.cfg.mode == "free"; var L := [["resume", main.resume], ["respawn", main.reset_car]]; if not free: L.append(["retry", main.restart])
	L += [["photo", main.photo], ["settings", func(): open("settings")], ["menu", main.to_menu]]
	for a in L: btn(Loc.t(a[0]), 60, y, 400, 60, 25, a[1], i); y += 68; i += 1
	add(Kit.shadow(Kit.label("%s — %s" % [Loc.t("m_" + main.race.cfg.mode) if not free else Loc.t("free"), Loc.t("t_" + String(main.race.cfg.track).trim_suffix("_r"))], 28, Kit.ACC2, Kit.font(700, true))), 66, 120)
func _s_results() -> void:
	var s := S(); var r: Dictionary = args[0]; var p: Dictionary = args[1]; _shade(0.86, 0.5); var st: int = p.stars; var t := "r_fail"
	match r.mode:
		"race", "elim": t = "r_win" if r.place == 1 else ("r_podium" if r.place <= 3 else "r_done")
		_: t = "r_win" if st == 3 else ("r_done" if st > 0 else "r_fail")
	var l := Kit.shadow(Kit.label(Loc.t(t), 92, Kit.ACC2 if st == 3 else Kit.TX, Kit.title())); add(l, 60, 26); _in(l, -200, 0.05); var sr := Wid.Stars.new(0, 30.0); add(sr, 66, 146); sr.animate(st); Snd.ui("result", -4.0)
	var g := Kit.glass(20.0, 0.62); add(g, 60, 240, 620, 360); _in(g, -80, 0.2); var y := 262.0; var info := []; if r.mode in ["race", "elim"]: info.append([Loc.t("pos"), "%d" % r.place])
	info.append([Loc.t("total"), Kit.ftime(r.time)]); if float(r.best) > 0.0: info.append([Loc.t("best"), Kit.ftime(r.best)])
	if r.mode == "drift": info.append([Loc.t("score"), Kit.money(r.score)])
	info.append([Loc.t("knocks"), str(r.knock)]); if r.mode != "drift": info.append([Loc.t("score"), Kit.money(r.score)])
	for a in info: add(Kit.label(a[0], 23, Kit.DIM), 104, y); add(Kit.label(a[1], 27, Kit.TX, Kit.num(), HORIZONTAL_ALIGNMENT_RIGHT), 380, y - 3, 260, 34); y += 47
	add(Kit.label(Loc.t("reward"), 24, Kit.DIM), 98, 530); var m := Kit.label("0 CR", 46, Kit.ACC2, Kit.num(), HORIZONTAL_ALIGNMENT_RIGHT); add(m, 300, 514, 340, 60); var tw := m.create_tween(); tw.tween_interval(0.9); tw.tween_method(_count.bind(m), 0.0, float(p.money), 1.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	if r.table.size() > 1:
		var g2 := Kit.glass(20.0, 0.62); add(g2, 720, 240, s.x - 780, 360); _in(g2, 80, 0.25); var k := 0
		for q in r.table: var yy := 254.0 + k * 42; var c := Kit.ACC2 if q.player else (Kit.TX if not q.out else Color(1, 1, 1, 0.35)); add(Kit.label(str(k + 1), 22, c, Kit.num()), 758, yy); add(Kit.label(Loc.t("you") if q.player else q.name, 22, c, Kit.font(700)), 800, yy); add(Kit.label(CarLibrary.CARS[q.id].name, 19, Color(c, 0.6)), 1040, yy + 2); add(Kit.label(Kit.ftime(q.time) if q.time > 0 else ("KO" if q.out else "—"), 21, c, Kit.num(), HORIZONTAL_ALIGNMENT_RIGHT), s.x - 260, yy, 160, 30); k += 1
	if not p.has("sec"): p.sec = Game.secret()
	if p.sec != "":
		var g3 := Kit.glass(20.0, 0.78); add(g3, 60, 612, s.x - 120, 162); _in(g3, -120, 1.6); var th := "res://assets/ui/car_%s.png" % p.sec
		if ResourceLoader.exists(th): var tr := TextureRect.new(); tr.texture = load(th); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.mouse_filter = Control.MOUSE_FILTER_IGNORE; add(tr, 90, 616, 380, 154); _in(tr, -160, 1.8)
		var a1 := Kit.label(Loc.up("sec_won"), 30, Kit.ACC2, Kit.font(800)); add(a1, 510, 632); _in(a1, 90, 1.9); var a2 := Kit.label("%s  %s" % [CarLibrary.CARS[p.sec].maker, CarLibrary.CARS[p.sec].name], 58, Kit.TX, Kit.title()); add(a2, 508, 670); _in(a2, 90, 2.0); gsel = p.sec
	var b := btn(Loc.up("next"), s.x - 420, s.y - 112, 360, 72, 32, main.next, 6); b.on = true; b.align = 1; b.set_meta("def", 1); btn(Loc.t("retry"), s.x - 690, s.y - 106, 250, 60, 23, main.restart, 5); btn(Loc.t("garage"), s.x - 960, s.y - 106, 250, 60, 23, func(): main.to_menu("garage"), 4); btn(Loc.t("replay"), s.x - 1230, s.y - 106, 250, 60, 23, main.replay, 3)
func _s_replay() -> void: var b := ReplayBar.new(main); b.size = S(); add(b, 0, 0, S().x, S().y)
func _count(x: float, m: Label) -> void:
	m.text = Kit.money(int(x)) + " CR"
	if Engine.get_process_frames() % 4 == 0: Snd.ui("tick", -18.0)
func _s_photo() -> void:
	var s := S(); var g := Kit.glass(0.0, 0.5); add(g, 40, s.y - 250, 640, 210); var v := VBoxContainer.new(); add(v, 50, s.y - 240, 620, 190); v.add_child(Row.slide(Loc.t("blur"), main.ph.blur, 0.0, 1.0, 0.05, func(q): main.ph.blur = q, "%d%%", 100.0, 620)); v.add_child(Row.slide(Loc.t("exposure"), main.ph.exp, 0.4, 2.0, 0.05, func(q): main.ph.exp = q, "%d%%", 100.0, 620)); v.add_child(Row.slide(Loc.t("fov"), main.ph.fov, 18.0, 90.0, 1.0, func(q): main.ph.fov = q, "%d°", 1.0, 620)); var b := SkButton.make(Loc.t("capture"), 620, 44, 20, main.photo_take); b.align = 1; b.on = true; v.add_child(b); _keys([["Esc", Loc.t("back")]])
