extends RefCounted
func go(main) -> void:
	var P: Vehicle = main.race.player
	P.hit.connect(func(s, p, o): print("HIT ", snappedf(s, 0.1), " at ", p, " local ", P.to_local(p), " by ", o, " ", o.get_parent().name if o.get_parent() else "", " meta ", o.get_meta_list(), " t ", main.race.t_state, " lv ", P.linear_velocity))
	for i in 12: print(i, " pos ", P.global_position, " lv ", P.linear_velocity, " gr ", P.grounded, " bodies ", P.get_colliding_bodies(), " f ", main.race.info[P].f, " ena ", P.enabled, " rev ", P.rev, " thr ", P.throttle); await main.get_tree().physics_frame
