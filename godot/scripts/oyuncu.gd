# Futbolcu: hareket (ivme + dönüş sınırı), animasyon seçimi, vuruş/kayma eylemleri.
extends Node3D

const KOSU := 5.0        # normal koşu (m/s)
const SPRINT := 7.0      # depar
const SURME := 4.5       # topla koşu
const SURME_SPRINT := 6.3
# Animasyonların ölçülen doğal hızı (araclar/anim_olc.gd): yere basan ayağın gövdeye göre geri kayma hızı.
const DOGAL := {"Kosu": 2.08, "Top_Surme": 1.80}   # eski model; yeni modelinki açılışta ölçülür (temas_olc)
const Adim = preload("res://scripts/adim.gd")
const IVME := 9.0
const FREN := 14.0

var takim := 1           # +1: ev (x=+52.5 kalesine hücum), -1: deplasman
var no := 0
var mevki := "O"         # K, D, O, F
var ad := ""             # veritabanından (adım 4)
var forma_no := ""
var sari := 0             # adım 8: kart
var dis := false          # kırmızı kartla oyundan çıktı
var kayma_vurdu := false  # bu kaymada temas (top ya da rakip) oldu mu
var havuz_id := ""
var hiz_kat := 1.0         # hız katsayısı: nitelik nHiz × zorluk (rakipte)
var ivme_kat := 1.0        # gucIvme
# adım 12a: nitelikler (saha.html nitelikAta) — varsayılanlar güç bilinmezken
var guc := 38.0
var g01 := 0.384
var nHiz := 1.0
var nSut := 1.0
var nPas := 1.0
var nSur := 1.0
var nKap := 1.0
var nIsb := 0.4
var nKal := 0.4
var nit0 := {}             # moral/kaptan uygulanmadan önceki nitelikler
var kond := 100.0          # kondisyon (saha.html kondisyonIsle): koştukça düşer, 25 alt sınır
var sakat := false         # sakat oyuncu topallar (%55 hız)
var kaptan := false
var taban := Vector3.ZERO     # dizilişteki yer (kendi yarı sahasında, takım yönüne göre)
var hiz := Vector3.ZERO
var insan := false
var kos := false
# oynanis.gd'nin oyuncu başına durumu
var sira := -1
var karar := 0.0; var kap_t := 0.0; var toparlan := 0.0; var tas_t := 0.0; var al_t := 0.0
var kosu_bit := 0.0; var kosu_bek := 0.0; var kosu_karar := 0.0; var kosu_z := 0.0; var acik_t := -9.0; var acik_dz := 0.0
var dok_t := 0.0; var dok_ayak := 1.0; var sur_d := 0.0; var sur_f := Vector3.ZERO; var surus_t := -9.0; var ilk := false; var evre0 := -1.0
var vs_t := 0.0; var vs_uzak := 0.0
var yz_hedef := Vector3.ZERO; var yz_yeni := true
var kosu_bak := 0.0; var yuru := false; var _an_h := 0.0; var _an_t := 0.0; var hareketli := false; var hizli := false
var gh := Vector3.ZERO     # gerçek yer değiştirme hızı (dönüşte istenen hızdan az)
var vurus_bekle := 0.0   # topa yeniden dokunamama süresi
var kilit := 0.0         # tek seferlik animasyon sürüyor
var kayiyor := 0.0
var dalis := 0.0
var dalis_yon := Vector3.ZERO
var model: Node3D
var ap: AnimationPlayer
var simdiki := ""
var halka: MeshInstance3D
var adim: SkeletonModifier3D
var ik: TwoBoneIK3D

# ── GÖRÜNÜM ── yeni futbolcular (Model Üretme: assets/futbolcu/f0..f7, araclar/futbolcu_yap.gd) ve eski SAHA modeli (-1; yöneticinin
# özel görünümü o modelin ağına göre hesaplanır). İki modelin kemik ve hareket adları aynıdır.
const YENI := 8
# Hakem ve yan hakemler (30 Ara): Model Üretme saha_hakem modeli; futbolcu koşuları ona aktarılır, kart/penaltı/VAR/bayrak hareketleri kendi dosyalarından
const INSAN := 100
const HAKEM_H := ["h_hakem_kart", "h_hakem_penalti", "h_hakem_var", "h_hakem_avantaj", "h_hakem_kulaklik", "h_yardimci_bayrak"]
const _INS := preload("res://scripts/insan.gd")
var tip := -2
var _eski_sahne: PackedScene
var _renkler := {}
var _forma: ShaderMaterial
static func tip_sec(kimlik: String, kaleci: bool) -> int: return 7 if kaleci else absi(kimlik.hash()) % 7

func kur(sahne: PackedScene, renkler: Dictionary):
	_eski_sahne = sahne; _renkler = renkler; tip = -2
	model_sec(7 if mevki == "K" else ((no * 3 + (0 if takim > 0 else 2)) % 7 if mevki != "H" else INSAN))

