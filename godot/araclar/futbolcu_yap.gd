# Model Üretme futbolcularını (ortak-oyun wip/futbol, futbolcu0-7.glb + hareket.glb) SAHA iskelet adlarına ve hareketlerine çevirir.
# Çalıştırma: xvfb-run godot --path . --rendering-method gl_compatibility -s araclar/futbolcu_yap.gd -- /klasor   → assets/futbolcu/f0..7.scn, hareket.res
extends SceneTree
const AD := {"pelvis": "Hips", "spine_01": "Spine", "spine_02": "Spine1", "spine_03": "Spine2", "neck_01": "Neck", "head": "Head",
	"clavicle_l": "LeftShoulder", "upperarm_l": "LeftArm", "lowerarm_l": "LeftForeArm", "hand_l": "LeftHand", "thigh_l": "LeftUpLeg", "calf_l": "LeftLeg", "foot_l": "LeftFoot", "ball_l": "LeftToeBase",
	"clavicle_r": "RightShoulder", "upperarm_r": "RightArm", "lowerarm_r": "RightForeArm", "hand_r": "RightHand", "thigh_r": "RightUpLeg", "calf_r": "RightLeg", "foot_r": "RightFoot", "ball_r": "RightToeBase"}
const COCUK := {"LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "RightArm": "RightForeArm", "RightForeArm": "RightHand", "LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "RightUpLeg": "RightLeg", "RightLeg": "RightFoot"}
const EK := {"walk": "Yuruyus", "jog": "Kosu_Hafif", "kos": "Kosu_Hizli", "depar": "Depar", "geri": "Geri", "yan_sol": "Yan_Sol", "yan_sag": "Yan_Sag", "sevinc1": "Sevinc_1", "sevinc2": "Sevinc_2", "sevinc3": "Sevinc_3",
	"itiraz": "Itiraz", "alkis": "Alkis", "yorgun": "Yorgun", "sut": "Sut_Yeni", "pas": "Plase_Yeni", "orta": "Uzun_Top", "kalk": "Kalkis", "bekle": "Bekleme_Yeni"}
const DONEN := ["Atak_Bekleme", "Kosu", "Kosu_Geri", "Top_Surme", "Kaleci_Bekleme", "Yuruyus", "Kosu_Hafif", "Kosu_Hizli", "Depar", "Geri", "Yan_Sol", "Yan_Sag", "Alkis", "Yorgun", "Bekleme_Yeni"]
var K := ""

