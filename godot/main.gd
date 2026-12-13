# SAHA — Godot denemesi. Saha + stadyum, 11'e 11, top kontrolü, yapay zekâ (pres, yol kesme, destek), dokunmatik kontrol.
extends Node3D

const Top = preload("res://scripts/top.gd")
const Oyuncu = preload("res://scripts/oyuncu.gd")
const Hud = preload("res://scripts/hud.gd")
const Veri = preload("res://scripts/veri.gd")
const Giris = preload("res://scripts/giris.gd")
const Menu = preload("res://scripts/menu.gd")
const Ayarlar = preload("res://scripts/ayarlar.gd")
const Ses = preload("res://scripts/ses.gd")

const SAHA_X := 52.5
const SAHA_Z := 34.0
const MAC_DAKIKA_SN := 4.0          # 1 oyun dakikası = 4 sn (90' ≈ 6 dk)

# Dizilişler (adım 7a) — yer sırası saha.html SAHA_SLOT ile AYNI: kadro.ilk11[i] → yer i.
# Konumlar kendi kalesi x=-52.5 olan takım için (hücum +x; +z sağ kanat). Deplasman takımında x ve z ters çevrilir.
const YER := {
	"KL": Vector3(-50, 0, 0),
	"SLB": Vector3(-36, 0, -21), "STP1": Vector3(-38, 0, -7), "STP2": Vector3(-38, 0, 7), "SĞB": Vector3(-36, 0, 21),
	"SLK": Vector3(-21, 0, -23), "SĞK": Vector3(-21, 0, 23), "DOS": Vector3(-25, 0, 0), "OOS": Vector3(-21, 0, 0),
	"SF": Vector3(-6, 0, 0), "GF": Vector3(-5, 0, 6), "SLA": Vector3(-8, 0, -20), "SĞA": Vector3(-8, 0, 20),
}
const DIZILISLER := {
	"4-4-2": [["KL"], ["SLB"], ["STP1"], ["STP2"], ["SĞB"], ["SLK"], ["DOS", -7.5], ["OOS", 7.5, -2.0], ["SĞK"], ["SF", -6.0], ["GF"]],
	"4-3-3": [["KL"], ["SLB"], ["STP1"], ["STP2"], ["SĞB"], ["OOS", -12.0], ["DOS"], ["OOS", 12.0], ["SLA"], ["SF"], ["SĞA"]],
	"5-3-2": [["KL"], ["SLB", -25.0, 3.0], ["STP1", -12.0], ["STP2", 0.0, -1.5], ["STP1", 12.0], ["SĞB", 25.0, 3.0], ["OOS", -13.0, -1.0], ["DOS"], ["OOS", 13.0, -1.0], ["SF", -6.0], ["GF"]],
	"4-2-3-1": [["KL"], ["SLB"], ["STP1"], ["STP2"], ["SĞB"], ["DOS", -7.0, -2.0], ["DOS", 7.0, -2.0], ["SLK", -20.0, 7.0], ["OOS", 0.0, 7.0], ["SĞK", 20.0, 7.0], ["SF", 0.0, 2.0]],
	"4-3-2-1": [["KL"], ["SLB"], ["STP1"], ["STP2"], ["SĞB"], ["OOS", -13.0, -3.0], ["DOS", 0.0, -1.0], ["OOS", 13.0, -3.0], ["SLK", -9.0, 9.0], ["SĞK", 9.0, 9.0], ["SF", 0.0, 2.0]],
}
const YER_GRUP := {"KL": "K", "SLB": "D", "STP1": "D", "STP2": "D", "SĞB": "D", "DOS": "O", "OOS": "O", "SLK": "O", "SĞK": "O", "SF": "F", "GF": "F", "SLA": "F", "SĞA": "F"}

static func dizilis_yerleri(ad: String) -> Array:
	var d: Array = DIZILISLER.get(ad, DIZILISLER["4-4-2"])
	var sonuc := []
	for y in d:
		var p: Vector3 = YER[y[0]]
		if y.size() > 1: p.z = y[1]
		if y.size() > 2: p.x += y[2]
		sonuc.append([y[0], YER_GRUP[y[0]], p])
	return sonuc

var top
var hud
var kamera: Camera3D
var oyuncular := []
var ev := []
var dep := []
var kontrol = null                  # kullanıcının yönettiği oyuncu
var halka: MeshInstance3D
var skor := [0, 0]                  # [ev, dep]
var sure := 0.0
var durum := "baslama"              # baslama, oyun, gol, duran, bitti
var durum_sure := 0.0
var duran_oyuncu = null
var duran_tur := ""
var demo := false
var test_kam := ""   # --kam=kale | arka | yayin (ekran görüntüsü için sabit kamera)
var _karar := {}                    # yapay zekâ karar zamanlayıcıları
var _fps_t := 0.0
var _kam_hedef := Vector3.ZERO
var _kam_on := 0.0
var _duran_kam := 0.0          # duran top vurulduktan sonra kameranın kısa süre daha duran açıda kalması
var _baskici := {1: null, -1: null}
var _engelci := {1: null, -1: null}
var veri
var ses
var oyun_acik := true      # giriş ekranı açıkken maç akmaz
var giris_katman: CanvasLayer
var menu_katman: CanvasLayer
var menu
var ayarlar
var gunes: DirectionalLight3D
var ev_ad := "EV"
var dep_ad := "DEP"
var _mat := {1: {}, -1: {}}     # takım → forma/şort/tozluk malzemeleri (renk sonradan değişir)
var yon_k := 1                 # ev takımının hücum yönü (+1: x=+52,5 kalesine); devre arasında ters döner
var _ist := {"pas": 0, "sut": 0, "kapma": 0, "kaleci": 0, "out": 0}

func _ready():
	ayarlar = Ayarlar.new(); ayarlar.name = "Ayarlar"; add_child(ayarlar)
	ayarlar.degisti.connect(func(_k, _v): _ayar_uygula())
	demo = OS.get_cmdline_user_args().has("--demo")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kam="): test_kam = a.substr(6)
	_dunya()
	_saha()
	_stadyum()
	_kaleler()
	top = Top.new(); top.name = "Top"; add_child(top)
	top.gol.connect(_gol_oldu)
	top.direk.connect(_direk)
	top.out_oldu.connect(_out_oldu)
	_takimlar()
	kamera = Camera3D.new(); kamera.fov = 31.0; kamera.far = 600.0; add_child(kamera); kamera.current = true
	var cl := CanvasLayer.new(); add_child(cl)
	hud = Hud.new(); cl.add_child(hud)
	_mac_sifirla()
	_baslama_vurusu(-1)
	veri = Veri.new(); veri.name = "Veri"; add_child(veri)
	ses = Ses.new(); ses.name = "Ses"; add_child(ses); ses.kur(veri, ayarlar)
	ayarlar.degisti.connect(func(_k, _v): ses.ayar_uygula(); ses.muzik_denetle())
	if demo: ses.mac_ortami(true)
	veri.hazir.connect(_veri_hazir)
	veri.hata.connect(func(m): hud.veri_metni = "Veri: çevrimdışı (" + m + ")")
	hud.veri_metni = "Veri: test veritabanına bağlanıyor…"
	veri.baslat("res://araclar/ornek_veri.json" if OS.get_cmdline_user_args().has("--ornek") else "")
	var args := OS.get_cmdline_user_args()
	if args.has("--giris-goster") or not (demo or args.has("--giris-atla")):
		oyun_acik = false
		giris_katman = CanvasLayer.new(); giris_katman.layer = 10; add_child(giris_katman)
		var g = Giris.new(); giris_katman.add_child(g); g.kur(veri)
		g.girildi.connect(_giristen_sonra)
	if args.has("--menu-goster"):   # ekran görüntüsü testi: girişi atla, menüyü örnek veriyle aç
		veri.ad = "Azat Aslan"; veri.profil = "v_azat_aslan"; veri.kullanici_oturumu = true
		await get_tree().process_frame
		var ids := []
		var t1: Dictionary = veri.takimlar[0] if veri.takimlar.size() > 0 else {}
		var oy: Array = t1.get("oyuncular", [])
		var yedek_adlar := ["Uçar", "Bozkurt", "Akın"]
		for i in oy.size() + 3:
			var id := "p%02d" % i; ids.append(id)
			var p: Dictionary = oy[i] if i < oy.size() else {"ad": yedek_adlar[i - oy.size()], "mevki": ["STP", "OOS", "SF"][i - oy.size()], "no": str(14 + i)}
			veri.havuz[id] = {"ad": p.ad, "mevki": {"GK": "KL", "CB": "STP", "RB": "SĞB", "LB": "SLB", "CM": "OOS", "RM": "SĞK", "LM": "SLK", "ST": "SF", "RW": "SĞA", "LW": "SLA"}.get(String(p.mevki), String(p.mevki)), "guc": 38 + (i * 7) % 20, "sahip": "v_azat_aslan", "formaNo": {"n": int(p.no) if String(p.no).is_valid_int() else 0, "u": "v_azat_aslan"}}
		veri.havuz["p09"]["kaptan"] = "v_azat_aslan"
		# transfer testi: satıştaki oyuncular, ilandaki ve başlangıç oyuncularım, kadro dışı
		var pz := [["Mertens", "OOS", 72, 1400], ["Kalkan", "KL", 61, 650], ["Sönmez", "SĞB", 58, 900], ["Arda", "SF", 77, 2600], ["Doğan", "STP", 64, 1100]]
		for j in pz.size(): veri.havuz["m%d" % j] = {"ad": pz[j][0], "mevki": pz[j][1], "guc": pz[j][2], "fiyat": pz[j][3], "satista": true}
		veri.havuz["m4"]["artirma"] = {"bas": 900, "adim": 50, "bitis": veri.simdi_ms() + 3600000, "teklif": {"u": "v_fehim", "ad": "Fehimspor FK", "tutar": 1100, "ts": 2}, "gecmis": {"a": {"u": "v_mazlum", "ad": "Mazlumspor FK", "tutar": 950, "ts": 1}, "b": {"u": "v_fehim", "ad": "Fehimspor FK", "tutar": 1100, "ts": 2}}}
		for j in 11: veri.havuz["p%02d" % j]["baslangic"] = true
		veri.havuz["p12"].erase("baslangic"); veri.havuz["p12"]["alisFiyat"] = 800; veri.havuz["p12"]["katilimKaybi"] = 70; veri.havuz["p12"]["macSayisi"] = 5; veri.havuz["p12"]["puanToplam"] = 36.5
		veri.havuz["p13"]["alisFiyat"] = 1200; veri.havuz["p13"]["katilimKaybi"] = 90; veri.havuz["p13"]["satisIlan"] = {"fiyat": 1110, "bitis": veri.simdi_ms() + 2400000, "sahip": "v_azat_aslan"}
		veri.havuz["d1"] = {"ad": "Yeni Transfer", "mevki": "SLA", "guc": 69, "sahip": "v_azat_aslan", "alisFiyat": 1500, "katilimKaybi": 60}
		veri.kayit = {"para": 12500, "takimId": "t1", "dizilis": "4-4-2", "kadro": {"ilk11": ids.slice(0, 11), "yedek": ids.slice(11)}}
		if giris_katman: giris_katman.queue_free(); giris_katman = null
		await get_tree().process_frame
		_menu_goster()
		for a in args:
			if a.begins_with("--sekme="): menu._ac(a.substr(8))
			if a.begins_with("--alt="): menu._alt = a.substr(6); menu._ac("takim")
			if a.begins_with("--desen="): menu._forma = veri.forma_taslak(); menu._forma.ic.desen = a.substr(8); menu._forma.dep.desen = "yatay"; menu._ac("takim")
			if a == "--palet": menu._palet_ac("ic", "b", "İç saha · İkinci renk")
			if a.begins_with("--sec="): menu._secili = a.substr(6); menu._ac("takim")
			if a.begins_with("--diz="): await menu._dizilis_sec(a.substr(6))
			if a == "--degis": await menu._dokun("p11", "yed", -1)
			if a.begins_with("--tr="): menu._alt = "transfer"; menu._tr_alt = a.substr(5); menu._ac("takim")
			if a == "--al-sor": menu._al_sor("m0")
			if a == "--teklif-sor": menu._teklif_sor("m4")
			if a == "--bildir": _bildir("⚖ Açık artırmayı kazandın: Doğan (1.150 SL)")
			if a.begins_with("--hemen-mac="): _mac_baslat(a.substr(12))
			if a.begins_with("--ant="): set_meta("test_ant", true); _mac_baslat("ant:" + a.substr(6))
			if a == "--ikinci-yari-otomatik": set_meta("ikinci_oto", true)
			if a == "--durum-yaz": set_meta("dyaz", 0)
			if a == "--oto": set_meta("oto", true)
	_ayar_uygula()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--senaryo="): _senaryo(a.substr(10)); set_meta("kam_ani", 20)
		if a.begins_with("--ekran="): _test_ekran(a.substr(8))
	kamera.position = Vector3(0, 18, 42); _kam_hedef = Vector3(0, 0, -2); kamera.look_at(_kam_hedef)

# ───────────────────────── DÜNYA ─────────────────────────
func _dunya():
	var env := Environment.new()
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.32, 0.52, 0.82); sm.sky_horizon_color = Color(0.72, 0.8, 0.9)
	sm.ground_horizon_color = Color(0.6, 0.65, 0.68); sm.ground_bottom_color = Color(0.2, 0.22, 0.24)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm; env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_exposure = 1.05; env.tonemap_white = 6.0
	env.glow_enabled = true; env.glow_intensity = 0.25; env.glow_bloom = 0.0; env.glow_hdr_threshold = 1.2
	env.adjustment_enabled = true; env.adjustment_saturation = 0.98; env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	gunes = DirectionalLight3D.new()
	gunes.rotation_degrees = Vector3(-52, -35, 0)
	gunes.light_energy = 1.35; gunes.light_color = Color(1.0, 0.96, 0.9)
	gunes.shadow_enabled = true
	# Gölge (adım 1): 4 dilim, yakın dilim kameranın baktığı bölgeye; ince direklerin gölgesi kopmasın diye düşük bias.
	gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	gunes.directional_shadow_max_distance = 95.0
	gunes.directional_shadow_split_1 = 0.08
	gunes.directional_shadow_split_2 = 0.2
	gunes.directional_shadow_split_3 = 0.45
	gunes.directional_shadow_blend_splits = true
	gunes.directional_shadow_fade_start = 0.92
	gunes.shadow_bias = 0.02
	gunes.shadow_normal_bias = 0.6
	gunes.shadow_blur = 0.8
	add_child(gunes)

func _saha():
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new(); p.size = Vector2(150, 110)
	m.mesh = p
	var mat := ShaderMaterial.new(); mat.shader = load("res://scripts/cim.gdshader")
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _malzeme(c: Color, purus := 0.85, isik := 0.0) -> StandardMaterial3D:
	var s := StandardMaterial3D.new(); s.albedo_color = c; s.roughness = purus
	if isik > 0.0: s.emission_enabled = true; s.emission = c; s.emission_energy_multiplier = isik
	return s

func _kutu(boyut: Vector3, yer: Vector3, mat: Material, golge := true, aci := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = boyut; m.mesh = b
	m.material_override = mat; m.position = yer; m.rotation_degrees = aci
	if not golge: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m); return m

