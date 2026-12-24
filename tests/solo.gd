extends Node3D
## One AI car alone on a track: where does it leave the road, hit something or need a reset?
var w: World; var r: Race; var t := 0.0; var wide := {}; var hits := []; var tele := []; var lp := Vector3.INF; var tr := []; var verb := false; var at := float(OS.get_environment("AT")) if OS.get_environment("AT") else -1.0; var t0 := 0.0
func _ready():
	Engine.physics_ticks_per_second = int(OS.get_environment("PHYS")) if OS.get_environment("PHYS") else 60; verb = OS.get_environment("VERB") != ""
	w = World.new(); add_child(w); await w.load_all(); var cam := ChaseCam.new(); add_child(cam); r = Race.new(); add_child(r)
	var cfg := {"mode": "time", "track": OS.get_environment("TRACK"), "laps": 2, "limit": 900, "opponents": 0, "car": {"id": OS.get_environment("CAR"), "up": [2, 2, 2, 2]}, "pool": ["vesper"], "skill": 0.6, "traffic": 0, "time": "day", "intro": 0.1}
	r.finished.connect(func(d): await get_tree().process_frame; _out("FINISH t=%.1f best=%.1f" % [d.time, d.best]))
	r.setup(w, cfg, cam); r.auto_player = AIDriver.new(r.player, r.track, float(OS.get_environment("SK")), 3); r.player.ai = true
	r.player.hit.connect(func(s, _p, o): if s > 3.0: hits.append("%d:%d%s" % [int(r.auto_player.f), int(s), String(o.name).left(8) if o else "-"]))
	r.player.hit.connect(func(s, p, o): if s > 2.0 and OS.get_environment("DBG"): var v := r.player; print("HIT f %.1f lat %.1f s %.1f %s layer %d mask %d om %d up %.2f flip %s ghost %.1f wreck %.1f y %.2f p %s car %s vy %.1f gr %d" % [r.auto_player.f, r.track.lateral(p, r.auto_player.f), s, (str(o.get_meta_list()) + str(o.global_position)) if o is RigidBody3D else (o.name if o else "-"), v.collision_layer, v.collision_mask, o.collision_layer if o else -1, v.global_transform.basis.y.y, v._flip, v.ghost_t, v.wreck_t, v.global_position.y, p, v.global_position, v.linear_velocity.y, v.grounded]))
	r.player.wrecked.connect(func(): hits.append("%d:WRECK" % int(r.auto_player.f)))
func _out(s: String) -> void:
	print(OS.get_environment("TRACK"), " ", OS.get_environment("CAR"), " sk", OS.get_environment("SK"), " ", s, " TELE ", tele, " WIDE ", wide.keys(), " HITS ", hits); OS.kill(OS.get_process_id())
func _physics_process(dt):
	if r == null or r.player == null or r.auto_player == null: return
	var v := r.player; var a := r.auto_player; t += dt
	if at >= 0.0 and t > 3.0 and at < 1e5: v.place(r.track.xf(at, float(OS.get_environment("LAT")), 0.06), float(OS.get_environment("VAT"))); a.f = at; at = 1e6; lp = v.global_position; t0 = t
	if at > 1e5:
		var st := PhysicsServer3D.body_get_direct_state(v.get_rid()); var cs := []
		for k in st.get_contact_count(): cs.append([String((st.get_contact_collider_object(k) as Node).name).left(10) if st.get_contact_collider_object(k) else "-", st.get_contact_local_normal(k).snappedf(0.01), st.get_contact_collider_position(k).snappedf(0.01), snappedf(st.get_contact_impulse(k).length() / v.mass, 0.1)])
		print("T %.2f f %.1f p %s v %.0f vy %.1f comp %s ang %s %s" % [t - t0, a.f, v.global_position.snappedf(0.01), v.speed * 3.6, v.linear_velocity.y, v.comp.map(func(z): return snappedf(z, 0.01)), v.angular_velocity.snappedf(0.1), cs])
		if t - t0 > float(OS.get_environment("DUR")): OS.kill(OS.get_process_id())
	var i := int(a.f)
	if lp != Vector3.INF and t > 3.0 and v.global_position.distance_to(lp) > 4.0 + v.linear_velocity.length() * dt * 2.0: tele.append(i)
	lp = v.global_position; var lat := r.track.lateral(lp, a.f)
	if absf(lat) > r.track.w[i]: wide[int(i / 5.0) * 5] = 1
	if verb and int(t * 4.0) != int((t - dt) * 4.0): print("f %d lat %.1f tgt %.1f w %.1f v %.0f prof %.0f k %.4f st %.2f slip %.1f thr %.1f brk %.1f y %.1f" % [i, lat, r.track.o[i] + a.off, r.track.w[i], v.speed * 3.6, a.prof[i] * 3.6, r.track.k[i], v.in_steer, rad_to_deg(atan2(v.linear_velocity.dot(v.global_transform.basis.x), maxf(absf(v.speed), 1.0))), v.in_throttle, v.in_brake, lp.y])
	if t > 400.0: _out("TIMEOUT")