func _glb(y: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(y, s); return d.generate_scene(s)
func _iskelet(n: Node) -> Skeleton3D: return n.find_children("*", "Skeleton3D", true, false)[0]
func _bag(sk: Skeleton3D, meshler: Array) -> Dictionary:   # deri bağlama duruşu: kemik adı → küresel dönüşüm
	var o := {}
	for mi in meshler:
		var s: Skin = mi.skin
		for i in s.get_bind_count():
			var a := String(s.get_bind_name(i)); if a == "": a = sk.get_bone_name(s.get_bind_bone(i))
			o[a] = s.get_bind_pose(i).affine_inverse()
	for i in sk.get_bone_count():
		var a := sk.get_bone_name(i); if o.has(a): continue
		var u := sk.get_bone_parent(i); o[a] = (o[sk.get_bone_name(u)] * sk.get_bone_rest(i)) if u >= 0 and o.has(sk.get_bone_name(u)) else sk.get_bone_global_rest(i)
	return o

func _initialize(): _yap()
func _yap():
	await process_frame
	K = OS.get_cmdline_user_args()[0]
	var saha: Node3D = load("res://assets/oyuncu.glb").instantiate(); root.add_child(saha); var ssk := _iskelet(saha)
	var smesh := saha.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.skin != null); var sbag := _bag(ssk, smesh)
	var kr: MeshInstance3D = saha.find_child("Krampon", true, false)
	var lib: AnimationLibrary
	for m in 8:
		var g := _glb(K + "/futbolcu%d.glb" % m); root.add_child(g); var sk := _iskelet(g)
		var L := g.find_children("*", "MeshInstance3D", true, false); var bag := _bag(sk, L.filter(func(x): return x.skin != null))
		var kok := Node3D.new(); kok.name = "Futbolcu"
		var ysk := Skeleton3D.new(); ysk.name = "Skeleton3D"; kok.add_child(ysk); ysk.owner = kok
		# Hips kök kemik olur ("Armature", "root" kimlik dönüşümü); yüz kemikleri de kalır (deri ağırlıkları)
		var es := {}
		for i in sk.get_bone_count():
			var a := sk.get_bone_name(i); if a in ["Armature", "root"]: continue
			var y: String = AD.get(a, a); es[a] = ysk.add_bone(y); var u := sk.get_bone_parent(i); var ua := sk.get_bone_name(u)
			if es.has(ua): ysk.set_bone_parent(es[a], es[ua])
			var r: Transform3D = (bag[ua].affine_inverse() * bag[a]) if es.has(ua) else bag[a]
			ysk.set_bone_rest(es[a], r); ysk.set_bone_pose(es[a], r)
		var ybag := {}; for a in es: ybag[AD.get(a, a)] = bag[a]
		var skin := Skin.new(); var sira := {}
		for a in es: sira[AD.get(a, a)] = skin.get_bind_count(); skin.add_named_bind(AD.get(a, a), bag[a].affine_inverse())
		for mi: MeshInstance3D in L:
			var ad := {"ten": "Ten", "forma": "Forma", "goz": "Goz", "sac": "Sac"}[mi.mesh.surface_get_material(0).resource_name.to_lower()] as String
			var A := mi.mesh.surface_get_arrays(0); _kemik_cevir(A, mi.skin, sk, sira)
			if ad == "Forma": A = _forma(A)
			if ad == "Ten": _ekle(kok, ysk, skin, "Eldiven", _eldiven(A, sira), m)
			_ekle(kok, ysk, skin, ad, A, m, mi.mesh.surface_get_material(0))
		_ekle(kok, ysk, skin, "Krampon", _krampon(kr, ssk, sbag, ybag, sira), m, kr.mesh.surface_get_material(0))
		if lib == null:
			lib = _hareketler(saha, ssk, sbag, ysk, ybag, sk, bag)
			ResourceSaver.save(lib, "res://assets/futbolcu/hareket.res", ResourceSaver.FLAG_COMPRESS); lib = ResourceLoader.load("res://assets/futbolcu/hareket.res", "", ResourceLoader.CACHE_MODE_REPLACE)
		var ap := AnimationPlayer.new(); ap.name = "AnimationPlayer"; kok.add_child(ap); ap.owner = kok; ap.add_animation_library("", lib)
		var ps := PackedScene.new(); ps.pack(kok); print("f%d kayıt=%d " % [m, ResourceSaver.save(ps, "res://assets/futbolcu/f%d.scn" % m, ResourceSaver.FLAG_COMPRESS)], kok.find_children("*", "MeshInstance3D", true, false).map(func(x): return [String(x.name), x.mesh.surface_get_array_index_len(0) / 3]))
		g.queue_free()
	quit()

