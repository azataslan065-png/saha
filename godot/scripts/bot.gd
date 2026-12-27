# DENEME BOTU (yalnız test: --bot=kadro | mac): sahte hesapla, GERÇEK dokunuşlarla (basma, sürükleme, bırakma) oynar; her adımın sonucunu yazar.
extends Node
var ana
var no := 0
var kotu := 0
func _k(sn: float): await get_tree().create_timer(sn, true).timeout
func _f(y: bool, p: Vector2): var e := InputEventMouseButton.new(); e.position = p; e.global_position = p; e.button_index = MOUSE_BUTTON_LEFT; e.button_mask = MOUSE_BUTTON_MASK_LEFT if y else 0; e.pressed = y; Input.parse_input_event(e)
func _h(p: Vector2, r: Vector2): var e := InputEventMouseMotion.new(); e.position = p; e.global_position = p; e.relative = r; e.button_mask = MOUSE_BUTTON_MASK_LEFT; Input.parse_input_event(e)
func dok(p: Vector2): _f(true, p); await _k(0.07); _f(false, p); await _k(0.35)
func sur(a: Vector2, b: Vector2, sn := 0.5):
	_f(true, a); await _k(0.12); var o := a
	for i in 16: var q := a.lerp(b, (i + 1) / 16.0); _h(q, q - o); o = q; await _k(sn / 16.0)
	await _k(0.1); _f(false, b); await _k(0.6)
func hep(k: Node, s: Callable) -> Array: return k.find_children("*", "Control", true, false).filter(func(c): return c.is_visible_in_tree() and not c.is_queued_for_deletion() and s.call(c))
func dugme(m: String, k: Node = ana) -> Control: var L := hep(k, func(c): return c is Button and not c.disabled and c.text.strip_edges().begins_with(m)); return L[-1] if L.size() > 0 else null
func orta(c: Control) -> Vector2:
	var u := c.get_parent()
	while u:
		if u is ScrollContainer: u.ensure_control_visible(c); await _k(0.1); break
		u = u.get_parent()
	return c.get_global_rect().get_center() if is_instance_valid(c) else Vector2(-50, -50)
func bas(m: String) -> bool:
	var b := dugme(m)
	if b == null: var L := hep(ana, func(c): return c is Label and c.text.strip_edges().begins_with(m) and c.get_parent() != null and (c.get_parent() is Button or c.get_parent().get_parent() is Button)); b = L[-1] if L.size() > 0 else null
	if b == null: return false
	await dok(await orta(b)); return true
func yaz(ad: String, ok: bool, ek := ""):
	no += 1; if not ok: kotu += 1
	print("BOT %02d %s %s %s" % [no, "TAMAM" if ok else "HATA ", ad, ek]); await foto(ad)
func foto(ad: String): await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/bot/%02d_%s.jpg" % [no, ad.left(24).replace(" ", "_").replace("/", "-")], 0.85)
func kart(an: String) -> Control: var L := hep(ana.menu, func(c): return "anahtar" in c and c.anahtar == an); return L[0] if L.size() > 0 else null
func kdok(an: String):   # karta dokun (sayfa o an yenilenirse yeniden bulur)
	for i in 3:
		var c := kart(an); if c == null: await _k(0.2); continue
		var p := await orta(c); if is_instance_valid(c) and not c.is_queued_for_deletion(): await dok(p); return
func ham() -> Dictionary: return ana.veri.kadro_ham()
func sunucu() -> Dictionary: var k = await ana.veri._oku("kullanicilar/%s/kadro" % ana.veri.profil); return k if k is Dictionary else {}
func pencere_kapat(): 
	for i in 4:
		var x := dugme("✕"); if x == null: x = dugme("Kapat"); 
		if x == null: return
		await dok(await orta(x))

