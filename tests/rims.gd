extends SceneTree
func _init():
	for id in ["kestrel", "vulcan", "sovereign", "gaplan", "toygar", "alabay", "meltem", "nocturne", "jeren", "falcone", "vesper", "basilisk", "solaris", "akhal", "samum", "yildirim"]:
		var v := CarVisual.new(); root.add_child(v); v.setup(id, {}); var s := ""
		for k in [["spokes", v.spokes], ["blurs", v.blurs], ["barrels", v.barrels]]:
			var n := 0; var al := 0.0; var bb := AABB()
			if k[1].size():
				var m: Mesh = k[1][0].mesh
				for q in m.get_surface_count():
					var a := m.surface_get_arrays(q); n += a[0].size(); bb = m.get_aabb()
					if k[0] == "blurs" and a[Mesh.ARRAY_COLOR]: for c in a[Mesh.ARRAY_COLOR]: al += c.a
			s += "%s %d (%d verts, a %.2f, r %.2f x %.2f..%.2f) | " % [k[0], k[1].size(), n, al / maxi(n, 1), bb.size.y * 0.5, bb.position.x, bb.end.x]
		print(id, " ", s, " wheel r ", v.meta.rf)
	quit()
