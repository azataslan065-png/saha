# Yalnız test (--cikis-test): maçın her anından uygulamadaki çıkış düğmesinin yaptığı işle çıkar, 9 sn arkada bir şey sürüyor mu ölçer
extends Node
var ana; var kotu := 0
func _sesler() -> int: return ana.ses.find_children("*", "AudioStreamPlayer", true, false).filter(func(p): return p.playing and p != ana.ses._muzik and p.volume_db > -55.0).size()
func _iz() -> Dictionary:
	var y := Vector3.ZERO; for o in ana.oyuncular: y += o.position
	var pt = ana.get("_var_yayin")
	return {"sure": snappedf(ana.sure, 0.01), "skor": str(ana.skor), "durum": ana.durum, "top": ana.top.position.snappedf(0.01), "oyuncu": y.snappedf(0.05), "olay": ana.olaylar.size(), "panel": ana.mac_katman != null and ana.mac_katman.visible,
		"oyun_acik": ana.oyun_acik, "durakli": get_tree().paused, "hud": ana.hud.visible, "3b": not get_viewport().disable_3d, "toren": ana.toren != null and ana.toren.aktif, "var": pt != null and pt.acik, "tek": ana.TEK.size() + ana.VAR.size() + ana.PEN.size(), "oncesi": ana.oncesi != null and ana.oncesi.acik, "macta": ana.ses.macta}
func _bek(s: float): await get_tree().create_timer(s).timeout
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; await _bek(2.0)
	for x in OS.get_cmdline_user_args(): if x.begins_with("--cikis-kapat="): await _kapat(x.get_slice("=", 1)); return
	for a in ["oyun", "gol", "tekrar", "var", "faulvar", "penalti", "penbitti", "devre", "bitti", "sakat", "toren", "oncesi", "ant:sut", "ant:kurtaris", "ant:egitim", "ant:slalom", "ant:hedefSut", "yagmur"]:
		await _bir(a)
	print("CIKIS SONUC kötü=%d" % kotu); get_tree().quit()
func _bir(a: String):
	if a.begins_with("ant:"): ana.menu_katman.visible = false; ana._mac_baslat(a); await _bek(3.0)
	elif a in ["oncesi", "toren"]:
		ana.remove_meta("hizli_mac"); ana._mac_baslat("rastgele"); await _bek(1.0)
		if a == "toren": if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat()
		if a == "toren": ana._mac_gir("rastgele", "", {}); await _bek(3.0); print("CIKIS tören aktif=", ana.toren != null and ana.toren.aktif)
	else:
		ana._mac_baslat("rastgele"); await _bek(1.0)
		if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat(); ana._mac_gir("rastgele", "", {})
		if ana.toren != null and ana.toren.aktif: ana.toren.bitir()
		await _bek(2.5); ana.durum = "oyun"
		match a:
			"gol": ana._gol_say(1, ana.ev[9]); await _bek(0.6)
			"tekrar": ana._gol_say(1, ana.ev[9]); for i in 60: await _bek(0.25); if ana.durum == "tekrar": break
			"var": ana.set_meta("var_test", true); ana._var_gol_test(false); for i in 60: await _bek(0.25); if ana.VAR.size() > 0: break
			"faulvar": ana._var_faul_test("pen"); await _bek(4.0)
			"penalti": ana.skor = [1, 1]; ana.set_meta("pen_zorla", true); ana._mac_bitti(); await _bek(3.0); ana.remove_meta("pen_zorla")
			"penbitti": ana.skor = [1, 1]; ana.set_meta("pen_zorla", true); ana._mac_bitti(); await _bek(2.0); ana.remove_meta("pen_zorla"); ana.PEN.a = [true, true, true]; ana.PEN.b = [false, false, false]; ana._pen_atis_bitir(); await _bek(0.4)
			"devre": ana.devre = 1; ana.sure = ana.HALF; ana.uzatma_verildi = true; await _bek(1.5)
			"bitti": ana._mac_bitti(); await _bek(1.5)
			"sakat": ana._sakatlik_ver(ana.ev[8]) if ana.has_method("_sakatlik_ver") else null; await _bek(0.4)
			"yagmur": ana._hava_mac = "yagmur"; ana._hava_uygula(); await _bek(1.0)
	var on := "durum=%s oyun_acik=%s" % [ana.durum, ana.oyun_acik]
	if ana.oyun_acik and not get_tree().paused: ana._duraklat(); await get_tree().process_frame; await get_tree().process_frame
	ana._mactan_cik(); await _bek(0.8)
	var i0 := _iz(); var fark := {}; var se := 0
	for k in 18:
		await _bek(0.5); var i1 := _iz(); if k > 1: se = maxi(se, _sesler())
		for x in i1: if i1[x] != i0[x]: fark[x] = "%s→%s" % [i0[x], i1[x]]
	for x in ["panel", "oyun_acik", "durakli", "hud", "3b", "toren", "var", "tek", "oncesi", "macta"]: if i0[x]: fark[x] = "AÇIK %s" % i0[x]
	if se > 0: fark["ses"] = se
	if not ana.menu_katman.visible: fark["menü"] = "yok"
	if fark.size() > 0: kotu += 1
	print("CIKIS %-12s önce(%s) %s" % [a, on, "TEMIZ" if fark.is_empty() else "KÖTÜ " + str(fark)])

