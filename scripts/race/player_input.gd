class_name PlayerInput
extends Node
## Keyboard / gamepad to vehicle inputs, camera and convenience keys, controller rumble.
var v: Vehicle; var race: Race; var cam: ChaseCam; var st := 0.0; var cd := 0.0; var on := true
func setup(r: Race, c: ChaseCam) -> PlayerInput:
	race = r; v = r.player; cam = c; v.hit.connect(func(s, _p, _o): rumble(clampf(s / 14.0, 0.0, 1.0), 0.25)); v.landed.connect(func(s, _a): rumble(clampf(s / 9.0, 0.0, 0.8), 0.2)); apply(); return self
func apply() -> void: v.abs_on = bool(Game.s.abs); v.tcs_on = bool(Game.s.tcs); v.esc_on = bool(Game.s.esc); v.auto_gear = bool(Game.s.autogear); cam.base_fov = float(Game.s.fov); cam.shake_mul = float(Game.s.shake)
func rumble(a: float, t: float) -> void:
	for j in Input.get_connected_joypads(): Input.start_joy_vibration(j, a * 0.6, a, t)
func _physics_process(dt: float) -> void:
	if v == null or v.ai or not on: return
	cd = maxf(cd - dt, 0.0); v.in_throttle = Input.get_action_strength("acc"); v.in_brake = Input.get_action_strength("brk"); var a := Input.get_axis("left", "right"); a = signf(a) * pow(absf(a), 1.35); st = move_toward(st, a, dt * (7.0 if absf(a) > absf(st) else 9.0)); v.in_steer = st; v.in_hand = Input.is_action_pressed("drift"); v.in_nitro = Input.is_action_pressed("nitro"); cam.look_back = Input.is_action_pressed("look")
	if v.drift and Engine.get_physics_frames() % 12 == 0: rumble(0.18, 0.12)
	if v.nitro_on > 0 and Engine.get_physics_frames() % 12 == 0: rumble(0.12 * v.nitro_on, 0.12)
func _unhandled_input(e: InputEvent) -> void:
	if v == null or v.ai or not on or get_tree().paused: return
	if e.is_action_pressed("cam"): cam.cycle(); Snd.ui("tick", -8.0)
	elif e.is_action_pressed("gup"): v.shift(1)
	elif e.is_action_pressed("gdn"): v.shift(-1)
	elif e.is_action_pressed("horn"): Snd.play("sfx/horn.wav", -4.0)
	elif e.is_action_pressed("reset") and cd <= 0.0 and race.state == Race.S.RUN:
		cd = 2.0
		if race.cfg.mode == "free": race.respawn_free(v)
		else: race.respawn(v)
