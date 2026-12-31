extends Node
## who leaves the ground, and what touched him last
var main; var up := {}; var last := {}
func start() -> void:
	process_physics_priority = 100
	for v in main.race.racers: v.hit.connect(func(s, p, o): if s > 1.0: last[v] = "t %.2f s %.1f at %s n %s by %s" % [main.race.t_state, s, v.to_local(p).snappedf(0.1), v._hn.snappedf(0.01), (str(o.name) + "/" + str(o.get_parent().name)) if o else "-"])
func _physics_process(_d: float) -> void:
	for v in main.race.racers:
		var g := v.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(v.global_position + Vector3.UP * 0.6, v.global_position + Vector3.DOWN * 60.0, 3)) as Dictionary; var h: float = v.global_position.y - g.position.y if not g.is_empty() else 99.0
		if h > 0.9 and v.grounded == 0:
			if not up.has(v): up[v] = [h, main.race.t_state, v.speed * 3.6, v.linear_velocity.y, main.race.info[v].f, last.get(v, "-"), v.linear_velocity, main.race.track.lateral(v.global_position, main.race.info[v].f)]
			up[v][0] = maxf(up[v][0], h)
		elif up.has(v): print("FLY lat %.1f %s racer %d max %.1f m from t %.2f for %.2f s  k %d vy %.1f f %.0f v %s | %s" % [up[v][7], v.vis.id, main.race.racers.find(v), up[v][0], up[v][1], main.race.t_state - up[v][1], int(up[v][2]), up[v][3], up[v][4], (up[v][6] as Vector3).snappedf(0.1), up[v][5]]); up.erase(v)