func _stadyum():
	var beton := _malzeme(Color(0.36, 0.38, 0.42), 0.95)
	var koltuk := _malzeme(Color(0.55, 0.1, 0.12), 0.8)
	# tribünler: 4 yan, eğimli
	var yanlar := [
		[Vector3(0, 0, -SAHA_Z - 7), 130.0, 0.0],
		[Vector3(-SAHA_X - 8, 0, 0), 82.0, 90.0],
		[Vector3(SAHA_X + 8, 0, 0), 82.0, -90.0],
	]
	var kalabalik := MultiMesh.new()
	kalabalik.transform_format = MultiMesh.TRANSFORM_3D
	kalabalik.use_colors = true
	var kisi := BoxMesh.new(); kisi.size = Vector3(0.48, 0.62, 0.36)
	kalabalik.mesh = kisi
	var yerler := []
	for y in yanlar:
		var t := Transform3D(Basis(Vector3.UP, deg_to_rad(y[2])), y[0])
		var eg := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(y[1], 1.0, 26.0); eg.mesh = b
		eg.material_override = koltuk
		eg.transform = t * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-28)), Vector3(0, 6.0, -11.5))
		eg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(eg)
		var arka := MeshInstance3D.new(); var b2 := BoxMesh.new(); b2.size = Vector3(y[1], 16.0, 2.0); arka.mesh = b2
		arka.material_override = beton; arka.transform = t * Transform3D(Basis(), Vector3(0, 8.0, -24.0)); add_child(arka)
		var cati := MeshInstance3D.new(); var b3 := BoxMesh.new(); b3.size = Vector3(y[1], 0.6, 16.0); cati.mesh = b3
		cati.material_override = _malzeme(Color(0.85, 0.87, 0.9), 0.6)
		cati.transform = t * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8)), Vector3(0, 17.0, -17.0)); add_child(cati)
		# LED reklam panosu
		var led := MeshInstance3D.new(); var b4 := BoxMesh.new(); b4.size = Vector3(y[1] - 14.0, 0.9, 0.25); led.mesh = b4
		led.material_override = _malzeme(Color(0.1, 0.35, 0.75), 0.4, 0.55)
		led.transform = t * Transform3D(Basis(), Vector3(0, 0.45, 2.5)); add_child(led)
		var sira := 20; var sutun := int(y[1] / 0.62)
		for r in sira:
			for c in sutun:
				if randf() < 0.12: continue
				var lx: float = -y[1] / 2.0 + 0.31 + c * 0.62 + randf_range(-0.08, 0.08)
				var ld := 1.0 + r * 1.12
				var yuk := 1.6 + ld * tan(deg_to_rad(28)) * 1.0
				yerler.append([t * Transform3D(Basis(Vector3.UP, randf_range(-0.2, 0.2)), Vector3(lx, yuk + 0.3, -ld)), r])
	kalabalik.instance_count = yerler.size()
	var renkler := [Color(0.85, 0.12, 0.12), Color(0.95, 0.95, 0.95), Color(0.12, 0.25, 0.75), Color(0.2, 0.2, 0.22), Color(0.95, 0.8, 0.2)]
	for i in yerler.size():
		kalabalik.set_instance_transform(i, yerler[i][0])
		var c: Color = renkler[0 if randf() < 0.45 else (2 if randf() < 0.5 else randi() % renkler.size())]
		kalabalik.set_instance_color(i, c.darkened(randf_range(0.0, 0.35)))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = kalabalik
	var km := StandardMaterial3D.new(); km.vertex_color_use_as_albedo = true; km.roughness = 0.9
	mmi.material_override = km; mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	# ışık kuleleri
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var kule := _kutu(Vector3(0.8, 34, 0.8), Vector3(sx * (SAHA_X + 14), 17, sz * (SAHA_Z + 16)), beton)
			kule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_kutu(Vector3(5, 3, 0.6), Vector3(sx * (SAHA_X + 14), 34.5, sz * (SAHA_Z + 16)), _malzeme(Color(1, 0.98, 0.9), 0.3, 2.5), false)
	# kamera tarafı: tribün yok (yayın kamerası burada); LED pano ve alçak duvar
	var led_y := MeshInstance3D.new(); var bl := BoxMesh.new(); bl.size = Vector3(116.0, 0.9, 0.25); led_y.mesh = bl
	led_y.material_override = _malzeme(Color(0.1, 0.35, 0.75), 0.4, 0.55); led_y.position = Vector3(0, 0.45, SAHA_Z + 4.5); led_y.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(led_y)
	# saha kenarı koyu zemin
	_kutu(Vector3(170, 0.1, 6), Vector3(0, -0.04, SAHA_Z + 6.5), _malzeme(Color(0.13, 0.3, 0.12), 1.0), false)

func _kaleler():
	var beyaz := _malzeme(Color(0.97, 0.97, 0.97), 0.35)
	var ag_sh := Shader.new()
	ag_sh.code = """shader_type spatial;
// Kale ağı: alfa kesme (alpha scissor) → ağ deseninde GÖLGE verir. Göz aralığı metre cinsinden sabit (boyut uniform'u).
render_mode cull_disabled, depth_draw_opaque;
uniform vec2 boyut = vec2(7.32, 2.44);
uniform float goz = 0.12;
void fragment(){
	vec2 m = UV * boyut / goz;
	vec2 g = abs(fract(m) - 0.5);
	vec2 fw = fwidth(m);
	float w = 0.055;
	float ip = max(1.0 - smoothstep(0.5 - w - fw.x, 0.5 - w, g.x), 0.0);
	float ip2 = max(1.0 - smoothstep(0.5 - w - fw.y, 0.5 - w, g.y), 0.0);
	float dolu = 1.0 - ip * ip2;        // ip çizgisi üstünde 1
	ALBEDO = vec3(0.93);
	ROUGHNESS = 0.9;
	ALPHA = dolu;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}"""
	for sx in [-1.0, 1.0]:
		var x: float = sx * SAHA_X
		for sz in [-1.0, 1.0]:
			var d := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.06; c.bottom_radius = 0.06; c.height = 2.44
			d.mesh = c; d.material_override = beyaz; d.position = Vector3(x, 1.22, sz * 3.66); add_child(d)
		var ust := MeshInstance3D.new(); var c2 := CylinderMesh.new(); c2.top_radius = 0.06; c2.bottom_radius = 0.06; c2.height = 7.44
		ust.mesh = c2; ust.material_override = beyaz; ust.position = Vector3(x, 2.44, 0); ust.rotation_degrees = Vector3(90, 0, 0); add_child(ust)
		# ağ: arka, üst, iki yan
		var derin := 1.9
		var parcalar := [
			[Vector2(7.32, 2.44), Vector3(x + sx * derin, 1.22, 0), Vector3(0, 90, 0)],
			[Vector2(7.32, derin), Vector3(x + sx * derin / 2.0, 2.44, 0), Vector3(90, 90, 0)],
			[Vector2(derin, 2.44), Vector3(x + sx * derin / 2.0, 1.22, 3.66), Vector3(0, 0, 0)],
			[Vector2(derin, 2.44), Vector3(x + sx * derin / 2.0, 1.22, -3.66), Vector3(0, 0, 0)],
		]
		for pc in parcalar:
			var n := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = pc[0]; n.mesh = q
			var ag := ShaderMaterial.new(); ag.shader = ag_sh; ag.set_shader_parameter("boyut", pc[0])
			n.material_override = ag; n.position = pc[1]; n.rotation_degrees = pc[2]
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			add_child(n)

# ───────────────────────── TAKIMLAR ─────────────────────────
func _forma(renk: Color, sort: Color, tozluk: Color) -> Dictionary:
	var sahne: PackedScene = load("res://assets/oyuncu.glb")
	var ornek := sahne.instantiate()
	var d := {}
	for mi in ornek.find_children("*", "MeshInstance3D", true, false):
		var orj: Material = mi.mesh.surface_get_material(0)
		if orj == null: continue
		var yeni: StandardMaterial3D = (orj as StandardMaterial3D).duplicate() if orj is StandardMaterial3D else null
		if yeni == null: continue
		if String(mi.name) == "Forma":   # desenli forma (adım 7b): doku kıvrımları + iki renk + desen
			var fm := ShaderMaterial.new(); fm.shader = load("res://scripts/forma.gdshader")
			fm.set_shader_parameter("doku", (orj as StandardMaterial3D).albedo_texture)
			fm.set_shader_parameter("renk_a", renk); fm.set_shader_parameter("renk_b", Color.WHITE); fm.set_shader_parameter("desen", 0)
			d["Forma"] = fm
			continue
		match String(mi.name):
			"Sort": yeni.albedo_color = sort
			"Tozluk": yeni.albedo_color = tozluk
			_: continue
		d[String(mi.name)] = yeni
	ornek.free()
	return d

func _yerinde_animasyon(sahne: PackedScene):
	# Kalça konum izinde yatay kayma (root motion) sıfırlanır: oyuncu yerini kod belirler.
	var o := sahne.instantiate()
	var ap: AnimationPlayer = o.find_child("AnimationPlayer", true, false)
	var donen := ["Atak_Bekleme", "Kosu", "Kosu_Geri", "Top_Surme", "Kaleci_Bekleme"]
	for ad in ap.get_animation_list():
		var a: Animation = ap.get_animation(ad)
		a.loop_mode = Animation.LOOP_LINEAR if donen.has(ad) else Animation.LOOP_NONE
		for i in a.get_track_count():
			if a.track_get_type(i) == Animation.TYPE_POSITION_3D and String(a.track_get_path(i)).ends_with(":Hips"):
				if a.track_get_key_count(i) == 0: continue
				var ilk: Vector3 = a.track_get_key_value(i, 0)
				for k in a.track_get_key_count(i):
					var v: Vector3 = a.track_get_key_value(i, k)
					a.track_set_key_value(i, k, Vector3(ilk.x, v.y, ilk.z))
	o.free()

func _takimlar():
	var sahne: PackedScene = load("res://assets/oyuncu.glb")
	_yerinde_animasyon(sahne)
	var ev_r := _forma(Color(0.82, 0.08, 0.1), Color(0.95, 0.95, 0.95), Color(0.82, 0.08, 0.1))
	var ev_k := _forma(Color(0.15, 0.8, 0.35), Color(0.1, 0.1, 0.1), Color(0.15, 0.8, 0.35))
	var dep_r := _forma(Color(0.1, 0.25, 0.8), Color(0.1, 0.25, 0.8), Color(0.95, 0.95, 0.95))
	var dep_k := _forma(Color(0.95, 0.8, 0.1), Color(0.1, 0.1, 0.1), Color(0.95, 0.8, 0.1))
	_mat = {1: ev_r, -1: dep_r}
	var yerler := dizilis_yerleri("4-4-2")
	for t in [1, -1]:
		for i in 11:
			var o = Oyuncu.new()
			o.takim = t; o.no = i + 1; o.mevki = yerler[i][1]; o.set_meta("yer", yerler[i][0])
			o.taban = yerler[i][2] * Vector3(hy(t), 1, hy(t))
			add_child(o)
			o.kur(sahne, (ev_k if o.mevki == "K" else ev_r) if t == 1 else (dep_k if o.mevki == "K" else dep_r))
			oyuncular.append(o)
			(ev if t == 1 else dep).append(o)
	halka = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.55; tm.outer_radius = 0.68; tm.rings = 32; tm.ring_segments = 6
	halka.mesh = tm; halka.scale = Vector3(1, 0.05, 1)
	halka.material_override = _malzeme(Color(1.0, 0.85, 0.15), 0.4, 1.2)
	halka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halka)
	kontrol = ev[10]

# ───────────────────────── OYUN AKIŞI ─────────────────────────
func _baslama_vurusu(baslayan: int):
	if _ilk_baslayan == -1 and devre == 1 and sure <= 0.0: _ilk_baslayan = baslayan
	if ses: ses.duduk(false)
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null
	for o in oyuncular:
		if o.dis: continue
		var p: Vector3 = o.taban
		o.position = p; o.hiz = Vector3.ZERO; o.kilit = 0.0; o.kayiyor = 0.0; o.dalis = 0.0
		o.rotation.y = PI / 2 if hy(o.takim) > 0 else -PI / 2
	var takim = ev if baslayan == 1 else dep
	var f = takim[9]
	for i in [9, 10, 8, 7, 6, 5]:
		if not takim[i].dis: f = takim[i]; break
	f.position = Vector3(-0.6 * hy(baslayan), 0, 0.3)
	var f2 = null
	for i in [10, 9, 8, 7]:
		if not takim[i].dis and takim[i] != f: f2 = takim[i]; break
	if f2 != null: f2.position = Vector3(-2.0 * hy(baslayan), 0, -6)
	top.position = Vector3(0, Top.R, 0); top.hiz = Vector3.ZERO; top.donus = Vector3.ZERO
	top.sahip = null; top.golde = false; top.disarida = false
	durum = "baslama"; durum_sure = 1.2; duran_tur = "baslama"
	duran_oyuncu = f
	if baslayan == 1: kontrol = f

func _gol_oldu(taraf: int):
	if durum != "oyun": return
	if ant_tur != "": _ant_gol = true; return
	var atan: int = taraf * yon_k               # o kaleye hücum eden takım
	var son = top.son_dokunan
	if _dolayli != null and son == _dolayli:      # dolaylı serbest vuruştan doğrudan gol olmaz: kale vuruşu
		top.golde = false
		_out_oldu(Vector3(taraf * (SAHA_X + 1.0), Top.R, top.position.z), son)
		return
	if atan == 1: skor[0] += 1
	else: skor[1] += 1
	durum = "gol"; durum_sure = 3.5
	set_meta("gol_yiyen", -atan)
	hud.goster("GOL!", 3.0)
	ses.duduk(false); ses.tribun(0.28, 4.5); ses.olay("gol", atan == 1)
	if atan == 1: ses.tezahurat(true)
	if son != null and son.takim == atan:
		istat[atan].isabet += 1
		var asist: String = String(_onceki_d.ad) if _onceki_d != null and _onceki_d != son and _onceki_d.takim == atan else ""
		_olay("pen_goal" if son == _penalti_vurucu else "goal", son, {"player2": "" if son == _penalti_vurucu else asist})
		_s("gol", son, {"fark": (skor[0] - skor[1]) * atan}); ses.anons_olay("goal", String(son.ad), {"ev": son.takim == 1, "no": int(son.forma_no) if String(son.forma_no).is_valid_int() else 0})
	elif son != null:
		_olay("og", son); _s("gol", son, {"kk": true, "fark": (skor[0] - skor[1]) * atan}); ses.anons_olay("og", String(son.ad))
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null
	if son != null and son.takim == atan: son.tek("Sevinc_Kollar_Havada", 3.0)