# Oyuncunun modeli: aynıysa dokunulmaz, değilse yerinde değişir (hareket kaldığı yerden sürer)
func model_sec(t: int):
	if t == tip: return
	var a := simdiki; var tb := _bant != null and _bant.visible; var by := _bayrak != null
	tip = t; simdiki = ""
	if model:
		for ad in ["HedefSol", "HedefSag", "KutupSol", "KutupSag"]: if has_node(ad): var h := get_node(ad); remove_child(h); h.queue_free()
		remove_child(model); model.queue_free()
	_bant = null; _kol = null; _bayrak = null; _kart = null; adim = null; ik = null; _forma = null
	_model_kur(_eski_sahne if t < 0 else (null if t >= INSAN else load("res://assets/futbolcu/f%d.scn" % t)), _renkler)
	if a != "" and ap.has_animation(a): oynat(a, 0.0)
	if tb: kaptan_bant(true)
	if by: bayrak_tak()

# Forma rengi, deseni ve numarası takımın ortak malzemesinden okunur
func forma_tazele():
	if _forma == null: return
	var f: ShaderMaterial = _renkler.get("Forma"); if f == null: return
	var ra: Color = f.get_shader_parameter("renk_a"); var rb: Color = f.get_shader_parameter("renk_b"); var so: Color = _renkler["Sort"].albedo_color
	_forma.set_shader_parameter("renk_a", ra); _forma.set_shader_parameter("renk_b", rb if absf(ra.get_luminance() - rb.get_luminance()) > 0.08 or int(f.get_shader_parameter("desen")) > 0 else (Color.WHITE if ra.get_luminance() < 0.5 else Color(0.1, 0.1, 0.12)))
	_forma.set_shader_parameter("desen", f.get_shader_parameter("desen")); _forma.set_shader_parameter("sort_renk", so); _forma.set_shader_parameter("tozluk_renk", _renkler["Tozluk"].albedo_color)
	_forma.set_shader_parameter("yazi", Color.WHITE if ra.get_luminance() < 0.55 else Color(0.07, 0.08, 0.1))
	_forma.set_shader_parameter("numara", 0 if mevki == "H" else (int(forma_no) if forma_no.is_valid_int() and int(forma_no) in range(1, 100) else no))

static var _ten := {}
static func ten_malzeme(t: int) -> ShaderMaterial:
	if _ten.has(t): return _ten[t]
	var m := ShaderMaterial.new(); m.shader = preload("res://scripts/ten.gdshader"); m.set_shader_parameter("doku", load("res://assets/futbolcu/ten%d.jpg" % t)); m.set_shader_parameter("gozenek", load("res://assets/goruntu/beton.png")); _ten[t] = m; return m
const KRAMPON := [Color(0.05, 0.05, 0.06), Color(0.9, 0.9, 0.92), Color(0.95, 0.32, 0.08), Color(0.72, 0.95, 0.12), Color(0.06, 0.06, 0.07), Color(0.10, 0.55, 0.95), Color(0.95, 0.18, 0.40)]
static var _sac := {}
static func sac_malzeme(t: int, orj) -> Material:   # parıltısız saç, yumuşak kesilen uçlar
	if not _sac.has(t): var m: StandardMaterial3D = orj.duplicate(); m.metallic_specular = 0.12; m.roughness = 0.9; m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE; m.alpha_antialiasing_edge = 0.35; _sac[t] = m
	return _sac[t]
static var _krm := {}
static func krampon_malzeme(i: int, orj) -> Material:
	i = i % KRAMPON.size()
	if not _krm.has(i): var m: StandardMaterial3D = orj.duplicate(); m.albedo_color = KRAMPON[i]; m.roughness = 0.38; m.rim_enabled = true; m.rim = 0.25; _krm[i] = m
	return _krm[i]

