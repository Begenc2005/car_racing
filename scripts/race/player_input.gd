class_name PlayerInput
extends Node
## Keyboard / gamepad to vehicle inputs, camera and convenience keys, controller rumble.
var v: Vehicle; var race: Race; var cam: ChaseCam; var st := 0.0; var cd := 0.0; var on := true
func setup(r: Race, c: ChaseCam) -> PlayerInput:
	race = r; v = r.player; cam = c; var sm: String = Game.d.cars.get(v.vis.id, {}).get("dm", ""); var ml := v.modes(); v.set_mode(sm if sm in ml else ml[0]); v.mode_changed.connect(_mode); v.hit.connect(func(s, _p, _o): rumble(clampf(s / 14.0, 0.0, 1.0), 0.25)); v.landed.connect(func(s, _a): rumble(clampf(s / 9.0, 0.0, 0.8), 0.2)); apply(); return self
func apply() -> void: v.abs_on = bool(Game.s.abs); v.tcs_on = bool(Game.s.tcs); v.esc_on = bool(Game.s.esc); v.auto_gear = bool(Game.s.autogear); cam.base_fov = float(Game.s.fov); cam.shake_mul = float(Game.s.shake)
## the hook goes to the nearest thing that holds: a trunk, a rock, a post, a wall; on open ground an anchor is driven in
func _winch() -> void:
	if v.winch != Vector3.INF: v.winch_off(); race.event.emit("aid", {"k": "winch_off"}); return
	if absf(v.speed) > 6.0: race.event.emit("aid", {"k": "winch_slow"}); return
	var e := v.winch_eye(); var f := -v.global_basis.z; var S := race.get_world_3d().direct_space_state; var best := 1e9; var hit := Vector3.INF; var d: Vector3; var r: Dictionary
	for a in [0.0, 0.10, -0.10, 0.22, -0.22, 0.36, -0.36, 0.52, -0.52]:
		for h in [0.05, 0.18]:
			d = (f.rotated(Vector3.UP, a) + Vector3.UP * h).normalized(); r = S.intersect_ray(PhysicsRayQueryParameters3D.create(e, e + d * 32.0, 2 | 16, [v.get_rid()])); if r.is_empty(): continue
			var l := e.distance_to(r.position); var c := l * (1.0 + absf(a) * 1.4); if l > 4.0 and c < best: best = c; hit = r.position
	if hit == Vector3.INF:
		for l in [22.0, 16.0, 11.0]: var g := S.intersect_ray(PhysicsRayQueryParameters3D.create(e + f * l + Vector3.UP * 12.0, e + f * l + Vector3.DOWN * 14.0, 1)); if not g.is_empty(): hit = g.position + Vector3.UP * 0.25; break
	if hit == Vector3.INF: race.event.emit("aid", {"k": "winch_none"}); return
	v.winch_to(hit); Snd.any("hit_metal", -8.0, 1.3); race.event.emit("aid", {"k": "winch"})
func _mode(k: String, ok: bool) -> void:
	if k in ["cruise_off", "winch_off"]: race.event.emit("aid", {"k": k}); return
	race.event.emit("dmode", {"k": k, "ok": ok}); Snd.ui("tick" if ok else "back", -6.0, 0.9)
	if ok and Game.d.cars.has(v.vis.id): Game.d.cars[v.vis.id]["dm"] = k
func rumble(a: float, t: float) -> void:
	for j in Input.get_connected_joypads(): Input.start_joy_vibration(j, a * 0.6, a, t)
	Phone.rumble(a * 0.6, a, t)
func _physics_process(dt: float) -> void:
	if v == null or v.ai or not on: return
	if race.rec.mode == Recorder.BACK:
		if not Input.is_action_pressed("rewind"): race.rec.back_end()
		return
	if race.rec.mode == Recorder.PLAY: return
	if Input.is_action_just_pressed("rewind") and not race.rec.back_start(): race.event.emit("norewind", {})
	cd = maxf(cd - dt, 0.0); v.in_throttle = Binds.strength("acc"); v.in_brake = Binds.strength("brk"); var a := Binds.strength("right") - Binds.strength("left"); var wh := int(Game.s.get("wheel", 0)) == 1; a = signf(a) * (minf(maxf(absf(a) - float(Game.s.get("wh_dead", 0.0)), 0.0) * float(Game.s.get("wh_sens", 1.0)) * 1.06, 1.0) if wh else pow(absf(a), 1.35)); st = a if wh else move_toward(st, a, dt * (7.0 if absf(a) > absf(st) else 9.0)); v.in_steer = st; if Phone.on: _phone(dt)
	v.in_hand = Input.is_action_pressed("drift") or Phone.on and Phone.hand > 0.35; v.in_nitro = Input.is_action_pressed("nitro"); cam.look_back = Input.is_action_pressed("look")
	if v.drift and Engine.get_physics_frames() % 12 == 0: rumble(0.18, 0.12)
	if v.nitro_on > 0 and Engine.get_physics_frames() % 12 == 0: rumble(0.12 * v.nitro_on, 0.12)
