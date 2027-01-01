# YENİ İNSANLAR VE HAREKETLER (30 Ara, Model Üretme oyun-modelleri dalı; AZAT: "bu işe bunları yapacağız")
# Hakem, direktör, yardımcı, sağlıkçı, top toplayıcı, kameraman, güvenlik, foto muhabiri: assets/yeni/insan/*.glb (Mixamo kemik adları)
# Hareketler: assets/yeni/hareket/h_*.glb (aynı iskelet ailesi, yerinde oynar).
# HAREKET AKTARIMI (iskeletler arası): her karede kaynak kemiğin bağlama duruşuna göre küresel dönüşü hedefin bağlama duruşuna
# uygulanır; kol/bacak doğrultu farkı kapatılır (araclar/futbolcu_yap.gd _hareketler ile aynı yöntem). Kalça yüksekliği oranla ölçeklenir,
# yatay yer değişimini kod verir. Böylece yeni hareketler futbolcuya, futbolcunun koşuları yeni insanlara geçer.
extends RefCounted

const H_YOL := "res://assets/yeni/hareket/%s.glb"
const I_YOL := "res://assets/yeni/insan/%s.glb"
const COCUK := {"LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "RightArm": "RightForeArm", "RightForeArm": "RightHand", "LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot", "RightUpLeg": "RightLeg", "RightLeg": "RightFoot"}
# Futbolcu hareketlerinden yeni insanlara geçenler (yürüme, koşu, bekleme, tepki)
const F_INSANA := ["Atak_Bekleme", "Bekleme_Yeni", "Yuruyus", "Kosu", "Kosu_Hafif", "Kosu_Hizli", "Depar", "Geri", "Kosu_Geri", "Yan_Sol", "Yan_Sag", "Alkis", "Itiraz", "Hayal_Kirikligi", "Sevinc_Kollar_Havada", "Yorgun"]
const DONEN := ["Atak_Bekleme", "Bekleme_Yeni", "Yuruyus", "Kosu", "Kosu_Hafif", "Kosu_Hizli", "Depar", "Geri", "Kosu_Geri", "Yan_Sol", "Yan_Sag", "Alkis", "Yorgun",
	"h_direktor_yonlendirme", "h_hakem_kulaklik", "h_kaleci_penalti", "h_kameraman", "h_kulube_oturma", "h_omuz", "h_sedye_tasima", "h_sevinc_ucak", "h_topallama", "h_yerde_agri"]

# Futbolculara aktarılan Model Üretme hareketleri (açılışta bir kez, ~6 ms/hareket)
const FUTBOLCU := ["h_asirtma", "h_ayak_blok", "h_ayakta_mudahale", "h_cak", "h_dalis_kafa", "h_dusus_one", "h_fren_donus", "h_gogus_kontrol", "h_kafa_uzaklastirma",
	"h_kaleci_alcak_sag", "h_kaleci_alcak_sol", "h_kaleci_degaj", "h_kaleci_kapanma", "h_kaleci_penalti", "h_kaleci_yumruk", "h_kulube_oturma", "h_kulube_sevinc", "h_kupa_kaldirma",
	"h_makas", "h_omuz", "h_roulette", "h_rovesata", "h_sevinc_diz", "h_sevinc_ucak", "h_sevinc_ziplama", "h_tokalasma", "h_topallama", "h_topuk_cekme", "h_topuk_pas", "h_vole", "h_yerde_agri"]
# AÇILIŞ HIZI (1 Oca 2027): aktarım sonucu bir kez hesaplanıp dosyaya yazılır. Hareket ya da model değişirse yeniden: godot --headless -s res://araclar/hareket_pisir.gd
const PISMIS := "res://assets/yeni/kutup/%s.res"
static var _pisiriyor := false
static func pisir(insanlar: Dictionary):
	_pisiriyor = true; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/yeni/kutup"))
	var F: Dictionary = futbolcu(); var once: Array = (F.kutup as AnimationLibrary).get_animation_list(); futbolcuya(FUTBOLCU); var y := AnimationLibrary.new()
	for a in (F.kutup as AnimationLibrary).get_animation_list(): if not once.has(a): y.add_animation(a, (F.kutup as AnimationLibrary).get_animation(a))
	print("futbolcu ", y.get_animation_list().size(), " ", ResourceSaver.save(y, PISMIS % "futbolcu", ResourceSaver.FLAG_COMPRESS))
	for ad in insanlar: insan(ad, insanlar[ad]).free(); print(ad, " ", (_kutup[ad] as AnimationLibrary).get_animation_list().size(), " ", ResourceSaver.save(_kutup[ad], PISMIS % ad, ResourceSaver.FLAG_COMPRESS))
	_pisiriyor = false
static var _iskelet := {}   # anahtar → {ad: PackedStringArray, ebe: PackedInt32Array, rest: Array, bag: Dictionary}
static var _kaynak := {}    # h_ad → {anim, isk}
static var _f := {}         # futbolcu iskeleti ve kütüphanesi
static var _kutup := {}     # insan adı → AnimationLibrary

# Bir iskeletin kemik adları, ebeveynleri, dinlenme dönüşümleri ve bağlama duruşu (küresel). Deri varsa bağlama deriden okunur.
static func iskelet_oku(sk: Skeleton3D, meshler: Array = []) -> Dictionary:
	var o := {"ad": PackedStringArray(), "ebe": PackedInt32Array(), "rest": [], "bag": {}}
	for i in sk.get_bone_count():
		o.ad.append(sk.get_bone_name(i)); o.ebe.append(sk.get_bone_parent(i)); o.rest.append(sk.get_bone_rest(i))
	for mi in meshler:
		var s: Skin = mi.skin; if s == null: continue
		for i in s.get_bind_count():
			var a := String(s.get_bind_name(i)); if a == "": a = sk.get_bone_name(s.get_bind_bone(i))
			o.bag[a] = s.get_bind_pose(i).affine_inverse()
	for i in sk.get_bone_count():
		var a := sk.get_bone_name(i); if not o.bag.has(a): o.bag[a] = sk.get_bone_global_rest(i)
	return o

static func _kemik_adi(p: NodePath) -> String:
	return String(p.get_concatenated_subnames()) if p.get_subname_count() > 0 else String(p.get_name(p.get_name_count() - 1))

# Kaynak hareketin bir karesinde bütün kemiklerin küresel dönüşümü
static func _kare(anim: Animation, izler: Dictionary, isk: Dictionary, t: float) -> Array:
	var n: int = isk.ad.size(); var G := []; G.resize(n)
	for i in n:
		var r: Transform3D = isk.rest[i]; var b := r.basis; var p := r.origin
		if izler.has(i):
			var iz: Array = izler[i]
			if iz[0] >= 0: b = Basis(anim.rotation_track_interpolate(iz[0], t))
			if iz[1] >= 0: p = anim.position_track_interpolate(iz[1], t)
		var l := Transform3D(b, p); var u: int = isk.ebe[i]
		G[i] = (G[u] as Transform3D) * l if u >= 0 and u < i else l
	return G

# Hareketi kaynak iskeletten hedef iskelete aktarır. Hedef izleri "Skeleton3D:<kemik>" yolunu kullanır.
static func aktar(anim: Animation, ki: Dictionary, hi: Dictionary, dongu: bool, ad := "") -> Animation:
	var izler := {}
	for t in anim.get_track_count():
		var k: int = ki.ad.find(_kemik_adi(anim.track_get_path(t))); if k < 0: continue
		if not izler.has(k): izler[k] = [-1, -1]
		if anim.track_get_type(t) == Animation.TYPE_ROTATION_3D: izler[k][0] = t
		elif anim.track_get_type(t) == Animation.TYPE_POSITION_3D and ki.ad[k] == "Hips": izler[k][1] = t
	var kb: Dictionary = ki.bag; var hb: Dictionary = hi.bag
	var hiza := {}
	for a in COCUK:
		if not (kb.has(a) and kb.has(COCUK[a]) and hb.has(a) and hb.has(COCUK[a])): continue
		var d1: Vector3 = ((kb[COCUK[a]] as Transform3D).origin - (kb[a] as Transform3D).origin).normalized()
		var d2: Vector3 = ((hb[COCUK[a]] as Transform3D).origin - (hb[a] as Transform3D).origin).normalized()
		hiza[a] = Quaternion(d2, d1)
	for t in ["Left", "Right"]: if hiza.has(t + "ForeArm"): hiza[t + "Hand"] = hiza[t + "ForeArm"]
	var kem := []   # hedefte olup kaynakta da olan kemikler (parmak ve yüz kemikleri dinlenmede kalır)
	for i in hi.ad.size(): if ki.ad.has(hi.ad[i]) and kb.has(hi.ad[i]): kem.append(i)
	var kh: int = ki.ad.find("Hips")
	var oran: float = (hb["Hips"] as Transform3D).origin.y / maxf(0.01, (kb["Hips"] as Transform3D).origin.y)
	var y := Animation.new(); y.length = anim.length; y.loop_mode = Animation.LOOP_LINEAR if dongu else Animation.LOOP_NONE
	var iz := {}
	for i in kem: iz[i] = y.add_track(Animation.TYPE_ROTATION_3D); y.track_set_path(iz[i], NodePath("Skeleton3D:" + hi.ad[i]))
	var hp := y.add_track(Animation.TYPE_POSITION_3D); y.track_set_path(hp, NodePath("Skeleton3D:Hips"))
	var n := int(ceil(anim.length * 30.0)); var once := {}
	for f in n + 1:
		var t := minf(anim.length, f / 30.0); var K: Array = _kare(anim, izler, ki, t); var G := {}
		for i in kem:
			var a: String = hi.ad[i]; var si: int = ki.ad.find(a)
			var D: Basis = (K[si] as Transform3D).basis.orthonormalized() * (kb[a] as Transform3D).basis.orthonormalized().inverse()
			var gg: Basis = D * Basis(hiza.get(a, Quaternion.IDENTITY)) * (hb[a] as Transform3D).basis.orthonormalized(); G[i] = gg
			var u: int = hi.ebe[i]; var ub: Basis = G[u] if G.has(u) else ((hb[hi.ad[u]] as Transform3D).basis.orthonormalized() if u >= 0 else Basis.IDENTITY)
			var q: Quaternion = (ub.inverse() * gg if u >= 0 else gg).get_rotation_quaternion()
			if once.has(i) and (once[i] as Quaternion).dot(q) < 0.0: q = -q
			once[i] = q; y.rotation_track_insert_key(iz[i], t, q)
		var p: Vector3 = ((K[kh] as Transform3D).origin - (kb["Hips"] as Transform3D).origin) * oran + (hb["Hips"] as Transform3D).origin
		var hr: Vector3 = (hb["Hips"] as Transform3D).origin
		if hi.ebe[hi.ad.find("Hips")] < 0: y.position_track_insert_key(hp, t, Vector3(hr.x, p.y, hr.z))
	y.optimize(0.005, 0.005, 2); if ad != "": y.resource_name = ad
	return y

# Model Üretme hareket dosyası (yalnız bir kez okunur)
static func kaynak(ad: String) -> Dictionary:
	if _kaynak.has(ad): return _kaynak[ad]
	if not ResourceLoader.exists(H_YOL % ad): return {}
	var s: Node = (load(H_YOL % ad) as PackedScene).instantiate()
	var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]
	var o: Dictionary = {"anim": ap.get_animation(ap.get_animation_list()[0]), "isk": iskelet_oku(sk)}
	s.free(); _kaynak[ad] = o; return o

