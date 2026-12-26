extends Node3D
## cars thrown against walls, corners and posts: how high and how far over do they go?
var v: Vehicle; var t := 0.0; var L := []; var i := 0; var mxh := 0.0; var up := 1.0; var v0 := 0.0; var mw := 0.0; var post := -1.0; var ids := ["kestrel", "falcone"]
func _box(s: Vector3, p: Vector3, layer: int, surf := "") -> void:
	var b := StaticBody3D.new(); b.collision_layer = layer; if surf != "": b.set_meta("surface", surf)
	var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = s; c.shape = bs; b.add_child(c); add_child(b); b.global_position = p
func _ready():
	_box(Vector3(4000, 2, 4000), Vector3(0, -1, 0), 1, "road"); _box(Vector3(400, 0.30, 60), Vector3(0, 0.0, -34), 1, "walk"); _box(Vector3(400, 30, 4), Vector3(0, 15, -9.0), 2)      # pavement edge at z=-4, wall face at z=-7
	_box(Vector3(6, 30, 4), Vector3(300, 15, -8.2), 2); _box(Vector3(0.3, 8, 0.3), Vector3(-300, 4, -20), 2)
	for id in ids: for sp in [60.0, 110.0, 180.0]: for an in [90.0, 60.0, 35.0, 15.0]: L.append([id, sp, an, "wall"])
	for id in ids: for sp in [60.0, 110.0]: for of in [-0.7, 0.0]: L.append([id, sp, of, "post"])
	for id in ids: for sp in [50.0, 60.0, 90.0]: L.append([id, sp, 0.0, "slide"])
	for id in ids: for sp in [80.0, 130.0]: for an in [90.0, 50.0]: L.append([id, sp, an, "wallw"])
	for id in ids: for sp in [9.0, 16.0, 24.0, 32.0]: L.append([id, sp, 0.0, "knock"])
	_next()
func _next():
	if v: print(L[i - 1], "  top %.2f m  least up %.2f  spin %.1f rad/s  speed %d -> %d" % [mxh, up, mw, int(v0), int(post)]); v.queue_free()
	if i >= L.size(): OS.kill(OS.get_process_id()); return
	var e: Array = L[i]; i += 1; v = Vehicle.new(); add_child(v); v.setup(e[0]); v.arcade = true;  var d := 12.0; v0 = e[1]; mxh = 0.0; up = 1.0; mw = 0.0; t = 0.0; post = -1.0
	if e[3] == "wallw":
		var vv := v
		v.hit.connect(func(sx, _p, _o):
			if sx > 19.0: vv.wreck())
	if String(e[3]).begins_with("wall"): var a := deg_to_rad(90.0 - e[2]); v.place(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * d, 0.02, -2.0 + cos(a) * d * 0.9)), e[1] / 3.6)
	elif e[3] == "post": v.place(Transform3D(Basis(), Vector3(-300 + e[2], 0.17, -6.0)), e[1] / 3.6)
	elif e[3] == "knock": v.place(Transform3D(Basis(), Vector3(0, 0.02, 60.0)), 45.0); hitat = 0.6
	else: v.place(Transform3D(Basis(Vector3.UP, 1.2), Vector3(0, 0.02, 4.0)), 0.0); v.linear_velocity = Vector3(-3, 0, -e[1] / 3.6)      # sideways over the kerb into the house
var hitat := -1.0
func _physics_process(dt):
	t += dt; if v == null: return
	if hitat > 0.0 and t > hitat: hitat = -1.0; var q: float = L[i - 1][1]; v._hs = q; v._hn = v.global_transform.basis.x; v._hp = v.to_global(Vector3(-0.95, 0.5, 1.3)); v.wreck((v.global_transform.basis.x * 6.0 - v.global_transform.basis.z * 5.0) * v.mass)
	mxh = maxf(mxh, v.global_position.y); up = minf(up, v.global_transform.basis.y.y); mw = maxf(mw, Vector2(v.angular_velocity.x, v.angular_velocity.z).length()); if t > 1.6 and post < 0.0: post = v.linear_velocity.length() * 3.6
	if t > 4.0: _next()
