# Futbolcu animasyon kütüphanesi (çevrimdışı):
#   godot --headless --path . -s araclar/kutuphane.gd
# Model: Mixamo "Ch38" (kullanıcı seçti). Kaynaklar:
#   1) Mixamo klipleri (varliklar/mixamo/*.fbx, aynı rig) → izler doğrudan alınır, Türkçe adlarla.
#   2) Mixamo'da olmayan ileri yürüme / koşu / depar: Quaternius UAL1 (CC0) kliplerinden rig aktarımıyla.
#      hedef_küresel = kaynak_küresel · kaynak_ref⁻¹ · hedef_ref  (ref: UAL "A_TPose" ↔ Mixamo dinlenme T-pozu)
# Çıktı: varliklar/anim/futbolcu_anim.res
extends SceneTree

const MODEL := "res://varliklar/mixamo/ch38_nonpbr.fbx"
const UAL := "res://varliklar/anim/ual1.glb"
const CIKTI := "res://varliklar/anim/futbolcu_anim.res"
const P := "mixamorig5_"

# Türkçe ad → Mixamo dosyası
const MIXAMO := {
	"bekle": "offensive_idle", "jog": "jog_forward",
	"geri_yuru": "walking_backwards", "geri_jog": "jog_backward",
	"yan_sol_yuru": "left_strafe_walking", "yan_sag_yuru": "right_strafe_walking",
	"yan_sol_jog": "jog_strafe_left", "yan_sag_jog": "jog_strafe_right",
	"capraz_ileri_1": "jog_forward_diagonal", "capraz_ileri_2": "jog_forward_diagonal_2",
	"capraz_geri_1": "jog_backward_diagonal", "capraz_geri_2": "jog_backward_diagonal_2",
	"don_sol_90": "standing_turn_left_90", "don_sag_90": "standing_turn_right_90", "don_180": "walking_turn_180",
	"fren": "standing_torch_run_forward_stop", "kalkis": "rifle_start_run",
	"top_sur": "dribble", "pas": "kick_soccerball", "sut": "kick_soccerball_2", "penalti": "soccer_penalty_kick",
	"kosarak_sut": "strike_foward_jog", "makas": "scissor_kick", "kafa": "header_soccerball", "kafa_2": "header_soccerball_2",
	"karsila": "receive_soccerball", "durdur_1": "stall_soccerball", "durdur_2": "stall_soccerball_2",
	"durdur_3": "stall_soccerball_3", "durdur_4": "stall_soccerball_4", "dizle": "kneeing_soccerball",
	"dizle_2": "kneeing_soccerball_2", "top_kaldir": "kick_up_soccerball", "tac": "throw_in", "gecis": "transition",
	"kay_1": "soccer_tackle", "kay_2": "soccer_tackle_2", "kay_3": "soccer_tackle_3", "faul_dus": "soccer_trip",
	"yerde": "fallen_idle", "kalk": "standing_up",
	"kl_bekle": "goalkeeper_idle", "kl_bekle_2": "goalkeeper_idle_2", "kl_yan_1": "goalkeeper_sidestep",
	"kl_yan_2": "goalkeeper_sidestep_2", "kl_dal_1": "goalkeeper_diving_save", "kl_dal_2": "goalkeeper_diving_save_2",
	"kl_tut_1": "goalkeeper_catch", "kl_tut_2": "goalkeeper_catch_2", "kl_tut_3": "goalkeeper_catch_3",
	"kl_tut_4": "goalkeeper_catch_4", "kl_blok_1": "goalkeeper_body_block", "kl_blok_2": "goalkeeper_body_block_2",
	"kl_blok_3": "goalkeeper_body_block_3", "kl_kucakla": "goalkeeper_scoop", "kl_kacir": "goalkeeper_miss",
	"kl_pas": "goalkeeper_pass", "kl_firlat": "goalkeeper_overhand_throw", "kl_vole": "goalkeeper_drop_kick",
	"kl_top_koy": "goalkeeper_placing_ball", "kl_top_koy_2": "goalkeeper_placing_ball_2",
	"kl_yonlendir": "goalkeeper_directing", "kl_yonlendir_2": "goalkeeper_directing_2",
	"sevinc_1": "victory_idle", "sevinc_2": "rallying", "sevinc_3": "golf_putt_victory", "alkis": "clapping",
}
const DONGU := ["bekle", "jog", "geri_yuru", "geri_jog", "yan_sol_yuru", "yan_sag_yuru", "yan_sol_jog", "yan_sag_jog",
	"capraz_ileri_1", "capraz_ileri_2", "capraz_geri_1", "capraz_geri_2", "top_sur", "kl_bekle", "kl_bekle_2", "yerde",
	"yuru", "kos", "depar"]