## the phone steers directly (its own curve is already applied); whoever moves more, keys or phone, wins
func _phone(dt: float) -> void:
	v.in_throttle = maxf(v.in_throttle, Phone.thr); v.in_brake = maxf(v.in_brake, Phone.brk); if absf(Phone.steer) < 0.001 and absf(st) > 0.001 and not Phone.direct: return
	if absf(Phone.steer) >= absf(st) or absf(st) < 0.02: st = Phone.steer if Phone.direct else move_toward(st, Phone.steer, dt * 7.0); v.in_steer = st
func _unhandled_input(e: InputEvent) -> void:
	if v == null or v.ai or not on or get_tree().paused: return
	if e.is_action_pressed("cam"): cam.cycle(); Snd.ui("tick", -8.0)
	elif e.is_action_pressed("gup"): v.shift(1)
	elif e.is_action_pressed("gdn"): v.shift(-1)
	elif e.is_action_pressed("mode"): v.next_mode()
	elif e.is_action_pressed("lamps"): v.lamps = (v.lamps + 1) % 3; v.high = v.high and v.lamps != 1; Snd.ui("tick", -9.0, 0.8); race.event.emit("lamps", {})
	elif e.is_action_pressed("beam"):
		if v.lamps == 1: v.lamps = 2
		v.high = not v.high; Snd.ui("tick", -9.0, 0.95); race.event.emit("lamps", {"beam": true})
	elif e.is_action_pressed("sig_l") or e.is_action_pressed("sig_r"): var s := -1 if e.is_action_pressed("sig_l") else 1; v.sig = 0 if v.sig == s else s; v.sig_t = 0.0; v.hazard = false
	elif e.is_action_pressed("cruise"):
		if v.cruise > 0.0: v.cruise = 0.0
		elif v.speed > 5.5: v.cruise = v.speed
		race.event.emit("aid", {"k": "cruise" if v.cruise > 0.0 else "cruise_off", "v": v.cruise})
	elif v.cruise > 0.0 and (e.is_action_pressed("cr_up") or e.is_action_pressed("cr_dn")): v.cruise = clampf(v.cruise + (5.0 if e.is_action_pressed("cr_up") else -5.0) / 3.6, 5.5, 110.0); race.event.emit("aid", {"k": "cruise", "v": v.cruise})
	elif e.is_action_pressed("height") and v.offroad(): v.hgt_i = (v.hgt_i + 1) % 3; Snd.ui("whoosh", -12.0, 0.7); race.event.emit("aid", {"k": "hgt%d" % v.hgt_i})
	elif e.is_action_pressed("air") and v.offroad():
		if absf(v.speed) < 20.0: v.psi = (v.psi + 1) % 3; Snd.ui("whoosh", -14.0, 1.5); race.event.emit("aid", {"k": "psi%d" % v.psi})
		else: race.event.emit("aid", {"k": "psi_slow"})
	elif e.is_action_pressed("winch") and v.offroad(): _winch()
	elif (e.is_action_pressed("height") or e.is_action_pressed("air") or e.is_action_pressed("winch")): race.event.emit("aid", {"k": "only_or"})
	elif e.is_action_pressed("wiper"):
		if cam.cab: cam.cab.wmode = (cam.cab.wmode + 1) % 4; Snd.ui("tick", -9.0, 0.9); race.event.emit("wiper", {"m": cam.cab.wmode})
	elif e.is_action_pressed("hazard"): v.hazard = not v.hazard; race.event.emit("lamps", {"haz": true})
	elif e.is_action_pressed("horn"): Snd.play("sfx/horn.wav", -4.0); get_tree().call_group("secrets", "horn", race.player.global_position)
	elif e.is_action_pressed("reset") and cd <= 0.0 and race.state == Race.S.RUN:
		cd = 2.0
		if race.cfg.mode == "free": race.respawn_free(v)
		else: race.respawn(v)