static func forma_malzeme(t: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://scripts/futbolcu.gdshader"); var k := "7" if t == 7 else ""
	m.set_shader_parameter("kumas", load("res://assets/goruntu/kumas.png")); m.set_shader_parameter("doku", load("res://assets/futbolcu/forma%s.png" % k)); m.set_shader_parameter("kabarti", load("res://assets/futbolcu/forma_n%s.png" % k)); m.set_shader_parameter("rakam", preload("res://assets/futbolcu/rakam.png")); return m

func _model_kur(sahne: PackedScene, renkler: Dictionary):
	model = _INS.insan("hakem", HAKEM_H) if tip >= INSAN else sahne.instantiate()
	add_child(model)
	for b in model.find_children("*", "BoneAttachment3D", true, false):
		b.queue_free()
	ap = model.find_child("AnimationPlayer", true, false)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var ad: String = mi.name
		if tip >= 0 and ad == "Forma": _forma = forma_malzeme(tip); mi.set_surface_override_material(0, _forma)
		elif tip >= 0 and ad == "Eldiven": mi.visible = mevki == "K"
		elif tip >= 0 and ad == "Ten": mi.set_surface_override_material(0, ten_malzeme(tip))
		elif tip >= 0 and ad == "Sac": mi.set_surface_override_material(0, sac_malzeme(tip, mi.get_active_material(0)))
		elif tip >= 0 and ad == "Krampon": mi.set_surface_override_material(0, krampon_malzeme(no * 5 + (3 if takim > 0 else 0), mi.get_active_material(0)))
		elif renkler.has(ad):
			mi.set_surface_override_material(0, renkler[ad])
	forma_tazele()
	_ik_kur()
	if not _temas.has(_an("Kosu")): temas_olc(ap, model.find_children("*", "Skeleton3D", true, false)[0], "" if tip < 0 else ("i:" if tip >= INSAN else "y:"))
	oynat("Kaleci_Bekleme" if mevki == "K" else "Atak_Bekleme")

func _ik_kur():
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var hedefler := []
	for ad in ["HedefSol", "HedefSag", "KutupSol", "KutupSag"]:
		var m := Node3D.new(); m.name = ad; m.top_level = true; add_child(m); hedefler.append(m)
	adim = Adim.new(); adim.name = "AdimUyumu"
	adim.hedef_sol = hedefler[0]; adim.hedef_sag = hedefler[1]; adim.kutup_sol = hedefler[2]; adim.kutup_sag = hedefler[3]
	sk.add_child(adim); adim.kur(sk)
	ik = TwoBoneIK3D.new(); ik.name = "BacakIK"
	sk.add_child(ik)
	ik.set_setting_count(2)
	var kemik := [["LeftUpLeg", "LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg", "RightFoot"]]
	for i in 2:
		ik.set_root_bone_name(i, kemik[i][0]); ik.set_middle_bone_name(i, kemik[i][1]); ik.set_end_bone_name(i, kemik[i][2])
		ik.set_target_node(i, ik.get_path_to(hedefler[i]))
		ik.set_pole_node(i, ik.get_path_to(hedefler[2 + i]))
	adim.active = false; ik.active = false

# Koşu senkronu (adım 2) — "evre bükme":
# Yere basan ayağın gövdeye göre geri kayma hızı = DOGAL × oynatma hızı. Bu, oyuncunun hızına EŞİT olmalı (kayma yok).
# Bu yüzden bir ayak yerdeyken oynatma hızı = hız / DOGAL; iki ayak havadayken (uçuş) tempo ayrı ayarlanır ki
# saniyedeki adım sayısı gerçekçi kalsın (hızlandıkça yere basma kısalır, uçuş uzar — gerçek koşudaki gibi).
static var _temas := {}      # (yeni modelde "y:" önekli) animasyon adı → PackedByteArray (evre başına: 1 = en az bir ayak yerde)
static var _dogal := {}      # doğal hız (m/sn): yerdeki ayağın gövdeye göre geri kayması
static var _vurus := {}      # şut/pas hareketinde ayağın topa değdiği an (sn)
const KOSULAR := ["Kosu", "Top_Surme", "Kosu_Hafif", "Kosu_Hizli", "Depar", "Yuruyus", "Geri", "Yan_Sol", "Yan_Sag", "h_topallama"]
func _an(ad: String) -> String: return ad if tip < 0 else ("i:" if tip >= INSAN else "y:") + ad

static func temas_olc(ap: AnimationPlayer, sk: Skeleton3D, onek := ""):
	var ayak := [sk.find_bone("LeftToeBase"), sk.find_bone("RightToeBase")]
	for ad in KOSULAR:
		if not ap.has_animation(ad): continue
		var a: Animation = ap.get_animation(ad)
		var N := 96
		var y := [[], []]
		var z := [[], []]
		ap.play(ad, 0.0, 1.0); ap.speed_scale = 1.0
		for k in N:
			ap.seek(a.length * k / N, true)
			sk.force_update_all_bone_transforms()
			for i in 2:
				var p := sk.get_bone_global_pose(ayak[i]).origin
				y[i].append(p.y); z[i].append(p.x * (1.0 if ad == "Yan_Sag" else -1.0) if ad.begins_with("Yan") else (-p.z if ad == "Geri" else p.z))
		# temas: parmak yere yakın (≤2,5 cm) VE gövdeye göre geriye gidiyor (salınımda yere yakın geçen ayak sayılmaz)
		var t := PackedByteArray(); t.resize(N); var hz := []
		for k in N:
			var yer := 0
			for i in 2:
				var dz: float = z[i][(k + 1) % N] - z[i][(k - 1 + N) % N]
				if y[i][k] < (y[i] as Array).min() + 0.025 and dz < 0.0: yer = 1; hz.append(-dz / (2.0 * a.length / N))
			t[k] = yer
		_temas[onek + ad] = t; hz.sort(); _dogal[onek + ad] = DOGAL[ad] if onek == "" and DOGAL.has(ad) else (hz[hz.size() / 2] if hz.size() > 0 else 2.0)
	for ad in ["Sut_Yeni", "Plase_Yeni", "Uzun_Top"]:
		if not ap.has_animation(ad): continue
		var a2: Animation = ap.get_animation(ad); var once := [Vector3.ZERO, Vector3.ZERO]; var en := 0.0; ap.play(ad, 0.0, 1.0)
		for k in int(a2.length * 60.0):
			ap.seek(k / 60.0, true); sk.force_update_all_bone_transforms()
			for i in 2:
				var p2 := sk.get_bone_global_pose(ayak[i]).origin; var h: float = (p2 - (once[i] as Vector3)).z if k > 0 else 0.0; once[i] = p2
				if h > en: en = h; _vurus[ad] = k / 60.0
	ap.stop()

# Bir hareketi ortasından başlatır (şut ve uzun topta koşu payı atlanır; ayak topa hemen değer)
func vurus(ad: String, yedek: String, sure: float, hizi: float):
	if tip < 0 or not _vurus.has(ad): tek(yedek, sure, hizi); return
	tek(ad, sure, hizi); ap.seek(maxf(0.0, _vurus[ad] - 0.1), true)

# Hıza göre koşu türü: hafif koşu, koşu, depar (yeni model). Tür değişirken adım evresi korunur.
func _kosu_turu(h: float) -> String:
	if tip < 0: return "Kosu"
	if sakat and h < 3.6 and ap.has_animation("h_topallama"): return "h_topallama"   # 30 Ara: sakat oyuncu topallar (Model Üretme)
	if h < (1.5 if simdiki == "Yuruyus" else 1.2): return "Yuruyus"
	if h < (3.7 if simdiki == "Kosu_Hafif" else 3.3): return "Kosu_Hafif"
	return "Kosu_Hizli" if h < (6.1 if simdiki == "Kosu_Hizli" else 5.7) else "Depar"

# TOPA BAKARAK HAREKET (yalnız görüntü): topu olmayan oyuncu yavaşken yüzünü topa döner; gövde yan ya da geri adım atar.
# Oyuncunun kendi yönü (rotation.y) değişmez, bu yüzden oyun kuralları etkilenmez.
static var top_yeri := Vector3.INF
static var penalti_bekle = null
var _fren_cd := 0.0   # penaltı vurulacakken kalesini bekleyen kaleci (main her kare yazar)
func _bakis(h: float, toplu: bool, dt: float) -> String:
	var tur := ""; var hedef := 0.0
	if tip >= 0 and not toplu and not kos and not insan and mevki != "H" and not serbest and h > 0.6 and h < (3.0 if simdiki.begins_with("Yan") or simdiki == "Geri" else 2.5) and top_yeri != Vector3.INF:
		var d := top_yeri - position; var f := wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI)
		if d.length() > 1.5 and absf(f) > 2.3: tur = "Geri"; hedef = PI * signf(f)
		elif d.length() > 1.5 and absf(f) > 0.95: tur = "Yan_Sag" if f > 0.0 else "Yan_Sol"; hedef = PI / 2.0 * signf(f)
	model.rotation.y = rotate_toward(model.rotation.y, hedef, 7.0 * dt)
	return tur