func _out_oldu(p: Vector3, son):
	if durum != "oyun": return
	if ant_tur != "" and not _ant_kuruluyor:
		if ANT.faz == "ucusta" or ANT.faz == "hazir": _ant_sonuc("direk" if _ant_direk else "disari")
		return
	_ist["out"] += 1
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null
	var son_takim: int = son.takim if son != null else 1
	var alan := -son_takim
	durum = "duran"; durum_sure = 1.2
	var nokta := Vector3(clamp(p.x, -SAHA_X, SAHA_X), Top.R, clamp(p.z, -SAHA_Z, SAHA_Z))
	if abs(p.z) > SAHA_Z:            # taç
		duran_tur = "tac"; nokta.z = sign(p.z) * (SAHA_Z + 0.4)
	else:
		var kendi_kalesi := -hy(alan) * SAHA_X   # alan takımın kendi kale çizgisi
		if sign(p.x) == sign(kendi_kalesi):
			duran_tur = "kale"; nokta = Vector3(sign(p.x) * (SAHA_X - 5.5), Top.R, 4.0 * sign(p.z))
		else:
			duran_tur = "korner"; nokta = Vector3(sign(p.x) * (SAHA_X - 0.3), Top.R, sign(p.z) * (SAHA_Z - 0.3))
	var takim = ev if alan == 1 else dep
	var en = null; var ed := 1e9
	for o in takim:
		if o.dis: continue
		if duran_tur == "kale" and o.mevki != "K": continue
		if duran_tur != "kale" and o.mevki == "K": continue
		var d: float = o.position.distance_to(nokta)
		if d < ed: ed = d; en = o
	duran_oyuncu = en
	en.position = nokta - Vector3(sign(nokta.x) * 0.6 if duran_tur != "tac" else 0.0, 0, sign(nokta.z) * 0.6 if duran_tur == "tac" else 0.0)
	en.hiz = Vector3.ZERO
	top.position = nokta; top.hiz = Vector3.ZERO; top.sahip = null; top.disarida = false
	if alan == 1 and not demo: kontrol = en
	if duran_tur == "korner": istat[alan].korner += 1; _olay("corner", en)
	if duran_tur == "kale" and _son_sut_takim == son_takim:
		ses.olay("kacti", son_takim == 1, {"yakin": abs(p.z) < 9.0}); _s("kacti", son, {"yakin": abs(p.z) < Top.KALE_YARI + 2.5 and p.y < 3.94})
	else: _s({"tac": "tac", "kale": "kale", "korner": "korner"}[duran_tur], en)
	if duran_tur == "korner": _s("kornerOnce", en)
	_son_sut_takim = 0
	set_meta("baraj", [])
	_degisim_uygula()

func _physics_process(dt: float):
	if not oyun_acik: return
	_fps_t += dt
	if _fps_t > 0.5:
		_fps_t = 0.0
		hud.fps_metin = "%d FPS" % Engine.get_frames_per_second()
	if hud.yeniden_bas:
		hud.yeniden_bas = false
		if demo: _mac_sifirla(); _baslama_vurusu(-1); hud.goster("YENİ MAÇ", 1.2)
		elif durum != "bitti" and durum != "devre": _duraklat(); return
	if demo and int(sure * 60.0) % 1200 == 0 and durum == "oyun": print("dk %d skor %s %s" % [int(sure / MAC_DAKIKA_SN), skor, _ist])
	hud.skor = "%s  %d - %d  %s" % [ev_ad, skor[0], skor[1], dep_ad]
	if kontrol != null and kontrol.ad != "": hud.oyuncu_metni = ("%s  %s" % [kontrol.forma_no, kontrol.ad]).strip_edges()
	hud.dakika = _saat_metni() + ("  +%d" % int(round(uzatma / HALF * 45.0)) if uzatma_verildi and uzatma > 0.0 else "")
	if ant_tur != "":
		hud.skor = "%s  ·  %s %d / %d" % [ANT_AD.get(ant_tur, "Antrenman"), "Kurtarış" if ant_tur == "kurtaris" else "Başarı", ANT.gol, ANT.deneme]
		hud.dakika = ""
	faul_cd = max(0.0, faul_cd - dt)
	for k in _kay_cd.keys(): _kay_cd[k] = max(0.0, _kay_cd[k] - dt)
	_saat_adim(dt)
	if has_meta("dyaz"):
		set_meta("dyaz", get_meta("dyaz") + 1)
		if get_meta("dyaz") % 1800 == 0: print("DURUM %s sure %.0f devre %d skor %s paused %s" % [durum, sure, devre, skor, get_tree().paused])
	match durum:
		"gol":
			durum_sure -= dt
			if durum_sure <= 0.0:
				_degisim_uygula()
				_baslama_vurusu(get_meta("gol_yiyen", -1))
		"baslama", "duran":
			durum_sure -= dt
		"devre":
			durum_sure -= dt
			if (demo or has_meta("ikinci_oto")) and durum_sure <= 0.0: _ikinci_yari()
			_kamera(dt); return
		"bitti":
			durum_sure -= dt
			if demo and durum_sure <= 0.0: _mac_sifirla(); _baslama_vurusu(-1)
			_kamera(dt); return
	_kullanici(dt)
	_yapay_zeka(dt)
	_top_kontrol(dt)
	top.adim(dt)
	_dokunus_izle()
	if ant_tur != "": _ant_adim(dt)
	_kamera(dt)
	if kontrol != null:
		halka.position = Vector3(kontrol.position.x, 0.03, kontrol.position.z)
	hud.kaleci = kontrol != null and kontrol.mevki == "K" and top.sahip != kontrol and not demo
	hud.savunma = top.sahip == null and top.son_dokunan != null and top.son_dokunan.takim == -1 or (top.sahip != null and top.sahip.takim == -1)

# Takımın hücum yönü (x ekseninde +1/-1)
func hy(t: int) -> float:
	return float(t * yon_k)

func _duran_bekliyor() -> bool:
	return durum == "baslama" or durum == "duran"

# ───────────────────────── KULLANICI ─────────────────────────
func _kullanici(dt: float):
	if demo or kontrol == null or has_meta("oto"):
		return
	var j: Vector2 = hud.joy
	var yon := Vector3(j.x, 0, j.y)
	kontrol.kos = hud.kos_basili
	if hud.degistir_bas:
		hud.degistir_bas = false
		_oyuncu_degistir()
	var toplu: bool = top.sahip == kontrol
	if kontrol.mevki == "K" and not toplu:   # kaleyi sen korursun (penaltı kurtarma): çizgide kay, tuşla seçtiğin yöne uç
		_kullanici_kaleci(dt, j)
		return
	if _duran_bekliyor():
		if kontrol == duran_oyuncu:
			kontrol.hiz = Vector3.ZERO
			if yon.length() > 0.2: kontrol.rotation.y = atan2(yon.x, yon.z)
			if durum_sure <= 0.0 and (hud.pas_bas or hud.sut_birakti >= 0.0):
				var g: float = hud.sut_birakti
				hud.pas_bas = false; hud.sut_birakti = -1.0
				durum = "oyun"; _duran_kam = 1.2
				if duran_tur == "penalti": _penalti_vur(kontrol, true, _kamera_dunya(hud.joy).z, g if g >= 0.0 else 0.5)   # penaltıda yalnız şut
				elif g >= 0.0: _sut(kontrol, g, yon)
				else: _pas(kontrol, yon)
				if duran_tur in ["tac", "korner", "kale"]: _ofs_temizle()
		else:
			hud.pas_bas = false; hud.sut_birakti = -1.0
		return
	if toplu:
		kontrol.surus(dt, yon * 8.0, true)
		if hud.pas_bas:
			hud.pas_bas = false
			_pas(kontrol, yon)
		elif hud.sut_birakti >= 0.0:
			var g2: float = hud.sut_birakti; hud.sut_birakti = -1.0
			_sut(kontrol, g2, yon)
	else:
		var hedef := yon * 8.0
		if hud.pas_basili and top.sahip != null and top.sahip.takim == -1:   # BASKI: topa otomatik yaklaş
			var t: Vector3 = top.tahmin(0.35)
			hedef = (t - kontrol.position).normalized() * 8.0
		elif hud.pas_bas and (top.sahip == null or top.sahip.takim == 1):
			pass
		hud.pas_bas = false
		if hud.sut_birakti >= 0.0:
			hud.sut_birakti = -1.0
			kontrol.kay()
		kontrol.surus(dt, hedef, false)
		if yon.length() < 0.1: kontrol.bak(top.position, dt)

func _oyuncu_degistir():
	var en = null; var ed := 1e9
	var t: Vector3 = top.tahmin(0.5)
	for o in ev:
		if o == kontrol or o.mevki == "K" or o.dis: continue
		var d: float = o.position.distance_to(t)
		if d < ed: ed = d; en = o
	if en != null: kontrol = en

# ───────────────────────── VURUŞLAR ─────────────────────────
func _pas(o, yon: Vector3):
	var bak: Vector3 = yon.normalized() if yon.length() > 0.2 else o.ileri()
	var takim = ev if o.takim == 1 else dep
	var en = null; var ep := -1e9
	for t in takim:
		if t == o or t.dis: continue
		var d: Vector3 = t.position - o.position; d.y = 0
		var m := d.length()
		if m < 3.0 or m > 55.0: continue
		var aci := bak.dot(d / m)
		if aci < 0.35: continue
		var ilerleme: float = (t.position.x - o.position.x) * hy(o.takim)
		var bos: float = min(_en_yakin_rakip(t), 8.0)
		var puan := aci * 22.0 - m * 0.3 + ilerleme * 0.45 + bos * 1.6 - _kapali(o.position, t.position, -o.takim) * 18.0
		if puan > ep: ep = puan; en = t
	var hedef: Vector3
	if en != null:
		hedef = en.position + en.hiz * 0.55
		if o.takim == 1 and not demo and o == kontrol: kontrol = en
	else:
		hedef = o.position + bak * 18.0
	var d2: Vector3 = hedef - o.position; d2.y = 0
	var mesafe: float = d2.length()
	var v: Vector3
	if mesafe > 32.0:   # havadan
		var aci2 := deg_to_rad(28.0)
		var hz := sqrt(9.81 * mesafe / sin(2.0 * aci2)) * 1.07
		v = d2.normalized() * hz * cos(aci2) + Vector3.UP * hz * sin(aci2)
	else:
		var son := 5.0
		var hz2: float = min(sqrt(son * son + 2.0 * (Top.YUVARLANMA + 0.5) * mesafe), 26.0)
		v = d2.normalized() * hz2
	_ist["pas"] += 1
	if not istat[o.takim].is_empty(): istat[o.takim].pas += 1
	ses.vurus(0.5 if mesafe > 32.0 else 0.25)
	if o.mevki == "K": _s("kaleciPas", o)
	else: _s("uzunPas" if mesafe > 32.0 else "pas", o)
	_ofs_hesapla(o.takim, o)
	o.tek("Pas", 0.45, 1.3)
	o.vurus_bekle = 0.35
	top.position = o.position + o.ileri() * 0.45 + Vector3(0, Top.R, 0)
	top.vur(v, Vector3.ZERO, o)

func _sut(o, guc: float, yon: Vector3):
	var hx: float = SAHA_X * hy(o.takim)
	var nisan_z: float = clamp(o.position.z * -0.15 + (yon.z * 3.2 if yon.length() > 0.2 else randf_range(-2.5, 2.5)), -3.4, 3.4)
	var hedef := Vector3(hx, 0, nisan_z)
	var d: Vector3 = hedef - o.position; d.y = 0
	var hz: float = lerp(15.0, 31.0, guc)
	var yuk: float = lerp(0.6, 6.0, guc * guc) + d.length() * 0.035
	var v: Vector3 = d.normalized() * hz + Vector3.UP * yuk
	var falso := Vector3(0, -sign(nisan_z - o.position.z) * 6.0 * guc, 0)
	_ist["sut"] += 1
	if not istat[o.takim].is_empty(): istat[o.takim].sut += 1
	_son_sut_takim = o.takim
	ses.vurus(0.8); _s("sut", o)
	set_meta("sut_k", [o.takim, o.position, Time.get_ticks_msec()])   # gol haritası: golü getiren şutun yeri (saha.html _sutGolK)
	_ofs_hesapla(o.takim, o)
	if o == _penalti_vurucu: _pen_bekle = 2.5
	o.tek("Kosarak_Sut" if o.hiz.length() > 2.0 else "Sut_1", 0.6, 1.25)
	o.vurus_bekle = 0.4
	top.position = o.position + o.ileri() * 0.5 + Vector3(0, Top.R, 0)
	top.vur(v, falso, o)

func _kapali(a: Vector3, b: Vector3, rakip: int) -> float:
	# a→b pas yolunda rakip var mı (0..1)
	var en := 0.0
	var takim = ev if rakip == 1 else dep
	var ab := b - a; ab.y = 0; var L := ab.length()
	if L < 0.1: return 0.0
	var u := ab / L
	for r in takim:
		if r.dis: continue
		var ar: Vector3 = r.position - a; ar.y = 0
		var t: float = clamp(ar.dot(u), 0.0, L)
		var dik := (ar - u * t).length()
		if t > 1.0 and dik < 2.5: en = max(en, 1.0 - dik / 2.5)
	return en

# ───────────────────────── TOP KONTROLÜ ─────────────────────────
func _top_kontrol(dt: float):
	if durum == "gol" or durum == "bitti": return
	var s = top.sahip
	if s != null:
		# sürme: top ayağın önünde; hızlanınca daha önde (kaptırması kolaylaşır)
		var h: float = s.hiz.length()
		var on := 0.5 + 0.32 * h / 7.0 + 0.08 * sin(Time.get_ticks_msec() * 0.012 * max(h, 1.0) / 5.0)
		var hedef: Vector3 = s.position + s.ileri() * on
		top.position = top.position.lerp(Vector3(hedef.x, Top.R, hedef.z), clamp(14.0 * dt, 0.0, 1.0))
		top.hiz = s.hiz
		# rakip baskısı: yakındaki rakip topu çalabilir
		for r in oyuncular:
			if r.takim == s.takim or r.mevki == "K" or r.dis: continue
			var d: float = r.position.distance_to(top.position)
			if r.kayiyor > 0.0:
				if d < 2.2: _kayma_temas(r)
				if top.sahip != s or durum != "oyun": return
				continue
			if d < 1.05:
				var yuz: float = r.ileri().dot((top.position - r.position).normalized())
				var olas: float = 2.2 * dt * (1.0 if yuz > 0.3 else 0.35) * (1.6 if s.kos else 1.0)
				if randf() < olas:
					_ist["kapma"] += 1
					ses.vurus(0.2); _s("kapma", r)
					top.sahip = r; top.son_dokunan = r; r.vurus_bekle = 0.0; s.vurus_bekle = 0.5
					if r.takim == 1 and not demo: kontrol = r
					return
		return
	if top.position.y > 1.9: return
	var en = null; var ed := 1e9
	for o in oyuncular:
		if o.dis or o.vurus_bekle > 0.0 or o.kayiyor > 0.0: continue
		var d: float = Vector2(o.position.x - top.position.x, o.position.z - top.position.z).length()
		var menzil := 0.8
		if o.mevki == "K" and _ceza_sahasinda(o, top.position): menzil = 1.3 if o.dalis <= 0.0 else 1.9
		elif top.position.y > 0.5: continue
		var goreli: float = (top.hiz - o.hiz).length()
		if goreli > 24.0 and o.mevki != "K": continue
		if o.mevki == "K" and top.hiz.length() > 17.0 and d > 0.85 and randf() < 0.04: continue   # sert ve köşeye: kaleci yetişemeyebilir
		if d < menzil and d < ed: ed = d; en = o
	if en != null:
		if en.mevki == "K" and top.hiz.length() > 22.0 and randf() < 0.45:   # sert şutta çelme
			ses.olay("kurtaris", en.takim == 1); _s("kurtaris", en)
			top.hiz = Vector3(-top.hiz.x * 0.3, abs(top.hiz.y) * 0.3 + 2.0, top.hiz.z * 0.4 + randf_range(-4, 4))
			top.son_dokunan = en; en.vurus_bekle = 0.4
			return
		if en.mevki == "K" and _son_sut_takim == -en.takim and top.hiz.length() > 8.0:
			istat[-en.takim].isabet += 1
			ses.olay("kurtaris", en.takim == 1); _s("kurtaris", en)
		elif en.mevki == "K" and durum == "oyun": _s("kaleciAldi", en)
		_son_sut_takim = 0
		top.sahip = en; top.son_dokunan = en
		if en.mevki == "K": en.tek("Kaleci_Top_Tutma", 0.8); _ist["kaleci"] += 1
		if en.takim == 1 and not demo: kontrol = en if en.mevki != "K" else kontrol

