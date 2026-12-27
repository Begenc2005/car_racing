extends RefCounted
static var cv: CarVisual
## a cockpit seen from where the driver sits: car, eye offsets, angle, field of view
static func go(main, id: String, dy: float, dz: float, pitch: float, fov: float) -> String:
	main.get_tree().paused = true; main.hud.visible = false; var P: Vehicle = main.race.player; P.vis.visible = false
	if cv and is_instance_valid(cv): cv.queue_free()
	cv = CarVisual.new(); cv.setup(id, main.get_node("/root/Game").car_opts(id)); P.get_parent().add_child(cv); cv.global_transform = P.global_transform; cv.process_mode = Node.PROCESS_MODE_ALWAYS; cv.set_lights(true, 0.0, false, 0)
	var st: Array = cv.meta.steer.pos; var p := Vector3(st[0], st[2] + dy, -st[1] + dz); var b := P.global_transform.basis.orthonormalized(); main.cam.process_mode = Node.PROCESS_MODE_DISABLED; main.mode = "x"; main.cam.global_transform = Transform3D(b.rotated(b.x, pitch), P.global_transform * p); main.cam.fov = fov; main._nodof(); main.mb.strength = 0.0
	return "%s eye %s" % [id, p]