func _kapat(k: String):   # sunucudaki çevrimiçi kaydı: maçta → çıkışta
	while ana.menu == null: await _bek(0.5)
	ana.veri.kullanici_oturumu = true; if not ana.hizmet._basladi: ana.hizmet.basla()
	while not ana.hizmet._basladi: await _bek(0.5)
	ana._mac_baslat("rastgele"); await _bek(2.0)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat(); ana._mac_gir("rastgele", "", {})
	await _bek(1.0); if ana.toren != null and ana.toren.aktif: ana.toren.bitir()
	await _bek(1.0); ana.hizmet._aktif_yaz(true); await _bek(6.0)
	print("CIKIS once ", await ana.veri._oku("sahaAktif/" + ana.veri.profil), " cevrimici=", await ana.veri._oku("sahaCevrimici/" + ana.veri.profil) != null)
	match k:
		"muzik":   # menü müziği çalarken hesaptan çıkış ve üst çubuktaki güç düğmesine gerçek dokunuş
			ana._mactan_cik(); await _bek(2.0); var A = ana.ses; A.ses_ayar["muzikler"] = {"a": {"url": "x", "sira": 1}}
			A._muzik.stream = A._b.tribun; A._muzik.play(); await _bek(0.5); print("CIKIS menüde müzik=", A._muzik.playing)
			var g = ana.gorunum; g.q = "yuksek"; g.kad_kur(); g.kad = 1; g._kad_uygula()   # kademe benzetimi
			var K := []; for d in [[45, 6, false], [60, 40, false], [60, 40, true], [45, 3, false], [60, 60, true], [30, 3, false]]:
				for i in int(d[0] * d[1]): g.olcek_adim(1.0 / d[0], d[2])
				K.append("%d fps %d sn %s → basamak %d (%.2f, msaa %d)" % [d[0], d[1], "durakta" if d[2] else "oyunda", g.kad, get_viewport().scaling_3d_scale, get_viewport().msaa_3d])
			for x in K: print("CIKIS kademe ", x)
			AudioServer.set_bus_mute(0, false); get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED); print("CIKIS arkada ses kapalı=", AudioServer.is_bus_mute(0)); get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED); print("CIKIS dönünce ses kapalı=", AudioServer.is_bus_mute(0))
			ana._cikis(); await _bek(4.0); print("CIKIS hesaptan çıkınca müzik=", A._muzik.playing, " çalan ses=", _sesler(), " giriş=", ana.giris_katman != null)
			ana.giris_katman.queue_free(); ana.giris_katman = null; ana._menu_goster(); A._muzik.stream = A._b.tribun; A._muzik.play(); await _bek(1.5)
			for b in ana.menu.find_children("*", "Button", true, false): if b.custom_minimum_size == Vector2(48, 54) and b.is_visible_in_tree(): await _dokun(b.get_global_rect().get_center()); break
			await _bek(0.8); var on = ana.menu.find_children("*", "Button", true, false).filter(func(b): return b.text == "Kapat" and b.is_visible_in_tree()); print("CIKIS pencere=", on.size()); if on.size() > 0: await _dokun(on[-1].get_global_rect().get_center())
			await _bek(6.0); print("CIKIS HATA: uygulama hâlâ açık, müzik=", A._muzik.playing); get_tree().quit()
		"bellek":   # üst üste 10 maç: düğüm, nesne ve bellek artıyor mu
			ana._mactan_cik(); await _bek(2.0)
			for i in 10:
				ana.set_meta("hizli_mac", true); ana._mac_baslat("rastgele"); await _bek(1.0)
				if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat(); ana._mac_gir("rastgele", "", {})
				if ana.toren != null and ana.toren.aktif: ana.toren.bitir()
				await _bek(5.0); ana.durum = "oyun"; ana._gol_say(1, ana.ev[9]); await _bek(4.0); ana._mactan_cik(); await _bek(2.0)
				print("CIKIS bellek maç %d düğüm=%d yetim=%d nesne=%d bellek=%.1f MB doku=%.1f MB" % [i + 1, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), OS.get_static_memory_usage() / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
			get_tree().quit()
		"kapat": ana.kapat()
		"cikis": ana._mactan_cik(); await _bek(5.0); print("CIKIS menüde ", await ana.veri._oku("sahaAktif/" + ana.veri.profil)); var p: String = ana.veri.profil; ana._cikis(); await _bek(9.0); await ana.veri._oturum(); print("CIKIS hesaptan sonra ", await ana.veri._oku("sahaAktif/" + p), " cevrimici=", await ana.veri._oku("sahaCevrimici/" + p) != null, " giriş ekranı=", ana.giris_katman != null, " menü=", ana.menu_katman != null, " oyun=", ana.oyun_acik); get_tree().quit()
		"arka": get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED); ana.veri.hemen_bekle(3000); print("CIKIS arkada cevap=", ana.veri.kap_sonuc, " ", await ana.veri._oku("sahaAktif/" + ana.veri.profil), " duraklı=", get_tree().paused); get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED); await _bek(1.5); print("CIKIS dönünce ", await ana.veri._oku("sahaAktif/" + ana.veri.profil), " duraklatma ekranı=", ana.mac_katman.visible); get_tree().quit()

func _dokun(p: Vector2):
	for y in [true, false]: var e := InputEventScreenTouch.new(); e.position = get_viewport().get_screen_transform() * p; e.pressed = y; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
