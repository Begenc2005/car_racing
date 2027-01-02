class_name Tumble
extends Node3D
## Tumbleweeds: dry bushes the wind rolls over the canyon floor and across the road; a car sends them flying.
var land: Land; var W: Array = []; var rng := RandomNumberGenerator.new(); var t := 0.0; const N := 7
func setup(l: Land) -> void:
	land = l; rng.seed = 41; var m: ShaderMaterial = l.flora.scan.duplicate(); m.set_shader_parameter("straw", 1.0)
	for i in N:
		var me: Mesh = load(Land.at(["wildrooibosbusha", "wildrooibosbushb"][i & 1] + "_0.res")); var bb := me.get_aabb(); var s := rng.randf_range(0.85, 1.25) * 0.52 / maxf(maxf(bb.size.x, bb.size.z), bb.size.y); var o := Node3D.new(); add_child(o); o.visible = false
		for k in 2: var mi := MeshInstance3D.new(); mi.mesh = me; mi.material_override = m; var b := Basis(Vector3.RIGHT, PI * k).scaled(Vector3.ONE * s * 2.0); mi.transform = Transform3D(b, -(b * (bb.position + bb.size * Vector3(0.5, 0.35, 0.5)))); o.add_child(mi)      # two bushes, one upside down, make the ball
		W.append({"n": o, "p": Vector3.ZERO, "v": Vector3.ZERO, "r": 0.42, "on": false, "w": rng.randf() * 6.0})
func wind() -> Vector3: var a := 0.7 + 0.5 * sin(t * 0.021); return Vector3(cos(a), 0, sin(a)) * (2.6 + 2.2 * sin(t * 0.23) + 1.4 * sin(t * 0.71))
func _physics_process(dt: float) -> void:
	if land == null or not land.ready_ok: return
	var fc: Node3D = land.follow if is_instance_valid(land.follow) else get_viewport().get_camera_3d(); if fc == null: return
	t += dt; var c := fc.global_position; var fv: Vector3 = fc.linear_velocity if fc is RigidBody3D else Vector3.ZERO; var w := wind(); var wet: bool = land.env.rain
	for q: Dictionary in W:
		var o: Node3D = q.n
		if not q.on:
			q.w -= dt; if q.w > 0.0 or wet: continue
			var up := w.normalized(); var ahead := fv.limit_length(40.0) * 2.4; var p := c + ahead - up * rng.randf_range(30.0, 55.0) + Vector3(-up.z, 0, up.x) * rng.randf_range(-45.0, 45.0); var h := land.height(p.x, p.z)
			if absf(h - c.y) > 7.0 or h < 1.5 or absf(p.x) > 4050.0 or absf(p.z) > 4050.0: q.w = 1.5; continue
			q.on = true; q.p = Vector3(p.x, h + q.r, p.z); q.v = w; o.visible = true; q.t = 0.0
		var v: Vector3 = q.v; var p0: Vector3 = q.p; var h0 := land.height(p0.x, p0.z); var e := 1.5; var g := Vector3(land.height(p0.x + e, p0.z) - land.height(p0.x - e, p0.z), 0, land.height(p0.x, p0.z + e) - land.height(p0.x, p0.z - e)) / (2.0 * e)
		var low: bool = p0.y <= h0 + q.r + 0.03; var d := Vector3(w.x - v.x, 0, w.z - v.z); v += d * (0.9 if low else 0.45) * dt; v.y -= 9.8 * 0.55 * dt
		if low: v.x -= g.x * 4.0 * dt; v.z -= g.z * 4.0 * dt
		p0 += v * dt; h0 = land.height(p0.x, p0.z)
		if p0.y < h0 + q.r: p0.y = h0 + q.r; var k := Vector2(v.x, v.z).length(); v.y = maxf(-v.y * 0.45, rng.randf_range(0.7, 2.3) * clampf(k / 4.0, 0.0, 1.2) if rng.randf() < 0.35 else 0.0) + g.dot(Vector3(v.x, 0, v.z)) * 0.5
		var f := p0 - c; if absf(f.y) < 2.0 and Vector2(f.x, f.z).length() < 2.1 and fv.length() > 2.0: v = fv * rng.randf_range(0.55, 0.9) + Vector3(f.x, 0, f.z).normalized() * 3.0 + Vector3.UP * rng.randf_range(2.5, 6.0); p0 += fv * dt * 2.0
		q.p = p0; q.v = v; q.t += dt; o.global_position = p0; var ax := Vector3(v.z, 0, -v.x); var s := ax.length(); if s > 0.05: o.global_basis = Basis(ax / s, s / q.r * dt) * o.global_basis.orthonormalized()
		if p0.distance_to(c) > 130.0 or q.t > 70.0 or (wet and p0.distance_to(c) > 50.0): q.on = false; o.visible = false; q.w = rng.randf_range(0.5, 7.0)
