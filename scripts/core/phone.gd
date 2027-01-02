class_name Phone
extends Node
## The phone as a gamepad: finds the Meridian Pad app on the network (or the USB cable), takes its steering, pedals and buttons and sends the dashboard and the vibration back.
## Packets are small and little-endian; see pad/src/…/Link.java for the other end.
const PORT := 47816; const PAD := 47815; const MAGIC := 0x3150524D       # "MRP1"
const BITS := ["acc", "brk", "left", "right", "drift", "nitro", "cam", "look", "reset", "rewind", "gup", "gdn", "mode", "lamps", "beam", "hazard", "sig_l", "sig_r", "cruise", "cr_up", "cr_dn", "height", "air", "winch", "horn", "photo", "pause", "wiper", "ui_accept", "ui_cancel", "ui_up", "ui_down"]
static var me: Phone; static var on := false; static var steer := 0.0; static var thr := 0.0; static var brk := 0.0; static var hand := 0.0; static var look := Vector2.ZERO; static var direct := true; static var who := ""
var so := PacketPeerUDP.new(); var ok := false; var ip := ""; var port := 0; var token := 0; var uid := 0; var bits := 0; var seq := 0; var last_seq := -1; var t := 0.0; var t_rx := 0.0; var t_tx := 0.0; var t_b := 0.0; var echo := 0; var bat := 100; var rum := [0, 0, 0]; var ask := {}; var no := {}; var box: Ask; var id := 0; var nets: Array = []; var t_n := 0.0; var got := 0
static func allowed() -> bool: return int(Game.s.get("phone", 1)) == 1
func _ready() -> void:
	me = self; process_mode = Node.PROCESS_MODE_ALWAYS; process_priority = -50; process_physics_priority = -50; if not Game.s.has("phone_id"): Game.s.phone_id = randi() | 1
	id = int(Game.s.phone_id); apply(); Input.joy_connection_changed.connect(_joy)
	for d in Input.get_connected_joypads(): _joy(d, true)
func apply() -> void:
	if allowed() and not ok: ok = so.bind(PORT) == OK or so.bind(0) == OK; so.set_broadcast_enabled(true)
	elif not allowed() and ok: drop(true); so.close(); ok = false
## a gamepad nobody has a map for, such as the phone over Bluetooth: sticks X Y / Z Rz, pedals Rx Ry, 24 buttons and a hat
func _joy(d: int, c: bool) -> void:
	if not c or Input.is_joy_known(d) or int(Game.s.get("wheel", 0)) == 1: return
	var g := Input.get_joy_guid(d); if g.length() < 32: return
	Input.add_joy_mapping("%s,Gamepad,a:b0,b:b1,x:b2,y:b3,leftshoulder:b4,rightshoulder:b5,back:b6,start:b7,leftstick:b8,rightstick:b9,paddle1:b10,paddle2:b11,paddle3:b12,paddle4:b13,misc1:b14,touchpad:b15,dpup:h0.1,dpright:h0.2,dpdown:h0.4,dpleft:h0.8,leftx:a0,lefty:a1,rightx:a2,righty:a5,lefttrigger:a3,righttrigger:a4,platform:%s," % [g, {"Windows": "Windows", "macOS": "Mac OS X"}.get(OS.get_name(), "Linux")], true)
func _hdr(type: int) -> StreamPeerBuffer: var b := StreamPeerBuffer.new(); b.put_32(MAGIC); b.put_u8(type); b.put_u8(0); b.put_u16(seq & 0xFFFF); seq += 1; return b
func _to(b: StreamPeerBuffer, a: String, p: int) -> void: so.set_dest_address(a, p); so.put_packet(b.data_array)
func _beacon(a: String, p: int) -> void:
	var b := _hdr(10); b.put_64(id); var n := _pc().to_utf8_buffer().slice(0, 40); b.put_u8(n.size()); b.put_data(n); _to(b, a, p)
func _pc() -> String: var n := OS.get_environment("COMPUTERNAME"); return n if n != "" else OS.get_environment("HOSTNAME") if OS.get_environment("HOSTNAME") != "" else "PC"
func poll() -> void:
	if not ok: return
	while so.get_available_packet_count() > 0:
		var d := so.get_packet(); if d.size() < 16 or d.decode_u32(0) != MAGIC: continue
		var a := so.get_packet_ip(); var p := so.get_packet_port(); var type := d[4]
		if type == 1:
			if on and d.size() >= 32 and d.decode_u32(8) == token and a == ip:
				var q := d.decode_u16(6); if last_seq >= 0 and ((q - last_seq) & 0xFFFF) > 0x8000: continue      # an older one that came late
				last_seq = q; port = p; t_rx = t; got += 1; echo = d.decode_u32(12); direct = (d[5] & 1) == 1; steer = clampf(d.decode_s16(20) / 32767.0, -1.0, 1.0); thr = d.decode_u16(22) / 65535.0; brk = d.decode_u16(24) / 65535.0; hand = d.decode_u16(26) / 65535.0; look = Vector2(d.decode_s16(28), d.decode_s16(30)) / 32767.0; _bits(d.decode_u32(16)); if d.size() > 36: bat = d[36]
			elif a == ip or not on: var g := _hdr(15); _to(g, a, p)
		elif type == 3 and d.size() >= 24:
			var u := d.decode_s64(16); ask.erase(u); if on and u == uid: drop(false)
		elif type in [2, 4] and d.size() >= 24:
			var u := d.decode_s64(16); var nm := d.slice(24, mini(d.size(), 64)).get_string_from_utf8()
			if type == 4:
				if d[5] == 0: _beacon(a, p)
			elif on and u == uid: ip = a; port = p; _accept()
			elif Game.s.get("phone_ok", {}).has(str(u)) and not on: ip = a; port = p; uid = u; who = nm; _start()
			elif no.get(u, -99.0) > t - 20.0: _to(_hdr(14), a, p)
			else: ask[u] = {"n": nm, "ip": a, "p": p, "t": t}; _to(_hdr(12), a, p); _show()