func _ceza_sahasinda(o, p: Vector3) -> bool:
	var kale: float = -hy(o.takim) * SAHA_X
	return abs(p.x - kale) < 16.5 and abs(p.z) < 20.16

# ───────────────────────── YAPAY ZEKÂ ─────────────────────────
func _yapay_zeka(dt: float):
	var sahip = top.sahip
	var hucum := 0
	if sahip != null: hucum = sahip.takim
	elif top.son_dokunan != null: hucum = top.son_dokunan.takim
	# her takımın baskıcısı (topa en çabuk ulaşan) ve yol kesicisi
	for t in [1, -1]:
		var takim = ev if t == 1 else dep
		var en = null; var es := 1e9; var ikinci = null; var es2 := 1e9
		for o in takim:
			if o.mevki == "K" or o.dis: continue
			var s := _varis(o)
			if s < es: ikinci = en; es2 = es; en = o; es = s
			elif s < es2: ikinci = o; es2 = s
		_baskici[t] = en
		_engelci[t] = ikinci if (sahip != null and sahip.takim != t) else null
	for o in oyuncular:
		if o.dis: continue
		if o == kontrol and not demo and not has_meta("oto"): continue
		if _duran_bekliyor():
			_duran_ai(o, dt)
			continue
		if o.mevki == "K":
			_kaleci(o, dt)
			continue
		if sahip == o:
			_topla_karar(o, dt)
			continue
		var hedef: Vector3
		var kos := false
		if sahip == null and _baskici[o.takim] == o:
			hedef = top.tahmin(min(_varis(o), 1.5)); kos = true
		elif sahip != null and sahip.takim != o.takim and _baskici[o.takim] == o:
			# pres: sürücünün gideceği yeri tahmin ederek kovala; geride kaldıysa kale tarafını kes
			var on: Vector3 = sahip.position + sahip.hiz * min(0.8, o.position.distance_to(sahip.position) / 9.0)
			var kale := Vector3(-hy(o.takim) * SAHA_X, 0, 0)
			if (o.position - kale).length() > (sahip.position - kale).length() + 1.0:
				on = sahip.position + (kale - sahip.position).normalized() * 2.5
			hedef = on; kos = true
			_ai_kayma(o, sahip, dt)
		elif sahip != null and sahip.takim != o.takim and _engelci[o.takim] == o:
			var kale2 := Vector3(-hy(o.takim) * SAHA_X, 0, 0)
			hedef = sahip.position + (kale2 - sahip.position).normalized() * 4.0; kos = true
		else:
			hedef = _bolge(o, hucum)
			kos = o.position.distance_to(hedef) > 8.0
		var fark: Vector3 = hedef - o.position; fark.y = 0
		var istek: Vector3 = fark.normalized() * min(fark.length() * 1.6, 8.0) if fark.length() > 0.4 else Vector3.ZERO
		o.kos = kos
		o.surus(dt, istek, false)
		if istek == Vector3.ZERO: o.bak(top.position, dt)

func _varis(o) -> float:
	var t := 0.0
	for i in 4:
		var p: Vector3 = top.tahmin(t)
		t = Vector2(p.x - o.position.x, p.z - o.position.z).length() / 7.0
	return t

func _bolge(o, hucum: int) -> Vector3:
	var b: Vector3 = o.taban
	var tx: float = top.position.x
	var ileri: float = 0.0
	if hucum == o.takim: ileri = 13.0 if o.mevki != "D" else 8.0
	elif hucum == -o.takim: ileri = -3.0
	var x: float = b.x * 0.55 + tx * 0.5 + ileri * hy(o.takim)
	var z: float = b.z * 0.9 + top.position.z * 0.22
	if o.mevki == "D":   # savunma hattı kendi yarısında fazla öne çıkmaz
		x = clamp(x, -50.0, 12.0) if hy(o.takim) > 0 else clamp(x, -12.0, 50.0)
	if o.mevki == "F" and hucum == o.takim:   # forvetler son savunmacı hizasına
		var son := _son_savunmaci(-o.takim)
		x = min(x, son - 0.5) if hy(o.takim) > 0 else max(x, son + 0.5)
	return Vector3(clamp(x, -50.0, 50.0), 0, clamp(z, -32.0, 32.0))

func _son_savunmaci(t: int) -> float:
	var takim = ev if t == 1 else dep
	var v := 0.0 if t == 1 else 0.0
	var ilk := true
	for o in takim:
		if o.mevki == "K" or o.dis: continue
		if ilk or (o.position.x < v if hy(t) > 0 else o.position.x > v): v = o.position.x; ilk = false
	return v

func _topla_karar(o, dt: float):
	var kale := Vector3(hy(o.takim) * SAHA_X, 0, 0)
	var mesafe: float = o.position.distance_to(kale)
	_karar[o] = _karar.get(o, 0.0) - dt
	var baski := _en_yakin_rakip(o)
	if _karar[o] <= 0.0:
		_karar[o] = randf_range(0.25, 0.5)
		if mesafe < 27.0 and abs(o.position.z) < 20.0 and (baski < 4.0 or mesafe < 18.0 or randf() < 0.3):
			_sut(o, clamp(0.4 + mesafe / 40.0, 0.5, 0.92), Vector3(0, 0, randf_range(-1, 1)))
			return
		if baski < 2.6 or (baski < 4.5 and randf() < 0.35) or randf() < 0.05:
			_pas(o, (kale - o.position).normalized().lerp(Vector3(0, 0, randf_range(-1, 1)), 0.45))
			return
	# topla ilerle: kaleye doğru, yakın rakipten kaç
	var yon: Vector3 = (kale - o.position).normalized()
	for r in (dep if o.takim == 1 else ev):
		var d: Vector3 = o.position - r.position; d.y = 0
		var m := d.length()
		if m < 6.0 and m > 0.1: yon += d / m * (6.0 - m) / 6.0 * 0.9
	o.kos = baski > 4.0
	o.surus(dt, yon.normalized() * 7.5, true)

func _en_yakin_rakip(o) -> float:
	var en := 1e9
	for r in (dep if o.takim == 1 else ev):
		if r.dis: continue
		en = min(en, r.position.distance_to(o.position))
	return en

func _kaleci(o, dt: float):
	var kale := Vector3(-hy(o.takim) * SAHA_X, 0, 0)
	if top.sahip == o:
		_karar[o] = _karar.get(o, 1.2) - dt
		o.surus(dt, Vector3.ZERO, true)
		if _karar[o] <= 0.0:
			_karar[o] = 1.2
			_pas(o, Vector3(hy(o.takim), 0, randf_range(-0.6, 0.6)))
		return
	var hedef: Vector3 = kale + (top.position - kale).normalized() * clamp(top.position.distance_to(kale) * 0.12, 1.0, 5.0)
	hedef.z = clamp(hedef.z, -3.2, 3.2)
	# şut geliyor mu: top kaleye doğru hızlı
	var v: Vector3 = top.hiz
	if top.sahip == null and sign(v.x) == sign(kale.x) and abs(v.x) > 8.0 and o.dalis <= 0.0 and _pen_bekle <= 0.0:
		var t: float = (kale.x - top.position.x) / v.x
		if t > 0.0 and t < 1.2:
			var gz: float = top.position.z + v.z * t
			if abs(gz) < 4.2 and abs(gz - o.position.z) > 1.0 and t < 0.6:
				o.dal(Vector3(0, 0, clamp((gz - o.position.z) / max(t, 0.25), -6.0, 6.0)))
				return
			hedef.z = clamp(gz, -3.4, 3.4)
	var fark: Vector3 = hedef - o.position; fark.y = 0
	o.kos = fark.length() > 3.0
	o.surus(dt, fark.normalized() * min(fark.length() * 3.0, 7.0) if fark.length() > 0.2 else Vector3.ZERO, false)
	o.bak(top.position, dt)

func _duran_ai(o, dt: float):
	if o == duran_oyuncu:
		o.hiz = Vector3.ZERO
		o.bak(top.position + Vector3(hy(o.takim) * 10.0, 0, -sign(top.position.z) * 10.0), dt)
		if duran_tur == "serbest" or duran_tur == "penalti": o.bak(Vector3(hy(o.takim) * SAHA_X, 0, 0), dt)
		if durum_sure <= 0.0 and (o.takim == -1 or demo or has_meta("oto")):
			durum = "oyun"; _duran_kam = 1.2
			var kale := Vector3(hy(o.takim) * SAHA_X, 0, 0)
			match duran_tur:
				"korner": _pas(o, Vector3(0, 0, -sign(o.position.z)))
				"penalti": _penalti_vur(o, false, 0.0, 0.0)
				"serbest":
					_s("serbest", o)
					if _dolayli == null and o.position.distance_to(kale) < 30.0 and abs(o.position.z) < 20.0: _sut(o, randf_range(0.65, 0.85), Vector3(0, 0, randf_range(-1, 1)))
					else: _pas(o, (kale - o.position).normalized().lerp(Vector3(0, 0, randf_range(-1, 1)), 0.35))
				_: _pas(o, Vector3(hy(o.takim), 0, 0))
			if duran_tur in ["tac", "korner", "kale"]: _ofs_temizle()   # Kural 11: taç, korner ve kale vuruşundan ofsayt olmaz
		return
	var hedef := _bolge(o, duran_oyuncu.takim if duran_oyuncu != null else 0)
	if o.mevki == "K": hedef = Vector3(-hy(o.takim) * (SAHA_X - 1.0), 0, 0)
	hedef = _duran_hedef(o, hedef)
	var fark: Vector3 = hedef - o.position; fark.y = 0
	o.kos = false
	o.surus(dt, fark.normalized() * min(fark.length(), 5.0) if fark.length() > 0.5 else Vector3.ZERO, false)
	if fark.length() <= 0.5: o.bak(top.position, dt)

# ───────────────────────── KAMERA ─────────────────────────
func _kamera(dt: float):
	match test_kam:
		"kale": kamera.position = Vector3(43.0, 3.2, 10.5); kamera.look_at(Vector3(52.0, 0.8, 0.5)); return
		"arka": kamera.position = Vector3(61.0, 3.4, 3.5); kamera.look_at(Vector3(48.0, 0.0, -1.0)); return
		"oyuncu":   # yakın yan kamera: topu süren / topa en yakın oyuncuyu yandan, alçaktan izler
			var hd = top.sahip if top.sahip != null else _baskici[1]
			if hd != null:
				var hedef_k: Vector3 = hd.position + Vector3(0, 1.1, 6.5)
				kamera.position = kamera.position.lerp(hedef_k, 0.2) if kamera.position.distance_to(hedef_k) < 8.0 else hedef_k
				kamera.look_at(hd.position + Vector3(0, 0.8, 0))
			return
		"yan": kamera.position = Vector3(52.5, 1.6, 9.0); kamera.look_at(Vector3(53.5, 0.6, 0.0)); return
	# Yayın kamerası (adım 3): tribünde (taç çizgisinin DIŞINDA, z≈46), topu yumuşak izler, hücum yönünde önden boşluk bırakır.
	# Top yakın taç çizgisine (kameraya doğru) geldikçe kamera yükselir ve geri çekilir; top ve oyuncular kadrajda kalır.
	var tp: Vector3 = top.position
	var yon := 0.0
	if top.sahip != null: yon = hy(top.sahip.takim)
	elif top.son_dokunan != null and top.hiz.length() > 3.0: yon = sign(top.hiz.x)
	_kam_on = lerp(_kam_on, yon * 5.0, clamp(1.2 * dt, 0.0, 1.0))
	var yakin: float = clamp((tp.z - 18.0) / 16.0, 0.0, 1.0)       # 0: orta, 1: yakın taç çizgisi
	var hedef := Vector3(clamp(tp.x + _kam_on, -46.0, 46.0), 0, clamp(tp.z, -30.0, 34.0))
	var yer := Vector3(hedef.x, 14.5 + yakin * 5.5, 39.0 + yakin * 5.0)
	var bak := Vector3(hedef.x, 0.0, hedef.z * 0.8 - 2.0 + yakin * 2.0)
	var fov := 29.0 + yakin * 3.0
	if _duran_bekliyor() or (durum == "oyun" and _duran_kam > 0.0):
		var dk := _duran_kamera()
		if dk.size() > 0: yer = dk[0]; bak = dk[1]; fov = dk[2]
	if durum == "oyun": _duran_kam = max(0.0, _duran_kam - dt)
	_kam_hedef = _kam_hedef.lerp(bak, clamp(2.8 * dt, 0.0, 1.0))
	kamera.position = kamera.position.lerp(yer, clamp(2.4 * dt, 0.0, 1.0))
	kamera.fov = lerp(kamera.fov, fov, clamp(2.0 * dt, 0.0, 1.0))
	if has_meta("kam_ani") and get_meta("kam_ani") > 0:   # test senaryosu: kamera yumuşatmasız yerine otursun
		set_meta("kam_ani", get_meta("kam_ani") - 1); kamera.position = yer; _kam_hedef = bak; kamera.fov = fov; kamera.look_at(bak)
	kamera.look_at(_kam_hedef)

# Duran top kamerası: [konum, bakış noktası, fov] — boş dizi: yayın kamerası
func _duran_kamera() -> Array:
	var tp: Vector3 = top.position
	match duran_tur:
		"korner":
			var kale := Vector3(sign(tp.x) * (SAHA_X - 6.0), 0, 0)
			var dis := Vector3(tp.x - kale.x, 0, tp.z).normalized()
			return [tp + dis * 9.0 + Vector3(0, 6.5, 0), kale + Vector3(0, 0, -sign(tp.z) * 2.0), 40.0]
		"kale":
			var x0: float = sign(tp.x) * SAHA_X
			return [Vector3(x0 + sign(tp.x) * 10.0, 9.0, tp.z * 0.5), Vector3(tp.x - sign(tp.x) * 30.0, 0, 0), 48.0]
		"tac":
			if tp.z > 0:   # yakın taç: kameranın önü; daha yüksek ve geniş
				return [Vector3(tp.x, 21.0, 46.0), Vector3(tp.x, 0, tp.z - 9.0), 36.0]
			return [Vector3(tp.x, 15.0, 40.0), Vector3(tp.x, 0, tp.z + 6.0), 31.0]
		"baslama":
			return [Vector3(0, 18.0, 42.0), Vector3(0, 0, -2.0), 38.0]
		"penalti", "serbest":
			if duran_oyuncu == null: return []
			var kale := Vector3(hy(duran_oyuncu.takim) * SAHA_X, 0, 0)
			var u: Vector3 = kale - Vector3(tp.x, 0, tp.z); var m := u.length(); u = u / max(m, 0.1)
			if duran_tur == "penalti": return [Vector3(tp.x, 0, tp.z) - u * 9.0 + Vector3(0, 3.6, 2.2), kale + Vector3(0, 1.0, 0), 34.0]
			if m > 40.0: return []
			return [Vector3(tp.x, 0, tp.z) - u * 12.0 + Vector3(0, 6.0, 4.0), Vector3(tp.x, 0, tp.z) + u * min(m, 26.0), 42.0]
	return []

