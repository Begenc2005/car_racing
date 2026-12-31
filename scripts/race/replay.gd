class_name Replay
extends Node
## Cameras of the replay: trackside television, helicopter, drone (follows or flies free), chase, cockpit and wheel cam.
const CAMS := ["tv", "heli", "drone", "free", "chase", "cockpit", "wheel"]
var race: Race; var rec: Recorder; var cam: ChaseCam; var ci := 0; var posts := []; var at := -1; var pos := Vector3.ZERO; var yaw := 0.0; var pitch := -0.15; var dv := Vector3.ZERO; var off := Vector3(3.5, 2.6, 6.5); var fov := 45.0; var look := Vector3.ZERO; var hd := 0.0; var lc := Vector3.INF; var t := 0.0; var who := 0; var kind := 0
func setup(r: Race, c: ChaseCam) -> Replay:
	race = r; rec = r.rec; cam = c; process_priority = 12; _posts(); cam.process_mode = Node.PROCESS_MODE_DISABLED; look = race.player.global_position; return self
func target() -> Vehicle: return race.racers[who % race.racers.size()]
## where a cameraman would stand: every 90 to 170 metres, on the side that sees most of the road
func _posts() -> void:
	var T := race.track; var S := race.get_world_3d().direct_space_state; var i := 0; var rng := RandomNumberGenerator.new(); rng.seed = T.n
	while i < T.n:
		var m := (i + int(55.0 / T.step)) % T.n; var best := -1.0; var bp := Vector3.ZERO; var hs := [[1.3, 2.2], [4.5, 5.0], [9.0, 9.0], [0.7, 0.9]]; var pref := rng.randi() % 4
		for sd in [-1.0, 1.0]:
			for h in hs.size():
				var p := T.at(m, (T.w[m] + float(hs[h][1])) * sd) + Vector3.UP * float(hs[h][0]); var g := S.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 30.0, p + Vector3.DOWN * 40.0, 1))
				if not g.is_empty(): p.y = maxf(p.y, g.position.y + float(hs[h][0]))
				var see := 0.0
				for q in range(-5, 7): var a := T.at(fposmod(m + q * 12.0 / T.step, T.n), 0.0) + Vector3.UP * 0.8; if S.intersect_ray(PhysicsRayQueryParameters3D.create(p, a, 1 | 2)).is_empty(): see += 1.0
				see += rng.randf() * 1.5 + (1.6 if h == pref else 0.0) + (1.0 if T.k.size() > m and T.k[m] * sd < 0.0 else 0.0)
				if see > best: best = see; bp = p
		posts.append([i, bp]); i += int(rng.randf_range(90.0, 170.0) / T.step)