# UAL'dan aktarılanlar
const UAL_KLIP := {"yuru": "Walk", "kos": "Jog_Fwd", "depar": "Sprint"}   # Mixamo Walking / Fast Run / Sprint gelince yalnız depar UAL'dan (Mixamo Sprint yavaş: 4,4 m/s)

static func esleme() -> Dictionary:
	var m := {"DEF-hips": "Hips", "DEF-spine.001": "Spine", "DEF-spine.002": "Spine1", "DEF-spine.003": "Spine2",
		"DEF-neck": "Neck", "DEF-head": "Head"}
	for y in [["L", "Left"], ["R", "Right"]]:
		var a: String = y[0]; var b: String = y[1]
		m["DEF-shoulder." + a] = b + "Shoulder"; m["DEF-upper_arm." + a] = b + "Arm"
		m["DEF-forearm." + a] = b + "ForeArm"; m["DEF-hand." + a] = b + "Hand"
		m["DEF-thigh." + a] = b + "UpLeg"; m["DEF-shin." + a] = b + "Leg"
		m["DEF-foot." + a] = b + "Foot"; m["DEF-toe." + a] = b + "ToeBase"
		for p in [["index", "Index"], ["middle", "Middle"], ["ring", "Ring"], ["pinky", "Pinky"], ["thumb", "Thumb"]]:
			for i in 3:
				var k: String = ("f_" + p[0]) if p[0] != "thumb" else p[0]
				m["DEF-%s.%02d.%s" % [k, i + 1, a]] = "%sHand%s%d" % [b, p[1], i + 1]
	return m