# KALECİ GÖVDESİ TOPA DÖNÜK (saha.html _gkTopaBak): topu yokken yürüdüğü yöne değil topa bakar; yana ve geriye adım atar.
func _gk_bak(toplu: bool) -> bool:
	return mevki == "K" and not toplu and not serbest and top_yeri != Vector3.INF and Vector2(top_yeri.x - position.x, top_yeri.z - position.z).length() > 0.6
# Gövde yönü ile gidiş yönü arasındaki açıya göre ileri / yan / geri koşu
func _yon_kosu(h: float) -> String:
	var f := wrapf(rotation.y - atan2(hiz.x, hiz.z), -PI, PI); var e := 0.2 if simdiki == "Geri" or simdiki.begins_with("Yan") else 0.0   # sınırda titremesin
	if absf(f) < 0.95 - e: return _kosu_turu(h)
	if absf(f) > 2.3 - (e if simdiki == "Geri" else 0.0): return "Geri" if tip >= 0 else "Kosu_Geri"
	return ("Yan_Sag" if f > 0.0 else "Yan_Sol") if tip >= 0 else ("Kosu_Geri" if absf(f) > PI / 2.0 else "Kosu")

# Koşu türü en az 0,3 sn kalır; ani hızlanmada ve duruştan kalkışta hemen değişir
func _kosu_ayari(ad: String, h: float):
	if ad != simdiki and _an_t < 0.3 and simdiki in KOSULAR and absf(h - _an_h) < 1.8 and ap.has_animation(simdiki): ad = simdiki
	var dogal: float = _dogal.get(_an(ad), 2.0)
	var tablo: PackedByteArray = _temas.get(_an(ad), PackedByteArray())
	var a: Animation = ap.get_animation(ad)
	var r_s: float = h / dogal                          # yerdeyken: kaymasız tempo
	var oran := 0.5
	if tablo.size() > 0:
		var say := 0
		for v in tablo: say += v
		oran = float(say) / tablo.size()                # döngüde en az bir ayağın yerde olduğu pay
	# hedef adım temposu (adım/sn): hafif koşu 2,6 → depar 4,4
	var tempo: float = clamp(2.6 + (h - 2.5) * 0.4, 2.2, 4.4)
	var dongu: float = 2.0 / tempo                      # bir döngü = 2 adım
	var yer_suresi: float = a.length * oran / max(r_s, 0.05)
	var r_u: float = a.length * (1.0 - oran) / max(dongu - yer_suresi, 0.06)
	r_u = clamp(r_u, 0.45, max(r_s, 0.45) * 1.0 + 0.6)
	var yerde := true
	if tablo.size() > 0 and ap.current_animation == ad:
		var evre := fposmod(ap.current_animation_position / a.length, 1.0)
		yerde = tablo[int(evre * tablo.size()) % tablo.size()] == 1
	var evre0 := -1.0
	if simdiki != ad and simdiki in KOSULAR and ap.current_animation != "": evre0 = ap.current_animation_position / maxf(ap.current_animation_length, 0.01)
	oynat(ad, 0.2, clamp(r_s if yerde else r_u, 0.3, 4.0))
	if evre0 >= 0.0: ap.seek(evre0 * a.length)
	adim.k = 1.0
	adim.ileri = ileri()
	var hedef_egim: float = clamp((h - 3.0) * 0.035, 0.0, 0.16) if tip < 0 or ad in ["Kosu", "Top_Surme"] else 0.0   # yeni koşularda öne eğilme hareketin içinde
	adim.egilme = lerp(adim.egilme, hedef_egim, 0.15)
	adim.active = true; ik.active = false