func _kemik_cevir(A: Array, s: Skin, sk: Skeleton3D, sira: Dictionary):
	var B: PackedInt32Array = A[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = A[Mesh.ARRAY_WEIGHTS]
	for i in B.size():
		var a := String(s.get_bind_name(B[i])); if a == "": a = sk.get_bone_name(s.get_bind_bone(B[i]))
		B[i] = int(sira.get(AD.get(a, a), 0)); 
	A[Mesh.ARRAY_BONES] = B; A[Mesh.ARRAY_WEIGHTS] = W

func _ortak_normal(A: Array) -> Dictionary:
	var P: PackedVector3Array = A[0]; var N: PackedVector3Array = A[1]; var h := {}
	for i in P.size(): var k := Vector3i(P[i] * 5000.0); h[k] = h.get(k, Vector3.ZERO) + N[i]
	return h

# Ayakkabı bölgesi atılır (SAHA kramponu gelir), şort bollaştırılır, forma gövdeden hafif açılır
func _forma(A: Array) -> Array:
	var P: PackedVector3Array = A[0]; var C: PackedColorArray = A[Mesh.ARRAY_COLOR]; var n := _ortak_normal(A); var Y := P.duplicate()
	var amin := 9.0; var amax := -9.0
	for i in P.size(): if C[i].r > 0.5 and C[i].r < 0.83: amin = minf(amin, P[i].y); amax = maxf(amax, P[i].y)
	for i in P.size():
		var no: Vector3 = (n[Vector3i(P[i] * 5000.0)] as Vector3).normalized(); var y := P[i].y
		if C[i].r > 0.5 and C[i].r < 0.83:   # şort: paçaya doğru açılır, iç bacakta az
			var u := clampf((amax - y) / (amax - amin), 0.0, 1.0); var d := Vector3(no.x, 0, no.z); var ic := 0.35 if no.x * signf(P[i].x) < -0.3 else 1.0
			Y[i] = P[i] + d * (0.004 + 0.03 * smoothstep(0.1, 1.0, u)) * ic - Vector3(0, 0.02 * u * u, 0)
		elif C[i].r > 0.16 and C[i].r < 0.5 and y < 0.13: Y[i] = P[i] - no * 0.013 * smoothstep(0.13, 0.08, y) + Vector3(0, 0.012 * smoothstep(0.05, 0.0, y), 0)   # ayak kısmı kramponun içinde kalsın
		elif C[i].r > 0.83:
			var u2 := clampf((1.35 - y) / 0.35, 0.0, 1.0); Y[i] = P[i] + Vector3(no.x, 0, no.z) * (0.004 + 0.012 * u2) * (1.0 if absf(P[i].x) < 0.24 else 0.6)
	A[0] = Y
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var J := PackedInt32Array()
	for t in range(0, I.size(), 3):
		if C[I[t]].r < 0.16 and C[I[t + 1]].r < 0.16 and C[I[t + 2]].r < 0.16: continue
		J.append(I[t]); J.append(I[t + 1]); J.append(I[t + 2])
	A[Mesh.ARRAY_INDEX] = J; return A

func _eldiven(A0: Array, sira: Dictionary) -> Array:
	var A := A0.duplicate(); var P: PackedVector3Array = A[0]; var B: PackedInt32Array = A[Mesh.ARRAY_BONES]; var W: PackedFloat32Array = A[Mesh.ARRAY_WEIGHTS]; var kn := B.size() / P.size()
	var el := {}; for a in sira: if a in ["LeftHand", "RightHand"] or a.begins_with("index") or a.begins_with("middle") or a.begins_with("ring") or a.begins_with("pinky") or a.begins_with("thumb"): el[sira[a]] = 1
	var n := _ortak_normal(A); var w := PackedFloat32Array(); w.resize(P.size()); var Y := P.duplicate()
	for i in P.size():
		for k in kn: if el.has(B[i * kn + k]): w[i] += W[i * kn + k]
		Y[i] = P[i] + (n[Vector3i(P[i] * 5000.0)] as Vector3).normalized() * 0.0065
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var J := PackedInt32Array()
	for t in range(0, I.size(), 3): if w[I[t]] > 0.35 and w[I[t + 1]] > 0.35 and w[I[t + 2]] > 0.35: J.append(I[t]); J.append(I[t + 1]); J.append(I[t + 2])
	A[0] = Y; A[Mesh.ARRAY_INDEX] = J; return _sadelestir(A)

func _sadelestir(A: Array) -> Array:   # kullanılmayan köşeleri at
	var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var h := {}; var J := PackedInt32Array(); var L := PackedInt32Array(); var nv: int = (A[0] as PackedVector3Array).size()
	for i in I: 
		if not h.has(i): h[i] = L.size(); L.append(i)
		J.append(h[i])
	var O := A.duplicate(); O[Mesh.ARRAY_INDEX] = J
	for k in A.size():
		if A[k] == null or k == Mesh.ARRAY_INDEX: continue
		var a = A[k]; var c: int = a.size() / nv; var y = a.duplicate(); y.resize(L.size() * c)
		for i in L.size(): for q in c: y[i * c + q] = a[L[i] * c + q]
		O[k] = y
	return O

func _krampon(kr: MeshInstance3D, ssk: Skeleton3D, sb: Dictionary, yb: Dictionary, sira: Dictionary) -> Array:
	var A := kr.mesh.surface_get_arrays(0); var P: PackedVector3Array = A[0]; var N: PackedVector3Array = A[1]; var B: PackedInt32Array = A[Mesh.ARRAY_BONES]
	for i in P.size():
		var t := "Left" if P[i].x > 0.0 else "Right"; var ef: Vector3 = sb[t + "Foot"].origin; var et: Vector3 = sb[t + "ToeBase"].origin; var yf: Vector3 = yb[t + "Foot"].origin; var yt: Vector3 = yb[t + "ToeBase"].origin
		var d1 := Vector2(et.x - ef.x, et.z - ef.z); var d2 := Vector2(yt.x - yf.x, yt.z - yf.z); var q := Basis(Vector3.UP, atan2(d2.x, d2.y) - atan2(d1.x, d1.y)); var s := 1.12
		var r := q * Vector3(P[i].x - ef.x, 0, P[i].z - ef.z) * s
		# bilek ekseni iki iskelette farklı yerde: topuk hizası için ayak ortası eşlenir
		P[i] = Vector3(yf.x + r.x, P[i].y * s, yf.z + r.z + 0.008); N[i] = q * N[i]
	for i in B.size():
		var a := String(kr.skin.get_bind_name(B[i])); if a == "": a = ssk.get_bone_name(kr.skin.get_bind_bone(B[i]))
		B[i] = int(sira.get(a, sira["LeftFoot"]))
	A[0] = P; A[1] = N; A[Mesh.ARRAY_BONES] = B; A[Mesh.ARRAY_TANGENT] = null
	return A

func _ekle(kok: Node3D, sk: Skeleton3D, skin: Skin, ad: String, A: Array, m: int, em: Material = null):
	var im := ImporterMesh.new(); im.add_surface(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, null, ad); im.generate_lods(60.0, 25.0, []); var me := im.get_mesh()
	var mt := StandardMaterial3D.new(); mt.metallic = 0.0
	match ad:
		"Ten": mt.albedo_texture = load("res://assets/futbolcu/ten%d.jpg" % m); mt.albedo_color = Color(1.12, 1.02, 0.95); mt.roughness = 0.58
		"Goz": mt.albedo_texture = load("res://assets/futbolcu/goz.jpg"); mt.roughness = 0.15
		"Sac": mt = StandardMaterial3D.new(); mt.albedo_texture = load("res://assets/futbolcu/%s.png" % ("sac_kivircik" if m == 4 else "sac")); mt.albedo_color = (em as BaseMaterial3D).albedo_color; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; mt.alpha_scissor_threshold = 0.42; mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.roughness = 0.85
		"Krampon": mt = (em as StandardMaterial3D).duplicate()
		"Eldiven": mt.albedo_color = Color("#f4f6f8"); mt.roughness = 0.8
		"Forma": mt.albedo_texture = load("res://assets/futbolcu/forma.png")
	me.surface_set_material(0, mt)
	var mi := MeshInstance3D.new(); mi.name = ad; mi.mesh = me; mi.skin = skin; mi.skeleton = NodePath(".."); sk.add_child(mi); mi.owner = kok
	if ad == "Goz": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if ad == "Eldiven": mi.visible = false

# ── HAREKETLER ── her karede kaynak kemiğin bağlama duruşuna göre dönüşü (küresel) hedefe uygulanır; kol/bacak doğrultu farkı kapatılır
func _hareketler(saha: Node3D, ssk: Skeleton3D, sb: Dictionary, ysk: Skeleton3D, yb: Dictionary, gsk: Skeleton3D, gb: Dictionary) -> AnimationLibrary:
	var lib := AnimationLibrary.new(); var ap: AnimationPlayer = saha.find_child("AnimationPlayer", true, false)
	var hiza := {}
	for a in COCUK:
		var d1: Vector3 = (sb[COCUK[a]].origin - sb[a].origin).normalized(); var d2: Vector3 = (yb[COCUK[a]].origin - yb[a].origin).normalized(); hiza[a] = Quaternion(d2, d1)
	for t in ["Left", "Right"]: hiza[t + "Hand"] = hiza[t + "ForeArm"]   # bilek ön kolla birlikte döner
	var kem := []; for i in ysk.get_bone_count(): if sb.has(ysk.get_bone_name(i)): kem.append(i)
	var oran: float = yb["Hips"].origin.y / sb["Hips"].origin.y
	# parmaklar: hafif kapalı el (sabit iz)
	for ad in ap.get_animation_list():
		var k: Animation = ap.get_animation(ad); var n := int(ceil(k.length * 30.0)); var y := Animation.new(); y.length = k.length; y.loop_mode = Animation.LOOP_LINEAR if ad in DONEN else Animation.LOOP_NONE
		var iz := {}; for i in kem: iz[i] = y.add_track(Animation.TYPE_ROTATION_3D); y.track_set_path(iz[i], NodePath("Skeleton3D:" + ysk.get_bone_name(i)))
		var hp := y.add_track(Animation.TYPE_POSITION_3D); y.track_set_path(hp, NodePath("Skeleton3D:Hips")); var ilk := Vector3.INF; var once := {}
		ap.play(ad)
		for f in n + 1:
			var t := minf(k.length, f / 30.0); ap.seek(t, true); ssk.force_update_all_bone_transforms(); var G := {}
			for i in kem:
				var a := ysk.get_bone_name(i); var si := ssk.find_bone(a); var D: Basis = ssk.get_bone_global_pose(si).basis.orthonormalized() * (sb[a] as Transform3D).basis.orthonormalized().inverse()
				var gg: Basis = D * Basis(hiza.get(a, Quaternion.IDENTITY)) * (yb[a] as Transform3D).basis.orthonormalized(); G[i] = gg
				var u := ysk.get_bone_parent(i); var q := ((G[u] as Basis).inverse() * gg if u >= 0 else gg).get_rotation_quaternion()
				if once.has(i) and (once[i] as Quaternion).dot(q) < 0.0: q = -q
				once[i] = q; y.rotation_track_insert_key(iz[i], t, q)
			var p: Vector3 = (ssk.get_bone_global_pose(ssk.find_bone("Hips")).origin - sb["Hips"].origin) * oran + yb["Hips"].origin
			if ilk == Vector3.INF: ilk = p
			y.position_track_insert_key(hp, t, Vector3(yb["Hips"].origin.x, p.y, yb["Hips"].origin.z))   # yer değişimini kod verir
		y.optimize(0.01, 0.01, 3); lib.add_animation(ad, y)
	# Model Üretme'nin kendi hareketleri
	var h := _glb(K + "/hareket.glb"); root.add_child(h); var hap: AnimationPlayer = h.find_children("*", "AnimationPlayer", true, false)[0]; var kokq := Transform3D.IDENTITY
	var el := {}   # doğal yarı kapalı el: bekleme hareketinin ilk karesindeki parmaklar bütün aktarılan hareketlere sabit iz olur
	for d in h.find_children("*", "Node3D", true, false):
		if String(d.name) in ["Armature", "root"]: kokq = kokq * (d as Node3D).transform
	if h.find_children("*", "Skeleton3D", true, false).size() > 0:
		var hs := _iskelet(h); kokq = Transform3D.IDENTITY
		for a in ["Armature", "root"]: if hs.find_bone(a) >= 0: kokq = kokq * hs.get_bone_rest(hs.find_bone(a))
	print("kök dönüşümü ", kokq, " dugum ", h.find_children("*", "", true, false).map(func(x): return String(x.name)).slice(0, 8))
	for ad in hap.get_animation_list():
		var ka := String(ad).replace("-loop", ""); if not EK.has(ka): continue
		var x: Animation = hap.get_animation(ad).duplicate(true); var yad: String = EK[ka]
		for i in range(x.get_track_count() - 1, -1, -1):
			var np := x.track_get_path(i); var kn := String(np.get_concatenated_subnames()) if np.get_subname_count() > 0 else String(np.get_name(np.get_name_count() - 1))
			if x.track_get_type(i) == Animation.TYPE_SCALE_3D or kn.contains("_leaf") or kn in ["Futbolcu", "Armature", "root"]: x.remove_track(i); continue
			if x.track_get_type(i) == Animation.TYPE_POSITION_3D and kn != "pelvis": x.remove_track(i); continue
			x.track_set_path(i, NodePath("Skeleton3D:" + String(AD.get(kn, kn))))
			if kn == "pelvis":
				for q in x.track_get_key_count(i):
					if x.track_get_type(i) == Animation.TYPE_ROTATION_3D: x.track_set_key_value(i, q, kokq.basis.get_rotation_quaternion() * (x.track_get_key_value(i, q) as Quaternion))
					else: x.track_set_key_value(i, q, kokq * (x.track_get_key_value(i, q) as Vector3))
			if yad == "Bekleme_Yeni" and (kn.begins_with("index") or kn.begins_with("middle") or kn.begins_with("ring") or kn.begins_with("pinky") or kn.begins_with("thumb")): el[kn] = x.track_get_key_value(i, 0)
		x.loop_mode = Animation.LOOP_LINEAR if yad in DONEN else Animation.LOOP_NONE; x.optimize(0.01, 0.01, 3); lib.add_animation(yad, x)
	for ad in ap.get_animation_list():
		var y2: Animation = lib.get_animation(ad)
		for kn in el: var iz2 := y2.add_track(Animation.TYPE_ROTATION_3D); y2.track_set_path(iz2, NodePath("Skeleton3D:" + kn)); y2.rotation_track_insert_key(iz2, 0.0, el[kn])
	h.queue_free(); return lib