static func futbolcu() -> Dictionary:
	if not _f.is_empty(): return _f
	var s: Node3D = (load("res://assets/futbolcu/f0.scn") as PackedScene).instantiate()
	var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
	_f = {"isk": iskelet_oku(sk, s.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.skin != null)), "kutup": load("res://assets/futbolcu/hareket.res")}
	s.free(); return _f

# Futbolcu kütüphanesine Model Üretme hareketlerini ekler (bütün futbolcu modelleri aynı kütüphaneyi paylaşır)
static func futbolcuya(adlar: Array) -> int:
	var F: Dictionary = futbolcu(); var lib: AnimationLibrary = F.kutup; var say := 0
	if ResourceLoader.exists(PISMIS % "futbolcu") and not _pisiriyor:   # önceden aktarılmış (araclar/hareket_pisir.gd): açılışta 6-7 sn'lik hesap yok
		var hz: AnimationLibrary = load(PISMIS % "futbolcu")
		for ad in adlar: if not lib.has_animation(ad) and hz.has_animation(ad): lib.add_animation(ad, hz.get_animation(ad)); say += 1
	for ad in adlar:
		if lib.has_animation(ad): continue
		var k: Dictionary = kaynak(ad); if k.is_empty(): continue
		lib.add_animation(ad, aktar(k.anim, k.isk, F.isk, ad in DONEN, ad)); say += 1
	return say

