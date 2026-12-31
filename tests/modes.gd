extends Node3D
## drive modes in numbers: every mode on asphalt, gravel and up a steep meadow
var v: Vehicle; var t := 0.0; var jobs := []; var log := {}; var j: Array; var B: StaticBody3D; var n := 0
func _ready():
	B = StaticBody3D.new(); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(4000, 2, 9000); c.shape = bs; B.add_child(c); add_child(B)
	for id in OS.get_environment("IDS").split(","):
		var q := Vehicle.new(); q.spec = CarLibrary.tuned(id, []); for m in q.modes(): jobs.append([id, m, "road", 0.0]); jobs.append([id, m, "gravel", 0.0]); if float(q.spec.get("trv", 0.0)) > 0.15: jobs.append([id, m, "grass", 24.0])
		q.free()
	_next()
func _next():
	if v: v.queue_free(); print("%-9s %-7s %-7s %s" % [j[0], j[1], j[2], str(log)])
	if jobs.is_empty(): OS.kill(OS.get_process_id()); return
	j = jobs.pop_front(); B.set_meta("surface", j[2]); B.rotation.x = deg_to_rad(j[3]); B.position = -B.basis.y * 1.0; v = Vehicle.new(); add_child(v); v.setup(j[0]); v.place(Transform3D(B.basis, B.basis.y * 0.02)); t = 0.0; log = {}
func _physics_process(dt):
	t += dt; if t < 1.0: v.in_brake = 1.0; return
	if t < 1.0 + dt * 1.5: v.set_mode(j[1]); v.in_brake = 0.0
	var k := v.speed * 3.6; v.in_throttle = 1.0; var u := t - 1.0
	for q in [30, 60, 100]: if k > q and not log.has("0-%d" % q): log["0-%d" % q] = snappedf(u, 0.01)
	if u > 4.0 and not log.has("slip"): log.slip = [snappedf(v.slip_long[0], 0.1), snappedf(v.slip_long[2], 0.1)]; log.front = snappedf(v._front, 0.01)
	if OS.get_environment("TR") != "" and Engine.get_physics_frames() % 40 == 0: print("  ", snappedf(u, 0.1), " k ", snappedf(k, 0.1), " rpm ", int(v.rpm), " lock ", v.locked, " g ", v.gear, " rev ", v.rev, " om ", v.omega.map(func(q): return snappedf(q, 0.1)), " sl ", v.slip_long.map(func(q): return snappedf(q, 0.1)), " tcs ", v.tcs_active, " thr ", snappedf(v.throttle, 0.01), " y ", snappedf(v.global_basis.y.y, 0.01), " gr ", v.grounded, " mu ", v.grip.map(func(q): return snappedf(q, 0.01)))
	if u > 12.0: log.v12 = int(k); log.up = snappedf(v.global_basis.y.y, 0.01); _next()
