# saha.html'den dışa aktarılan stat GLB'lerini tek ArrayMesh'e indirir. Yüzeyler: duz, isik(unlit), cam, tribun_*, led, pano, ekran, ekran_ust
extends SceneTree
func _init():
	for t in ["notr", "azatspor", "fehimspor", "mazlumsp", "naimspor"]:
		var d := GLTFDocument.new(); var st := GLTFState.new()
		if d.append_from_file("/tmp/eski/stad_%s.glb" % t, st) != OK: print("okunamadı ", t); continue
		var kok := d.generate_scene(st); get_root().add_child(kok)
		var G := {}
		for m in kok.find_children("*", "MeshInstance3D", true, false):
			var ad := String(m.name); var mesh: Mesh = m.mesh
			for s in mesh.get_surface_count():
				var mat: BaseMaterial3D = mesh.surface_get_material(s); var A := mesh.surface_get_arrays(s)
				var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var N = A[Mesh.ARRAY_NORMAL]; var U = A[Mesh.ARRAY_TEX_UV]; var I = A[Mesh.ARRAY_INDEX]; var VC = A[Mesh.ARRAY_COLOR]
				if I == null or I.size() == 0: I = PackedInt32Array(range(V.size()))
				var tex := mat.albedo_texture; var c: Color = mat.albedo_color; var ts := tex.get_size() if tex else Vector2.ZERO
				var k := "duz"; var ek := 0.0
				if ad.begins_with("tribun"): var p := ad.split("_"); k = "tribun_%s_%s" % [p[1], p[2]]
				elif ts == Vector2(2048, 128): k = "led"
				elif ts == Vector2(1024, 104): k = "pano"
				elif ts.x > 600 and ts.y > 300 or ts == Vector2(638, 318): k = "ekran"
				elif ts == Vector2(1024, 128): k = "ekranust"
				elif ts == Vector2(192, 120) or ts == Vector2(256, 168) or (ts == Vector2.ZERO and String(c.to_html(false)) == "d8d8d8"): continue   # bayraklar ayrı canlandırılır
				elif c.a < 0.99: k = "cam"
				elif mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED: k = "isik"
				if not G.has(k): G[k] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "u2": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array(), "say": 0}
				var g: Dictionary = G[k]; var b: int = g.v.size(); var X := Transform3D(); var pn = m
				while pn is Node3D: X = pn.transform * X; pn = pn.get_parent()
				var kul: bool = c.to_html(false) == "c8102e"
				for j in V.size():
					g.v.append(X * V[j]); g.n.append((X.basis * N[j]).normalized() if N != null else Vector3.UP); g.u.append(U[j] if U != null else Vector2.ZERO); g.u2.append(Vector2(g.say, 0))
					var vc: Color = c * (VC[j] if VC != null else Color.WHITE); vc.a = 0.5 if kul else (c.a if k == "cam" else 1.0); g.c.append(vc)
				for j in I: g.i.append(b + j)
				g.say += 1
		var am := ArrayMesh.new()
		for k in G:
			var g: Dictionary = G[k]; var a := []; a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = g.v; a[Mesh.ARRAY_NORMAL] = g.n; a[Mesh.ARRAY_INDEX] = g.i
			if k in ["duz", "isik", "cam"]: a[Mesh.ARRAY_COLOR] = g.c
			else: a[Mesh.ARRAY_TEX_UV] = g.u; a[Mesh.ARRAY_TEX_UV2] = g.u2
			var stl := SurfaceTool.new(); stl.create_from_arrays(a); stl.index(); stl.optimize_indices_for_cache(); stl.commit(am); am.surface_set_name(am.get_surface_count() - 1, k)
		ResourceSaver.save(am, "/home/claude/saha/godot/assets/stad/%s.res" % t, ResourceSaver.FLAG_COMPRESS)
		var oz := []; for i in am.get_surface_count(): oz.append("%s:%d" % [am.surface_get_name(i), am.surface_get_array_index_len(i) / 3])
		print(t, " ", am.get_aabb(), " ", oz)
	quit()