func ileri() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))

# Bekleme duruşu (30 Ara): kondisyonu düşen yorgun durur; top uzaktayken bazıları ikinci bekleme duruşunda (dosyada olup oynamayan hareketler)
func bekle_ad() -> String:
	if mevki == "K": return "h_kaleci_penalti" if penalti_bekle == self and ap.has_animation("h_kaleci_penalti") else "Kaleci_Bekleme"   # penaltıda çizgide bekler (Model Üretme)
	if tip >= 0 and tip < INSAN:
		if kond < 38.0 and ap.has_animation("Yorgun"): return "Yorgun"
		if no % 3 == 1 and top_yeri != Vector3.INF and position.distance_to(top_yeri) > 28.0 and ap.has_animation("Bekleme_Yeni"): return "Bekleme_Yeni"
	return "Atak_Bekleme"

# Hız yalnız speed_scale ile verilir (play()'in özel hız parametresi 1): ikisi birden verilince tempo hızın karesi oluyordu.
func oynat(ad: String, karisim := 0.18, hizi := 1.0):
	if ap == null or not ap.has_animation(ad): return
	if simdiki != ad:
		_an_t = 0.0; _an_h = hiz.length()
		ap.play(ad, karisim, 1.0)
		simdiki = ad
	ap.speed_scale = hizi

static var yay := Callable()   # çevrimiçi maçı yöneten: tek seferlik hareket ve hakem işaretleri konuğa gider
func tek(ad: String, sure: float, hizi := 1.0):
	if ap == null: return
	if not ap.has_animation(ad): ad = "Kaleci_Bekleme" if mevki == "K" else "Atak_Bekleme"
	if yay.is_valid(): yay.call(self, "tek", {"a": ad, "sn": snappedf(sure, 0.01), "h": snappedf(hizi, 0.01)})
	ap.play(ad, 0.1, 1.0)
	ap.speed_scale = hizi
	ap.seek(0.0, true)
	simdiki = ad
	kilit = sure

# hedef: istenen yatay hız vektörü
# Koşu animasyonunun evresi (0-1); koşmuyorsa -1
func adim_evresi() -> float:
	return fposmod(ap.current_animation_position / maxf(ap.current_animation_length, 0.01), 1.0) if simdiki in KOSULAR and ap.current_animation != "" else -1.0

