# Yalnız test (--dokun-test): gerçek dokunuş olaylarıyla tören, devre arası, tekrar ve duraklatma ekranlarında alttaki maç düğmelerine dokunuş geçiyor mu
extends Node
var ana; var kotu := 0
func _k(n: int): for i in n: await get_tree().process_frame
func dok(p: Vector2, bas: bool, i := 0): var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = bas; ana.get_viewport().push_input(e, true)
func tik(p: Vector2): dok(p, true); await _k(3); dok(p, false); await _k(3)
func yaz(ad: String, iyi: bool, ek := ""): kotu += 0 if iyi else 1; print("DOKUN %s %s %s" % ["iyi " if iyi else "HATA", ad, ek])
func temiz(): ana._kam_mac = ""; ana.hud.pas_bas = false; ana.hud.sut_birakti = -1.0; ana.hud.sut_basili = false; ana.hud.yeniden_bas = false; ana.hud._joy_id = -1; ana.hud.joy = Vector2.ZERO; ana.hud._dugme_id = {}; ana.hud.mud_bas = false; ana.hud.kay_bas = false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; await _k(120); var H = ana.hud
	ana._mac_baslat("rastgele"); await _k(40)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat()
	ana._mac_gir("rastgele", "", {}); await _k(40)
	if ana.toren == null or not ana.toren.aktif: ana._toren().basla("giris", func(): ana.durum = "baslama"; ana.durum_sure = 1.2); await _k(20)
	var gr: Rect2 = ana.toren._gec.get_global_rect(); var Y: Dictionary = H._ust_yerler(); print("DOKUN ekran=%s Geç=%s kamera=%s duraklat=%s" % [H.size, gr, Y.kam, Y.yen])
	for x in [0.15, 0.5, 0.85]:
		for tur in ["giris", "ikinci", "devre"]:
			temiz(); ana.toren._kes = false
			if not ana.toren.aktif: ana.toren.basla(tur, func(): pass)
			await _k(5); await tik(Vector2(gr.position.x + gr.size.x * x, gr.get_center().y)); 
			if ana.toren.aktif: ana.toren.bitir()
			await _k(10); yaz("tören '%s' Geç (%%%d)" % [tur, x * 100], ana._kam_ad() == "yayin" and not get_tree().paused, "kamera=%s duraklat=%s" % [ana._kam_ad(), get_tree().paused]); ana._panel_kapat()
	temiz(); ana.toren.basla("giris", func(): ana._baslama_vurusu(1)); await _k(5); await tik(H._dugmeler().pas[0]); await tik(H._dugmeler().sut[0]); ana.toren.bitir(); await _k(4)
	yaz("törende ekrana dokununca başlama vuruşu bekler", not H.pas_bas and H.sut_birakti < 0.0, "pas=%s şut=%.1f" % [H.pas_bas, H.sut_birakti])
	temiz(); ana.durum = "oyun"; dok(H._stick_yer(), true, 1); await _k(2); var e := InputEventScreenDrag.new(); e.index = 1; e.position = H._stick_yer() + Vector2(60, 0); ana.get_viewport().push_input(e, true); await _k(2)
	ana._duraklat(); await _k(3); dok(H._stick_yer(), false, 1); await _k(3); ana._devam(); await _k(5)
	yaz("çubuk basılıyken duraklat, devam", H._joy_id == -1 and H.joy.length() < 0.01, "çubuk=%s takılı=%s" % [H.joy.snapped(Vector2(0.1, 0.1)), H._joy_id != -1])
	temiz(); ana.durum = "oyun"; dok(H._dugmeler().sut[0], true, 1); dok(H._dugmeler().kos[0], true, 2); await _k(2); ana._duraklat(); await _k(3); dok(H._dugmeler().sut[0], false, 1); dok(H._dugmeler().kos[0], false, 2); await _k(3); ana._devam(); await _k(5)
	yaz("Şut ve Koş basılıyken duraklat, devam", not H.sut_basili and not H.kos_basili, "şut basılı=%s koş basılı=%s" % [H.sut_basili, H.kos_basili]); H.kos_basili = false
	temiz(); ana.durum = "devre"; ana._devre_paneli(); await _k(5); await tik(Y.kam.get_center()); await tik(H._dugmeler().pas[0]); await _k(3)
	yaz("devre arası panelinde dokunuş", ana._kam_ad() == "yayin" and not H.pas_bas, "kamera=%s pas=%s" % [ana._kam_ad(), H.pas_bas])
	temiz(); var g = ana.ev[0]; g.set_meta("elde_t", ana._zaman()); ana._ikinci_yari(); await _k(3)
	yaz("ikinci yarıda kaleci topu tutmuş sayılmaz", not g.has_meta("elde_t") or ana.top.sahip != g)
	if ana.toren.aktif: ana.toren.bitir()
	temiz(); ana.durum = "oyun"; H.tekrar_gizle = true; await tik(Y.kam.get_center()); await _k(3); yaz("gol tekrarında kamera düğmesi", ana._kam_ad() == "yayin", ana._kam_ad()); H.tekrar_gizle = false
	temiz(); ana.durum = "oyun"; await tik(Y.kam.get_center()); await _k(3); yaz("maçta kamera düğmesi çalışır", ana._kam_ad() == "yakin", ana._kam_ad())
	temiz(); ana.durum = "oyun"; dok(Y.kam.get_center(), true, 3); await _k(1); ana.toren.basla("ikinci", func(): pass); await _k(2); dok(Y.kam.get_center(), false, 3); await _k(3); ana.toren.bitir(); await _k(5)
	yaz("kameraya basılıyken tören başlar, parmak törende kalkar", ana._kam_ad() == "yayin", ana._kam_ad())
	temiz(); ana.durum = "oyun"; dok(Y.kam.get_center(), true, 3); await _k(1); ana._duraklat(); await _k(2); dok(Y.kam.get_center(), false, 3); await _k(3); ana._devam(); await _k(5)
	yaz("kameraya basılıyken duraklatma açılır, parmak panelde kalkar", ana._kam_ad() == "yayin", ana._kam_ad())
	temiz(); ana.durum = "oyun"; await tik(Y.kam.get_center()); await _k(3); var once: String = ana._kam_ad(); ana._mactan_cik(); await _k(10); ana._mac_baslat("rastgele"); await _k(40)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat()
	ana._mac_gir("rastgele", "", {}); await _k(20)
	yaz("önceki maçta açı değişti, yeni maç Yayın ile başlar", once == "yakin" and ana._kam_ad() == "yayin", "%s → %s" % [once, ana._kam_ad()])
	print("DOKUN SONUC hata=%d" % kotu); get_tree().quit()
