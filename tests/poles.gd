extends Node3D
func _ready():
	var w := World.new(); add_child(w); await w.load_all(); await get_tree().physics_frame
	for id in ["marina", "marina_r", "downtown", "downtown_r", "skybridge", "skybridge_r", "oldtown", "oldtown_r", "tunnel", "tunnel_r", "grand", "grand_r"]:
		var t := Track.make(id); var bad := {}
		var chk := func(p: Vector3, nm: String, r: float):
			for i in t.n:
				if t.c[i].distance_squared_to(p) < 400.0 and absf(p.y - t.c[i].y) < 7.0:
					var dl := (p - t.c[i]).dot(t.dir[i])
					if absf(dl) <= 1.6: var la := t.lateral(p, i); if absf(la) < t.w[i] - 0.2 + r: bad["%s@%d" % [nm, i]] = "%.1f/%.1f" % [la, t.w[i]]
		for T in World.POLE:
			for i in w.props.data.inst.get(T, []): chk.call(Vector3(i[0], i[1], i[2]), T, 0.2)
		for T in World.KNOCK:
			for i in w.props.data.inst.get(T, []): chk.call(Vector3(i[0], i[1], i[2]), T, 0.4)
		for m in w.props.parked: chk.call(m.position, "CAR", 0.9)
		print(id, " ", bad.size(), " ", bad)
	OS.kill(OS.get_process_id())