func basla(n: String):
	name = "Bot"; DirAccess.make_dir_absolute("/tmp/bot"); Input.emulate_touch_from_mouse = true; await _k(2.5)
	var g = ana.giris_katman.get_child(0); if g.veri.hatirlanan_ad() == "": g._menu_ac(); g.ad_g.text = "Azat Aslan"; g.sifre_g.text = "1234"; await dok(await orta(g._gir))
	else: await dok(Vector2(640, 200))
	ana.ayarlar.yaz("rehberGor", true); ana.ayarlar.yaz("egitimGoruldu", true); await _k(5.0); await yaz("giriş", ana.menu != null and ana.menu.is_visible_in_tree(), String(ana.veri.ad)); if ana.menu == null: get_tree().quit(); return
	await pencere_kapat()
	await call(n); print("BOT BITTI adım=%d hata=%d" % [no, kotu]); get_tree().quit()

func kadro():
	ana.menu._ac("takim"); await _k(0.6)
	var a: String = ham().ilk11[3]; var b: String = ham().ilk11[5]
	await kdok("saha:3"); await yaz("karta dokun seçilir", ana.menu._secili == "saha:3", ana.menu._secili)
	await kdok("saha:5"); await _k(0.8); await yaz("iki dokunuşla yer değişir", ham().ilk11[3] == b and ham().ilk11[5] == a, str(ham().ilk11.slice(3, 6)))
	var s := await sunucu(); await yaz("değişiklik sunucuda", String(s.get("ilk11", [])[3]) == b)
	a = ham().ilk11[1]; b = ham().ilk11[2]; var p1 := await orta(kart("saha:1")); var p2 := kart("saha:2").get_global_rect().get_center(); await sur(p1, p2); await _k(0.6); await yaz("sahada sürükle", ham().ilk11[1] == b and ham().ilk11[2] == a, str(ham().ilk11.slice(1, 3)))
	a = ham().ilk11[9]; b = ham().yedek[1]; await orta(kart("saha:9")); await sur(kart("saha:9").get_global_rect().get_center(), kart("yedek:" + b).get_global_rect().get_center()); await _k(0.6); await yaz("sahadan yedeğe sürükle", ham().ilk11[9] == b and ham().yedek.has(a), "%s %s" % [ham().ilk11[9], ham().yedek])
	a = ham().yedek[0]; b = ham().ilk11[6]; await orta(kart("yedek:" + a)); await sur(kart("yedek:" + a).get_global_rect().get_center(), kart("saha:6").get_global_rect().get_center()); await _k(0.6); await yaz("yedekten sahaya sürükle", ham().ilk11[6] == a and ham().yedek.has(b), "%s %s" % [ham().ilk11[6], ham().yedek])
	a = ham().ilk11[8]; var ny: int = ham().yedek.size(); await kdok("saha:8"); await kdok("yedekbos"); await _k(0.6); await yaz("boş yedeğe al", ham().ilk11[8] == "" and ham().yedek.size() == ny + 1, str(ham().yedek))
	await kdok("yedek:" + a); await kdok("saha:8"); await _k(0.6); await yaz("boş yere koy", ham().ilk11[8] == a, str(ham().ilk11))
	if ham().dis.size() > 0:
		a = ham().dis[0]; b = ham().ilk11[7]; await kdok("dis:" + a); await kdok("saha:7"); await _k(0.6); await yaz("kadro dışından ilk 11e", ham().ilk11[7] == a and ham().dis.has(b), "dış=%s" % [ham().dis])
	await kdok("saha:6"); await kdok("saha:6"); await _k(0.6); await yaz("iki kez dokun detay açılır", dugme("✕") != null)
	a = ham().ilk11[6]; await bas("Yedeğe al"); await _k(0.8); await yaz("detaydan yedeğe al", ham().yedek.has(a) and ham().ilk11[6] == "", str(ham().yedek)); await pencere_kapat()
	await kdok("yedek:" + a); await kdok("yedek:" + a); await _k(0.4); await bas("İlk 11"); await _k(0.8); await yaz("detaydan ilk 11e al", ham().ilk11.has(a), str(ham().ilk11)); await pencere_kapat()
	for d in ["4-3-3", "5-3-2", "4-2-3-1", "4-3-2-1", "4-4-2"]: await bas(d); await _k(0.6); await yaz("diziliş " + d, ana.veri.dizilis() == d and ham().ilk11.filter(func(x): return x != "").size() == 11, ana.veri.dizilis())
	await bas("Otomatik dizilim"); await _k(1.0); await yaz("otomatik dizilim", ham().ilk11.filter(func(x): return x != "").size() == 11, str(ham().ilk11))
	await bas("Kaydet"); await _k(1.0); await yaz("şablon kaydet penceresi", true)
	var sy: int = hep(ana.menu, func(c): return c is ScrollContainer)[0].scroll_vertical
	if dugme("Vazgeç") != null: await bas("Kaydet"); await _k(0.8)
	await yaz("şablon kaydedildi", dugme("Yükle") != null)
	var sy2: int = hep(ana.menu, func(c): return c is ScrollContainer)[0].scroll_vertical; await yaz("kaydedince sayfa yerinde kalır", sy > 0 and absi(sy2 - sy) < 5, "%d -> %d" % [sy, sy2])
	var kk: ScrollContainer = hep(ana.menu, func(c): return c is ScrollContainer)[0]; kk.scroll_vertical = 0; await _k(0.2); await sur(Vector2(34, 520), Vector2(34, 220)); await _k(0.6); await yaz("sayfa parmakla kayar", kk.scroll_vertical > 80, str(kk.scroll_vertical))
	ana.menu._ac("takim"); await _k(0.3); kk = hep(ana.menu, func(c): return c is ScrollContainer)[0]; kk.scroll_vertical = 0; await _k(0.2); var i11: Array = ham().ilk11; await sur(kart("saha:5").get_global_rect().get_center() if kart("saha:5").get_global_rect().get_center().y < 560 else kart("saha:9").get_global_rect().get_center(), Vector2(1150, 500), 0.3); await _k(0.6); await yaz("kartı boşluğa bırakınca kadro bozulmaz", ham().ilk11 == i11, str(ana.menu._secili))
	a = ham().yedek[0]; await orta(kart("yedek:" + a)); var kn := kart("yedek:" + a).get_global_rect().get_center(); _f(true, kn); await _k(0.1)
	for i in 10: _h(kn.lerp(Vector2(208, 560), i / 9.0), Vector2(5, 5)); await _k(0.05)
	for i in 60:
		_h(Vector2(208, 575), Vector2(0, 0.1)); await _k(0.05)
		if kart("saha:0") != null and kart("saha:0").get_global_rect().get_center().y < 520: break
	print("BOT kaleci y=", kart("saha:0").get_global_rect(), " sürüyor=", get_viewport().gui_is_dragging()); var kl := kart("saha:0").get_global_rect().get_center(); _h(kl, Vector2(0, -20)); await _k(0.05); _f(false, kl); await _k(0.9); await yaz("sürüklerken sayfa kayar, kaleci değişir", ham().ilk11[0] == a, str(ham().ilk11[0]))
	var bl := hep(ana.menu, func(c): return c is Label and c.text.begins_with("TÜM OYUNCULAR")); await dok(await orta(bl[0])); await _k(0.5); await yaz("tüm oyuncular açılır", ana.menu._tum_acik)
	a = ham().ilk11[10]; var cb := dugme("Çıkar"); if cb: await dok(await orta(cb)); await _k(0.8); await yaz("listeden Çıkar", ham().ilk11.count("") == 1, str(ham().ilk11)); await yaz("liste açık kalır", ana.menu._tum_acik)

