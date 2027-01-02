class_name Tracks
extends SubViewport
## Ruts in snow, sand and mud. A picture of the ground round the player, always as large as its window, wraps at its edges and keeps what was pressed;
## what leaves the window is remembered as a list and drawn again when somebody comes back.
const CELL := 16.0
class Pen:
	extends Node2D
	var t: Tracks
	func _draw() -> void: t.paint(self)
var size_m := 128.0; var px := 2048; var pen: Pen; var store := {}; var last := {}; var fresh: Array = []; var wipe: Array = []; var inside := {}; var mid := Vector2(1e9, 0); var on := false; var tread: Texture2D; var total := 0; var born := false
func setup(d: int) -> Tracks:
	px = [1024, 2048, 2048, 4096][d]; size_m = [96.0, 112.0, 128.0, 128.0][d]; size = Vector2i(px, px); disable_3d = true; transparent_bg = false; render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER; render_target_update_mode = SubViewport.UPDATE_ONCE; pen = Pen.new(); pen.t = self; pen.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED; add_child(pen); tread = load("res://assets/tex/tread.png") if ResourceLoader.exists("res://assets/tex/tread.png") else null
	var R := RenderingServer; R.global_shader_parameter_set("track_tex", get_texture().get_rid()); on = true; return self
func _exit_tree() -> void: RenderingServer.global_shader_parameter_set("track_p", Vector4(0, 0, 128, 0))
## w: width of the tyre, k: how deep (0..1)
func mark(key: int, p: Vector3, w: float, k: float) -> void:
	var q := Vector2(p.x, p.z)
	if k < 0.03 or not last.has(key): last[key] = q; return
	var a: Vector2 = last[key]; var l := a.distance_to(q)
	if l > 9.0: last[key] = q; return
	if l < 0.35: return
	last[key] = q; var s := PackedFloat32Array([a.x, a.y, q.x, q.y, w, k]); var c := Vector2i(floori((a.x + q.x) * 0.5 / CELL), floori((a.y + q.y) * 0.5 / CELL)); var L: Array = store.get_or_add(c, []); L.append(s); total += 1; if L.size() > 700: L.remove_at(0)
	fresh.append(s)
func lift(key: int) -> void: last.erase(key)
func follow(p: Vector3) -> void:
	var m := Vector2(p.x, p.z); var h := size_m * 0.5; var n := int(size_m / CELL)
	if absf(m.x - mid.x) > 4.0 or absf(m.y - mid.y) > 4.0:
		mid = m; var now := {}; var lo := Vector2i(floori((m.x - h) / CELL) + 1, floori((m.y - h) / CELL) + 1)
		for z in n - 1: for x in n - 1: var c := lo + Vector2i(x, z); now[c] = true; if not inside.has(c): wipe.append(c)
		inside = now; RenderingServer.global_shader_parameter_set("track_p", Vector4(m.x, m.y, size_m, 1.0))
	if not fresh.is_empty() or not wipe.is_empty(): pen.queue_redraw(); render_target_update_mode = SubViewport.UPDATE_ONCE
func paint(c: Node2D) -> void:
	var k := px / size_m; var did := wipe.slice(0, 14); wipe = wipe.slice(14)
	if not born: born = true; c.draw_rect(Rect2(0, 0, px, px), Color(0, 0, 0, 1))
	for w: Vector2i in did: var o := Vector2(fposmod(w.x * CELL, size_m), fposmod(w.y * CELL, size_m)) * k; c.draw_rect(Rect2(o, Vector2.ONE * CELL * k), Color(0, 0, 0, 1))
	for w: Vector2i in did: for s in store.get(w, []): _seg(c, s, k)
	for s in fresh: _seg(c, s, k)
	fresh.clear()      # what is left to wipe comes with the next frame: two drawings in one frame would lose the first
func _seg(c: Node2D, s: PackedFloat32Array, k: float) -> void:
	var a := Vector2(s[0], s[1]); var b := Vector2(s[2], s[3]); var o := Vector2(floorf(a.x / size_m), floorf(a.y / size_m)) * size_m; a -= o; b -= o; var d := b - a; var l := d.length(); var w: float = s[4]; var e: float = s[5]
	for ox in ([0.0, -size_m] if maxf(a.x, b.x) > size_m - w - 0.2 else ([0.0, size_m] if minf(a.x, b.x) < w + 0.2 else [0.0])):
		for oy in ([0.0, -size_m] if maxf(a.y, b.y) > size_m - w - 0.2 else ([0.0, size_m] if minf(a.y, b.y) < w + 0.2 else [0.0])):
			c.draw_set_transform((a + Vector2(ox, oy)) * k, d.angle(), Vector2.ONE); var r := Rect2(-0.03 * k, -w * 0.5 * k, (l + 0.06) * k, w * k); var col := Color(1, 1, 1, clampf(0.35 + e * 0.65, 0.0, 1.0)) * Color(e, e, e, 1.0)
			if tread: var ph := fposmod(s[0] * 3.1 + s[1] * 1.7, 1.0); c.draw_texture_rect_region(tread, r, Rect2(ph * 128.0, 0, (l + 0.06) / 0.30 * 128.0, 128), col)
			else: c.draw_rect(r, col)
	c.draw_set_transform(Vector2.ZERO)
func clear_all() -> void: born = false; store.clear(); last.clear(); fresh.clear(); inside.clear(); wipe.clear(); mid = Vector2(1e9, 0); render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER; render_target_update_mode = SubViewport.UPDATE_ONCE