func _initialize():
	create_timer(900).timeout.connect(func(): quit(1))
	var yalniz_ual := OS.get_cmdline_user_args().has("--yalniz-ual")
	var kut: AnimationLibrary = load(CIKTI) if yalniz_ual else AnimationLibrary.new()
	# 1) Mixamo klipleri
	for ad in ([] if yalniz_ual else MIXAMO.keys()):
		var n: Node = load("res://varliklar/mixamo/%s.fbx" % MIXAMO[ad]).instantiate()
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		var a: Animation = ap.get_animation("mixamo_com").duplicate(true)
		a.loop_mode = Animation.LOOP_LINEAR if DONGU.has(ad) else Animation.LOOP_NONE
		kut.add_animation(ad, a)
		n.free()
	print("mixamo: ", kut.get_animation_list().size(), " klip")
	# 2) UAL → Mixamo aktarımı
	var kaynak: Node3D = load(UAL).instantiate(); root.add_child(kaynak)
	var hedef: Node3D = load(MODEL).instantiate(); root.add_child(hedef)
	await process_frame
	var ks: Skeleton3D = kaynak.find_children("*", "Skeleton3D", true, false)[0]
	var kap: AnimationPlayer = kaynak.find_children("*", "AnimationPlayer", true, false)[0]
	var hs: Skeleton3D = hedef.find_children("*", "Skeleton3D", true, false)[0]
	hs.reset_bone_poses()
	var es := esleme(); var ki := {}; var hi := {}
	for k in es:
		var a := ks.find_bone(k); var b := hs.find_bone(P + es[k])
		if a >= 0 and b >= 0: ki[k] = a; hi[k] = b
		else: print("eşlenemedi: ", k)
	kap.play("A_TPose"); kap.seek(0.0, true)
	var k_ref := {}
	for k in ki: k_ref[k] = ks.get_bone_global_pose(ki[k]).basis.get_rotation_quaternion()
	var h_ref := {}
	for k in hi: h_ref[k] = hs.get_bone_global_rest(hi[k]).basis.get_rotation_quaternion()
	var oran := hs.get_bone_global_rest(hi["DEF-hips"]).origin.y / ks.get_bone_global_pose(ki["DEF-hips"]).origin.y
	var ters := {}
	for k in hi: ters[hi[k]] = k
	var yol := str(hedef.get_path_to(hs))
	for ad in UAL_KLIP:
		var ka := kap.get_animation(UAL_KLIP[ad])
		var n := int(ceil(ka.length * 30.0))
		var yeni := Animation.new(); yeni.length = ka.length; yeni.loop_mode = Animation.LOOP_LINEAR
		var izler := {}
		for b in hs.get_bone_count():
			if ters.has(b):
				var t := yeni.add_track(Animation.TYPE_ROTATION_3D); yeni.track_set_path(t, yol + ":" + hs.get_bone_name(b)); izler[b] = t
		var kt := yeni.add_track(Animation.TYPE_POSITION_3D); yeni.track_set_path(kt, yol + ":" + P + "Hips")
		kap.play(UAL_KLIP[ad])
		for s in n + 1:
			var z := minf(ka.length, s / 30.0)
			kap.seek(z, true)
			var kur := {}
			for b in hs.get_bone_count():
				var e := hs.get_bone_parent(b)
				var eq: Quaternion = kur[e] if e >= 0 else Quaternion()
				var g: Quaternion
				if ters.has(b):
					var k: String = ters[b]
					g = (ks.get_bone_global_pose(ki[k]).basis.get_rotation_quaternion() * k_ref[k].inverse() * h_ref[k]).normalized()
					yeni.rotation_track_insert_key(izler[b], z, (eq.inverse() * g).normalized())
				else:
					g = eq * hs.get_bone_rest(b).basis.get_rotation_quaternion()
				kur[b] = g
			yeni.position_track_insert_key(kt, z, ks.get_bone_global_pose(ki["DEF-hips"]).origin * oran)
		kut.add_animation(ad, yeni)
	# Zemin düzeltmesi: aktarılan klipte en alçak bilek, modelin dinlenme pozundaki bilek yüksekliğine oturtulur
	# (iki rig'in bacak oranı farklı; düzeltilmezse ayak zemine gömülür ya da havada kalır).
	var ap := AnimationPlayer.new(); hedef.add_child(ap); ap.root_node = ap.get_path_to(hedef)
	ap.add_animation_library("", kut)
	var lf := hs.find_bone(P + "LeftFoot"); var rf := hs.find_bone(P + "RightFoot")
	var dinlenme_bilek := hs.get_bone_global_rest(lf).origin.y
	for ad in UAL_KLIP:
		var a := kut.get_animation(ad)
		ap.play(ad)
		# hem bilek hem parmak (ToeBase) dinlenme yüksekliğinin altına inmesin: en çok gömülen esas alınır
		var lt := hs.find_bone(P + "LeftToeBase"); var rt := hs.find_bone(P + "RightToeBase")
		var dinlenme_parmak := hs.get_bone_global_rest(lt).origin.y
		var fark := -9.0
		for s in 61:
			ap.seek(a.length * s / 60.0, true)
			fark = maxf(fark, dinlenme_bilek - minf(hs.get_bone_global_pose(lf).origin.y, hs.get_bone_global_pose(rf).origin.y))
			fark = maxf(fark, dinlenme_parmak - minf(hs.get_bone_global_pose(lt).origin.y, hs.get_bone_global_pose(rt).origin.y))
		var kt := a.find_track(NodePath(yol + ":" + P + "Hips"), Animation.TYPE_POSITION_3D)
		for k in a.track_get_key_count(kt):
			a.track_set_key_value(kt, k, a.track_get_key_value(kt, k) + Vector3(0, fark, 0))
		print("zemin düzeltmesi ", ad, " %+.3f m" % fark)
	print("toplam ", kut.get_animation_list().size(), " klip; kaydet ", ResourceSaver.save(kut, CIKTI, ResourceSaver.FLAG_COMPRESS))
	quit()