# Ekran görüntüsü senaryoları (test)
func _senaryo(ad: String):
	match ad:
		"yakin":   # top yakın taç çizgisinde, oyunda
			durum = "oyun"
			top.position = Vector3(12.0, Top.R, 32.5); top.hiz = Vector3(3.0, 0, 0.6)
			ev[7].position = Vector3(9.0, 0, 30.0); dep[6].position = Vector3(15.0, 0, 29.0); ev[9].position = Vector3(18.0, 0, 26.0)
		"tac":
			durum = "oyun"
			_out_oldu(Vector3(-8.0, Top.R, 34.8), dep[5])
		"korner":
			durum = "oyun"
			_out_oldu(Vector3(53.2, Top.R, 12.0), dep[2])
		"kale":
			durum = "oyun"
			_out_oldu(Vector3(-53.2, Top.R, 6.0), ev[9])
		"penalti":   # ev forveti ceza sahasında arkadan düşürülür
			durum = "oyun"; ev[9].position = Vector3(41.0, 0, 3.0); dep[3].position = Vector3(40.0, 0, 3.4)
			top.sahip = ev[9]; top.position = Vector3(41.5, Top.R, 3.0); top.son_dokunan = ev[9]
			_faul(ev[9], dep[3], true)
			print("SENARYO penalti tur=%s vurucu=%s olay=%s" % [duran_tur, duran_oyuncu.no, olaylar])
		"serbest":   # kaleye ~25 m, sert olmayan faul → baraj
			durum = "oyun"; ev[8].position = Vector3(28.0, 0, -6.0); dep[4].position = Vector3(27.0, 0, -6.5)
			top.sahip = ev[8]; top.position = Vector3(28.5, Top.R, -6.0); top.son_dokunan = ev[8]
			_faul(ev[8], dep[4], false)
			print("SENARYO serbest tur=%s baraj=%d olay=%s" % [duran_tur, get_meta("baraj", []).size(), olaylar])
		"ofsayt":    # ev[9] son ikinci savunmacının 4 m önünde; orta saha ona pas verir
			durum = "oyun"
			for i in 11:
				var q = dep[i]
				if q.mevki != "K": q.position = Vector3(18.0 - (0.0 if q.mevki == "D" else 6.0), 0, -15.0 + i * 3.0)
			dep[0].position = Vector3(51.0, 0, 0)
			for q in ev: if q.mevki != "K": q.position = Vector3(-10.0, 0, q.position.z)
			ev[9].position = Vector3(24.0, 0, -26.0); ev[6].position = Vector3(8.0, 0, -26.0)
			top.sahip = ev[6]; top.position = Vector3(8.5, Top.R, -26.0); top.son_dokunan = ev[6]
			_pas(ev[6], Vector3(1, 0, 0))
			print("SENARYO ofsayt adaylar=%s" % [_ofs_aday.map(func(o): return o.no)]); set_meta("test_ofs", true)
		"degisim":   # top oyundayken istenen değişiklik ilk ölü topta uygulanır
			durum = "oyun"
			yedekler[1] = [{"ad": "Kıvanç", "no": "14", "id": "y1"}, {"ad": "Batuhan", "no": "18", "id": "y2"}]
			ev[8].ad = "Mertens"
			print("SENARYO degisim istek=", degisim_iste(ev[8], 1), " sira=", deg_kuyruk.size(), " ad=", ev[8].ad)
			_out_oldu(Vector3(-8.0, Top.R, 34.8), dep[5])
			print("SENARYO degisim sonra sira=", deg_kuyruk.size(), " ad=", ev[8].ad, " no=", ev[8].forma_no, " hak=", deg_hak[1], " olay=", olaylar.back(), " yedek=", yedekler[1].size())
		"kart":      # Kural 12 olasılıkları (saha.html kartVer, VAR yok): 4000 sert / hafif faulde dağılım
			var p = dep[5]
			for agir in [true, false]:
				var say := {"yok": 0, "sari": 0, "kirmizi": 0}
				for i in 4000:
					p.sari = 0; p.dis = false; olaylar = []
					_kart_ver(p, agir)
					say["kirmizi" if p.dis else ("sari" if p.sari > 0 else "yok")] += 1
				print("SENARYO kart agir=%s %s" % [agir, say])
			p.dis = false; p.visible = true; p.sari = 0; olaylar = []; istat = {1: bos_istat(), -1: bos_istat()}
		"kayma":     # kayarak müdahale teması: önden / arkadan 2000 deneme
			for arkadan in [false, true]:
				var say := {"kapma": 0, "faul": 0}
				for i in 2000:
					durum = "oyun"; faul_cd = 0.0
					var s = dep[9]; var r = ev[3]
					s.position = Vector3(0, 0, 0); s.rotation.y = PI / 2 if not arkadan else -PI / 2; s.hiz = Vector3(4 if not arkadan else -4, 0, 0)
					top.sahip = s; top.position = Vector3(0.5 if not arkadan else -0.5, Top.R, 0)
					r.position = Vector3(1.6, 0, 0); r.hiz = Vector3(-7.5, 0, 0); r.kayma_vurdu = false; r.dis = false; r.sari = 0
					istat[-1].faul = 0
					_kayma_temas(r)
					say["faul" if durum == "duran" else "kapma"] += 1
				print("SENARYO kayma arkadan=%s %s" % [arkadan, say])
			durum = "oyun"; olaylar = []; istat = {1: bos_istat(), -1: bos_istat()}; ev[3].visible = true; ev[3].position = ev[3].taban

# ───────────────────────── VERİTABANI (adım 4) ─────────────────────────
func _tr_buyuk(m: String) -> String:
	return m.replace("i", "İ").replace("ı", "I").to_upper()

func _kisa(ad: String) -> String:
	var t := ad.strip_edges().split(" ")[0]
	return _tr_buyuk(t.substr(0, 3)) if t != "" else "?"

func _veri_hazir(takimlar: Array, lig_adi: String):
	if takimlar.size() < 2:
		hud.veri_metni = "Veri: en az 2 takım gerekli"; return
	var ev_t: Dictionary = takimlar[0]; var dep_t: Dictionary = takimlar[1]
	for a in OS.get_cmdline_user_args():
		for t in takimlar:
			if a == "--ev=" + t.id: ev_t = t
			if a == "--dep=" + t.id: dep_t = t
	_takimlari_kur(ev_t, dep_t)
	hud.veri_metni = "%s · %s" % [lig_adi, {"hazir": "test veritabanı", "ornek": "örnek veri (yerel)"}.get(veri.durum, veri.durum)]

func _takimlari_kur(ev_t: Dictionary, dep_t: Dictionary):
	ev_ad = _kisa(ev_t.ad); dep_ad = _kisa(dep_t.ad)
	_dizilis_uygula(ev, String(ev_t.get("dizilis_kendi", ev_t.get("dizilis", "4-4-2"))))
	_dizilis_uygula(dep, String(dep_t.get("dizilis", "4-4-2")))
	# deplasman forması: iç saha rengi ev sahibine çok yakınsa deplasman forması giyilir
	var dep_renk: Color = dep_t.ic; var dep_sort: Color = dep_t.sort; var dep_2: Color = dep_t.get("ic2", Color.WHITE); var dep_d: String = dep_t.get("ic_desen", "duz")
	if _renk_farki(dep_t.ic, ev_t.ic) < 0.35: dep_renk = dep_t.dep; dep_sort = dep_t.sort_dep; dep_2 = dep_t.get("dep2", Color.BLACK); dep_d = dep_t.get("dep_desen", "duz")
	_boya(1, ev_t.ic, ev_t.sort, ev_t.get("ic2", Color.WHITE), ev_t.get("ic_desen", "duz")); _boya(-1, dep_renk, dep_sort, dep_2, dep_d)
	for o in oyuncular: o.ad = ""; o.forma_no = ""
	_isimler(ev, ev_t.oyuncular); _isimler(dep, dep_t.oyuncular)
	for t in [1, -1]:   # kulübe: ilk 11 dışındakiler (saha.html yedekler, en çok 7)
		var l: Array = (ev_t if t == 1 else dep_t).oyuncular
		var sahadaki := (ev if t == 1 else dep).map(func(o): return o.ad)
		yedekler[t] = l.filter(func(p): return not p.get("ilk11", false) and not sahadaki.has(p.ad)).slice(0, 7)

func _renk_farki(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()

const DESEN_KOD := {"duz": 0, "dikey": 1, "yatay": 2, "yarim": 3, "bant": 4, "capraz": 5}
func _boya(t: int, forma: Color, sort: Color, forma2 := Color.WHITE, desen := "duz"):
	var m: Dictionary = _mat[t]
	if m.has("Forma"):
		m["Forma"].set_shader_parameter("renk_a", forma); m["Forma"].set_shader_parameter("renk_b", forma2)
		m["Forma"].set_shader_parameter("desen", DESEN_KOD.get(desen, 0))
	if m.has("Tozluk"): m["Tozluk"].albedo_color = forma
	if m.has("Sort"): m["Sort"].albedo_color = sort

# İlk 11 mevkilere göre yerleşir: GK → kaleci, savunma → D, orta saha → O, forvet → F; kalan boşluklar sırayla
func _isimler(takim: Array, liste: Array):
	if liste.any(func(p): return int(p.get("yer", -1)) >= 0):   # kendi kadro: ilk11[i] → yer i (saha.html SAHA_SLOT)
		for p in liste:
			var yi := int(p.get("yer", -1))
			if yi >= 0 and yi < takim.size(): takim[yi].ad = p.ad; takim[yi].forma_no = p.no; takim[yi].havuz_id = String(p.get("id", ""))
		return
	var grup := {"K": [], "D": [], "O": [], "F": []}
	var kalan := []
	for p in liste:
		if not p.ilk11: continue
		var m := String(p.mevki).to_upper()
		var g := ""
		if m in ["GK", "K", "KL", "KAL"]: g = "K"
		elif m in ["CB", "RB", "LB", "RWB", "LWB", "D", "DEF", "SB", "STP", "SĞB", "SLB", "SGB", "LIB"] or m.contains("BEK"): g = "D"
		elif m in ["CM", "DM", "AM", "RM", "LM", "CDM", "CAM", "O", "MID", "OS", "OOS", "DOS", "MOS", "KOS", "SĞO", "SLO", "SGO"]: g = "O"
		elif m in ["ST", "CF", "RW", "LW", "F", "FW", "FV", "SF", "SĞK", "SLK", "SGK", "KANAT"]: g = "F"
		if g != "": grup[g].append(p)
		else: kalan.append(p)
	for o in takim:
		var g2: Array = grup[o.mevki]
		var p = g2.pop_front() if g2.size() > 0 else (kalan.pop_front() if kalan.size() > 0 else null)
		if p == null:
			for k in ["F", "O", "D"]:
				if grup[k].size() > 0 and o.mevki != "K": p = grup[k].pop_front(); break
		if p != null: o.ad = p.ad; o.forma_no = p.no; o.havuz_id = String(p.get("id", ""))

func _giristen_sonra():
	giris_katman.queue_free(); giris_katman = null
	await veri.kayit_oku()
	_menu_goster()
	if veri.ad != "": hud.goster("Hoş geldin " + String(veri.ad).split(" ")[0], 1.6)

# ───────────────────────── MENÜ (adım 6) ─────────────────────────
func _menu_goster():
	oyun_acik = false
	hud.visible = false
	if ses:
		ses.mac_ortami(false)
		if not ses._yuklendi: ses.veri_yukle()
		else: ses.muzik_denetle()
	if menu_katman == null:
		menu_katman = CanvasLayer.new(); menu_katman.layer = 8; add_child(menu_katman)
		menu = Menu.new(); menu_katman.add_child(menu); menu.kur(veri, ayarlar)
		menu.mac_baslat.connect(_mac_baslat)
		var dongu := Timer.new(); dongu.wait_time = 5.0; dongu.autostart = true; add_child(dongu)
		dongu.timeout.connect(_ekonomi_dongu)
		menu.cikis_istendi.connect(_cikis)
		veri.hazir.connect(func(_t, _l): if menu: menu.tazele())
	else:
		menu_katman.visible = true; menu.tazele()

func _mac_baslat(tur: String):
	var ant := ""
	if tur.begins_with("ant:"): ant = tur.substr(4); tur = "rastgele"
	ant_tur = ""
	var takimlar: Array = veri.takimlar
	var ev_t: Dictionary = veri.benim_takim()
	if ev_t.is_empty() and takimlar.size() > 0: ev_t = takimlar[0]
	var dep_t: Dictionary = {}
	if tur == "rastgele":
		var digerleri := takimlar.filter(func(t): return t.id != ev_t.get("id", ""))
		if digerleri.size() > 0: dep_t = digerleri[randi() % digerleri.size()]
	if dep_t.is_empty():   # serbest maç ya da lig yok: antrenman takımı
		var ad_l := []
		for i in 11: ad_l.append({"ad": "Antrenman %d" % (i + 1), "no": str(i + 1), "mevki": ["KL", "STP", "STP", "STP", "STP", "OOS", "OOS", "OOS", "OOS", "SF", "SF"][i], "ilk11": true})
		dep_t = {"id": "_antrenman", "ad": "Antrenman", "ic": Color(0.55, 0.58, 0.62), "dep": Color(0.95, 0.95, 0.95), "sort": Color(0.2, 0.2, 0.22), "sort_dep": Color(0.2, 0.2, 0.22), "oyuncular": ad_l}
	if not ev_t.is_empty():
		ev_t = ev_t.duplicate(); ev_t["oyuncular"] = veri.benim_kadrom() if veri.benim_kadrom().size() > 0 else ev_t.oyuncular
		if veri.kendi_kadro_var(): ev_t["dizilis_kendi"] = veri.dizilis()
		_takimlari_kur(ev_t, dep_t)
	menu_katman.visible = false
	hud.visible = true
	_mac_sifirla()
	hud.duraklat_simge = true
	ses.ev_slug = Ses.slug(String(ev_t.get("ad", "")))
	ses.mac_ortami(true); ses.anlatim = ant == ""
	if ant == "": ses.mac_onu()
	_baslama_vurusu(-1)
	oyun_acik = true
	if ant != "": _ant_basla(ant)
	else: get_tree().create_timer(2.6).timeout.connect(func(): _s("basla"))

func _cikis():
	veri.cikis()
	if menu_katman: menu_katman.queue_free(); menu_katman = null; menu = null
	giris_katman = CanvasLayer.new(); giris_katman.layer = 10; add_child(giris_katman)
	var g = Giris.new(); giris_katman.add_child(g); g.kur(veri)
	g.girildi.connect(_giristen_sonra)

func _ayar_uygula():
	if hud: hud.fps_goster = ayarlar.al("fps", true)
	var q: String = ayarlar.al("kalite", "orta")
	if gunes:
		gunes.shadow_enabled = q != "dusuk" or true
		gunes.directional_shadow_max_distance = {"dusuk": 55.0, "orta": 95.0, "yuksek": 120.0}[q]
		gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == "dusuk" else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if q == "dusuk" else (Viewport.MSAA_4X if q == "yuksek" else Viewport.MSAA_2X)
	RenderingServer.directional_shadow_atlas_set_size({"dusuk": 1024, "orta": 2048, "yuksek": 4096}[q], true)

func _dizilis_uygula(takim: Array, ad: String):
	var y := dizilis_yerleri(ad)
	for i in 11:
		var o = takim[i]
		o.mevki = y[i][1]; o.set_meta("yer", y[i][0])
		o.taban = y[i][2] * Vector3(hy(o.takim), 1, hy(o.takim))


# Ekonomi döngüsü (saha.html satisIlanlariniTamamla / artirmaDenetle, 5 sn): menü açıkken bakiye ve havuz tazelenir,
# süresi dolan kendi satış ilanlarım tamamlanır. Maç sırasında çalışmaz (takılma olmasın).
var _ekonomi_t := 0.0
var _ekonomi_suruyor := false
func _ekonomi_dongu():
	if _ekonomi_suruyor or oyun_acik or menu_katman == null or not menu_katman.visible or not veri.kendi_kadro_var() or veri.durum == "ornek": return
	_ekonomi_suruyor = true
	if Time.get_unix_time_from_system() - _ekonomi_t > 15.0:
		_ekonomi_t = Time.get_unix_time_from_system()
		await veri.tazele_ekonomi()
		if menu and not menu.has_meta("onay_acik") and not menu._mesgul: menu.tazele()
	var n: int = await veri.satislari_tamamla()
	if n > 0 and menu: menu.tazele(); _bildir("Satış tamamlandı: SL hesabına geçti")
	var b: Array = await veri.artirma_denetle()
	for m in b: _bildir(m)
	if b.size() > 0: await veri.tazele_ekonomi(); if menu: menu.tazele()
	_ekonomi_suruyor = false

# Menü üstünde kısa bildirim (saha.html sahaBildir)
func _bildir(m: String):
	if menu == null: return
	var l := Label.new(); l.text = m; l.add_theme_font_size_override("font_size", 17); l.add_theme_color_override("font_color", Color("#06140b"))
	var p := PanelContainer.new(); var sb := StyleBoxFlat.new(); sb.bg_color = Color("#9be15d"); sb.set_corner_radius_all(12)
	sb.content_margin_left = 16; sb.content_margin_right = 16; sb.content_margin_top = 8; sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb); p.add_child(l)
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.offset_top = 70; p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu_katman.add_child(p)
	get_tree().create_timer(3.2).timeout.connect(p.queue_free)

