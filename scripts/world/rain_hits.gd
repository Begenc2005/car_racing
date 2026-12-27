class_name RainHits
extends MeshInstance3D
## Drops bursting on the wet road around the camera (rain_hits.gdshader does all the moving).
func set_count(n: int) -> void:
	var V := PackedVector3Array(); var U := PackedVector2Array(); var T := PackedVector2Array(); var I := PackedInt32Array()
	for k in n:
		var o := V.size()
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: V.append(Vector3(c.x, c.y, 0)); U.append(c); T.append(Vector2(k + 1, 0))
		I.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_TEX_UV2] = T; A[Mesh.ARRAY_INDEX] = I; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); m.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5); mesh = m
func _init() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/rain_hits.gdshader"); m.render_priority = 3; material_override = m; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; visible = false; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
