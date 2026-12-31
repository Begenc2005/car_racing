extends RefCounted
## Real engine recordings, cut into loops of constant rpm that all start at the same crank angle. A thread of its own
## mixes the two loops around the present rpm (throttle open / closed) in short blocks, so revs glide without steps at any frame rate.
const BLK := 256
var gen := AudioStreamGenerator.new(); var pb: AudioStreamGeneratorPlayback; var sr := 44100.0; var thr: Thread; var alive := false; var total := 0; var fill := 2048
# set by the game thread
var t_rpm := 900.0; var t_load := 0.0; var t_vol := 1.0; var t_cut := 0.0; var t_pitch := 1.0
# state of the mixer thread
var rp := 900.0; var ld := 0.0; var vol := 0.0; var cut := 0.0; var pit := 1.0; var ph := 0.0; var L: Array = []; var AX := {}; var ov := Vector2.ZERO;   # ov: how much of the rough overrun layer, and the rpm it was taken at
var _x0 := 0; var rec: PackedVector2Array = PackedVector2Array(); var dorec := false
static var TB: Dictionary = {}
static func table() -> Dictionary:
	if TB.is_empty(): TB = JSON.parse_string(FileAccess.get_file_as_string("res://data/engines.json"))
	return TB
## the engine that really exists in this build: the professional recordings are not part of the public source code
static func pick(id: String) -> String:
	var e: Dictionary = table().get(id, {}); if not e.is_empty() and ResourceLoader.exists("res://assets/audio/" + e.dir + "/%s_on_0.wav" % id): return id
	return {"i4t": "i4", "i6t": "v6t", "v8m": "v8", "v12l": "v12", "v10n": "v10", "v10c": "v10", "v8tt": "v6t", "v12n": "v12", "v8f": "v8t", "evm": "ev"}.get(id, "v8")
static func stream(e: Dictionary, id: String, kk: String, i: int) -> AudioStreamWAV:
	var s: AudioStreamWAV = load("res://assets/audio/" + e.dir + "/%s_%s_%d.wav" % [id, kk, i]); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(e[kk].n[i]); return s
func setup(id_: String, rs := 1.0, off_gain := 1.0) -> AudioStreamGenerator:
	var id := pick(id_); var e: Dictionary = table()[id]; sr = AudioServer.get_mix_rate(); gen.mix_rate = sr; gen.buffer_length = 0.12
	for kk in ["on", "off"]:
		var q: Dictionary = e[kk]; var y := {"r": PackedFloat64Array(), "lg": PackedFloat64Array(), "g": PackedFloat64Array(), "cyc": PackedFloat64Array(), "len": PackedFloat64Array(), "p": [], "on": [], "cur": PackedFloat64Array(), "n": q.rpm.size()}
		for i in q.rpm.size():
			var s := stream(e, id, kk, i); var r: float = q.rpm[i] * rs; y.r.append(r); y.lg.append(log(r)); y.g.append(db_to_linear(clampf(float(q.db[i]) * 0.42, -11.0, 3.0)) * (off_gain if kk == "off" else 1.0)); y.cyc.append(float(q.cyc[i])); y.len.append(float(q.n[i]) / s.mix_rate); y.p.append(s.instantiate_playback()); y.on.append(false); y.cur.append(0.0)
		L.append(y)
	return gen
## an extra loop with its own pitch and volume (turbo, gear whine ...)
func aux(k: String, s: AudioStreamWAV) -> void: s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate + 0.5); AX[k] = {"p": s.instantiate_playback(), "v": 0.0, "f": 1.0, "cv": 0.0, "cf": 1.0, "on": false}
func start(p: AudioStreamGeneratorPlayback) -> void: pb = p; total = pb.get_frames_available(); alive = true; rp = t_rpm; thr = Thread.new(); thr.start(_run, Thread.PRIORITY_HIGH)
func stop() -> void:
	alive = false
	if thr and thr.is_started(): thr.wait_to_finish()
	thr = null; L.clear(); AX.clear(); pb = null
func _run() -> void:
	while alive:
		var free := pb.get_frames_available()
		if free < BLK or total - free > fill: OS.delay_usec(1500); continue
		var o := _block(); pb.push_buffer(o)
		if dorec: rec.append_array(o)
func _add(o: PackedVector2Array, b: PackedVector2Array, g0: float, g1: float) -> void:
	if b.size() < BLK: return
	var g := g0; var dg := (g1 - g0) / BLK
	for i in BLK: o[i] += b[i] * g; g += dg
func _block() -> PackedVector2Array:
	var dt := BLK / sr; var o := PackedVector2Array(); o.resize(BLK); rp += (t_rpm - rp) * (1.0 - exp(-dt * 42.0)); ld += (t_load - ld) * (1.0 - exp(-dt * (60.0 if t_load > ld else 34.0))); cut += (t_cut - cut) * (1.0 - exp(-dt * 150.0)); vol += (t_vol - vol) * (1.0 - exp(-dt * 18.0)); pit += (t_pitch - pit) * (1.0 - exp(-dt * 12.0))
	var r := maxf(rp, 60.0); var lr := log(r); var a := vol * (1.0 - 0.82 * cut)
	var gs := 0.0
	for k in 2:
		var y: Dictionary = L[k]; var n: int = y.n; var w := pow(clampf(ld, 0.0, 1.0), 0.62) if k == 0 else pow(clampf(1.0 - ld, 0.0, 1.0), 0.62) * (1.0 - 0.3 * cut); var lg: PackedFloat64Array = y.lg; var i0 := 0; var f := 0.0
		if lr >= lg[n - 1]: i0 = n - 1
		elif lr > lg[0]:
			i0 = lg.bsearch(lr) - 1; f = (lr - lg[i0]) / (lg[i0 + 1] - lg[i0])
		for i in range(maxi(0, i0 - 2), mini(n, i0 + 4)):
			var g := 0.0
			if i == i0: g = pow(1.0 - f, 0.8)
			elif i == i0 + 1: g = pow(f, 0.8)
			g *= w * a * y.g[i]; var c: float = y.cur[i]
			if k == 1: gs += g
			if g < 0.0004 and c < 0.0004:
				if y.on[i]: y.p[i].stop(); y.on[i] = false; y.cur[i] = 0.0
				continue
			if not y.on[i]: y.p[i].start(fposmod(ph, y.cyc[i]) / y.cyc[i] * y.len[i]); y.on[i] = true; c = 0.0
			_add(o, y.p[i].mix_audio(r / y.r[i] * pit, BLK), c, g); y.cur[i] = g
		for i in n: if y.on[i] and (i < i0 - 2 or i > i0 + 3): y.p[i].stop(); y.on[i] = false; y.cur[i] = 0.0
	ph += r / 120.0 * dt * pit
	if ov.x > 0.0 and AX.has("ovr"): AX.ovr.v = gs * ov.x; AX.ovr.f = clampf(r / ov.y, 0.45, 1.9)      # no two cycles of a closed throttle burn alike
	for k in AX:
		var x: Dictionary = AX[k]; x.cf += (x.f - x.cf) * (1.0 - exp(-dt * 30.0)); var v: float = x.cv + (x.v - x.cv) * (1.0 - exp(-dt * 26.0))
		if v < 0.0006 and x.v < 0.0006:
			if x.on: x.p.stop(); x.on = false; x.cv = 0.0
		else:
			if not x.on: x.p.start(randf() * 0.3); x.on = true
			_add(o, x.p.mix_audio(clampf(x.cf * pit, 0.05, 6.0), BLK), x.cv, v); x.cv = v
	return o
