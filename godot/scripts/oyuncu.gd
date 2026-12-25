# Futbolcu: hareket (ivme + dönüş sınırı), animasyon seçimi, vuruş/kayma eylemleri.
extends Node3D

const KOSU := 5.0        # normal koşu (m/s)
const SPRINT := 7.0      # depar
const SURME := 4.5       # topla koşu
const SURME_SPRINT := 6.3
# Animasyonların ölçülen doğal hızı (araclar/anim_olc.gd): yere basan ayağın gövdeye göre geri kayma hızı.
const DOGAL := {"Kosu": 2.08, "Top_Surme": 1.80}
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

func kur(sahne: PackedScene, renkler: Dictionary):
	model = sahne.instantiate()
	add_child(model)
	for b in model.find_children("*", "BoneAttachment3D", true, false):
		b.queue_free()
	ap = model.find_child("AnimationPlayer", true, false)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var ad: String = mi.name
		if renkler.has(ad):
			mi.set_surface_override_material(0, renkler[ad])
	_ik_kur()
	if _temas.is_empty(): temas_olc(ap, model.find_children("*", "Skeleton3D", true, false)[0])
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
static var _temas := {}      # animasyon adı → PackedByteArray (evre başına: 1 = en az bir ayak yerde)

static func temas_olc(ap: AnimationPlayer, sk: Skeleton3D):
	for ad in DOGAL:
		var a: Animation = ap.get_animation(ad)
		var N := 96
		var ayak := [sk.find_bone("LeftToeBase"), sk.find_bone("RightToeBase")]
		var y := [[], []]
		var z := [[], []]
		ap.play(ad, 0.0, 1.0); ap.speed_scale = 1.0
		for k in N:
			ap.seek(a.length * k / N, true)
			sk.force_update_all_bone_transforms()
			for i in 2:
				var p := sk.global_transform * sk.get_bone_global_pose(ayak[i]).origin
				y[i].append(p.y); z[i].append(p.z)
		# temas: parmak yere yakın (≤2,5 cm) VE gövdeye göre geriye gidiyor (salınımda yere yakın geçen ayak sayılmaz)
		var t := PackedByteArray(); t.resize(N)
		for k in N:
			var yer := 0
			for i in 2:
				var dz: float = z[i][(k + 1) % N] - z[i][(k - 1 + N) % N]
				if y[i][k] < (y[i] as Array).min() + 0.025 and dz < 0.0: yer = 1
			t[k] = yer
		_temas[ad] = t
	ap.stop()

func _kosu_ayari(ad: String, h: float):
	var dogal: float = DOGAL[ad]
	var tablo: PackedByteArray = _temas.get(ad, PackedByteArray())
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
	oynat(ad, 0.2, clamp(r_s if yerde else r_u, 0.3, 4.0))
	adim.k = 1.0
	adim.ileri = ileri()
	var hedef_egim: float = clamp((h - 3.0) * 0.035, 0.0, 0.16)
	adim.egilme = lerp(adim.egilme, hedef_egim, 0.15)
	adim.active = true; ik.active = false

func ileri() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))

# Hız yalnız speed_scale ile verilir (play()'in özel hız parametresi 1): ikisi birden verilince tempo hızın karesi oluyordu.
func oynat(ad: String, karisim := 0.18, hizi := 1.0):
	if ap == null: return
	if simdiki != ad:
		ap.play(ad, karisim, 1.0)
		simdiki = ad
	ap.speed_scale = hizi

func tek(ad: String, sure: float, hizi := 1.0):
	if ap == null: return
	ap.play(ad, 0.1, 1.0)
	ap.speed_scale = hizi
	ap.seek(0.0, true)
	simdiki = ad
	kilit = sure

# hedef: istenen yatay hız vektörü
func surus(dt: float, hedef: Vector3, toplu: bool):
	vurus_bekle = max(0.0, vurus_bekle - dt)
	kilit = max(0.0, kilit - dt)
	if kayiyor > 0.0:
		_ik_kapat()
		kayiyor -= dt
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
	var azami := (SURME_SPRINT if kos else SURME) if toplu else (SPRINT if kos else KOSU)
	azami *= hiz_kat
	if hedef.length() > azami: hedef = hedef.normalized() * azami
	var fark := hedef - hiz
	var a := IVME * ivme_kat if hedef.length() > hiz.length() * 0.9 else FREN
	hiz += fark.limit_length(a * dt)
	position += hiz * dt
	_sinirla()
	# yöne dön (hız arttıkça dönüş yavaşlar)
	if hiz.length() > 0.4:
		var hedef_aci := atan2(hiz.x, hiz.z)
		var donus := (10.0 if hiz.length() < 6.0 else 6.5) * dt
		rotation.y = lerp_angle(rotation.y, hedef_aci, clamp(donus, 0.0, 1.0))
	if kilit <= 0.0:
		var h := hiz.length()
		if mevki == "K" and h < 1.5:
			oynat("Kaleci_Bekleme"); _ik_kapat()
		elif h < 0.6:
			oynat("Atak_Bekleme"); _ik_kapat()
		else:
			_kosu_ayari("Top_Surme" if toplu else "Kosu", h)
	else:
		_ik_kapat()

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

