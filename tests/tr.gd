extends Node
var main; var f0 := 0.0; var f1 := 0.0
func _physics_process(_d: float) -> void:
	var v: Vehicle = main.race.player; var f: float = main.race.info[v].f
	if f > f0 and f < f1 and Engine.get_physics_frames() % 12 == 0:
		var T: Track = main.race.track; var y: float = T.at(f, T.lateral(v.global_position, f)).y
		print("TR f %.1f lat %.1f v %.0f vy %.2f h %.2f gr %d comp %s pitch %.3f cont %d nit %d" % [f, T.lateral(v.global_position, f), v.speed * 3.6, v.linear_velocity.y, v.global_position.y - y, v.grounded, v.comp.map(func(z): return snappedf(z, 0.01)), v.global_basis.z.y * -1.0, v.get_contact_count(), v.nitro_on])
