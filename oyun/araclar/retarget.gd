# Animasyon aktarımı (retarget), çevrimdışı:
#   godot --headless --path . -s araclar/retarget.gd
# Kaynak: Quaternius UAL1 (Rigify "DEF-" adları). Hedef: Universal Base Characters erkek gövdesi (UE adları).
# Ortak referans poz: iki tarafta da "A_TPose" (hedefte UAL2'nin A_TPose'u, aynı UE rig'i).
# Her eşlenen kemik için:  hedef_küresel = kaynak_küresel · kaynak_ref⁻¹ · hedef_ref   (yalnız dönüş)
# Kalça konumu bacak boyu oranıyla ölçeklenir. Çıktı: varliklar/anim/futbolcu_anim.res (AnimationLibrary)
extends SceneTree

const KAYNAK := "res://varliklar/anim/ual1.glb"
const REF := "res://varliklar/anim/ual2.glb"
const HEDEF := "res://varliklar/karakter/Superhero_Male_FullBody.gltf"
const CIKTI := "res://varliklar/anim/futbolcu_anim.res"
const KLIPLER := ["Idle", "Walk", "Jog_Fwd", "Sprint"]
const FPS := 30.0

static func esleme() -> Dictionary:
	var m := {"root": "root", "DEF-hips": "pelvis", "DEF-spine.001": "spine_01", "DEF-spine.002": "spine_02",
		"DEF-spine.003": "spine_03", "DEF-neck": "neck_01", "DEF-head": "Head"}
	for y in [["L", "l"], ["R", "r"]]:
		var a: String = y[0]; var b: String = y[1]
		m["DEF-shoulder." + a] = "clavicle_" + b
		m["DEF-upper_arm." + a] = "upperarm_" + b
		m["DEF-forearm." + a] = "lowerarm_" + b
		m["DEF-hand." + a] = "hand_" + b
		m["DEF-thigh." + a] = "thigh_" + b
		m["DEF-shin." + a] = "calf_" + b
		m["DEF-foot." + a] = "foot_" + b
		m["DEF-toe." + a] = "ball_" + b
		for p in ["index", "middle", "ring", "pinky", "thumb"]:
			for i in 3:
				m["DEF-%s.%02d.%s" % [("f_" + p) if p != "thumb" else p, i + 1, a]] = "%s_%02d_%s" % [p, i + 1, b]
	return m

func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var kaynak: Node3D = load(KAYNAK).instantiate(); root.add_child(kaynak)
	var ref: Node3D = load(REF).instantiate(); root.add_child(ref)
	var hedef: Node3D = load(HEDEF).instantiate(); root.add_child(hedef)
	await process_frame
	var ks: Skeleton3D = _iskelet(kaynak); var kap: AnimationPlayer = _oynatici(kaynak)
	var hs: Skeleton3D = _iskelet(hedef)
	var rap: AnimationPlayer = _oynatici(ref)
	var es := esleme()
	var ki := {}; var hi := {}
	for k in es:
		var a := ks.find_bone(k); var b := hs.find_bone(es[k])
		if a >= 0 and b >= 0: ki[k] = a; hi[k] = b
		else: print("eşlenemedi: ", k, " → ", es[k])
	# kaynak referans
	kap.play("A_TPose"); kap.seek(0.0, true)
	var k_ref := {}
	for k in ki: k_ref[k] = ks.get_bone_global_pose(ki[k]).basis.get_rotation_quaternion()
	var k_kalca := ks.get_bone_global_pose(ki["DEF-hips"]).origin.y
	# hedef referans: UAL2 A_TPose dönüşleri hedef iskelete uygulanır
	var tpose := rap.get_animation("A_TPose")
	for i in tpose.get_track_count():
		if tpose.track_get_type(i) != Animation.TYPE_ROTATION_3D: continue
		var b := hs.find_bone(str(tpose.track_get_path(i)).get_slice(":", 1))
		if b >= 0: hs.set_bone_pose_rotation(b, tpose.rotation_track_interpolate(i, 0.0))
	var h_ref_yerel := []
	for b in hs.get_bone_count(): h_ref_yerel.append(hs.get_bone_pose_rotation(b))
	var h_ref := {}
	for k in hi: h_ref[k] = hs.get_bone_global_pose(hi[k]).basis.get_rotation_quaternion()
	var h_kalca := hs.get_bone_global_pose(hi["DEF-hips"]).origin.y
	var oran := h_kalca / k_kalca
	print("kalça yüksekliği kaynak %.3f hedef %.3f oran %.3f" % [k_kalca, h_kalca, oran])
	var ters_es := {}
	for k in hi: ters_es[hi[k]] = k
	var yol := str(hedef.get_path_to(hs))
	var kut := AnimationLibrary.new()
	for ad in KLIPLER:
		var ka := kap.get_animation(ad)
		var n := int(ceil(ka.length * FPS))
		var yeni := Animation.new(); yeni.length = ka.length
		yeni.loop_mode = ka.loop_mode
		var izler := {}
		for b in hs.get_bone_count():
			if ters_es.has(b):
				var t := yeni.add_track(Animation.TYPE_ROTATION_3D); yeni.track_set_path(t, yol + ":" + hs.get_bone_name(b)); izler[b] = t
		var kt := yeni.add_track(Animation.TYPE_POSITION_3D); yeni.track_set_path(kt, yol + ":pelvis")
		kap.play(ad)
		for s in n + 1:
			var zaman := minf(ka.length, s / FPS)
			kap.seek(zaman, true)
			var kuresel := {}     # hedef kemik → küresel dönüş
			for b in hs.get_bone_count():
				var ebeveyn := hs.get_bone_parent(b)
				var eq: Quaternion = kuresel[ebeveyn] if ebeveyn >= 0 else Quaternion()
				var g: Quaternion
				if ters_es.has(b):
					var k: String = ters_es[b]
					var kq := ks.get_bone_global_pose(ki[k]).basis.get_rotation_quaternion()
					g = (kq * k_ref[k].inverse() * h_ref[k]).normalized()
					yeni.rotation_track_insert_key(izler[b], zaman, (eq.inverse() * g).normalized())
				else:
					g = eq * h_ref_yerel[b]
				kuresel[b] = g
			# kalça konumu (iskelet uzayı → pelvis yerel)
			var kp := ks.get_bone_global_pose(ki["DEF-hips"]).origin * oran
			var pe := hs.get_bone_parent(hi["DEF-hips"])
			var pt: Transform3D = hs.get_bone_global_rest(pe) if pe >= 0 else Transform3D()
			yeni.position_track_insert_key(kt, zaman, pt.affine_inverse() * kp)
		kut.add_animation(ad, yeni)
		print("aktarıldı: ", ad, " ", n + 1, " kare")
	# referans poz da saklanır (kontrol için)
	print("kaydet ", ResourceSaver.save(kut, CIKTI, ResourceSaver.FLAG_COMPRESS))
	quit()

func _iskelet(n: Node) -> Skeleton3D: return n.find_children("*", "Skeleton3D", true, false)[0]
func _oynatici(n: Node) -> AnimationPlayer: return n.find_children("*", "AnimationPlayer", true, false)[0]