# ═════════════════════════ MAÇ KURALLARI (adım 8) ═════════════════════════
# saha.html'den birebir: uzatmaVer / devreArasi / bitir (saat, uzatma), faul / kartVer / _kirmiziUygula / dogsoMu (Kural 12),
# kayarak müdahale teması (_kaymaAdim), aiKaymaDene, ofsaytHesapla / ofsaytCal (Kural 11), duran top (serbest, penaltı),
# oyuncu değişikliği (5 hak, ilk ölü topta), olayEkle (Puan Tablosu şeması), istatistik. VAR ayrı adımda (8b).
const HALF := 45.0 * MAC_DAKIKA_SN
const DURMA_OYUN_SN := 6.0
var devre := 1
var uzatma := 0.0                 # oyun saniyesi
var uzatma_verildi := false
var durma := {1: 0.0, 2: 0.0}     # futbol saniyesi
var _ilk_baslayan := -1
var istat := {1: {}, -1: {}}
var olaylar := []
var faul_cd := 0.0
var _ofs_takim := 0
var _ofs_aday := []
var _ofs_pasci = null
var _son_d = null
var _onceki_d = null
var _dolayli = null               # dolaylı serbest vuruşu kullanan: başkası dokunmadan atılan gol geçersiz
var _penalti_vurucu = null
var _pen_bekle := 0.0             # Kural 7: verilen penaltı süre dolsa da sonuçlanır
var _son_sut_takim := 0
var _kay_cd := {}
var deg_hak := {1: 5, -1: 5}
var deg_kuyruk := []              # [{p, yedek}] — ilk ölü topta uygulanır
var yedekler := {1: [], -1: []}
var cikanlar := {1: [], -1: []}
var mac_katman: CanvasLayer
var _mac_panel: Control

static func bos_istat() -> Dictionary:
	return {"sut": 0, "isabet": 0, "korner": 0, "faul": 0, "sari": 0, "kirmizi": 0, "sahiplik": 0.0, "ofsayt": 0, "pas": 0}

func _yon_ayarla(k: int):
	if k == yon_k: return
	yon_k = k
	for o in oyuncular: o.taban = Vector3(-o.taban.x, o.taban.y, -o.taban.z)

func _mac_sifirla():
	_yon_ayarla(1)
	devre = 1; uzatma = 0.0; uzatma_verildi = false; durma = {1: 0.0, 2: 0.0}
	istat = {1: bos_istat(), -1: bos_istat()}; olaylar = []; faul_cd = 0.0
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null; _pen_bekle = 0.0; _son_d = null; _onceki_d = null; _son_sut_takim = 0
	deg_hak = {1: 5, -1: 5}; deg_kuyruk = []; cikanlar = {1: [], -1: []}; _kay_cd = {}
	for o in oyuncular:
		o.sari = 0; o.dis = false; o.visible = true
	skor = [0, 0]; sure = 0.0
	_ilk_baslayan = -1
	_panel_kapat()

# ── saat ──
func mac_saniye() -> float:
	var bas := HALF if devre == 2 else 0.0
	return (2700.0 if devre == 2 else 0.0) + max(0.0, sure - bas) / HALF * 2700.0

func mac_dakika() -> int:
	var bas := HALF if devre == 2 else 0.0
	var oran: float = min(1.0, max(0.0, sure - bas) / HALF)
	var dk := int(round((45.0 if devre == 2 else 0.0) + oran * 45.0))
	if devre == 2: dk = max(46, dk)
	return clampi(dk, 1, 90)

func mac_ek_dakika() -> int:
	var gecen := sure - (HALF if devre == 2 else 0.0)
	if gecen <= HALF: return 0
	return max(1, int(ceil((gecen - HALF) / HALF * 45.0)))

func _saat_metni() -> String:
	var sn := int(mac_saniye())
	return "%02d:%02d" % [sn / 60, sn % 60]

func _saat_adim(dt: float):
	if ant_tur != "": return       # antrenmanda süre ve devre yok
	var durdu := durum == "duran" or durum == "gol"
	if durum == "oyun" or durdu:
		sure += dt
		if durdu: durma[devre] += dt * DURMA_OYUN_SN
		var tasa: Variant = top.sahip
		if tasa != null: istat[tasa.takim].sahiplik += dt
	if durum != "oyun" and durum != "duran" and durum != "gol": return
	if not uzatma_verildi and sure - (devre - 1) * HALF >= HALF * (44.5 / 45.0): _uzatma_ver()
	_pen_bekle = max(0.0, _pen_bekle - dt)
	var penalti_suruyor := (durum == "duran" and duran_tur == "penalti") or _pen_bekle > 0.0
	if uzatma_verildi and sure >= devre * HALF + uzatma and not penalti_suruyor and durum != "gol":
		if devre == 1: _devre_arasi()
		else: _mac_bitti()

func _uzatma_ver():
	var dk: float = durma[devre] / 60.0
	var ek := clampi(int(ceil(dk - 0.05)), 1, 10)
	uzatma = ek * HALF / 45.0
	uzatma_verildi = true
	_s("uzatma", null, {"ek": ek})
	var yari := 1 if devre == 1 else 2
	if not olaylar.any(func(o): return o.type == "extra_time" and o.half == yari):
		olaylar.append({"type": "extra_time", "min": 45 if yari == 1 else 90, "extraMin": ek, "half": yari, "player": "", "player2": "", "team": "home"})

func _olay(tur: String, p, ek := {}) -> Dictionary:
	var o := {"type": tur, "min": mac_dakika(), "player": String(p.ad) if p != null else "", "player2": "", "team": ("away" if p != null and p.takim == -1 else "home")}
	var e := mac_ek_dakika()
	if e > 0: o["ek"] = e
	if p != null and tur in ["foul", "yellow", "red", "yellow2red", "offside", "corner", "pen_awarded", "goal", "pen_goal", "og", "sub"]:
		var src: Vector3 = top.position if tur in ["corner", "goal", "pen_goal", "og"] else p.position
		var sk: Array = get_meta("sut_k", [])
		if tur in ["goal", "pen_goal"] and sk.size() == 3 and sk[0] == p.takim and Time.get_ticks_msec() - sk[2] < 3000: src = sk[1]; remove_meta("sut_k")
		var d := hy(p.takim)
		o["k"] = [snappedf(clamp(src.x * d / SAHA_X, -1.0, 1.0), 0.01), snappedf(clamp(src.z * d / SAHA_Z, -1.0, 1.0), 0.01)]
	for k in ek: o[k] = ek[k]
	olaylar.append(o)
	return o

# ── devre / bitiş ──
func _devre_arasi():
	var ek_dk := int(round(uzatma / HALF * 45.0))
	if not olaylar.any(func(o): return o.type == "extra_time" and o.half == 1):
		olaylar.append({"type": "extra_time", "min": 45, "extraMin": ek_dk, "half": 1, "player": "", "player2": "", "team": "home"})
	olaylar.append({"type": "half_time", "min": 45, "player": "", "player2": "", "team": "home"})
	devre = 2; sure = HALF; uzatma = 0.0; uzatma_verildi = false
	ses.olay("devre", true); _s("devre", null, {"evUstun": istat[1].sut > istat[-1].sut + 1})
	_yon_ayarla(-yon_k)                     # taraflar değişir
	durum = "devre"; durum_sure = 2.4
	if demo or OS.get_cmdline_user_args().has("--durum-yaz"): print("DEVRE skor %s istat %s uzatma %d dk" % [skor, istat, int(round(olaylar.filter(func(o): return o.type == "extra_time")[0].extraMin))])
	top.sahip = null; top.hiz = Vector3.ZERO
	_degisim_uygula()
	if demo: return
	_devre_paneli()

func _ikinci_yari():
	_panel_kapat()
	_degisim_uygula()
	_baslama_vurusu(-_ilk_baslayan)
	ses.tribun(0.18, 5.0); ses.stat_anons(["_ikinci"], true); _s("ikinci")

func _mac_bitti():
	var ek_dk := int(round(uzatma / HALF * 45.0))
	if not olaylar.any(func(o): return o.type == "extra_time" and o.half == 2):
		olaylar.append({"type": "extra_time", "min": 90, "extraMin": ek_dk, "half": 2, "player": "", "player2": "", "team": "home"})
	olaylar.append({"type": "full_time", "min": 90, "player": "", "player2": "", "team": "home"})
	durum = "bitti"; durum_sure = 4.0
	ses.mac_sonu(sign(skor[0] - skor[1])); _s("son")
	if demo or OS.get_cmdline_user_args().has("--durum-yaz"):
		print("BITTI skor %s istat %s" % [skor, istat])
		for o in olaylar: print("  OLAY ", o)
	top.sahip = null
	if not demo: _mac_sonu_paneli()

# Puan Tablosu'na gidecek paket (saha.html macSonucu); yazımı adım 12
func mac_sonucu() -> Dictionary:
	var t: float = istat[1].sahiplik + istat[-1].sahiplik
	var pa := 50 if t < 1.0 else int(round(istat[1].sahiplik / t * 100.0))
	var h: Dictionary = istat[1].duplicate(); h.sahiplik = pa
	var a: Dictionary = istat[-1].duplicate(); a.sahiplik = 100 - pa
	return {"homeGoals": skor[0], "awayGoals": skor[1], "played": true, "events": olaylar.duplicate(true), "stats": {"home": h, "away": a}}

# ── ofsayt (Kural 11) ──
func _ofs_temizle():
	_ofs_aday = []; _ofs_takim = 0; _ofs_pasci = null

func _ofs_hesapla(t: int, pasci):
	_ofs_takim = t; _ofs_aday = []; _ofs_pasci = pasci
	if ant_tur != "": _ofs_takim = 0; return
	var d := hy(t)
	var rakip: Array = []
	for o in (dep if t == 1 else ev):
		if not o.dis: rakip.append(o.position.x * d)
	rakip.sort(); rakip.reverse()
	var cizgi: float = max(rakip[1] if rakip.size() > 1 else -SAHA_X, 0.0)
	var top_x: float = top.position.x * d
	for o in (ev if t == 1 else dep):
		if o.mevki == "K" or o.dis or o == pasci: continue
		var px: float = o.position.x * d
		if px > cizgi + 0.4 and px > top_x + 0.4 and px > 0.0: _ofs_aday.append(o)

func _ofs_cal(p):
	istat[p.takim].ofsayt += 1
	_olay("offside", p)
	ses.duduk(false); ses.olay("ofsayt", p.takim == 1); _s("ofsayt", p)
	if has_meta("test_ofs"): print("SENARYO OFSAYT CALINDI no=%d" % p.no)
	var rakip: int = -p.takim
	_ofs_temizle()
	_duran_baslat("serbest", rakip, Vector3(clamp(p.position.x, -SAHA_X + 3, SAHA_X - 3), 0, clamp(p.position.z, -SAHA_Z + 2, SAHA_Z - 2)), true)

# Her karede topa son dokunanı izler: ofsayt, dolaylı serbest vuruş ve asist için (saha.html topaDokundu)
func _dokunus_izle():
	var p = top.son_dokunan
	if p == null or p == _son_d: return
	_onceki_d = _son_d; _son_d = p
	if _onceki_d != null and _onceki_d.takim == p.takim and durum == "oyun" and ses: ses.spk("pasAlindi", {"ad": String(p.ad), "dk": mac_dakika()})
	if _dolayli != null and p != _dolayli: _dolayli = null
	if durum != "oyun": return
	if _ofs_takim != 0:
		if p.takim == _ofs_takim and _ofs_aday.has(p): _ofs_cal(p); return
		if p.takim != _ofs_takim or p != _ofs_pasci: _ofs_temizle()

# ── faul / kart (Kural 12) ──
func _dogso(m, i) -> String:
	if m == null or i == null or m.takim == i.takim: return ""
	var topu_var: bool = top.sahip == m or (top.son_dokunan == m and m.position.distance_to(top.position) < 1.8)
	if not topu_var: return ""
	var d := hy(m.takim); var gx := d * SAHA_X; var mx: float = m.position.x; var mz: float = m.position.z
	var uzak := Vector2(gx - mx, mz).length()
	var arada := 0
	for q in (ev if i.takim == 1 else dep):
		if q != i and not q.dis and (q.position.x - mx) * d > -0.5 and abs(q.position.z - mz) < 9.0 + abs(q.position.x - mx) * 0.2: arada += 1
	var hv := Vector2(m.hiz.x, m.hiz.z).length()
	var yon: float = (m.hiz.x * d) / max(0.5, hv)
	if uzak < 25.0 and abs(mz) < 17.0 and arada <= 1 and yon > -0.2: return "dogso"
	if uzak < 40.0 and arada <= 3 and yon > 0.3: return "spa"
	return ""

func _faul(magdur, ihlalci, agir: bool):
	if ant_tur != "": return
	if durum != "oyun": return
	var dg := _dogso(magdur, ihlalci)
	faul_cd = 8.0
	magdur.tek("Dusme" if magdur.ap and magdur.ap.has_animation("Dusme") else magdur.simdiki, 1.1)
	istat[-magdur.takim].faul += 1
	var x: float = magdur.position.x; var z: float = magdur.position.z; var d := hy(magdur.takim)
	var ic_gercek: bool = x * d > SAHA_X - 16.5 and abs(z) < 20.15
	var sinir: float
	var px := x * d; var bx := SAHA_X - 16.5; var az: float = abs(z)
	if ic_gercek: sinir = min(px - bx, 20.15 - az)
	elif az < 20.15: sinir = bx - px
	elif px > bx: sinir = az - 20.15
	else: sinir = Vector2(bx - px, az - 20.15).length()
	# hakem çizgiye 1 m'den yakın faulde yeri yanlış görebilir (VAR yokken hakem kararı geçerli)
	var pen: bool = (not ic_gercek) if (ihlalci != null and sinir < 1.0 and randf() < 0.35) else ic_gercek
	ses.duduk(false)
	ses.olay("penalti" if pen else "faul", magdur.takim == 1, {"ihlalci_dep": ihlalci != null and ihlalci.takim == -1, "dep_lehine": magdur.takim == -1})
	_s("penalti" if pen else "faul", magdur)
	if ihlalci != null:
		_olay("pen_awarded" if pen else "foul", ihlalci, {"player2": String(magdur.ad)})
		_kart_ver(ihlalci, agir, ("dogsoSari" if pen else "dogsoKirmizi") if dg == "dogso" else ("spa" if dg == "spa" and not pen else ""))
	if pen: _duran_baslat("penalti", magdur.takim, Vector3(d * (SAHA_X - 11.0), 0, 0))
	else: _duran_baslat("serbest", magdur.takim, Vector3(clamp(x, -SAHA_X + 3, SAHA_X - 3), 0, clamp(z, -SAHA_Z + 2, SAHA_Z - 2)))