# GERÇEKÇİ İVME: hızlanma (hızlandıkça azalır), frenleme ve yan ivme ayrı ayrı sınırlı; ters dönen önce frenler (saha.html 2026-11-01-J)
func _ivmele(dt: float, h: Vector3):
	if mevki == "K":
		hiz += (h - hiz) * minf(1.0, (7.0 if h.length() > hiz.length() else 10.0) * dt); return
	var v := sqrt(hiz.x * hiz.x + hiz.z * hiz.z); var A := (20.0 if insan else 14.0) * ivme_kat; var D := 20.0 if insan else 15.0
	var a := h - hiz; a.y = 0.0
	if v < 0.4: hiz += a.limit_length(A * dt); return
	var u := hiz / v; var par := a.dot(u); var yan := a - u * par
	par = minf(par, maxf(1.5, A * (1.0 - v / 10.0)) * dt) if par > 0.0 else maxf(par, -D * dt)
	hiz += u * par + yan.limit_length((18.0 if insan else 14.0) * dt)

func surus(dt: float, hedef: Vector3, toplu: bool, ham := false):
	vurus_bekle = max(0.0, vurus_bekle - dt)
	kilit = max(0.0, kilit - dt)
	if kayiyor > 0.0:
		_ik_kapat()
		kayiyor -= dt; gh = hiz
		if kayiyor <= 0.0: toparlan = 0.5 if kayma_vurdu else 0.7
		hiz = hiz.move_toward(Vector3.ZERO, 7.5 * dt)
		position += hiz * dt
		_sinirla()
		return
	if dalis > 0.0:
		_ik_kapat()
		dalis -= dt
		position += dalis_yon * dt
		dalis_yon = dalis_yon.move_toward(Vector3.ZERO, 9.0 * dt)
		_sinirla()
		return
	# ham: hız çarpanları dışarıda uygulanmış istek (oynanis.gd); değilse eski sınırlar
	if not ham:
		var azami := (SURME_SPRINT if kos else SURME) if toplu else (SPRINT if kos else KOSU)
		hedef = hedef.limit_length(azami * hiz_kat)
	_ivmele(dt, hedef)
	var sp := sqrt(hiz.x * hiz.x + hiz.z * hiz.z); var hiza := 1.0
	if sp > (0.3 if insan or toplu else 0.6) and not _gk_bak(toplu):   # dönüş ataleti: gövde yeni yöne dönene kadar hız düşer
		var fark := wrapf(atan2(hiz.x, hiz.z) - rotation.y, -PI, PI)
		if toplu and absf(fark) > 2.2 and sp > 2.6 and kilit <= 0.0 and _fren_cd <= 0.0 and tip >= 0 and ap and ap.has_animation("h_fren_donus"): tek("h_fren_donus", 0.45, 1.35); _fren_cd = 2.5   # 30 Ara: topla ani geri dönüş (Model Üretme)
		rotation.y += fark * minf(1.0, dt * (11.0 if insan else 9.0))
		if ham: hiza = maxf(0.72, 1.0 - absf(fark) * 0.28) if insan else maxf(0.45, 1.0 - absf(fark) * 0.45)
	gh = hiz * hiza if sp > 0.3 else Vector3.ZERO
	position += gh * dt
	_sinirla(); insan = false
	if _gk_bak(toplu): var db := top_yeri - position; rotation.y = lerp_angle(rotation.y, atan2(db.x, db.z), clampf(7.0 * dt, 0.0, 1.0))
	_an_t += dt; _fren_cd -= dt
	if kilit <= 0.0:
		var h := hiz.length(); var bekler := simdiki in ["Atak_Bekleme", "Kaleci_Bekleme"]   # duruş ve yürüyüş en az 0,3 sn sürer (sınırda gidip gelmesin)
		if _an_t < 0.3 and not toplu and h < 1.6 and (bekler or simdiki in KOSULAR):
			if bekler: h = 0.0
			else: h = maxf(h, 0.62)
		if mevki == "K" and h < ((0.8 if simdiki == "Kaleci_Bekleme" else 0.5) if _gk_bak(toplu) else 1.5):
			oynat(bekle_ad()); _ik_kapat(); _bakis(0.0, toplu, dt)
		elif mevki == "K" and _gk_bak(toplu):
			model.rotation.y = rotate_toward(model.rotation.y, 0.0, 7.0 * dt); _kosu_ayari(_yon_kosu(h), h)
		elif h < (0.75 if simdiki == "Atak_Bekleme" else 0.45):
			oynat("Atak_Bekleme"); _ik_kapat(); _bakis(0.0, toplu, dt)
		else:
			var yb := _bakis(h, toplu, dt)
			_kosu_ayari(yb if yb != "" else ("Top_Surme" if toplu else _kosu_turu(h)), h)
	else:
		_ik_kapat(); model.rotation.y = rotate_toward(model.rotation.y, 0.0, 12.0 * dt)

func _ik_kapat():
	if adim and adim.active:
		adim.active = false; ik.active = false; adim.k = 1.0; adim.egilme = 0.0

