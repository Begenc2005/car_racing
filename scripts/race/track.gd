class_name Track
extends RefCounted
## Closed circuit sampled every 3 m: centre line, half width, optimised racing line, curvature.
var id := ""; var n := 0; var length := 0.0; var step := 3.0
var c := PackedVector3Array(); var w := PackedFloat32Array(); var o := PackedFloat32Array(); var k := PackedFloat32Array()
var gr := PackedByteArray(); var dir := PackedVector3Array(); var line := PackedVector3Array(); var raw := {}
static var _all := {}
static func all() -> Dictionary:
	if _all.is_empty(): _all = JSON.parse_string(FileAccess.get_file_as_string("res://data/tracks.json"))
	return _all
static func make(tid: String) -> Track:
	var t := Track.new(); var d: Dictionary = all()[tid]; t.id = tid; t.raw = d; t.length = d.length
	var a: Array = d.c; t.n = a.size() / 3
	for i in t.n: t.c.append(Vector3(a[i * 3], a[i * 3 + 1], a[i * 3 + 2]))
	t.w = PackedFloat32Array(d.w); t.o = PackedFloat32Array(d.o); t.k = PackedFloat32Array(d.k); t.step = t.length / t.n
	for i in t.n:
		var v := (t.c[(i + 1) % t.n] - t.c[(i - 1 + t.n) % t.n]).normalized(); t.dir.append(v)
	if d.has("s"): for q in d.s: t.gr.append(int(q))
	for i in t.n: t.line.append(t.c[i] + t.left(i) * t.o[i])
	return t
func left(i: int) -> Vector3: var d := dir[i]; return Vector3(d.z, 0, -d.x).normalized()
func at(f: float, lat := 0.0) -> Vector3:
	var i := posmod(int(floor(f)), n); var j := (i + 1) % n; var u: float = f - floor(f); return c[i].lerp(c[j], u) + left(i).lerp(left(j), u) * lat
func line_at(f: float) -> Vector3:
	var i := posmod(int(floor(f)), n); return line[i].lerp(line[(i + 1) % n], f - floor(f))
func d_at(f: float) -> Vector3:
	var i := posmod(int(floor(f)), n); return dir[i].lerp(dir[(i + 1) % n], f - floor(f)).normalized()
func xf(f: float, lat := 0.0, up := 0.05) -> Transform3D:
	var p := at(f, lat); var d := d_at(f); return Transform3D(Basis.looking_at(d, Vector3.UP), p + Vector3.UP * up)
## nearest fractional index around a hint (global search when hint < 0)
func locate(p: Vector3, hint: float) -> float:
	var best := 1e18; var bi := 0
	if hint < 0.0:
		for i in n:
			var q := c[i].distance_squared_to(p)
			if q < best: best = q; bi = i
	else:
		var h := int(hint)
		for j in range(-10, 26):
			var i := posmod(h + j, n); var q := c[i].distance_squared_to(p)
			if q < best: best = q; bi = i
	var d := dir[bi]; var u := clampf((p - c[bi]).dot(d) / step, -1.0, 1.0); return fposmod(bi + u, float(n))
func lateral(p: Vector3, f: float) -> float:
	var i := posmod(int(floor(f)), n); return (p - at(f)).dot(left(i))
## loose: grip on gravel compared with asphalt
func speed_profile(alat: float, abrk: float, vmax: float, loose := 0.66) -> PackedFloat32Array:
	var v := PackedFloat32Array(); v.resize(n); var g := gr.size() == n
	for i in n: v[i] = minf(vmax, sqrt(alat * (loose if g and gr[i] == 1 else 1.0) / maxf(absf(k[i]), 1e-4)))
	for r in 2:
		for i in range(n - 1, -1, -1): v[i] = minf(v[i], sqrt(v[(i + 1) % n] * v[(i + 1) % n] + 2.0 * abrk * (loose if g and gr[i] == 1 else 1.0) * step))
	return v
