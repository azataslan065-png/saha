# Yalnız test (--tribun-olc): yakın tribünün (z>34) yükseklik profili ve duran top / oyun kamerasının tribüne uzaklığı
extends Node
var ana
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 60: await get_tree().process_frame
	for tema in ["notr", "azatspor", "fehimspor", "mazlumsp", "naimspor"]:
		ana._stat_uygula(tema); for i in 5: await get_tree().process_frame
		var U := {}; var UX := {}
		for m in ana.stadyum.find_children("*", "MeshInstance3D", true, false) + ana.stadyum.find_children("*", "MultiMeshInstance3D", true, false):
			if not m.is_visible_in_tree(): continue
			var L := []
			if m is MeshInstance3D and m.mesh != null: L = [[m.mesh, m.global_transform]]
			elif m is MultiMeshInstance3D and m.multimesh != null and m.multimesh.mesh != null:
				for k in range(0, m.multimesh.instance_count, 7): L.append([m.multimesh.mesh, m.global_transform * m.multimesh.get_instance_transform(k)])
			for x in L:
				var F: PackedVector3Array = x[0].get_faces() if m is MeshInstance3D else PackedVector3Array([x[0].get_aabb().get_center(), x[0].get_aabb().end])
				for v in F:
					var p: Vector3 = x[1] * v
					if absf(p.x) > 50.0 and absf(p.z) < 34.0: var zx := int(absf(p.x) / 2.0) * 2; if p.y > UX.get(zx, -1.0): UX[zx] = snappedf(p.y, 0.1)
					if p.z > 34.0 and absf(p.x) < 60.0: var z := int(p.z / 2.0) * 2; if p.y > U.get(z, -1.0): U[z] = snappedf(p.y, 0.1)
		var KX := UX.keys(); KX.sort(); print("KALEARKA ", tema, " ", KX.slice(0, 14).map(func(k): return "%d:%.1f" % [k, UX[k]]))
		var K := U.keys(); K.sort(); print("TRIBUN ", tema, " ", K.map(func(k): return "%d:%.1f" % [k, U[k]]))
	get_tree().quit()
