class_name WorldMats
extends RefCounted
## Creates and caches every world material.
static var m := {}
static func sh(p: String, params := {}) -> ShaderMaterial:
	var x := ShaderMaterial.new(); x.shader = load("res://shaders/%s.gdshader" % p)
	for k in params: x.set_shader_parameter(k, params[k])
	return x
static func build() -> Dictionary:
	if not m.is_empty(): return m
	var noise: Texture2D = load("res://assets/tex/noise.png"); var gm: Texture2D = load("res://assets/tex/groundmap.png")
	var aa = load("res://world/arch_alb.res"); var an = load("res://world/arch_nrm.res"); var ao = load("res://world/arch_orm.res")
	var sc: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/arch_scales.json"))
	m.arch = sh("arch", {"alb": aa, "nrm": an, "orm": ao, "noise_tex": noise, "groundmap": gm, "scales": PackedFloat32Array(sc)})
	m.glass = sh("glass", {"rooms": load("res://world/rooms.res"), "groundmap": gm})
	m.road = sh("road", {"seal_tex": load("res://assets/tex/seal.png"), "alb": load("res://assets/tex/road_b.png"), "nrm": load("res://assets/tex/road_b_n.png"), "c1": load("res://assets/tex/road_c1.png"), "c2": load("res://assets/tex/road_c2.png"), "n1": load("res://assets/tex/road_c1_n.png"), "n2t": load("res://assets/tex/road_c2_n.png"), "noise_tex": noise, "groundmap": gm})
	m.decal = sh("decal", {"tex": load("res://assets/tex/decals.png"), "groundmap": gm}); m.decal.render_priority = 1
	m.sign = sh("sign", {"tex": load("res://assets/tex/signs.png")})
	m.fac = sh("facade", {"alb": load("res://world/fac_alb.res"), "nrm": load("res://world/fac_nrm.res"), "orm": load("res://world/fac_orm.res"), "emi": load("res://world/fac_emi.res")})
	m.terrain = sh("terrain", {"alb": aa, "nrm": an, "noise_tex": noise, "groundmap": gm, "cliff": load("res://assets/tex/cliff.png"), "cliff_n": load("res://assets/tex/cliff_d.png")})
	m.water = sh("water", {"wave_tex": load("res://assets/tex/water_n.png")})
	m.rail = sh("rail")
	var s := StandardMaterial3D.new(); s.cull_mode = BaseMaterial3D.CULL_DISABLED; m.shadow = s
	return m
static func apply_city(root: Node3D) -> void:
	build()
	var map := {"arch0": "arch", "arch1": "arch", "glass0": "glass", "glass1": "glass", "rail": "rail", "sign": "sign", "fac": "fac", "road": "road", "decal": "decal", "terrain": "terrain", "shadow": "shadow"}
	for g in root.get_children():
		if not map.has(String(g.name)): continue
		var k := String(g.name)
		for c: MeshInstance3D in g.get_children():
			c.material_override = m[map[k]]
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if k == "shadow" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
