extends Node3D
## the new helpers in numbers: launch control, tyre pressure, body height, damage, cruise, winch, tuning
var v: Vehicle; var t := 0.0; var jobs := []; var log := {}; var j: Array; var B: StaticBody3D
func _ready():
	B = StaticBody3D.new(); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(4000, 2, 9000); c.shape = bs; B.add_child(c); add_child(B)
	for id in ["falcone", "toygar", "yildirim"]: jobs.append([id, "road", "none"]); jobs.append([id, "road", "launch"])
	for p in 3: jobs.append(["gaplan", "gravel", "psi", p]); jobs.append(["gaplan", "sand", "psi", p]); jobs.append(["gaplan", "road", "psi", p])
	for p in 3: jobs.append(["gaplan", "road", "hgt", p])
	jobs.append(["falcone", "road", "dmg", 0.0]); jobs.append(["falcone", "road", "dmg", 0.6]); jobs.append(["falcone", "road", "tyre", 1]); jobs.append(["kestrel", "road", "cruise"]); jobs.append(["jeren", "mud", "winch"])
	for f in [0.86, 1.0, 1.16]: jobs.append(["falcone", "road", "fin", f])
	_next()
func _next():
	if v: print("%-52s %s" % [str(j), str(log)]); v.queue_free()
	if jobs.is_empty(): OS.kill(OS.get_process_id()); return
	j = jobs.pop_front(); B.set_meta("surface", j[1] if j[1] != "mud" else "grass"); B.position.y = -1.0; B.rotation.x = deg_to_rad(38.0) if j[2] == "winch" else 0.0; B.position = -B.basis.y; v = Vehicle.new(); add_child(v); v.setup(j[0], {"tune": {"fin": j[3]}} if j[2] == "fin" else {}); v.dmg_on = true; v.place(Transform3D(B.basis, B.basis.y * 0.02)); t = 0.0; log = {}
	if j[2] == "psi": v.psi = j[3]
	if j[2] == "hgt": v.hgt_i = j[3]
	if j[2] == "dmg": v.dmg_eng = j[3]
	if j[2] == "tyre": v.dmg_t[0] = 1.0; v.dmg_pull = 0.03
func _physics_process(dt):
	t += dt; var u := t - 2.0; var k := v.speed * 3.6
	if t < 2.0:
		v.in_brake = 1.0; v.in_throttle = 1.0 if j[2] == "launch" and t > 0.8 else 0.0
		if t > 1.9 and j[2] == "launch": log.armed = snappedf(v.launch, 0.1); log.rpm = int(v.rpm)
		if t > 1.9 and j[2] == "hgt": log.y = snappedf(v.global_position.y, 0.001); log.wheel = snappedf(v.vis.pivots[0].global_position.y, 0.001)
		if v.rev: v.rev = false
		return
	v.in_brake = 0.0; v.in_throttle = 1.0
	if j[2] == "cruise": v.in_throttle = 1.0 if u < 4.0 else 0.0; if u > 4.0 and v.cruise == 0.0 and not log.has("set"): v.cruise = v.speed; log.set = int(k)
	if j[2] == "winch": v.in_throttle = 0.0; if v.winch == Vector3.INF and not log.has("w"): v.winch_to(v.global_position - v.global_basis.z * 18.0 + v.global_basis.y * 0.6); log.w = 1; log.z0 = snappedf(v.global_position.y, 0.1)
	for q in [30, 60, 100, 200]: if k > q and not log.has("0-%d" % q): log["0-%d" % q] = snappedf(u, 0.01)
	if j[2] in ["hgt", "psi"] and u > 6.0: v.in_steer = 1.0; v.in_throttle = clampf((80.0 - k) * 0.1, 0.0, 1.0); log.lat = maxf(log.get("lat", 0.0), snappedf(absf(v.g_lat), 0.01)) if u > 9.0 else 0.0; log.up = minf(log.get("up", 1.0), snappedf(v.global_basis.y.y, 0.001))
	if u > 12.0: log.v12 = int(k); log.x = snappedf(v.global_position.x, 0.1); if j[2] == "winch": log.z1 = snappedf(v.global_position.y, 0.1); log.f = int(v.winch_f)
	if u > 12.0: _next()