# Yeni insan modeli: iskelet "Skeleton3D", yanında AnimationPlayer (futbolcu koşuları + istenen h_ hareketleri)
static func insan(ad: String, hareketler: Array = []) -> Node3D:
	var s: Node3D = (load(I_YOL % ad) as PackedScene).instantiate(); s.name = "Insan_" + ad
	var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]; sk.name = "Skeleton3D"
	var isk: Dictionary = iskelet_oku(sk, sk.find_children("*", "MeshInstance3D", true, false))
	var anahtar := ad
	if not _kutup.has(anahtar) and ResourceLoader.exists(PISMIS % ad) and not _pisiriyor: _kutup[anahtar] = load(PISMIS % ad)
	if not _kutup.has(anahtar):
		var lib := AnimationLibrary.new(); var F: Dictionary = futbolcu()
		for a in F_INSANA:
			if (F.kutup as AnimationLibrary).has_animation(a): lib.add_animation(a, aktar((F.kutup as AnimationLibrary).get_animation(a), F.isk, isk, a in DONEN, a))
		_kutup[anahtar] = lib
	var lib2: AnimationLibrary = _kutup[anahtar]
	for h in hareketler:
		if lib2.has_animation(h): continue
		var k: Dictionary = kaynak(h); if not k.is_empty(): lib2.add_animation(h, aktar(k.anim, k.isk, isk, h in DONEN, h))
	var ap := AnimationPlayer.new(); ap.name = "AnimationPlayer"; sk.get_parent().add_child(ap); ap.root_node = ap.get_path_to(sk.get_parent())
	ap.add_animation_library("", lib2)
	for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return s

# Hareketsiz nesne (kale, kulübe, tünel, kupa ...)
static func nesne(ad: String) -> Node3D:
	return (load("res://assets/yeni/nesne/%s.glb" % ad) as PackedScene).instantiate()