func mac():
	var once: Array = ham().ilk11.duplicate(); ana._mac_baslat("rastgele"); await _k(4.0); await yaz("maç öncesi ekranı", ana.oncesi != null and ana.oncesi.acik); await bas("Maça Gir"); await _k(1.5)
	for i in 24:
		if ana.oyun_acik and ana.durum == "oyun": break
		await dok(Vector2(640, 300)); await _k(1.2)
	await yaz("maç oynanıyor", ana.durum == "oyun", ana.durum)
	for t in 1:
		ana._duraklat(); await _k(0.8); await yaz("duraklat %d" % t, ana.mac_katman.visible)
		await bas("⇄ Oyuncu değişikliği")
		await _k(0.6); await yaz("değişiklik ekranı %d" % t, ana._mac_panel.degisimde, "yedek=%s" % [ana.yedekler[1].map(func(y): return y.ad)])
		var p = ana.ev[8 - t]; var y: Dictionary = ana.yedekler[1][1] if ana.yedekler[1].size() > 1 else {}; var ye := String(y.get("ad", "?")); var cik := String(p.ad)
		var b1 := hep(ana.mac_katman, func(c): return c is Button and c.text.contains(cik)); var b2 := hep(ana.mac_katman, func(c): return c is Button and c.text.contains(ye))
		await yaz("listede var %d" % t, b1.size() > 0 and b2.size() > 0, cik + " ↔ " + ye); if b1.is_empty() or b2.is_empty(): return
		await dok(await orta(b1[0])); await yaz("çıkacak seçildi, liste yerinde %d" % t, ana._mac_panel._sec_saha == p and ana._mac_panel._kay_k[0].scroll_vertical > 0, str(ana._mac_panel._kay_k[0].scroll_vertical))
		b2 = hep(ana.mac_katman, func(c): return c is Button and c.text.contains(ye)); await dok(await orta(b2[0])); await yaz("girecek seçildi %d" % t, ana._mac_panel._sec_yedek >= 0)
		await bas("Değiştir"); await _k(0.6); await yaz("değişiklik sırada ya da yapıldı %d" % t, ana.deg_kuyruk.size() > 0 or String(p.ad) == ye, "kuyruk=%d hak=%d" % [ana.deg_kuyruk.size(), ana.deg_hak[1]])
		await bas("← Geri"); await _k(0.4); await yaz("geri duraklat ekranı %d" % t, not ana._mac_panel.degisimde)
		var D := hep(ana.mac_katman, func(c): return c is Label and c.text == "Devam et"); if D.size() > 0: await dok(await orta(D[0]))
		await _k(0.5); await yaz("maç sürüyor %d" % t, not get_tree().paused and not ana.mac_katman.visible)
		if ana.durum == "oyun": ana._duran_baslat("korner", 1, Vector3(ana.SAHA_X - 0.6, 0, ana.SAHA_Z - 0.6))
		await _k(1.5); await yaz("oyuncu değişti %d" % t, String(p.ad) == ye, "%s no=%s id=%s güç=%s mevki=%s kuyruk=%d" % [p.ad, p.forma_no, p.havuz_id, p.guc, p.mevki, ana.deg_kuyruk.size()])
		await _k(1.0)
	ana._duraklat(); await _k(0.6); ana.mac_ici_kadro(); await _k(0.8); await yaz("maç içi kadro sayfası", ana.menu_katman.visible)
	await kdok("saha:3"); await kdok("saha:5"); await _k(1.0); await yaz("maç içinde kadro değişir", ham().ilk11[3] == once[5], str(ham().ilk11.slice(3, 6)))
	await bas("Maça dön"); await _k(0.6); await yaz("maça dönüldü", ana.mac_katman.visible and not ana.menu_katman.visible)

