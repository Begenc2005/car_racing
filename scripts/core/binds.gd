class_name Binds
extends RefCounted
## Keys, pad buttons and wheel axes for every function, all of them changeable. A pedal that rests at one end of its axis works too.
const ACT := [["acc", "k_acc"], ["brk", "k_brk"], ["left", "k_left"], ["right", "k_right"], ["drift", "k_drift"], ["nitro", "k_nitro"], ["cam", "k_cam"], ["look", "k_look"], ["reset", "k_reset"], ["rewind", "k_rewind"], ["gup", "k_gup"], ["gdn", "k_gdn"], ["mode", "k_mode"], ["lamps", "k_lamps"], ["beam", "k_beam"], ["hazard", "k_hazard"], ["sig_l", "k_sig_l"], ["sig_r", "k_sig_r"], ["cruise", "k_cruise"], ["cr_up", "k_cr_up"], ["cr_dn", "k_cr_dn"], ["height", "k_height"], ["air", "k_air"], ["winch", "k_winch"], ["wiper", "k_wiper"], ["horn", "k_horn"], ["photo", "k_photo"], ["pause", "k_pause"]]
const PAD := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 5: "Guide", 6: "Start", 7: "LS", 8: "RS", 9: "LB", 10: "RB", 11: "D ↑", 12: "D ↓", 13: "D ←", 14: "D →"}
const AX := {0: "LS ↔", 1: "LS ↕", 2: "RS ↔", 3: "RS ↕", 4: "LT", 5: "RT"}
static var def := {}
static func remember() -> void: for a in ACT: def[a[0]] = InputMap.action_get_events(a[0])
static func apply() -> void:
	for a in ACT:
		var n: String = a[0]; var k: Dictionary = Game.s.get("keys", {}); var p: Dictionary = Game.s.get("pads", {}); InputMap.action_erase_events(n)
		for e in def[n]: if (e is InputEventKey and not k.has(n)) or (not e is InputEventKey and not p.has(n)): InputMap.action_add_event(n, e)
		if k.has(n): var e := InputEventKey.new(); e.physical_keycode = int(k[n]) as Key; InputMap.action_add_event(n, e)
		if p.has(n):
			var q: Array = p[n]
			if q[0] == "b": var e := InputEventJoypadButton.new(); e.button_index = int(q[1]) as JoyButton; e.device = -1; InputMap.action_add_event(n, e)
			elif q[0] == "a": var e := InputEventJoypadMotion.new(); e.axis = int(q[1]) as JoyAxis; e.axis_value = float(q[2]); e.device = -1; InputMap.action_add_event(n, e)
static func strength(n: String) -> float:
	var s := Input.get_action_strength(n); var q = Game.s.get("pads", {}).get(n)
	if q is Array and q[0] == "f":
		for d in Input.get_connected_joypads(): var r := float(q[2]); s = maxf(s, clampf((r - Input.get_joy_axis(d, int(q[1]) as JoyAxis)) / (2.0 * r) * 1.04 - 0.02, 0.0, 1.0))
	return s
static func key(n: String) -> String:
	var o := []
	for e in InputMap.action_get_events(n): if e is InputEventKey: var c: int = DisplayServer.keyboard_get_keycode_from_physical(e.physical_keycode) if DisplayServer.get_name() != "headless" else e.physical_keycode; o.append({"Up": "↑", "Down": "↓", "Left": "←", "Right": "→", "Escape": "Esc", "Backspace": "Backspace"}.get(OS.get_keycode_string(c), OS.get_keycode_string(c)))
	return "  ".join(o) if o.size() else "—"
static func pad(n: String) -> String:
	var q = Game.s.get("pads", {}).get(n)
	if q is Array and q[0] == "f": return "Axis %d" % int(q[1])
	for e in InputMap.action_get_events(n):
		if e is InputEventJoypadButton: return PAD.get(int(e.button_index), "B%d" % int(e.button_index))
		if e is InputEventJoypadMotion: return AX.get(int(e.axis), "Axis %d" % int(e.axis)) + ("" if int(e.axis) > 3 else (" +" if e.axis_value > 0.0 else " −"))
	return "—"
