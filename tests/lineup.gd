extends RefCounted
## all cars side by side on the current street, camera helper for look checks
static var L: Array = []
static func go(main: Node, idx: int, tod := "") -> void:
	for c in L: if is_instance_valid(c): c.queue_free()
	L = []; var tr = main.race.track; var k := 0; CarVisual.far_d = float(OS.get_environment("FARD")) if OS.get_environment("FARD") != "" else CarVisual.far_d
	if OS.get_environment("TFAR") != "": Props.car_far = float(OS.get_environment("TFAR"))
	for id in CarLibrary.ORDER:
		var o: Dictionary = {"id": id, "paint": CarLibrary.CARS[id].paint, "finish": CarLibrary.CARS[id].finish, "rims": Color(0.62, 0.63, 0.65)}; var v := CarVisual.new(); main.world.add_child(v); v.setup(id, o); var x: Transform3D = tr.xf(idx + k * 3, 0.0, 0.0); v.global_transform = x; v.set_lights(true, 0.0, false, 0); L.append(v); k += 1
static func cam(main: Node, i: int, yaw: float, pitch: float, dist: float, fov: float) -> void:
	var c: Camera3D = main.cam; main.hud.visible = false; main.get_tree().paused = true; c.process_mode = Node.PROCESS_MODE_DISABLED; main.set_process(false)
	var x: Transform3D = L[i].global_transform; var t := x.origin + Vector3.UP * 0.55; var b := x.basis.rotated(Vector3.UP, deg_to_rad(yaw)); c.global_position = t + b * Vector3(0, sin(deg_to_rad(pitch)), cos(deg_to_rad(pitch))) * dist; c.look_at(t, Vector3.UP); c.fov = fov; c.h_offset = 0.0; main.mb.strength = 0.0; main.world.follow = L[i]

static func traf(main: Node, idx: int, ids: Array) -> void:
	for c in L: if is_instance_valid(c): c.queue_free()
	L = []; var tr = main.race.track; var k := 0
	for id in ids:
		var m := Props.make_car(id, Props.PALETTE[(k * 5 + 3) % Props.PALETTE.size()] if not id in ["taxi", "police", "bus", "ambulance"] else Color.WHITE); main.world.add_child(m); m.global_transform = tr.xf(idx + k * 3, 0.0, 0.0); L.append(m); k += 1