func dal(yon: Vector3):
	dalis = 0.7
	dalis_yon = yon
	tek("Kaleci_Plonjon_1" if yon.dot(Vector3(0, 0, 1).rotated(Vector3.UP, rotation.y + PI / 2)) > 0 else "Kaleci_Plonjon_2", 1.1, 1.3)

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
func isaret(sag: Vector3, sol := Vector3.ZERO, sure := 2.0):
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	if _kol == null:
		_kol = load("res://scripts/kol_poz.gd").new(); _kol.name = "KolPoz"; sk.add_child(_kol)
	_kol.sag_yon = sag; _kol.sol_yon = sol; _isaret_sure = sure
	if _kart: _kart.remove_meta("goster")

func isaret_adim(dt: float):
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
	if _kart == null:
		var ba := _el_ek("Kart")
		_kart = MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.09, 0.13, 0.006); _kart.mesh = bm
		_kart.material_override = StandardMaterial3D.new(); _kart.position = Vector3(0, 0.12, 0.03); ba.add_child(_kart)
	(_kart.material_override as StandardMaterial3D).albedo_color = renk
	isaret(Vector3(0.15, 1.0, 0.1), Vector3.ZERO, sure)
	_kart.set_meta("goster", true); _kart.visible = false

# Tekrar (VAR / gol tekrarı): kayıttan konum + hıza uygun koşu/bekleme animasyonu; yavaş çekimde tempo da yavaşlar
func tekrar_poz(p: Vector3, ry: float, h: float, yavas: float):
	position = p; rotation.y = ry; kilit = 0.0
	if h < 0.6:
		oynat("Kaleci_Bekleme" if mevki == "K" else "Atak_Bekleme"); _ik_kapat()
	else:
		_kosu_ayari("Kosu", h)
	ap.speed_scale *= yavas

# TEKRAR: animasyon kayıttaki AYNI evrede oynar (şut, plonjon, kayma da görünür)
func an_kaydi() -> Array: return [ap.current_animation, ap.current_animation_position if ap.current_animation != "" else 0.0, position.y, rotation.x, rotation.z] if ap else ["", 0.0, 0.0, 0.0, 0.0]
func an_uygula(a: Array, b: Array, u: float, _yeni: bool):
	if ap == null or a[0] == "": return
	if simdiki != a[0] or ap.current_animation != a[0]: ap.play(a[0], 0.0, 1.0); simdiki = a[0]
	ap.speed_scale = 0.0; ap.seek(lerpf(a[1], b[1], u) if b[0] == a[0] and b[1] >= a[1] else a[1], true)
	position.y = lerpf(a[2], b[2], u); rotation.x = lerp_angle(a[3], b[3], u); rotation.z = lerp_angle(a[4], b[4], u)
func kosu_egil(kosu: bool, h: float):
	if kosu: adim.k = 1.0; adim.ileri = ileri(); adim.egilme = clampf((h - 3.0) * 0.035, 0.0, 0.16); adim.active = true; ik.active = false
	else: _ik_kapat()
func an_birak(): simdiki = ""; position.y = 0.0; rotation.x = 0.0; rotation.z = 0.0

# Çevrimiçi maçta konuk tarafı: ağdan gelen konum + çizilen hıza uygun koşu/bekleme animasyonu (saha.html odaNetKareAdimla insanAdim)
func ag_poz(p: Vector3, ry: float, h: float, dt: float):
	hiz = (p - position) / max(dt, 0.001); hiz.y = 0
	position = p; rotation.y = ry
	if kilit > 0.0: kilit -= dt; return
	if h < 0.6:
		oynat("Kaleci_Bekleme" if mevki == "K" else "Atak_Bekleme"); _ik_kapat()
	else:
		_kosu_ayari("Kosu", h)