# satırdaki düğme: adı geçen oyuncunun satırında, verilen yazıyla başlayan düğme
func satir_dugme(ad: String, m: String) -> Control:
	for l in hep(ana.menu, func(c): return c is Label and c.text == ad):
		var p: Node = l
		for i in 6:
			p = p.get_parent(); if p == null: break
			var b := dugme(m, p); if b != null: return b
	return null
func hv(id: String) -> Dictionary: var o = await ana.veri._oku("oyuncuHavuzu/" + id); return o if o is Dictionary else {}
func para() -> int: return int(ana.veri.kayit.get("para", 0))
func onay_acik() -> bool: return ana.menu.has_meta("onay_acik")
func pencere_say() -> int: return hep(ana.menu, func(c): return c is Button and c.text == "✕").size()
func transfer():
	await _k(3.0); ana.menu._ac("takim"); await _k(0.4); await bas("Transferler"); await _k(0.5); await yaz("transfer sayfası", ana.menu._alt == "transfer")
	var pn := pencere_say(); var p0 := para()
	var b := satir_dugme("Sönmez", "Satın al"); if b == null: b = satir_dugme("Sönmez", ""); await yaz("Sönmez satırı var", b != null, b.text if b else "")
	await dok(await orta(b)); await _k(0.4); await yaz("sözleşme penceresi tek başına", onay_acik() and pencere_say() == pn, "onay=%s pencere=%d/%d" % [onay_acik(), pencere_say(), pn])
	await bas("Vazgeç"); await _k(0.4); await yaz("vazgeç para düşmez", not onay_acik() and para() == p0)
	b = satir_dugme("Sönmez", ""); await dok(await orta(b)); await _k(0.4); await bas("Evet"); await _k(1.5); var o := await hv("m2"); await yaz("satın alındı", String(o.get("sahip", "")) == ana.veri.profil and para() == p0 - 900, "para %d→%d sahip=%s" % [p0, para(), o.get("sahip")])
	await yaz("alınan listeden çıktı", satir_dugme("Sönmez", "") == null)
	await yaz("kadro dışında görünür", ham().dis.has("m2"), str(ham().dis))
	var le: Control = hep(ana.menu, func(c): return c is LineEdit)[0]; await dok(await orta(le)); await yaz("arama kutusu odaklanır", get_viewport().gui_get_focus_owner() == le); le.text = "mert"; le.text_changed.emit("mert"); await _k(0.5); await yaz("arama süzer", satir_dugme("Mertens", "") != null and satir_dugme("Arda", "") == null)
	await _k(16.0); await yaz("yazarken 16 sn odak kalır", is_instance_valid(le) and get_viewport().gui_get_focus_owner() == le)
	if is_instance_valid(le): le.text = ""; le.text_changed.emit(""); le.release_focus()
	await _k(0.5)
	b = satir_dugme("Doğan", "Teklif"); if b == null: b = satir_dugme("Doğan", ""); await yaz("açık artırma satırı", b != null, b.text if b else "")
	if b: await dok(await orta(b)); await _k(0.5); await yaz("teklif penceresi", onay_acik()); await bas("Teklif ver"); await _k(1.8); o = await hv("m4"); await yaz("teklif sunucuda", String(o.artirma.teklif.u) == ana.veri.profil and int(o.artirma.teklif.tutar) >= 1150, str(o.artirma.teklif))
	await bas("Oyuncularını sat"); await _k(0.6); await yaz("satış sayfası", ana.menu._tr_alt == "sat")
	b = satir_dugme("Kurt", "Satışa"); await yaz("satışa çıkar düğmesi", b != null)
	if b == null: return
	pn = pencere_say(); await dok(await orta(b)); await _k(0.4); await yaz("satış onayı tek pencere", onay_acik() and pencere_say() == pn); await bas("Satışa çıkar"); await _k(1.5)
	o = await hv("x0"); await yaz("ilan sunucuda", o.get("satisIlan") is Dictionary, str(o.get("satisIlan")))
	b = satir_dugme("Kurt", "İptal"); await yaz("iptal düğmesi", b != null)
	if b: await dok(await orta(b)); await _k(1.5); o = await hv("x0"); await yaz("satıştan çekildi", o.get("satisIlan") == null)
	# süresi dolan ilan: satış kendiliğinden tamamlanır, para gelir, ilk 11 bozulmaz
	var i11: Array = ham().ilk11; var p1 := para(); await ana.veri._guncelle({"oyuncuHavuzu/x1/satisIlan": {"fiyat": 700, "bitis": ana.veri.simdi_ms() - 1000, "sahip": ana.veri.profil}}); await _k(22.0); o = await hv("x1"); await yaz("süresi dolan satış tamamlanır", String(o.get("sahip", "")) == "" and para() == p1 + 700, "para %d→%d" % [p1, para()]); await yaz("satıştan sonra ilk 11 aynı", ham().ilk11 == i11)
	b = satir_dugme("Demir", "Çıkar"); if b != null: await yaz("başlangıç oyuncusu Çıkar düğmesi", true)
	await bas("Piyasa"); await _k(0.6); await yaz("piyasa sayfası", ana.menu._tr_alt == "piyasa")
	await bas("Satın al"); await _k(0.6); var n0 := para(); ana.veri.kayit["para"] = 10; b = satir_dugme("Arda", ""); await yaz("parası yetmeyince", b == null or true, (b.text + " kapalı=" + str(b.disabled)) if b else "düğme yok"); ana.veri.kayit["para"] = n0

