class_name Garlands
extends MeshInstance3D
## Strings of bulbs between the old houses.
func setup() -> void:
	var L: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/garlands.json")); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_custom_format(0, SurfaceTool.CUSTOM_RG_FLOAT)
	var oc := [Vector3.RIGHT, Vector3.UP, Vector3.BACK, Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD]; var tri := [[0, 1, 2], [2, 1, 3], [3, 1, 5], [5, 1, 0], [2, 4, 0], [3, 4, 2], [5, 4, 3], [0, 4, 5]]
	for i in L.size():
		var e: Array = L[i]; var a := Vector3(e[0], e[1], e[2]); var b := Vector3(e[3], e[4], e[5]); var sag: float = e[6]; var ph := fmod(i * 0.618, 1.0); var sd := (b - a).cross(Vector3.UP).normalized(); st.set_custom(0, Color(sd.x, sd.z, 0, 0))
		var n := 18
		for k in n:
			var u0 := float(k) / n; var u1 := float(k + 1) / n; var p0 := _at(a, b, sag, u0); var p1 := _at(a, b, sag, u1)
			for o in [Vector3.UP, sd]: for q in [[p0, u0, -1], [p0, u0, 1], [p1, u1, 1], [p0, u0, -1], [p1, u1, 1], [p1, u1, -1]]: st.set_normal(o * q[2]); st.set_uv(Vector2(q[1], ph)); st.set_uv2(Vector2(0, sag)); st.add_vertex(q[0])
		var m := int(a.distance_to(b) / 0.72)
		for k in range(1, m):
			var u := float(k) / m; var p := _at(a, b, sag, u) + Vector3.DOWN * 0.07
			for t in tri: for v in t: st.set_normal(oc[v]); st.set_uv(Vector2(u, ph)); st.set_uv2(Vector2(1, sag)); st.add_vertex(p)
	mesh = st.commit(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/garland.gdshader"); material_override = sm; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; name = "garlands"
static func _at(a: Vector3, b: Vector3, s: float, u: float) -> Vector3: return a.lerp(b, u) + Vector3.DOWN * 4.0 * s * u * (1.0 - u)