func bak(nokta: Vector3, dt: float):
	var d := nokta - position; d.y = 0
	if d.length() > 0.1 and hiz.length() < 0.6:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), clamp(6.0 * dt, 0.0, 1.0))

func kay():
	if kayiyor > 0.0 or kilit > 0.0: return
	kayiyor = 0.75; kayma_vurdu = false
	hiz = ileri() * max(hiz.length() + 2.0, 7.5)
	tek("Kayarak_Mudahale_1", 0.95, 1.25)

func dal(yon: Vector3, alcak := false):
	dalis = 0.7
	dalis_yon = yon
	var sol: bool = yon.dot(Vector3(0, 0, 1).rotated(Vector3.UP, rotation.y + PI / 2)) > 0   # oyuncunun sol yanı
	if alcak and ap and ap.has_animation("h_kaleci_alcak_sol"):   # 30 Ara: yakın köşeye yerden şutta yana çöker (Model Üretme)
		dalis = 0.5; dalis_yon = yon * 0.6; tek("h_kaleci_alcak_sol" if sol else "h_kaleci_alcak_sag", 0.95, 1.25); return
	tek("Kaleci_Plonjon_1" if sol else "Kaleci_Plonjon_2", 1.1, 1.3)

var zip := 0.0            # kalan zıplama süresi (sn)
var serbest := false      # törende tünele/kulübeye yürüyebilir
func _sinirla():
	if serbest: return
	position.x = clamp(position.x, -56.0, 56.0)
	position.z = clamp(position.z, -37.0, 37.0)
	if zip > 0.0:   # zıplama (baraj / kafa vuruşu)
		zip = maxf(0.0, zip - get_physics_process_delta_time())
		position.y = sin(PI * (1.0 - minf(zip, 0.62) / 0.62)) * 0.5
	else: position.y = 0.0

# Kaptan bandı (saha.html sahaNoKaptanUygula): kaptanın sol pazısında sarı bant
var _bant: Node3D
func kaptan_bant(goster: bool):
	if _bant == null and goster:
		var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		if sk.find_bone("LeftArm") < 0: return
		var ba := BoneAttachment3D.new(); ba.bone_name = "LeftArm"; sk.add_child(ba)
		var mi := MeshInstance3D.new(); var t := TorusMesh.new()
		t.inner_radius = 0.058; t.outer_radius = 0.084; t.rings = 16; t.ring_segments = 6
		mi.mesh = t
		var m := StandardMaterial3D.new(); m.albedo_color = Color("#f2c230"); m.roughness = 0.6
		mi.material_override = m
		mi.position = Vector3(0, 0.16, 0); mi.scale = Vector3(1, 1.6, 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ba.add_child(mi); _bant = ba
	if _bant: _bant.visible = goster

# ── HAKEM / YAN HAKEM (adım 8c): kol işareti, bayrak, kart ──
var _kol: Node = null
var _isaret_sure := 0.0
var _bayrak: Node3D
var _kart: MeshInstance3D
func isaret(sag: Vector3, sol := Vector3.ZERO, sure := 2.0, yayma := true):
	if yayma and yay.is_valid(): yay.call(self, "is", {"a": [snappedf(sag.x, 0.01), snappedf(sag.y, 0.01), snappedf(sag.z, 0.01)], "b": [snappedf(sol.x, 0.01), snappedf(sol.y, 0.01), snappedf(sol.z, 0.01)], "sn": sure})
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	if _kol == null:
		_kol = load("res://scripts/kol_poz.gd").new(); _kol.name = "KolPoz"; sk.add_child(_kol)
	_kol.sag_yon = sag; _kol.sol_yon = sol; _isaret_sure = sure
	if _kart: _kart.remove_meta("goster")

func isaret_adim(dt: float):
	if _kart_t >= 0.0:
		_kart_t += dt; _kart.visible = _kart_t > 0.35 and _kart_t < 1.55 and simdiki == "h_hakem_kart"
		if _kart_t > 1.8: _kart_t = -1.0; _kart.visible = false
	if _kol == null: return
	_isaret_sure -= dt
	var hedef := 1.0 if _isaret_sure > 0.0 else 0.0
	_kol.agirlik = move_toward(_kol.agirlik, hedef, dt * 4.0)
	if _kart: _kart.visible = _kol.agirlik > 0.5 and _isaret_sure > 0.0 and _kart.has_meta("goster")

func _el_ek(ad: String) -> BoneAttachment3D:
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var ba := BoneAttachment3D.new(); ba.bone_name = "RightHand"; ba.name = ad; sk.add_child(ba)
	return ba

# yan hakemin sağ elinde sarı-kırmızı damalı bayrak (saha.html _yanBayrakTak)
func bayrak_tak():
	if _bayrak: return
	var ba := _el_ek("Bayrak")
	var g := Node3D.new(); ba.add_child(g); g.position = Vector3(0, 0.08, 0.02)
	var sap := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.012; cm.bottom_radius = 0.012; cm.height = 0.55; sap.mesh = cm
	var sm := StandardMaterial3D.new(); sm.albedo_color = Color(0.16, 0.16, 0.16); sap.material_override = sm
	sap.position = Vector3(0, 0.2, 0); g.add_child(sap)
	var img := Image.create(4, 3, false, Image.FORMAT_RGB8)
	for i in 4:
		for j in 3: img.set_pixel(i, j, Color("#f2d21b") if (i + j) % 2 else Color("#e1261c"))
	var bez := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.3, 0.24); bez.mesh = qm
	var bm := StandardMaterial3D.new(); bm.albedo_texture = ImageTexture.create_from_image(img); bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST; bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bez.material_override = bm; bez.position = Vector3(0.16, 0.36, 0); g.add_child(bez)
	_bayrak = ba