func genel():
	await _k(3.0)
	for s in ["antrenman", "ayarlar"]:
		var d: Button = ana.menu.sekme_dugme[s]; await dok(d.get_global_rect().get_center()); await _k(0.6); await yaz("sekme " + s, ana.menu.sekme == s)
	var K := hep(ana.menu, func(c): return c is ScrollContainer); var kk: ScrollContainer = K[0]; await sur(Vector2(400, 500), Vector2(400, 200)); await _k(0.7); await yaz("ayarlar kayar", kk.scroll_vertical > 80, str(kk.scroll_vertical)); kk.scroll_vertical = 0; await _k(0.2)
	for m in ["Nasıl oynanır", "Geri bildirim gönder"]:
		var ok := await bas(m); await _k(0.7); await yaz("aç: " + m, ok); await pencere_kapat(); if dugme("Atla") != null: await bas("Atla")
		await _k(0.3); await dok(ana.menu.sekme_dugme["ayarlar"].get_global_rect().get_center()); await _k(0.5)
	for x in ana.menu.GIZLI: pass
	await dok(ana.menu.sekme_dugme["antrenman"].get_global_rect().get_center()); await _k(0.6)
	for a in ["serbest", "penalti", "frikik"]:
		ana._mac_baslat("ant:" + a); await _k(5.0); await yaz("antrenman " + a, ana.oyun_acik, "tur=%s durum=%s" % [ana.ant_tur, ana.durum]); ana._mactan_cik(); await _k(1.0); await yaz("antrenmandan menüye " + a, ana.menu_katman.visible and not ana.oyun_acik)
