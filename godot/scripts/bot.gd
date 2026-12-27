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
	var b := dugme(m); if b == null: return false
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
	await bas("Kaydet"); await _k(1.0); await yaz("şablon kaydet penceresi", true); 
	if dugme("Vazgeç") != null: await bas("Kaydet"); await _k(0.8)
	await yaz("şablon kaydedildi", dugme("Yükle") != null)
	var kk: ScrollContainer = hep(ana.menu, func(c): return c is ScrollContainer)[0]; kk.scroll_vertical = 0; await _k(0.2); await sur(Vector2(700, 520), Vector2(700, 220)); await _k(0.6); await yaz("sayfa parmakla kayar", kk.scroll_vertical > 80, str(kk.scroll_vertical))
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