func next(d := 1) -> void: ci = posmod(ci + d, CAMS.size()); at = -1; if CAMS[ci] == "free": pos = cam.global_position; yaw = cam.global_rotation.y; pitch = cam.global_rotation.x; dv = Vector3.ZERO
func name_() -> String: return "rc_" + CAMS[ci]
func _process(dt: float) -> void:
	if race == null or not is_instance_valid(race): return
	t += dt; var v := target(); var x := v.global_transform; var c := x.origin + Vector3.UP * 0.7; var L: float = v.vis.meta.size[1]; var vel := v.linear_velocity; var cut := false; cam.h_offset = 0.0; v.vis.body.get_node("body").visible = true; var mv := c - lc if lc != Vector3.INF and lc.distance_to(c) < 15.0 else Vector3.ZERO; lc = c; look = (look + mv).lerp(c, 1.0 - exp(-dt * 14.0)) if look.distance_to(c) < 30.0 else c      # the eye moves along with the car, otherwise it always looks a car length behind it
	match CAMS[ci]:
		"tv":
			var f: float = race.info[v].f; var k := 0
			for j in posts.size(): if f >= float(posts[j][0]): k = j
			if k != at: at = k; cut = true; fov = 40.0; pos = posts[k][1] if posts.size() else c + Vector3(5, 3, 5)
			var ds := pos.distance_to(c); cam.global_position = pos; cam.look_at(look, Vector3.UP); fov = lerpf(fov, clampf(rad_to_deg(2.0 * atan(5.2 / maxf(ds, 3.0))), 9.0, 72.0), 1.0 if cut else 1.0 - exp(-dt * 5.0)); cam.fov = fov
		"heli":
			var w := c + Vector3(sin(t * 0.13) * 16.0, 17.0 + sin(t * 0.21) * 3.0, cos(t * 0.13) * 16.0) - vel * 0.12; pos = w if at != 1 else (pos + mv).lerp(w, 1.0 - exp(-dt * 2.4)); cut = at != 1; at = 1; cam.global_position = pos; cam.look_at(look, Vector3.UP); cam.fov = 34.0
		"drone":
			var a := Input.get_vector("left", "right", "acc", "brk"); off = off.rotated(Vector3.UP, a.x * dt * -1.4); var l := off.length(); off = off.normalized() * clampf(l + a.y * dt * 7.0, 3.5, 40.0); off.y = clampf(off.y + (Input.get_action_strength("gup") - Input.get_action_strength("gdn")) * dt * 6.0, -0.2, 26.0)
			var yw := x.basis.get_euler().y; hd = yw if at != 2 else lerp_angle(hd, yw, 1.0 - exp(-dt * 1.7)); var w := c + off.rotated(Vector3.UP, hd); pos = w if at != 2 else (pos + mv).lerp(w, 1.0 - exp(-dt * 3.0)); cut = at != 2; at = 2; cam.global_position = _clear(c, pos); cam.look_at(look, Vector3.UP); cam.fov = 52.0
		"free":
			var a := Input.get_vector("left", "right", "acc", "brk"); var b := Basis.from_euler(Vector3(pitch, yaw, 0.0)); var u := Input.get_action_strength("gup") - Input.get_action_strength("gdn"); var sp := 42.0 if Input.is_action_pressed("nitro") else 14.0
			dv = dv.lerp((b * Vector3(a.x, 0, a.y) + Vector3.UP * u) * sp, 1.0 - exp(-dt * 4.0)); pos += dv * dt; at = 3; var rs := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)); if rs.length() > 0.15: yaw -= rs.x * dt * 1.8; pitch = clampf(pitch - rs.y * dt * 1.4, -1.5, 1.5)
			cam.global_transform = Transform3D(b, pos); cam.fov = 60.0
		"chase":
			var d := -x.basis.z; d.y *= 0.5; pos = c - d.normalized() * (L * 0.5 + 3.4) + Vector3.UP * 1.1; cut = at != 4; at = 4; cam.global_position = pos if cut else (cam.global_position + mv).lerp(pos, 1.0 - exp(-dt * 11.0)); cam.look_at(c + d * 7.0, Vector3.UP); cam.fov = 66.0
		"cockpit":
			var h: float = v.vis.meta.size[2]; var p := Vector3(0, h * 0.80, -L * 0.16)
			if v.vis.has_interior and v.vis.meta.has("steer"): var st: Array = v.vis.meta.steer.pos; var e: Vector2 = ChaseCam.SEAT.get(v.vis.id, Vector2(0.30, 0.55)); p = Vector3(st[0], st[2] + e.x, -st[1] + e.y)
			cut = at != 5; at = 5; cam.global_transform = Transform3D(x.basis.orthonormalized(), x * p); cam.fov = 66.0
		"wheel":
			cut = at != 6; at = 6; var W: float = v.vis.meta.size[0]; cam.global_transform = Transform3D(x.basis.orthonormalized().rotated(x.basis.y.normalized(), 0.16), x * Vector3(-W * 0.5 - 0.45, 0.62, 0.35)); cam.fov = 62.0
	if cut: race.get_tree().call_group("main", "cut_camera")
func _clear(a: Vector3, b: Vector3) -> Vector3:
	var r := race.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1 | 2)); return b if r.is_empty() else r.position + (a - b).normalized() * 0.4
func mouse(m: Vector2) -> void:
	if CAMS[ci] == "free": yaw -= m.x * 0.0028; pitch = clampf(pitch - m.y * 0.0024, -1.5, 1.5)
	elif CAMS[ci] == "drone": off = off.rotated(Vector3.UP, -m.x * 0.004); off.y = clampf(off.y + m.y * 0.03, -0.2, 26.0)
func stop() -> void: cam.process_mode = Node.PROCESS_MODE_PAUSABLE; cam.snap()