func _kart_ver(p, agir: bool, ozel := ""):
	var ist: Dictionary = istat[p.takim]
	if ozel == "dogsoKirmizi": _kirmizi(p, p.sari); return
	if ozel == "dogsoSari" or (ozel == "spa" and randf() < 0.7):
		if p.sari >= 1: _kirmizi(p, p.sari); return
		p.sari += 1; ist.sari += 1; _olay("yellow", p); hud.kart(Color("#f0c14b")); _kart_ses("sari", p); return
	var onceki: int = p.sari
	var r := randf()
	var kirmizi_esik := 0.05 if agir else 0.0
	var sari_esik := 0.42 if agir else 0.10
	if r < kirmizi_esik or (p.sari >= 1 and r < sari_esik): _kirmizi(p, onceki)
	elif r < sari_esik:
		p.sari += 1; ist.sari += 1; _olay("yellow", p); hud.kart(Color("#f0c14b")); _kart_ses("sari", p)

func _kirmizi(p, onceki: int):
	p.sari = 2; p.dis = true; istat[p.takim].kirmizi += 1
	_olay("yellow2red" if onceki >= 1 else "red", p)
	hud.kart(Color("#d8443a"))
	set_meta("kirmizi_ilk", (ev if p.takim == 1 else dep).filter(func(q): return q.dis).size() == 1)
	_kart_ses("yellow2red" if onceki >= 1 else "kirmizi", p)
	if top.sahip == p: top.sahip = null
	p.visible = false; p.position = Vector3(0, 0, -60.0); p.hiz = Vector3.ZERO
	if kontrol == p: _oyuncu_degistir()
	deg_kuyruk = deg_kuyruk.filter(func(k): return k.p != p)

# Kayarak müdahalenin teması (saha.html _kaymaAdim): topa değerse kapma/çalım yarışı, değemezse ya da bacağa girerse faul
func _kayma_temas(r):
	if r.kayma_vurdu or r.dis: return
	var h: Vector3 = r.hiz; h.y = 0
	var hz := h.length()
	if hz <= 1.6: return
	var y := h / hz
	var bacak := func(q: Vector3) -> float:
		var t: float = clamp((q.x - r.position.x) * y.x + (q.z - r.position.z) * y.z, 0.15, 1.15)
		return Vector2(q.x - (r.position.x + y.x * t), q.z - (r.position.z + y.z * t)).length()
	var s = top.sahip
	var rakip = s if (s != null and s.takim != r.takim and s.mevki != "K") else null
	var temas: bool = top.position.y < 0.75 and bacak.call(top.position) < 0.55 and not (s != null and s.mevki == "K")
	if temas:
		r.kayma_vurdu = true
		if rakip != null:
			var sy: Vector3 = rakip.ileri()
			var arkadan: bool = y.dot(sy) > 0.5 and (r.position - rakip.position).dot(sy) < -0.2
			var ks: float = clamp(0.8 * (0.55 if arkadan else 1.0), 0.3, 0.95)
			var zar := randf()
			if zar < ks:
				_sek(r, y, hz); rakip.vurus_bekle = 0.6
			else: _faul(rakip, r, true)
		else: _sek(r, y, hz)
	elif rakip != null and hz > 2.5 and bacak.call(rakip.position) < 0.5:
		r.kayma_vurdu = true
		_faul(rakip, r, true)

func _sek(r, y: Vector3, hz: float):
	ses.vurus(0.25); _s("kayma", r)
	var a := randf_range(-0.3, 0.3); var v: float = min(12.0, hz * 0.8 + 3.5)
	var yy := y.rotated(Vector3.UP, a)
	top.sahip = null
	top.vur(Vector3(yy.x * v, 0.5 + randf() * 0.7, yy.z * v), Vector3.ZERO, r)
	_ist["kapma"] += 1

# Yapay zekânın kayarak müdahalesi (saha.html aiKaymaDene)
func _ai_kayma(o, s, dt: float):
	if s == null or o.mevki == "K" or s.mevki == "K" or o.kayiyor > 0.0 or o.kilit > 0.0 or faul_cd > 0.0 or durum != "oyun": return
	if (o.takim == 1 and not demo) or _kay_cd.get(o, 0.0) > 0.0: return
	if top.position.y > 0.6 or top.sahip != s: return
	var sv := Vector2(s.hiz.x, s.hiz.z).length(); var pv := Vector2(o.hiz.x, o.hiz.z).length()
	if sv < 5.0 or pv < 4.0: return
	if s.position.x * -hy(o.takim) > SAHA_X - 17.5 and abs(s.position.z) < 21.0: return   # kendi ceza sahasında kaymaz
	var t: Vector3 = top.position + top.hiz * 0.25 - o.position; t.y = 0
	var td := t.length()
	if td < 1.5 or td > 2.9: return
	if (t.x * o.hiz.x + t.z * o.hiz.z) / (td * pv) < 0.8: return
	var sy: Vector3 = s.ileri()
	if (o.position - s.position).dot(sy) < -0.4: return                                # arkadan kaymaz
	if randf() > (0.15 if o.sari > 0 else 0.4) * dt: return
	_kay_cd[o] = 8.0
	o.rotation.y = atan2(t.x, t.z)
	o.kay()

# ── duran top: serbest vuruş / penaltı ──
func _duran_baslat(tur: String, takim: int, nokta: Vector3, dolayli := false):
	durum = "duran"; durum_sure = 1.8 if tur == "serbest" else 2.2
	duran_tur = tur
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null
	var tk = ev if takim == 1 else dep
	var en = null; var ed := 1e9
	for o in tk:
		if o.dis or o.mevki == "K": continue
		var dd: float = o.position.distance_to(nokta)
		if tur == "penalti" and o.mevki == "F": dd -= 30.0                            # penaltıyı forvet kullanır
		if dd < ed: ed = dd; en = o
	if en == null: return
	duran_oyuncu = en
	var kale := Vector3(hy(takim) * SAHA_X, 0, 0)
	var geri: Vector3 = (nokta - kale); geri.y = 0; geri = geri.normalized()
	en.position = nokta + geri * 0.7; en.hiz = Vector3.ZERO
	en.rotation.y = atan2(-geri.x, -geri.z)
	top.sahip = null; top.position = Vector3(nokta.x, Top.R, nokta.z); top.hiz = Vector3.ZERO; top.donus = Vector3.ZERO
	top.disarida = false; top.golde = false; top.son_dokunan = en; _son_d = en
	if dolayli: _dolayli = en
	if tur == "penalti": _penalti_vurucu = en
	set_meta("baraj", _baraj_kur(takim, nokta) if tur == "serbest" else [])
	# baraj yerine dizilir, 9,15 m içindeki rakipler (penaltıda ceza sahasındakiler) hemen dışarı alınır (saha.html duranBaslat)
	for o in oyuncular:
		if o.dis or o == en: continue
		var h: Vector3 = _duran_hedef(o, o.position)
		if h.distance_to(o.position) > 0.3 and (tur == "penalti" or o.takim != takim):
			o.position = h; o.hiz = Vector3.ZERO
			o.rotation.y = atan2(nokta.x - h.x, nokta.z - h.z)
	if takim == 1 and not demo: kontrol = en
	_s("penaltiOnce" if tur == "penalti" else "serbestOnce", en)
	_degisim_uygula()

# Kaleye 32 m'den yakın serbest vuruşta savunan takım 9,15 m'ye 3-4 kişilik baraj kurar
func _baraj_kur(takim: int, nokta: Vector3) -> Array:
	var kale := Vector3(hy(takim) * SAHA_X, 0, 0)
	var m: float = Vector2(kale.x - nokta.x, nokta.z).length()
	if m > 32.0: return []
	var n := 4 if m < 24.0 else 3
	var sav := (dep if takim == 1 else ev).filter(func(o): return not o.dis and o.mevki != "K")
	sav.sort_custom(func(a, b): return a.position.distance_to(nokta) < b.position.distance_to(nokta))
	var u: Vector3 = (kale - nokta); u.y = 0; u = u.normalized()
	var dik := Vector3(-u.z, 0, u.x)
	var l := []
	for i in min(n, sav.size()):
		l.append([sav[i], nokta + u * 9.15 + dik * ((i - (n - 1) / 2.0) * 0.72)])
	return l

# Duran top bekleyişinde bir oyuncunun gideceği yer (serbest: 9,15 m kuralı ve baraj; penaltı: ceza sahası ve yay dışı)
func _duran_hedef(o, hedef: Vector3) -> Vector3:
	var tp := Vector3(top.position.x, 0, top.position.z)
	if duran_tur == "serbest":
		for b in get_meta("baraj", []):
			if b[0] == o: return b[1]
		if duran_oyuncu != null and o.takim != duran_oyuncu.takim:
			var f: Vector3 = hedef - tp; f.y = 0
			if f.length() < 9.4: hedef = tp + (f.normalized() if f.length() > 0.1 else Vector3(0, 0, 1)) * 9.4
	elif duran_tur == "penalti" and duran_oyuncu != null:
		var d := hy(duran_oyuncu.takim)
		if o.mevki == "K" and o.takim != duran_oyuncu.takim: return Vector3(d * (SAHA_X - 0.4), 0, 0)
		var sinir: float = SAHA_X - (20.6 if abs(hedef.z) < 9.2 else 17.2)
		if hedef.x * d > sinir: hedef.x = d * sinir
	return hedef

# ── oyuncu değişikliği (saha.html oyuncuDegistir; seçilen değişiklik ilk ölü topta uygulanır) ──
func degisim_iste(p, yedek_i: int) -> String:
	var t: int = p.takim
	if p.dis: return "Atılan oyuncunun yeri doldurulamaz"
	if deg_hak[t] - deg_kuyruk.filter(func(k): return k.p.takim == t).size() <= 0: return "Değişiklik hakkı kalmadı"
	if deg_kuyruk.any(func(k): return k.p == p): return "Bu oyuncu zaten sırada"
	var y: Dictionary = yedekler[t][yedek_i]
	yedekler[t].remove_at(yedek_i)
	deg_kuyruk.append({"p": p, "yedek": y})
	if durum != "oyun": _degisim_uygula()
	return ""

func _degisim_uygula():
	for k in deg_kuyruk:
		var p = k.p; var y: Dictionary = k.yedek
		if p.dis or deg_hak[p.takim] <= 0: continue
		var cikan: String = p.ad
		cikanlar[p.takim].append({"ad": cikan, "no": p.forma_no})
		p.ad = String(y.get("ad", "")); p.forma_no = String(y.get("no", "")); p.havuz_id = String(y.get("id", "")); p.sari = 0
		deg_hak[p.takim] -= 1
		durma[devre] += 30.0
		_olay("sub", p, {"player2": cikan})
		ses.olay("degisiklik", p.takim == 1); _s("degisiklik", p); ses.anons_olay("sub", String(p.ad), {"cikan": cikan})
	deg_kuyruk = []

# ── maç ekranları ──
const MacEkran = preload("res://scripts/mac_ekran.gd")
func _ekran():
	if mac_katman == null:
		mac_katman = CanvasLayer.new(); mac_katman.layer = 6; mac_katman.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(mac_katman)
	if _mac_panel == null:
		_mac_panel = MacEkran.new(); mac_katman.add_child(_mac_panel); _mac_panel.kur(self)
	mac_katman.visible = true
	return _mac_panel

func _panel_kapat():
	if mac_katman: mac_katman.visible = false
	if is_inside_tree(): get_tree().paused = false

func _duraklat():
	get_tree().paused = true
	_ekran().duraklat()

func _devam():
	_panel_kapat()

func _devre_paneli():
	_ekran().devre()

func _mac_sonu_paneli():
	_ekran().mac_sonu()

func _mactan_cik():
	ant_tur = ""
	_panel_kapat()
	hud.duraklat_simge = false
	_menu_goster()

# Ekran görüntüsü için maç ekranları (test): örnek olaylarla
func _test_ekran(ad: String):
	demo = false
	ev_ad = "AZATSPOR"; dep_ad = "FEHİMSPOR"; skor = [2, 1]
	ev[9].ad = "Arda"; ev[8].ad = "Mertens"; dep[9].ad = "Icardi"; dep[4].ad = "Kalkan"; ev[4].ad = "Doğan"
	for i in 11:
		if ev[i].ad == "": ev[i].ad = ["Kaan", "Emre", "Barış", "Kerem", "Doğan", "Yusuf", "Ozan", "Ferdi", "Mertens", "Arda", "Cenk"][i]
		ev[i].forma_no = str(i + 1)
	yedekler[1] = [{"ad": "Kıvanç", "no": "14", "mevki": "OOS"}, {"ad": "Batuhan", "no": "18", "mevki": "SF"}, {"ad": "Uğurcan", "no": "23", "mevki": "KL"}, {"ad": "Sacha", "no": "20", "mevki": "STP"}]
	istat = {1: {"sut": 11, "isabet": 6, "korner": 5, "faul": 9, "sari": 1, "kirmizi": 0, "sahiplik": 210.0, "ofsayt": 2, "pas": 380}, -1: {"sut": 7, "isabet": 3, "korner": 2, "faul": 13, "sari": 3, "kirmizi": 1, "sahiplik": 160.0, "ofsayt": 1, "pas": 290}}
	olaylar = [{"type": "goal", "min": 12, "player": "Arda", "player2": "Mertens", "team": "home"}, {"type": "yellow", "min": 30, "player": "Kalkan", "player2": "", "team": "away"},
		{"type": "goal", "min": 44, "player": "Icardi", "player2": "", "team": "away"}, {"type": "pen_goal", "min": 71, "player": "Arda", "player2": "", "team": "home"},
		{"type": "yellow2red", "min": 88, "ek": 0, "player": "Kalkan", "player2": "", "team": "away"}, {"type": "yellow", "min": 90, "ek": 2, "player": "Doğan", "player2": "", "team": "home"}]
	match ad:
		"duraklat": devre = 2; sure = HALF * 1.4; _duraklat()
		"degisim": devre = 2; sure = HALF * 1.4; deg_hak[1] = 3; get_tree().paused = true; _ekran().degisim(func(): pass); _mac_panel._sec_saha = ev[8]; _mac_panel._sec_yedek = 1; _mac_panel._degisim_ciz("")
		"devre": devre = 2; _yon_ayarla(-1); _devre_paneli()
		"macsonu": devre = 2; durum = "bitti"; _mac_sonu_paneli()

# ── ses yardımcıları (adım 9) ──
func _s(tur: String, p = null, ek := {}):
	if ses == null: return
	var v := {"dk": mac_dakika(), "ad": String(p.ad) if p != null else ""}
	for k in ek: v[k] = ek[k]
	ses.spk(tur, v)

