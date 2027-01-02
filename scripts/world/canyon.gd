class_name Canyon
extends Land
## Crimson Canyon: a real piece of desert, 8 x 8 km, measured by laser from the air, with its real roads, its river and a few things that are on no map.
const AIR_C := {"day": [0.000016, 0.0009, 2.3, 0.0, 0.50], "golden": [0.000045, 0.0010, 2.0, 0.00006, 0.36], "overcast": [0.00013, 0.0008, 1.3, 0.0001, 0.0], "dusk": [0.000055, 0.0012, 1.5, 0.00014, 0.0], "night": [0.00006, 0.0012, 0.7, 0.0001, 0.22]}
const GAIN_C := {"day": 1.20, "golden": 1.35, "overcast": 1.15, "dusk": 1.35, "night": 4.0}
const FOG_C := {"day": [0.0003, Color(1.0, 0.96, 0.92), 0.60, 0.9], "golden": [0.0008, Color(1.0, 0.92, 0.84), 0.74, 1.0], "overcast": [0.0014, Color(0.98, 0.96, 0.95), 0.3, 0.0], "dusk": [0.0011, Color(1.0, 0.90, 0.92), 0.66, 1.0], "night": [0.0018, Color(0.92, 0.94, 1.0), 0.45, 0.7]}
var skin: RockSkin; var litter: Litter; var smat: ShaderMaterial; var rock: ShaderMaterial; var timber: ShaderMaterial
func _init() -> void: pre = "canyon"; airp = AIR_C; lgain = GAIN_C; vfp = FOG_C
func _extra(g: Dictionary) -> void:
	tex.alb = ImageTexture.create_from_image(load(DIR + "alb.res")); g.alb = tex.alb
	var low := int(Game.g("detail")) == 0; g.xa = blk("x_a", low); g.xn = blk("x_n", low); g.carve = ImageTexture.create_from_image(load(DIR + "carve.res")) if ResourceLoader.exists(DIR + "carve.res") else null
func _far(m: ShaderMaterial) -> void: m.set_shader_parameter("pa", ImageTexture.create_from_image(load(DIR + "farp.res"))); m.set_shader_parameter("pb", ImageTexture.create_from_image(load(DIR + "widep.res")))
func _structures(g: Dictionary) -> void:
	smat = WorldMats.sh("canyon_skin", g); skin = RockSkin.new(); add_child(skin); skin.setup(self, smat); for k in ["portal", "portal_d", "portals"]: smat.set_shader_parameter(k, tmat.get_shader_parameter(k))
	skin.quality(int(Game.g("detail"))); litter = Litter.new(); add_child(litter); litter.setup(self, g); litter.quality(int(Game.g("detail")))
	var G := {"ga": g.ga, "gn": g.gn, "noise_tex": g.noise_tex, "alb": g.alb}; rock = WorldMats.sh("canyon_rock", G); G = G.duplicate(); G.kind = 1; timber = WorldMats.sh("canyon_rock", G)
	for q in [["rock", rock, 1500.0], ["wood", timber, 320.0]]: for m: MeshInstance3D in roads.get_node(q[0]).get_children(): m.material_override = q[1]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = q[2]; m.set_meta("vr", q[2])
## the river carries the desert away with it
func _water() -> void:
	super(); var m: ShaderMaterial = water.material_override; m.set_shader_parameter("calm", 0.34); m.set_shader_parameter("silt", 1.0); m.set_shader_parameter("mid", Color(0.118, 0.096, 0.050)); m.set_shader_parameter("deep", Color(0.070, 0.060, 0.031)); m.set_shader_parameter("sand", Color(0.26, 0.165, 0.10))
func _life() -> void: life.setup_canyon(self)
func set_gi(t: String) -> void: super(t); smat.set_shader_parameter("tod", {"golden": 1, "dusk": 2, "night": 3}.get(t, 0))
func _portals(c: Vector3) -> void:
	super(c)
	if smat: for k in ["portal", "portal_d", "portals"]: smat.set_shader_parameter(k, tmat.get_shader_parameter(k))
func _frame(dt: float) -> void:
	super(dt); var cam := get_viewport().get_camera_3d()
	if cam and ready_ok and not studio: skin.tick(cam.global_position); litter.tick(cam.global_position)
func _phys(dt: float) -> void:
	super(dt)
	if ready_ok: skin.solids(traffic.racers)
func apply_quality(s: Dictionary) -> void: 
	super(s)
	if litter: litter.quality(int(s.detail))
	if skin: skin.quality(int(s.detail)); tmat.set_shader_parameter("skin_r", skin.r if skin.cs.size() else 0.0)