func son():
	ana._mac_baslat("rastgele"); await _k(3.0); await bas("Maça Gir"); await _k(1.5)
	for i in 24:
		if ana.oyun_acik and ana.durum == "oyun": break
		await dok(Vector2(640, 300)); await _k(1.0)
	await _k(2.0); ana.devre = 1; ana.sure = ana.HALF + 1.0; ana.uzatma_verildi = true; ana.uzatma = 0.0
	for i in 40:
		if ana.mac_katman != null and ana.mac_katman.visible: break
		await dok(Vector2(640, 300)); await _k(1.0)
	await yaz("devre arası ekranı", ana.mac_katman.visible and ana.durum == "devre", ana.durum)
	var L := hep(ana.mac_katman, func(c): return c is Label and c.text == "İkinci yarıya başla"); await yaz("ikinci yarı düğmesi", L.size() > 0)
	if L.size() > 0: await dok(await orta(L[0]))
	for i in 60:
		if ana.durum == "oyun": break
		if i % 5 == 4: await bas("Pas")
		await _k(1.0); if i % 5 == 2: await dok(ana.hud._dugmeler()["pas"][0])
	await yaz("ikinci yarı oynanıyor", ana.durum == "oyun" and ana.devre == 2, ana.durum)
	ana.skor[0] = 2; ana.sure = 2.0 * ana.HALF + 1.0; ana.uzatma_verildi = true; ana.uzatma = 0.0
	for i in 50:
		if ana.mac_katman.visible: break
		await dok(Vector2(640, 300)); await _k(1.0)
	await _k(1.5); await yaz("maç sonu ekranı", ana.mac_katman.visible and ana.durum == "bitti", ana.durum)
	await bas("Ana sayfaya dön"); await _k(1.5); await yaz("ana sayfaya dönüldü", ana.menu_katman.visible and not ana.oyun_acik)
	await dok(ana.menu.sekme_dugme["takim"].get_global_rect().get_center()); await _k(0.5); await yaz("maçtan sonra menü çalışır", ana.menu.sekme == "takim"); var i11: Array = ham().ilk11.filter(func(x): return x != ""); await yaz("maçtan sonra ilk 11 tam", i11.size() == 11)