func _accept() -> void: var b := _hdr(11); b.put_u32(token); _to(b, ip, port)
func _start() -> void:
	token = (randi() | 1) & 0x7FFFFFFF; on = true; last_seq = -1; bits = 0; t_rx = t; _accept(); _accept(); Snd.ui("buy", -6.0); _say(Loc.t("ph_on") % who)
func yes(u: int) -> void:
	var q: Dictionary = ask.get(u, {}); ask.clear(); if q.is_empty(): return
	if not Game.s.has("phone_ok"): Game.s.phone_ok = {}
	Game.s.phone_ok[str(u)] = q.n; Game.save(); if on: drop(true)
	ip = q.ip; port = q.p; uid = u; who = q.n; _start()
func deny(u: int) -> void: var q: Dictionary = ask.get(u, {}); no[u] = t; ask.erase(u); if not q.is_empty(): _to(_hdr(14), q.ip, q.p)
func drop(tell: bool) -> void:
	if on and tell: _to(_hdr(15), ip, port)
	if on: _say(Loc.t("ph_off"))
	_bits(0); on = false; steer = 0.0; thr = 0.0; brk = 0.0; hand = 0.0; look = Vector2.ZERO
func forget() -> void: Game.s.phone_ok = {}; Game.save(); drop(true)
func _say(s: String) -> void: var m: Node = get_tree().root.get_node_or_null("Main"); if m and m.get("hud") and is_instance_valid(m.hud) and m.hud.visible: m.hud.note(s, Kit.CY)
## a button of the phone is the same as the key for it
func _bits(n: int) -> void:
	var c := n ^ bits; if c == 0: return
	bits = n
	for i in range(2, 32):
		if (c >> i) & 1 == 0: continue
		var a: String = BITS[i]; if i == 2: a = "ui_left"
		elif i == 3: a = "ui_right"
		if not InputMap.has_action(a): continue
		var e := InputEventAction.new(); e.action = a; e.pressed = (n >> i) & 1 == 1; e.strength = 1.0 if e.pressed else 0.0; Input.parse_input_event(e)
static func rumble(lo: float, hi: float, sec: float) -> void: if on and me: me.rum = [maxi(me.rum[0], int(clampf(lo, 0.0, 1.0) * 255.0)), maxi(me.rum[1], int(clampf(hi, 0.0, 1.0) * 255.0)), maxi(me.rum[2], int(sec * 1000.0))]
func _physics_process(_dt: float) -> void: poll()
func _process(dt: float) -> void:
	t += dt; poll(); if not ok: return
	if t - t_n > 4.0 or nets.is_empty():
		t_n = t; nets = ["255.255.255.255"]
		for a in IP.get_local_addresses(): if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."): nets.append(a.get_slice(".", 0) + "." + a.get_slice(".", 1) + "." + a.get_slice(".", 2) + ".255")
	if not on and t - t_b > 1.0: t_b = t; for a in nets: _beacon(a, PAD)
	if on:
		if t - t_rx > 4.0: drop(false)
		elif t - t_tx > 0.0155: t_tx = t; _tel()
	for u in ask.keys(): if t - ask[u].t > 4.0: ask.erase(u)
	if box and ask.is_empty(): box.queue_free(); box = null
