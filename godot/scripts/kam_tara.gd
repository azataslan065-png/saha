# Yalnız test (--kam-tara): yakın çizgiden dışarı giden yüzlerce topta kamera saha yerine tribüne / dik aşağı bakıyor mu?
extends Node
var ana; var B := []; var n := 0; var en := {}
func _k(i: int): for q in i: await get_tree().physics_frame
func olc(ad: String):
	var k: Camera3D = ana.kamera; var f := -k.global_basis.z; var p := k.global_position; var c := p + f * (p.y / maxf(0.02, -f.y)); n += 1
	var tp: Vector3 = ana.top.position; var kotu := []
	if ana._kam_ad() != "kus" and rad_to_deg(asin(clampf(-f.y, -1, 1))) > 72.0: kotu.append("dik")
	if c.z > 37.0: kotu.append("tribun")
	if not (ana._kam_ad() in ["arkadan", "kus"]) and f.z > -0.25: kotu.append("yon")
	if kotu.is_empty(): return
	var a := "%s/%s %s:%s %s" % [ad, ana._kam_ad(), ana.durum, ana.duran_tur, kotu]; en[a] = int(en.get(a, 0)) + 1
	if en[a] == 1: print("KAMTARA ", a, " kam=", p.snappedf(0.1), " bak=", ana._kam_hedef.snappedf(0.1), " top=", tp.snappedf(0.1), " hiz=", ana.top.hiz.snappedf(0.1), " sahip=", ana.top.sahip != null, " dg=", snappedf(ana._kam_dg, 0.01), " fov=", snappedf(k.fov, 0.1))
