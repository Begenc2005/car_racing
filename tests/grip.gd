extends Node3D
## braking distance 100-0 and highest cornering force on every ground, dry and wet
var v: Vehicle; var jobs: Array = []; var t := 0.0; var ph := 0; var j: Array; var body: StaticBody3D; var x0 := Vector3.ZERO; var mg := 0.0; var bd := 0.0
func _ready():
	body = StaticBody3D.new(); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(6000, 2, 12000); c.shape = bs; c.position.y = -1.0; body.add_child(c); add_child(body)
	for id in OS.get_environment("IDS").split(","): for sf in ["road", "gravel", "dirt", "grass", "sand", "snow"]: for w in [0.0, 0.45, 1.0]: if sf in ["road", "gravel", "grass"] or w == 0.0: jobs.append([id, sf, w])
	_next()
func _next():
	if v: v.free()
	if jobs.is_empty(): OS.kill(OS.get_process_id()); return
	j = jobs.pop_front(); body.set_meta("surface", j[1]); v = Vehicle.new(); add_child(v); v.setup(j[0]); v.arcade = OS.get_environment("SIM") == ""; v.set_wet(j[2]); v.place(Transform3D(Basis(), Vector3(0, 0.02, 0)), 100.0 / 3.6); t = 0.0; ph = 0; mg = 0.0; bd = -1.0; v.in_brake = 0.0
func _physics_process(dt):
	t += dt; var k := v.speed * 3.6
	if ph == 0:
		v.in_throttle = clampf((101.0 - k) * 0.1, 0, 1)
		if t > 0.6: ph = 1; x0 = v.global_position; v.in_throttle = 0.0; v.in_brake = 1.0; t = 0.0
	elif ph == 1:
		if k < 1.0 or t > 12.0: bd = v.global_position.distance_to(x0); ph = 2; t = 0.0; v.in_brake = 0.0; v.place(Transform3D(Basis(), Vector3(0, 0.02, 0)), 80.0 / 3.6)
	else:
		v.in_throttle = clampf((80.0 - k) * 0.1, 0, 1); v.in_steer = clampf(t * 1.2, 0, 0.8); if t > 1.8: mg = maxf(mg, absf(v.g_lat))
		if t > 5.0: print("%-9s %-7s wet %.2f  brake %5.1f m   side %.2f g  film %.2f mm  grip %.2f" % [j[0], j[1], j[2], bd, mg, v.wat[0], v.grip_avg]); _next()