func _tel() -> void:
	var b := _hdr(13); b.put_u32(echo); var m: Node = get_tree().root.get_node_or_null("Main"); var r = m.race if m and m.get("race") and is_instance_valid(m.race) and m.mode == "race" else null; var v: Vehicle = r.player if r and is_instance_valid(r.player) else null
	if v == null: for i in 8: b.put_u8(0)
	else:
		var inf: Dictionary = r.info.get(v, {}); var st := 2 if get_tree().paused else (4 if r.state == Race.S.DONE else 3 if r.state in [Race.S.INTRO, Race.S.COUNT] else 1); b.put_u8(st); b.put_8(-1 if v.rev else v.gear); b.put_u8(int(clampf(v.nitro, 0.0, 1.0) * 255.0)); b.put_u8(clampi(r.place_of(v), 0, 255)); b.put_u8(r.racers.size()); b.put_u8(clampi(int(inf.get("lap", 0)) + 1, 0, 255)); b.put_u8(0 if r.cfg.get("mode", "") == "free" else r.laps); b.put_u8(0)
	if v == null: for i in 20: b.put_u8(0)
	else:
		var f := 0; var bl := v.sig; if bl < 0: f |= 1
		if bl > 0: f |= 2
		if v.lamps == 2 or v.lamps == 0 and v.vis.get("lights_on") == true: f |= 4
		if v.high: f |= 8
		if v.abs_active: f |= 16
		if v.tcs_active: f |= 32
		if v.nitro_on > 0: f |= 64
		if v.drift: f |= 128
		if v.limiter: f |= 256
		if int(Game.s.units) == 1: f |= 512
		if v.cruise > 0.0: f |= 2048
		if v.grounded == 0: f |= 4096
		if v.esc_active: f |= 16384
		if v.hazard: f |= 32768
		b.put_u16(clampi(int(absf(v.speed) * 36.0), 0, 65535)); b.put_u16(clampi(int(v.rpm), 0, 65535)); b.put_u16(int(v.spec.red)); b.put_u16(f); b.put_u32(int(maxf(r.t_race, 0.0) * 1000.0)); var c: Color = v.vis.paint_now(); b.put_u32((int(c.r8) << 16) | (int(c.g8) << 8) | int(c.b8)); b.put_u16(0); b.put_16(clampi(int(v.g_lat * 100.0), -32000, 32000)); b.put_16(clampi(int(v.g_long * 100.0), -32000, 32000))
	b.put_u8(rum[0]); b.put_u8(rum[1]); b.put_u16(rum[2]); rum = [0, 0, 0]; var nm := String(CarLibrary.CARS[v.vis.id].name).to_utf8_buffer() if v else PackedByteArray(); b.put_u8(nm.size()); b.put_data(nm); _to(b, ip, port)
func _show() -> void:
	if box or ask.is_empty() or DisplayServer.get_name() == "headless": return
	box = Ask.new(); box.ph = self; box.u = ask.keys()[0]; add_child(box)
## "this phone wants to steer": Enter or a click on yes, Esc for no
class Ask extends CanvasLayer:
	var ph: Phone; var u := 0; var p: Control; var k := 0.0; const W := 980.0
	func _ready() -> void: layer = 120; p = Control.new(); p.set_anchors_preset(Control.PRESET_FULL_RECT); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.draw.connect(_d); add_child(p); Snd.ui("whoosh", -8.0)
	func _process(dt: float) -> void: k = move_toward(k, 1.0, dt * 4.0); p.queue_redraw()
	func _r(i: int) -> Rect2: var s := p.size; return Rect2(s.x * 0.5 + (40.0 if i == 0 else -W * 0.5 + 40.0), s.y - 148.0, W * 0.5 - 80.0, 62.0)
	func _d() -> void:
		var s := p.size; var y := s.y - 268.0 + (1.0 - ease(k, 0.3)) * 260.0; var x := s.x * 0.5 - W * 0.5; p.draw_set_transform(Vector2(0, y - (s.y - 268.0))); y = s.y - 268.0; Kit.rrect(p, Rect2(x, y, W, 212), Color(0.05, 0.052, 0.058, 0.96), 18.0, Color(Kit.ACC2, 0.75)); var q: Dictionary = ph.ask.get(u, {"n": "", "ip": ""})
		Kit.rrect(p, Rect2(x + 40, y + 28, 44, 78), Color(0, 0, 0, 0), 9.0, Kit.ACC2); p.draw_line(Vector2(x + 54, y + 97), Vector2(x + 70, y + 97), Kit.ACC2, 3.0); p.draw_string(Kit.font(700), Vector2(x + 110, y + 62), str(q.n), HORIZONTAL_ALIGNMENT_LEFT, W - 150, 32, Kit.TX); p.draw_string(Kit.font(600), Vector2(x + 110, y + 98), Loc.t("ph_ask"), HORIZONTAL_ALIGNMENT_LEFT, W - 150, 23, Kit.DIM)
		for i in 2: var r := _r(i); Kit.rrect(p, r, Kit.ACC if i == 0 else Color(1, 1, 1, 0.07), 12.0, Color(1, 1, 1, 0.15)); p.draw_string(Kit.font(700), Vector2(r.position.x, r.position.y + 41), Loc.t("ph_yes" if i == 0 else "ph_no"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 25, Color(0.08, 0.05, 0.01) if i == 0 else Kit.TX)
	func _input(e: InputEvent) -> void:
		var a := -1; if e is InputEventKey and e.pressed and not e.echo: a = 0 if e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER] else 1 if e.physical_keycode == KEY_ESCAPE else -1
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: var z: Vector2 = p.get_global_transform_with_canvas().affine_inverse() * e.position; a = 0 if _r(0).has_point(z) else 1 if _r(1).has_point(z) else -1
		elif e is InputEventJoypadButton and e.pressed: a = 0 if e.button_index == JOY_BUTTON_A else 1 if e.button_index == JOY_BUTTON_B else -1
		if a < 0: return
		get_viewport().set_input_as_handled(); if a == 0: ph.yes(u)
		else: ph.deny(u)
