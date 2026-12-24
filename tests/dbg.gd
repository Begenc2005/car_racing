extends Node3D
var v: Vehicle; var t := 0.0; var n := 0
func _ready():
	var b := StaticBody3D.new(); b.set_meta("surface", "road"); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(6000, 2, 12000); c.shape = bs; c.position.y = -1.0; b.add_child(c); add_child(b)
	v = Vehicle.new(); add_child(v); v.setup(OS.get_environment("CAR")); v.place(Transform3D(Basis(), Vector3(0, 0.02, 0))); v.arcade = OS.get_environment("SIM") == ""
func _physics_process(dt):
	t += dt; n += 1; v.in_throttle = 1.0 if t > 0.5 else 0.0
	if n % int(OS.get_environment("NN")) == 0: print("%.1f v%.0f g%d rpm%d thr%.2f om%s sl%s Fz%s comp%s pitch%.3f y%.2f tcs%s" % [t, v.speed * 3.6, v.gear, v.rpm, v.throttle, v.omega.map(func(x): return int(x * v._r[2] * 3.6)), v.slip_long.map(func(x): return snappedf(x, 0.1)), v.load_n.map(func(x): return int(x)), v.comp.map(func(x): return snappedf(x, 0.01)), v.global_rotation.x, v.global_position.y, v.tcs_active])
	if t > float(OS.get_environment("TT")): OS.kill(OS.get_process_id())