# hakemin elindeki kart (sarı/kırmızı)
func kart_goster(renk: Color, sure := 1.8):
	if yay.is_valid(): yay.call(self, "kg", {"c": "#" + renk.to_html(false), "sn": sure})
	if _kart == null:
		var ba := _el_ek("Kart")
		_kart = MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.09, 0.13, 0.006); _kart.mesh = bm
		_kart.material_override = StandardMaterial3D.new(); _kart.position = Vector3(0, 0.12, 0.03); ba.add_child(_kart)
	(_kart.material_override as StandardMaterial3D).albedo_color = renk
	if tip >= INSAN and ap.has_animation("h_hakem_kart"):   # cebinden çıkarıp kaldırır (0,35-1,55 sn arası elde)
		tek("h_hakem_kart", 1.8); _kart_t = 0.0; _kart.visible = false; return
	isaret(Vector3(0.15, 1.0, 0.1), Vector3.ZERO, sure, false)
	_kart.set_meta("goster", true); _kart.visible = false

var _kart_t := -1.0
# Hakemin kendi hareketi (penaltı, VAR, avantaj, kulaklık, yan hakem bayrağı); eski modelde kol işaretine düşer
func hakem_hareket(ad: String, sure: float) -> bool:
	if tip >= INSAN and ap and ap.has_animation(ad): tek(ad, sure); return true
	return false

# Tekrar (VAR / gol tekrarı): kayıttan konum + hıza uygun koşu/bekleme animasyonu; yavaş çekimde tempo da yavaşlar
func tekrar_poz(p: Vector3, ry: float, h: float, yavas: float):
	position = p; rotation.y = ry; kilit = 0.0
	if h < 0.6:
		oynat(bekle_ad()); _ik_kapat()
	else:
		_kosu_ayari(_kosu_turu(h), h)
	ap.speed_scale *= yavas

# TEKRAR: animasyon kayıttaki AYNI evrede oynar (şut, plonjon, kayma da görünür)
func an_kaydi() -> Array: return [ap.current_animation, ap.current_animation_position if ap.current_animation != "" else 0.0, position.y, rotation.x, rotation.z, model.rotation.y] if ap else ["", 0.0, 0.0, 0.0, 0.0, 0.0]
func an_uygula(a: Array, b: Array, u: float, _yeni: bool):
	if ap == null or a[0] == "" or not ap.has_animation(a[0]): return
	if simdiki != a[0] or ap.current_animation != a[0]: ap.play(a[0], 0.0, 1.0); simdiki = a[0]
	ap.speed_scale = 0.0; ap.seek(lerpf(a[1], b[1], u) if b[0] == a[0] and b[1] >= a[1] else a[1], true)
	position.y = lerpf(a[2], b[2], u); rotation.x = lerp_angle(a[3], b[3], u); rotation.z = lerp_angle(a[4], b[4], u); model.rotation.y = lerp_angle(a[5], b[5], u)
func kosu_egil(kosu: bool, h: float):
	if kosu and tip < 0: adim.k = 1.0; adim.ileri = ileri(); adim.egilme = clampf((h - 3.0) * 0.035, 0.0, 0.16); adim.active = true; ik.active = false
	else: _ik_kapat()
func an_birak(): simdiki = ""; position.y = 0.0; rotation.x = 0.0; rotation.z = 0.0; model.rotation.y = 0.0

# Çevrimiçi maçta konuk tarafı: ağdan gelen konum + çizilen hıza uygun koşu/bekleme animasyonu (saha.html odaNetKareAdimla insanAdim)
func ag_poz(p: Vector3, ry: float, h: float, dt: float):
	hiz = (p - position) / max(dt, 0.001); hiz.y = 0
	position = p; rotation.y = ry
	if kilit > 0.0: kilit -= dt; return
	if h < 0.6:
		oynat(bekle_ad()); _ik_kapat()
	else:
		_kosu_ayari(_yon_kosu(h) if _gk_bak(false) and hiz.length() > 0.3 else _kosu_turu(h), h)