static func first(n: String) -> String: return key(n).get_slice("  ", 0)
static func set_key(n: String, code: int) -> void:
	if not Game.s.has("keys"): Game.s.keys = {}
	for a in ACT:      # one key, one function: whoever had it gives it up
		if a[0] == n: continue
		for e in InputMap.action_get_events(a[0]): if e is InputEventKey and int(e.physical_keycode) == code: Game.s.keys[a[0]] = 0
	Game.s.keys[n] = code; Game.save(); apply()
static func set_pad(n: String, q: Array) -> void:
	if not Game.s.has("pads"): Game.s.pads = {}
	Game.s.pads[n] = q; Game.save(); apply()
static func reset() -> void: Game.s.keys = {}; Game.s.pads = {}; Game.save(); apply()
## one line of the controls page: press it, then press the new key
class Line extends Button:
	var n := ""; var l := ""; var wait := false; var k := 0.0; var base := {}; var t := 0.0
	func _init(a: String, lk: String, w: float) -> void:
		n = a; l = Loc.t(lk); custom_minimum_size = Vector2(w, 42); flat = true
		for x in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(x, StyleBoxEmpty.new())
	func _ready() -> void: mouse_entered.connect(grab_focus); focus_entered.connect(func(): Snd.ui("hover", -10.0, 1.2)); pressed.connect(_start); focus_exited.connect(func(): wait = false)
	func _start() -> void:
		if wait: return
		Snd.ui("click", -6.0); t = 0.0; base = {}
		for d in Input.get_connected_joypads(): for a in 10: base[Vector2i(d, a)] = Input.get_joy_axis(d, a as JoyAxis)
		await get_tree().process_frame; await get_tree().process_frame; wait = true
	func _input(e: InputEvent) -> void:
		if not wait: return
		if e is InputEventKey and e.pressed and not e.echo:
			get_viewport().set_input_as_handled(); wait = false
			if e.physical_keycode == KEY_ESCAPE and n != "pause": return
			if e.physical_keycode == KEY_DELETE: Binds.set_key(n, 0)
			else: Binds.set_key(n, int(e.physical_keycode))
			Snd.ui("buy", -8.0); get_tree().call_group("binds", "queue_redraw")
		elif e is InputEventJoypadButton and e.pressed: get_viewport().set_input_as_handled(); wait = false; Binds.set_pad(n, ["b", int(e.button_index)]); Snd.ui("buy", -8.0)
		elif e is InputEventJoypadMotion:
			var b: float = base.get(Vector2i(e.device, int(e.axis)), 0.0)
			if absf(e.axis_value - b) > 0.55: get_viewport().set_input_as_handled(); wait = false; Binds.set_pad(n, ["f", int(e.axis), signf(b)] if absf(b) > 0.8 else ["a", int(e.axis), signf(e.axis_value - b)]); Snd.ui("buy", -8.0)
		elif e is InputEventMouseButton and e.pressed: wait = false
	func _process(dt: float) -> void: t += dt; k = lerpf(k, 1.0 if has_focus() else 0.0, 1.0 - exp(-dt * 14.0)); queue_redraw()
	func _draw() -> void:
		var w := size.x; Kit.rrect(self, Rect2(0, 1, w, 40), Color(1, 1, 1, 0.045 + 0.08 * k), 7.0, Color(Kit.ACC2, 0.8 * k)); draw_string(Kit.font(600), Vector2(18, 28), l, HORIZONTAL_ALIGNMENT_LEFT, w * 0.46, 20, Kit.TX)
		if wait: draw_string(Kit.font(700), Vector2(w * 0.5, 28), Loc.t("press_key"), HORIZONTAL_ALIGNMENT_LEFT, w * 0.48, 20, Color(Kit.ACC, 0.55 + 0.45 * sin(t * 7.0)))
		else: draw_string(Kit.font(700), Vector2(w * 0.5, 28), Binds.key(n), HORIZONTAL_ALIGNMENT_LEFT, w * 0.27, 20, Kit.ACC2); draw_string(Kit.font(700), Vector2(w * 0.80, 28), Binds.pad(n), HORIZONTAL_ALIGNMENT_LEFT, w * 0.19, 20, Kit.CY)
