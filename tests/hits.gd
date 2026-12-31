extends RefCounted
static func on(main) -> int:
	var P: Vehicle = main.race.player; var R: Race = main.race
	P.hit.connect(func(s, p, o): if s > 0.8: print("t %.2f HIT %.1f k %d local %s by %s %s f %.0f lat %.1f" % [R.t_state, s, int(P.speed * 3.6), P.to_local(p).snappedf(0.1), o.name if o else "-", o.get_parent().name if o and o.get_parent() else "", R.info[P].f, R.track.lateral(P.global_position, R.info[P].f)]))
	return 1
