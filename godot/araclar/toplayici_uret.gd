# Top toplayıcı figürlerini (3 poz: bekler / topu tutar / başının üstünden atar) oyuncu modelinden pişirir → assets/toplayici/p{0,1,2}.res
# çalıştır: godot --headless --path . -s araclar/toplayici_uret.gd
extends SceneTree
const S := preload("res://scripts/stadyum.gd")
func _initialize():
	DirAccess.make_dir_recursive_absolute("res://assets/toplayici")
	_uret.call_deferred()
func _uret():
	for poz in 3:
		var m: Node3D = load("res://assets/oyuncu.glb").instantiate(); root.add_child(m)
		for b in m.find_children("*", "BoneAttachment3D", true, false): b.free()
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false); ap.play("Atak_Bekleme"); ap.seek(0.0, true); ap.stop(true)
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		for k in ["Left", "Right"]:
			var y := 1.0 if k == "Left" else -1.0
			match poz:
				1: S._kemik_don(sk, k + "Arm", Vector3.RIGHT, -0.6); S._kemik_don(sk, k + "ForeArm", Vector3.RIGHT, -0.9); S._kemik_don(sk, k + "ForeArm", Vector3.UP, -0.45 * y)
				2: S._kemik_don(sk, k + "Arm", Vector3.RIGHT, -2.7); S._kemik_don(sk, k + "ForeArm", Vector3.RIGHT, -0.2)
		await process_frame
		var im := ImporterMesh.new(); var say := 0
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			if not mi.visible or mi.mesh == null or String(mi.name) in ["Goz", "SacTel"]: continue
			var bm: ArrayMesh = mi.mesh
			var don: Transform3D = m.global_transform.affine_inverse() * mi.global_transform
			for s in bm.get_surface_count():
				var A := bm.surface_get_arrays(s); var V: PackedVector3Array = A[0]; var N: PackedVector3Array = A[1]
				if mi.skin != null:
					var B := []; for bi in mi.skin.get_bind_count():
						var kb: int = mi.skin.get_bind_bone(bi); if kb < 0: kb = sk.find_bone(mi.skin.get_bind_name(bi))
						B.append(m.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(kb) * mi.skin.get_bind_pose(bi))
					var bo = A[Mesh.ARRAY_BONES]; var we = A[Mesh.ARRAY_WEIGHTS]; var nk: int = bo.size() / V.size()
					for v in V.size():
						var pv := Vector3.ZERO; var nv := Vector3.ZERO
						for q in nk:
							var ww: float = we[v * nk + q]
							if ww > 0.0: var tb: Transform3D = B[bo[v * nk + q]]; pv += tb * V[v] * ww; nv += tb.basis * N[v] * ww
						V[v] = pv; N[v] = nv.normalized()
				else:
					for v in V.size(): V[v] = don * V[v]; N[v] = (don.basis * N[v]).normalized()
				A[0] = V; A[1] = N
				A[Mesh.ARRAY_BONES] = null; A[Mesh.ARRAY_WEIGHTS] = null; A[Mesh.ARRAY_TANGENT] = null
				var ad := String(mi.name); var mat: Material = mi.get_active_material(s); var y := StandardMaterial3D.new(); y.roughness = 0.9
				if ad == "Forma": y.albedo_color = Color("#f28c28")
				elif ad in ["Sort", "Tozluk"]: y.albedo_color = Color("#1d2733")
				elif mat is BaseMaterial3D: y.albedo_color = mat.albedo_color; y.albedo_texture = mat.albedo_texture
				im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, y, ad); say += A[Mesh.ARRAY_INDEX].size() / 3 if A[Mesh.ARRAY_INDEX] else A[Mesh.ARRAY_VERTEX].size() / 3
				print(poz, " ", ad, " ", mat.resource_name if mat else "-", " ", y.albedo_color)
		im.generate_lods(60.0, 25.0, [])
		var c := ArrayMesh.new(); say = 0
		for s in im.get_surface_count():   # en sade düzeylerden biri taban olur (kişi başı ~2-3 bin üçgen); kullanılmayan köşeler atılır
			var A := im.get_surface_arrays(s); var ix: PackedInt32Array = A[Mesh.ARRAY_INDEX]
			for l in im.get_surface_lod_count(s): var L := im.get_surface_lod_indices(s, l); if L.size() >= 3 * 220: ix = L
			A[Mesh.ARRAY_INDEX] = ix; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
			var st := SurfaceTool.new(); st.create_from(am, 0); st.deindex(); st.index(); st.commit(c); c.surface_set_material(s, im.get_surface_material(s)); say += ix.size() / 3
		print("poz %d üçgen %d kutu %s lod %d" % [poz, say, c.get_aabb(), im.get_surface_lod_count(0)])
		ResourceSaver.save(c, "res://assets/toplayici/p%d.res" % poz, ResourceSaver.FLAG_COMPRESS)
		m.free()
	quit()