func _ready():
	while ana.menu == null or ana.veri.takimlar.is_empty(): await _k(5)
	ana._mac_baslat("rastgele"); await _k(15)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat()
	ana._mac_gir("rastgele", "", {}); await _k(10)
	if ana.toren != null and ana.toren.aktif: ana.toren.bitis = Callable(); ana.toren.bitir()
	ana.set_meta("oto", 1); var rs := RandomNumberGenerator.new(); rs.seed = 5
	for m in ["yayin", "yakin", "arkadan", "kus"]:
		ana._kam_mac = m; ana._kam_otur = true
		for i in int(OS.get_environment("KT")) if OS.has_environment("KT") else 60:
			ana._panel_kapat(); ana.TEK = {}; ana.VAR = {}; ana.PEN = {}; ana.durum = "oyun"; ana.duran_oyuncu = null; ana.sure = 300.0; ana.toplayici.sifirla(); ana.top.sahip = null; ana.top.disarida = false; ana.top.golde = false
			var x := rs.randf_range(-48, 48); ana.top.position = Vector3(x, 0.11, rs.randf_range(10, 33.8)); await _k(rs.randi_range(1, 40))
			ana.top.sahip = null; ana.top.son_dokunan = (ana.ev if i % 2 else ana.dep)[6 + i % 4]; ana.top.hiz = Vector3(rs.randf_range(-14, 14), rs.randf_range(0, 15), rs.randf_range(6, 30))
			for q in 200: await _k(1); olc("dis")
	for m in ["yayin", "yakin"]:   # korner kadrajı her ekran oranında ve köşede bulunabiliyor mu
		ana._kam_mac = m
		for asp in [1.6, 1.78, 2.0, 2.17, 2.35]:
			for ks in [Vector3(51.9, 0.11, 33.4), Vector3(51.9, 0.11, -33.4), Vector3(-51.9, 0.11, 33.4), Vector3(-51.9, 0.11, -33.4)]:
				ana.top.position = ks; if ana._korner_kadraj(asp, Vector3.ZERO).is_empty(): _yaz("mac/korner kadraji bulunamadi %s %.2f" % [m, asp], str(ks))
	# 2) DOĞAL MAÇ: yapay zekâ oynar, hiçbir şey elle kurulmaz; kurallar her karede denenir
	ana.sure = ana.HALF * 0.2; ana.devre = 1; var oynanan := 0; var ayni := 0; var son := ""; var DK := int(OS.get_environment("NS")) if OS.has_environment("NS") else 60
	ana.durum = "oyun"; ana.duran_oyuncu = null; ana.toplayici.sifirla(); ana.top.position = Vector3(0, 0.11, 0); ana.top.hiz = Vector3.ZERO; ana.top.sahip = null; ana.top.disarida = false
	for m in ["yayin", "yakin", "arkadan", "kus"]:
		ana._kam_mac = m; ana._kam_otur = true
		for q in DK * 60:
			await _k(1); ana.devre = 1; ana.uzatma_verildi = false
			if ana.sure > ana.HALF * 0.7: ana.sure = ana.HALF * 0.2   # maç bitmesin: doğal oyun hep sürsün
			oynanan += 1 if ana.durum in ["oyun", "duran"] else 0
			var t: Vector3 = ana.top.position; var sk: bool = not (ana.TEK.is_empty() and ana.VAR.is_empty() and ana.PEN.is_empty()) or (ana.toren != null and ana.toren.aktif) or ana.durum == "gol"
			if not t.is_finite() or t.y < -0.3: _yaz("mac/top gecersiz", str(t))
			if ana.durum == "duran" and (absf(t.x) > 53.2 or absf(t.z) > 34.7): _yaz("mac/duran topta top saha disinda " + ana.duran_tur, str(t.snappedf(0.1)))
			var at = ana.duran_oyuncu   # taç / korner / kale vuruşu: atıcı topun dışında, yüzü sahaya
			if ana.durum == "duran" and ana.duran_tur in ["tac", "korner", "kale"] and at != null and ana._atici == null and ana.durum_sure <= 0.25:
				var ice: Vector3 = Vector3(0, 0, -signf(t.z)) if ana.duran_tur == "tac" else (Vector3(-signf(t.x), 0, -signf(t.z)) if ana.duran_tur == "korner" else Vector3(-signf(t.x), 0, 0))
				if (at.position - t).dot(ice) > 0.1 or at.ileri().dot(ice.normalized()) < 0.2: _yaz("mac/atici yanlis yerde ya da tribune donuk " + ana.duran_tur, "atici=%s yuz=%s top=%s" % [at.position.snappedf(0.1), at.ileri().snappedf(0.1), t.snappedf(0.1)])
			if ana.durum == "duran" and ana.duran_tur == "korner" and at != null and ana._atici == null and ana.durum_sure <= 0.25 and ana._kam_ad() in ["yayin", "yakin"] and not sk:   # kornerde kale ve atıcı birlikte görünür
				var ek: Vector2 = get_viewport().get_visible_rect().size
				for nk in [Vector3(signf(t.x) * 52.5, 1.2, -3.6), Vector3(signf(t.x) * 52.5, 1.2, 3.6), at.position + Vector3(0, 1, 0)]:
					var e2: Vector2 = ana.kamera.unproject_position(nk) / ek
					if ana.kamera.is_position_behind(nk) or e2.x < 0.0 or e2.x > 1.0 or e2.y < 0.0 or e2.y > 1.0: _yaz("mac/kornerde kale ya da atici gorunmuyor", "nokta=%s ekran=%s" % [nk.snappedf(0.1), e2.snappedf(0.01)]); break
			for o in ana.ev + ana.dep:
				if not o.dis and (absf(o.position.x) > 62.0 or absf(o.position.z) > 42.0 or not o.position.is_finite()): _yaz("mac/oyuncu saha disinda", str(o.position.snappedf(0.1)))
			var im: String = ana.durum + str(t.snappedf(0.2)); ayni = ayni + 1 if im == son and not sk and not get_tree().paused else 0; son = im
			if ayni == 1500: _yaz("mac/25 sn kilit " + ana.durum + ":" + ana.duran_tur, str(t.snappedf(0.1)))
			if not sk: olc("mac")
	if oynanan < DK * 60 * 2: _yaz("mac/dogal mac yeterince oynanmadi", str(oynanan))   # nöbetçi boşa "temiz" demesin
	print("KAMTARA oynanan=", oynanan)
	for a in en.keys(): if not a.begins_with("mac/") and en[a] < 30: en.erase(a)   # testin topu ışınladığı anda kameranın yetişmesi (0,5 sn altı) sayılmaz
	print("KAMTARA BITTI kare=", n, " hata=", en.size(), " ", en); get_tree().quit()
func _yaz(a: String, ek: String):
	en[a] = int(en.get(a, 0)) + 1
	if en[a] == 1: print("KAMTARA ", a, " ", ek, " durum=", ana.durum, " kamera=", ana._kam_ad(), " sure=", snappedf(ana.sure, 0.1))
