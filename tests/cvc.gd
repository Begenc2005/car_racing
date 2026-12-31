extends Node3D
## car into car: how high do they go, does anybody stand on his tail or climb on the other one?
var L := []; var i := 0; var a: Vehicle; var b: Vehicle; var t := 0.0; var mx := [0.0, 0.0]; var up := [1.0, 1.0]; var ny := 0.0; var on := 0.0
func _ready():
	var s := StaticBody3D.new(); s.set_meta("surface", "road"); var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(4000, 2, 4000); c.shape = bs; s.add_child(c); add_child(s); s.position.y = -1.0
	for w in [true, false]:
		for p in [["yildirim", "sovereign"], ["kestrel", "gaplan"], ["falcone", "yildirim"], ["gaplan", "falcone"], ["samum", "sovereign"]]:
			for q in [[260.0, 200.0, 0.0, 0.0], [260.0, 200.0, 0.9, 0.0], [150.0, 0.0, 0.3, 0.0], [160.0, 90.0, 0.6, PI], [140.0, 60.0, 0.0, 1.57], [250.0, 235.0, 0.9, 0.10]]: L.append([p[0], p[1], q, w])
	_next()
func _next():
	if a: var e: Array = L[i - 1]; print("%-9s > %-9s %3d>%3d off %.1f ang %.2f %s | top %.2f %.2f up %.2f %.2f nose %.2f on top %.1fs" % [e[0], e[1], e[2][0], e[2][1], e[2][2], e[2][3], "wreck" if e[3] else "plain", mx[0], mx[1], up[0], up[1], ny, on]); a.queue_free(); b.queue_free()
	if i >= L.size(): OS.kill(OS.get_process_id()); return
	var e: Array = L[i]; i += 1; var q: Array = e[2]; t = 0.0; mx = [0.0, 0.0]; up = [1.0, 1.0]; ny = 0.0; on = 0.0
	a = Vehicle.new(); add_child(a); a.setup(e[0]); a.place(Transform3D(Basis(), Vector3(0, 0.02, 12.0)), q[0] / 3.6); b = Vehicle.new(); add_child(b); b.setup(e[1]); b.place(Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[2], 0.02, 0.0)), q[1] / 3.6)
	if q[3] > 1.0 and q[3] < 2.0: b.global_position.x = q[1] / 3.6 * 0.30
	if e[3]:
		var A := a; var B := b
		a.hit.connect(func(s, _p, o): if o == B and B.wreck_t <= 0.0 and s > 5.0: var sd := (B.global_position - A.global_position).normalized(); sd.y = 0.0; B.wreck((sd * 4.2 + A.linear_velocity * 0.10 * Vector3(1, 0, 1)) * B.mass))
func _physics_process(dt):
	if a == null: return
	t += dt; a.in_throttle = 1.0; a.in_nitro = false; b.in_throttle = 0.6
	for k in 2: var v: Vehicle = [a, b][k]; mx[k] = maxf(mx[k], v.global_position.y); up[k] = minf(up[k], v.global_basis.y.y); ny = maxf(ny, -v.global_basis.z.y)
	if absf(a.global_position.y - b.global_position.y) > 0.45 and a.global_position.distance_to(b.global_position) < 3.2: on += dt
	if t > 4.5: _next()
