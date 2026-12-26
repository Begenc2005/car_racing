extends Node3D
## the drift into the house front of the downtown start, tick by tick
var w: World; var r: Race; var t := 0.0; var on := false
func _ready():
	w = World.new(); add_child(w); await w.load_all(); var cam := ChaseCam.new(); add_child(cam); r = Race.new(); add_child(r); var e: Dictionary = Game.career[1]; var cfg := e.duplicate(); cfg.car = {"id": "kestrel", "up": [0, 0, 0, 0]}; cfg.intro = 0.1; r.setup(w, cfg, cam); on = true
	r.player.hit.connect(func(s, p, o): print("  hit %.1f at %s by %s" % [s, p - r.player.global_position, o]))
	r.player.wrecked.connect(func(): print("  WRECKED"))
func _physics_process(dt):
	if not on or r.player == null: return
	if not r.player.enabled: return
	t += dt; var v := r.player; v.in_throttle = 1.0; v.in_steer = 0.0; v.in_hand = false
	if t > float(OS.get_environment("T0")): v.in_steer = float(OS.get_environment("SD")); v.in_hand = true
	if t > 3.0 and int(t / dt) % 6 == 0: var b := v.global_transform.basis; print("%.2f pos %s v %d up %.2f y %.2f vy %.1f w %s wreck %.1f c %s" % [t, v.global_position.round(), int(v.speed * 3.6), b.y.y, v.global_position.y, v.linear_velocity.y, v.angular_velocity.snapped(Vector3.ONE * 0.1), v.wreck_t, v.contact])
	if t > 6.0: OS.kill(OS.get_process_id())
