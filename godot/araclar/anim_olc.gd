# Animasyonların "doğal hızını" ölçer: yere basan ayağın gövdeye göre geriye kayma hızı (m/s).
# Kullanım: godot --headless --path godot -s araclar/anim_olc.gd
extends SceneTree
func _init():
	process_frame.connect(_olc, CONNECT_ONE_SHOT)
	var o0: Node3D = load("res://assets/oyuncu.glb").instantiate()
	root.add_child.call_deferred(o0)
	set_meta("o", o0)

func _olc():
	await process_frame
	var o: Node3D = get_meta("o")
	if false: o = load("res://assets/oyuncu.glb").instantiate()
	var ap: AnimationPlayer = o.find_child("AnimationPlayer", true, false)
	var sk: Skeleton3D = o.find_child("Skeleton3D", true, false) if o.find_child("Skeleton3D", true, false) else o.find_children("*", "Skeleton3D", true, false)[0]
	var ayaklar := []
	for i in sk.get_bone_count():
		var ad := sk.get_bone_name(i)
		if ad.ends_with("Foot") or ad.ends_with("ToeBase"): ayaklar.append(i)
	print("kemikler: ", ayaklar.map(func(i): return sk.get_bone_name(i)))
	for ad in ap.get_animation_list():
		var a: Animation = ap.get_animation(ad)
		ap.play(ad); ap.pause()
		var N := 120
		var veri := {}
		for b in ayaklar: veri[b] = []
		for k in N + 1:
			var t := a.length * k / N
			ap.seek(t, true)
			sk.force_update_all_bone_transforms()
			for b in ayaklar:
				var g := sk.get_bone_global_pose(b).origin * sk.global_transform.basis.get_scale()
				veri[b].append(g)
		var dt := a.length / N
		var hizlar := []
		var ileri_eksen := Vector3(0, 0, 1)
		for b in ayaklar:
			var arr: Array = veri[b]
			var miny := 1e9
			for p in arr: miny = min(miny, p.y)
			for k in N:
				var p0: Vector3 = arr[k]; var p1: Vector3 = arr[k + 1]
				if p0.y < miny + 0.035 and p1.y < miny + 0.035:
					hizlar.append(-(p1 - p0).dot(ileri_eksen) / dt)
		hizlar.sort()
		var med = hizlar[hizlar.size() / 2] if hizlar.size() > 0 else 0.0
		var zs: Array = veri[ayaklar[0]].map(func(p): return p.z)
		var ys: Array = veri[ayaklar[0]].map(func(p): return p.y)
		print("%-26s sure %.2f  dogal_hiz %.2f m/s  (temas %d)  sol ayak z %.2f..%.2f  y %.2f..%.2f" % [ad, a.length, med, hizlar.size(), zs.min(), zs.max(), ys.min(), ys.max()])
	quit()
