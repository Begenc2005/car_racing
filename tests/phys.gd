extends Node3D
## Numeric physics validation on a flat plane
var v: Vehicle; var t := 0.0; var phase := 0; var ids: Array; var arc := true; var log := {}; var t0 := 0.0; var x0 := Vector3.ZERO; var mxg := 0.0; var us := 0
func _ready():
	var b := StaticBody3D.new(); b.set_meta("surface", "road"); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(6000, 2, 12000); c.shape = bs; c.position.y = -1.0; b.add_child(c); add_child(b)
	ids = Array(OS.get_environment("IDS").split(",")) if OS.get_environment("IDS") != "" else CarLibrary.ORDER.duplicate(); arc = OS.get_environment("SIM") == ""; _next()
func _next():
	if v: v.queue_free()
	if ids.is_empty(): OS.kill(OS.get_process_id()); return
	v = Vehicle.new(); add_child(v); v.setup(ids.pop_front()); v.arcade = arc; v.place(Transform3D(Basis(), Vector3(0, 0.02, 0))); t = 0.0; phase = 0; log = {}; mxg = 0.0
func _physics_process(dt):
	t += dt; var k := v.speed * 3.6
	match phase:
		0:
			if t > 1.0: phase = 1; t = 0.0; x0 = v.global_position; log.rest_y = snappedf(v.global_position.y, 0.001)
		1:
			v.in_throttle = 1.0
			if k > 100 and not log.has("0-100"): log["0-100"] = snappedf(t, 0.01)
			if k > 200 and not log.has("0-200"): log["0-200"] = snappedf(t, 0.01)
			if t > 32.0: log.top = int(k); log.gear = v.gear; log.rpm = int(v.rpm); v.place(Transform3D(Basis(), Vector3(0, 0.02, 0)), 100.0 / 3.6); v.in_throttle = 0.0; v.in_brake = 1.0; phase = 2; x0 = v.global_position; t = 0.0
		2:
			if k < 1.0: log.brake100 = snappedf(v.global_position.distance_to(x0), 0.1); v.in_brake = 0.0; v.place(Transform3D(Basis(), Vector3(0, 0.02, 0)), 90.0 / 3.6); phase = 3; t = 0.0
		3:
			v.in_steer = clampf(t * 1.5, 0, 1); v.in_throttle = clampf((90.0 - k) * 0.1, 0, 1); mxg = maxf(mxg, absf(v.g_lat)) if t > 2.0 else 0.0
			if t > 6.0: log.latg = snappedf(mxg, 0.01); log.beta = int(rad_to_deg(v.beta)); log.up = snappedf(v.global_transform.basis.y.y, 0.01); v.in_steer = 0.0; v.place(Transform3D(Basis(), Vector3(0, 0.02, 0)), 130.0 / 3.6); phase = 4; t = 0.0
		4:
			v.in_throttle = 1.0; v.in_hand = t > 0.3 and t < 0.8; v.in_steer = 1.0 if t > 0.2 and t < 2.2 else 0.0
			if t > 1.8 and not log.has("dr"): log.dr = [v.drift, int(rad_to_deg(v.beta)), int(k), snappedf(v.nitro, 0.01), snappedf(v.linear_velocity.length() * v.angular_velocity.y / 9.81, 0.01)]
			if t > 4.0: log.after = [v.drift, int(rad_to_deg(v.beta)), int(k)]; print(v.vis.id, " ", log); _next()