func _kart_ses(tur: String, p):
	ses.olay("kirmizi" if tur == "yellow2red" else tur, p.takim == 1)
	_s("kirmizi" if tur == "yellow2red" else tur, p, {"ilk": get_meta("kirmizi_ilk", false)})
	ses.anons_olay({"sari": "yellow", "kirmizi": "red", "yellow2red": "yellow2red"}[tur], String(p.ad))

func _direk(_h: float):
	if ant_tur != "": _ant_direk = true; ses.olay("direk", true); return
	if durum != "oyun" or faul_cd < 0.0: return
	if has_meta("direk_t") and Time.get_ticks_msec() - int(get_meta("direk_t")) < 1500: return
	set_meta("direk_t", Time.get_ticks_msec())
	var son = top.son_dokunan
	ses.olay("direk", son != null and son.takim == 1); _s("direk", son)

# ═════════════════════════ ANTRENMAN (adım 10) ═════════════════════════
# saha.html ANT_DRILLER / antDrillKur / antDrillAdim / antDrillSonuc / antrenmanDurumKur: her deneme bir döngü —
# KUR → vuruşu bekle → SONUÇ (gol / kurtarış / direk / dışarı / süre / kesildi / uzaklaştırıldı) → 1,6 sn sonra aynı durum yeniden.
# Rakipten yalnız kaleci kalır (penaltı kurtarmada atıcı da; kornerde bütün rakip savunur). Süre, devre, faul ve ofsayt yok.
const ANT_DRILLER := ["penalti", "kurtaris", "korner", "serbest", "sut"]
const ANT_AD := {"penalti": "Penaltı vuruşu", "kurtaris": "Penaltı kurtarma", "korner": "Korner", "serbest": "Serbest vuruş", "sut": "Şut"}
var ant_tur := ""
var ANT := {"faz": "yok", "t": 0.0, "deneme": 0, "gol": 0, "duran_vardi": false, "sut_say": 0, "kose": 0, "uzak_t": -1.0}
var _ant_gol := false
var _ant_direk := false
var _ant_kuruluyor := false

func _ant_basla(tur: String):
	ant_tur = tur
	ANT = {"faz": "yok", "t": 0.0, "deneme": 0, "gol": 0, "duran_vardi": false, "sut_say": 0, "kose": 0, "uzak_t": -1.0}
	_ant_kur()

func _ant_kur():
	_ant_kuruluyor = true
	top.sahip = null; top.hiz = Vector3.ZERO; top.donus = Vector3.ZERO; top.golde = false; top.disarida = false
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null; _pen_bekle = 0.0
	for o in oyuncular:
		o.dis = false; o.visible = true; o.position = o.taban; o.hiz = Vector3.ZERO; o.kayiyor = 0.0; o.dalis = 0.0; o.vurus_bekle = 0.0
		o.rotation.y = PI / 2 if hy(o.takim) > 0 else -PI / 2
	var atici = null
	if ant_tur == "kurtaris":
		var pn := Vector3(-(SAHA_X - 11.0), 0, 0)
		var l := dep.filter(func(q): return q.mevki != "K")
		l.sort_custom(func(a, b): return a.position.distance_to(pn) < b.position.distance_to(pn))
		atici = l[0]
	if ant_tur != "korner":
		for q in dep:
			if q.mevki != "K" and q != atici: q.dis = true; q.visible = false; q.position = Vector3(0, 0, -60.0)
	match ant_tur:
		"penalti": _duran_baslat("penalti", 1, Vector3(SAHA_X - 11.0, 0, 0))
		"kurtaris":
			_duran_baslat("penalti", -1, Vector3(-(SAHA_X - 11.0), 0, 0))
			for q in ev:
				if q.mevki == "K": kontrol = q; q.position = Vector3(-(SAHA_X - 0.4), 0, 0)
		"korner":
			if ANT.kose == 0: ANT.kose = 1 if randf() < 0.5 else -1
			durum = "oyun"
			var kl = dep[0]
			for q in dep: if q.mevki == "K": kl = q
			_out_oldu(Vector3(SAHA_X + 0.8, Top.R, ANT.kose * (SAHA_Z - 0.6)), kl)
		"serbest": _duran_baslat("serbest", 1, Vector3(SAHA_X - (18.0 + randf() * 10.0), 0, randf_range(-14.0, 14.0)))
		"sut":   # top ceza sahası çevresinde rastgele bir noktaya konur, oyun akar
			durum = "oyun"
			top.position = Vector3(SAHA_X - (16.0 + randf() * 10.0), Top.R, randf_range(-16.0, 16.0))
			var en = null; var ed := 1e9
			for q in ev:
				if q.mevki != "K" and q.position.distance_to(top.position) < ed: ed = q.position.distance_to(top.position); en = q
			if not demo: kontrol = en
	_ant_kuruluyor = false
	ANT.faz = "hazir"; ANT.t = 0.0; ANT.duran_vardi = durum == "duran"; ANT.uzak_t = -1.0
	ANT.sut_say = istat[1].sut + istat[-1].sut
	_ant_gol = false; _ant_direk = false; _son_sut_takim = 0

func _ant_sonuc(sonuc: String):
	if ANT.faz != "ucusta" and ANT.faz != "hazir": return
	var kurtarma := ant_tur == "kurtaris"
	var basari := (sonuc != "gol") if kurtarma else (sonuc == "gol")
	if basari: ANT.gol += 1
	ANT.faz = "sonuc"; ANT.t = 0.0
	top.hiz = Vector3.ZERO
	var baslik: String = {"gol": "GOL!", "kurtaris": "KURTARIŞ", "direk": "DİREK!", "disari": "DIŞARI", "zaman": "SÜRE DOLDU", "kesildi": "TOP KESİLDİ", "uzaklasti": "UZAKLAŞTIRILDI"}.get(sonuc, "")
	if kurtarma: baslik = "GOL YEDİN" if sonuc == "gol" else ("KURTARDIN!" if sonuc == "kurtaris" else "GOL YOK!")
	hud.goster("%s   %s %d / %d" % [baslik, "Kurtarış" if kurtarma else "Başarı", ANT.gol, ANT.deneme], 1.5)
	if basari: ses.tribun(0.2, 1.8)
	else: ses.ohh(0.6)
	if has_meta("test_ant"): print("ANT sonuc=%s basari=%s %d/%d" % [sonuc, basari, ANT.gol, ANT.deneme])

func _ant_adim(dt: float):
	if not (ant_tur in ANT_DRILLER) or ANT.faz == "yok": return
	ANT.t += dt
	match ANT.faz:
		"hazir":
			if durum == "duran": ANT.duran_vardi = true
			var vuruldu: bool = (istat[1].sut + istat[-1].sut > ANT.sut_say) if ant_tur == "sut" else (ANT.duran_vardi and durum != "duran")
			if vuruldu: ANT.faz = "ucusta"; ANT.t = 0.0; ANT.deneme += 1; _ant_gol = false; return
			if ant_tur == "sut" and ANT.t > 25.0: _ant_kur()
		"ucusta":
			var hiz := Vector2(top.hiz.x, top.hiz.z).length()
			if _ant_gol: _ant_sonuc("gol"); return
			if top.sahip != null and top.sahip.mevki == "K" and top.sahip.takim != (1 if ant_tur != "kurtaris" else -1): _ant_sonuc("kurtaris"); return
			if ant_tur == "korner":   # rakip uzaklaştırdı / top hücum bölgesinden çıktı → başa sar
				var so = top.son_dokunan
				if so != null and so.takim == -1 and so.mevki != "K" and ANT.t > 0.15:
					if ANT.uzak_t < 0.0: ANT.uzak_t = ANT.t
					if ANT.t - ANT.uzak_t > 0.6: _ant_sonuc("uzaklasti"); return
				if top.position.x < SAHA_X - 32.0: _ant_sonuc("uzaklasti"); return
				if ANT.t > 10.0: _ant_sonuc("zaman"); return
				if top.sahip != null and top.sahip.takim == 1: return   # takım arkadaşı topla oynuyor: pozisyon sürüyor
			var sinir := 10.0 if ant_tur == "korner" else (4.5 if ant_tur == "sut" else 3.5)
			if ANT.t > 0.8 and hiz < 1.2 and top.position.y < 0.4:
				var kd: bool = top.son_dokunan != null and top.son_dokunan.mevki == "K"
				_ant_sonuc("kurtaris" if kd else ("direk" if _ant_direk else "kesildi")); return
			if ANT.t > sinir: _ant_sonuc("direk" if _ant_direk else "zaman")
		"sonuc":
			if ANT.t > 1.6: _ant_kur()

# Kullanıcı kalecisi: çubukla kale çizgisi boyunca kayar; pas ya da şut tuşu çubuğun gösterdiği yöne (kameraya göre) uçurur
func _kullanici_kaleci(dt: float, j: Vector2):
	var o = kontrol
	var uc: bool = hud.sut_birakti >= 0.0 or hud.pas_bas
	hud.pas_bas = false; hud.sut_birakti = -1.0
	var cam: Camera3D = get_viewport().get_camera_3d()
	var sag: Vector3 = cam.global_transform.basis.x if cam else Vector3(1, 0, 0)
	var ileri: Vector3 = -cam.global_transform.basis.z if cam else Vector3(0, 0, -1)
	sag.y = 0; ileri.y = 0
	var dunya: Vector3 = sag.normalized() * j.x + ileri.normalized() * -j.y
	if (durum == "duran" and duran_tur == "penalti") or _pen_bekle > 0.0:
		# saha.html (2026-10-24-Y): çubuk YALNIZCA dalış yönünü seçer; kaleci kale ortasında, topa dönük, dik durur; dalış şuttan sonra seçilen yana
		if j.length() > 0.25 and durum == "duran": set_meta("pen_secim", clamp(dunya.z / max(0.3, j.length()), -1.0, 1.0))
		if o.dalis <= 0.0:
			var m: Vector3 = Vector3(-hy(o.takim) * (SAHA_X - 0.4), 0, 0) - o.position; m.y = 0
			o.surus(dt, m.normalized() * min(m.length() * 4.0, 3.0) if m.length() > 0.15 else Vector3.ZERO, false)
			o.bak(top.position, dt)
		return
	if uc:
		if o.dalis <= 0.0:
			var dz: float = sign(dunya.z) if abs(dunya.z) > 0.15 else 0.0
			o.dal(Vector3(0, 0, dz * 5.5)); return
	if o.dalis > 0.0: return
	var kale_x: float = -hy(o.takim) * (SAHA_X - 0.6)
	var hedef := Vector3(kale_x, 0, clamp(o.position.z + dunya.z * 4.0, -3.4, 3.4))
	var f: Vector3 = hedef - o.position; f.y = 0
	o.surus(dt, f.normalized() * min(f.length() * 4.0, 5.0) if f.length() > 0.1 else Vector3.ZERO, false)
	o.bak(top.position, dt)

# Çubuğun ekrandaki yönünü dünya yönüne çevirir (kameraya göre)
func _kamera_dunya(j: Vector2) -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var sag: Vector3 = cam.global_transform.basis.x if cam else Vector3(1, 0, 0)
	var ileri: Vector3 = -cam.global_transform.basis.z if cam else Vector3(0, 0, -1)
	sag.y = 0; ileri.y = 0
	return sag.normalized() * j.x + ileri.normalized() * -j.y

# PENALTI (saha.html duranCalistir 'penalti'): atıcının isabeti köşeyi, kalecinin gücü doğru köşeyi okuma olasılığını belirler.
# İnsan atıcı: top seçilen noktaya sapmasız gider. Kaleci: kullanıcıysa çubukla seçtiği yana, değilse tahminle; vuruştan 0,11-0,30 sn sonra atlar.
const NITELIK_VARSAYILAN := 0.4
func _penalti_vur(o, insan: bool, secim_z: float, guc: float):
	var GH: float = Top.KALE_YARI
	var isb := NITELIK_VARSAYILAN
	var pz: float; var py: float
	if insan:
		pz = clamp(secim_z * GH * 1.05, -(GH + 0.6), GH + 0.6)
		py = clamp(0.3 + guc * 1.9, Top.R, Top.KALE_H + 0.6)
	else:
		pz = (-1.0 if randf() < 0.5 else 1.0) * GH * (0.35 + randf() * (0.5 + (1.0 - isb) * 0.45))
		py = 0.3 + randf() * 1.2
	var kale_x: float = hy(o.takim) * SAHA_X
	var sav = null
	for q in (dep if o.takim == 1 else ev):
		if q.mevki == "K" and not q.dis: sav = q
	_ist["sut"] += 1
	if not istat[o.takim].is_empty(): istat[o.takim].sut += 1
	_son_sut_takim = o.takim
	ses.vurus(0.8); _s("sut", o)
	_pen_bekle = 2.5
	o.tek("Sut_1", 0.6, 1.25); o.vurus_bekle = 0.4
	top.sahip = null
	top.position = Vector3(o.position.x, Top.R, o.position.z) + o.ileri() * 0.45
	top.position.y = Top.R
	top.vur(_hedef_hiz(top.position, Vector3(kale_x, py, pz), 30.0), Vector3.ZERO, o)
	if sav != null:
		var kk := NITELIK_VARSAYILAN
		var insan_gk: bool = sav.takim == 1 and not demo and not has_meta("oto") and sav == kontrol
		var sec = get_meta("pen_secim", null) if insan_gk else null
		remove_meta("pen_secim")
		var taraf: float; var boy: float
		if sec != null: taraf = sign(sec) if sec != 0.0 else 1.0; boy = 1.2 + abs(sec) * 2.2
		elif insan_gk: taraf = 0.0; boy = 0.0          # seçim yapmadı: ortada kalır
		else:
			var dogru := randf() < 0.28 + kk * 0.42
			taraf = sign(pz) if dogru else -sign(pz); boy = min(3.4, abs(pz) * (0.8 + randf() * 0.35))
		var hedef_z: float = taraf * min(3.4, boy)
		get_tree().create_timer((110.0 + (1.0 - min(1.0, kk)) * 190.0) / 1000.0).timeout.connect(_pen_dal.bind(sav, hedef_z))
	if has_meta("test_ant"): print("PEN hedef z=%.2f y=%.2f" % [pz, py])

# topHedefHiz: oyunun top fiziğiyle (yerçekimi + hava direnci) verilen yatay hızda hedef noktaya giden ilk hız
func _hedef_hiz(p0: Vector3, p1: Vector3, hiz: float) -> Vector3:
	var d := Vector3(p1.x - p0.x, 0, p1.z - p0.z)
	var L := d.length(); var u: Vector3 = d / max(L, 0.01)
	var t: float = L / hiz
	var v: Vector3 = u * hiz + Vector3.UP * ((p1.y - p0.y) / t + 0.5 * Top.G * t)
	for i in 5:   # atış yöntemi: benzetimle sapmayı ölç, düzelt
		var p := p0; var w := v; var dt := 1.0 / 240.0; var gecen := 0.0
		while (p - p0).dot(u) < L and gecen < 3.0:
			w += (Vector3.DOWN * Top.G - w * w.length() * Top.HAVA) * dt
			p += w * dt; gecen += dt
		var hata := Vector3(p1.x - p.x, p1.y - p.y, p1.z - p.z)
		v += Vector3(0, hata.y / max(gecen, 0.1), 0) + u.cross(Vector3.UP).normalized() * (hata.dot(u.cross(Vector3.UP).normalized()) / max(gecen, 0.1))
		v += u * ((L - (p - p0).dot(u)) / max(gecen, 0.1))
	return v

func _pen_dal(sav, hedef_z: float):
	if sav.dalis <= 0.0 and abs(hedef_z - sav.position.z) > 0.3: sav.dal(Vector3(0, 0, (hedef_z - sav.position.z) / 0.5))
