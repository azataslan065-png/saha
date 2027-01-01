# Yalnız test (--sahne=ad,ad --sahne-cikti=klasör): denetçilerin istediği ekranı açar, gerçek görüntüsünü ve o anki ölçülen durumu kaydeder
extends Node
const MENU := {"menu_kadro": "takim", "menu_transfer": "takim", "menu_antrenman": "antrenman", "menu_ayarlar": "ayarlar", "menu_forma": "takim", "menu_mac": "rastgele", "menu_ayar_mac": "ayarlar", "menu_ayar_kontrol": "ayarlar", "menu_kadro2": "takim", "menu_sat": "takim", "menu_piyasa": "takim"}
var ana; var K := ""; var C := []
func _k(n: int): for i in n: await get_tree().process_frame
func dok(p: Vector2, bas: bool, i := 0): var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = bas; ana.get_viewport().push_input(e, true)
func tik(p: Vector2): dok(p, true); await _k(2); dok(p, false); await _k(2)
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; var S := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sahne="): S = Array(a.substr(8).split(","))
		if a.begins_with("--sahne-cikti="): K = a.substr(14)
	while ana.menu == null or ana.veri.takimlar.is_empty(): await _k(5)
	await _k(30)
	for s in S.filter(func(x): return MENU.has(x)): ana.menu._alt = "forma" if s == "menu_forma" else ("transfer" if s in ["menu_transfer", "menu_sat", "menu_piyasa"] else "kadro"); ana.menu._tr_alt = {"menu_sat": "sat", "menu_piyasa": "piyasa"}.get(s, "al"); ana.menu._ayar_bolum = {"menu_ayar_mac": "mac", "menu_ayar_kontrol": "kontrol"}.get(s, "ses"); ana.menu._kay_y["takim"] = 460 if s == "menu_kadro2" else 0; ana.menu._ac(MENU[s]); await _k(25); await cek(s)
	for s in S.filter(func(x): return String(x).begins_with("pop_")):
		var M = ana.menu; M._alt = "kadro"; M._kay_y["takim"] = 0; M._ac("takim"); await _k(12); var ids: Array = ana.veri.havuz.keys(); var sat: Array = ids.filter(func(i): return ana.veri.havuz[i] is Dictionary and ana.veri.havuz[i].get("satista", false) and not ana.veri.artirma_aktif(ana.veri.havuz[i])); var ben: String = ana.veri.kadro_ham().ilk11[9]
		match s:
			"pop_cikis": M._onay("Çıkış", [], "SAHA kapatılsın mı?", "Kapat", true)
			"pop_detay": M._oyuncu_detay(ben)
			"pop_al": M._al_sor(sat[0])
			"pop_teklif": M._teklif_sor(ids.filter(func(i): return ana.veri.artirma_aktif(ana.veri.havuz[i]))[0])
			"pop_para": M.ek.para_ac()
			"pop_yenilik": M.yenilikler()
			"pop_rehber": M.rehber_ac(1)
			"pop_duran": M._duran_secici("penalti", "Penaltı")
			"pop_karsilas": M.ek.karsilastir(sat[0])
			"pop_kol": M._ac("kol")
			"pop_gb": M._ac("geribildirim")
			"pop_talimat": M._ac("talimat")
		await _k(20); await cek(s)
		for c in M.get_children(): if c.get_index() > 3 and c is Control and c.find_children("*", "CenterContainer", false, false).size() > 0: c.queue_free()
	S = S.filter(func(x): return not MENU.has(x) and not String(x).begins_with("pop_"))
	if S.size() > 0:
		ana._mac_baslat("rastgele"); await _k(15)
		if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat()
		ana._mac_gir("rastgele", "", {}); await _k(5)
	for s in S: await kur(s); await cek(s); ana._panel_kapat()
	var f := FileAccess.open(K + "/durum.json", FileAccess.WRITE); f.store_string(JSON.stringify(C)); f.close(); print("SAHNE bitti ", C.size()); get_tree().quit()
func _ornek_ist():   # dolu istatistik ve goller (görüntü denetimi)
	for t in [1, -1]: for k in ana.istat[t]: if k in ["sut", "isabet", "korner", "faul", "ofsayt", "sari"]: ana.istat[t][k] = {"sut": [11, 7], "isabet": [6, 3], "korner": [5, 2], "faul": [8, 12], "ofsayt": [1, 3], "sari": [1, 2]}[k][0 if t == 1 else 1]
	ana.istat[1].sahiplik = 58.0; ana.istat[-1].sahiplik = 42.0; ana.skor = [2, 1]
	ana.olaylar = [{"type": "goal", "team": "home", "min": 23, "player": "Ali Ateş", "player2": "Can Güneş"}, {"type": "pen_goal", "team": "away", "min": 41, "player": "Fehim Duman"}, {"type": "yellow", "team": "away", "min": 55, "player": "Koç"}, {"type": "goal", "team": "home", "min": 78, "player": "Polat"}]
func temiz():
	if ana.toren != null and ana.toren.aktif: ana.toren.bitis = Callable(); ana.toren.bitir()
	ana._panel_kapat(); ana._tekrar_dugme(false); ana.TEK = {}; ana.VAR = {}; ana.PEN = {}; ana.hud.tekrar_gizle = false; ana.hud.var_ekran = false; ana._kam_mac = ""; ana.devre = 1; ana.sure = 60.0; ana.durum = "oyun"; ana.duran_oyuncu = null
	ana.top.golde = false; ana.top.disarida = false; ana.toplayici.sifirla(); ana.top.sahip = null; ana._kam_otur = true; await _k(6); ana.durum = "oyun"
func gec(): var r: Rect2 = ana.toren._gec.get_global_rect(); await tik(Vector2(r.position.x + r.size.x * 0.2, r.get_center().y)); ana.toren._gec.pressed.emit(); await _k(12)
func kur(s: String):
	await temiz(); var h: float = ana.hy(1); var r = ana.dep[7]
	if s.contains("@"):   # tac@naimspor@yakin : stadyum ve kamera seçimi
		var P := s.split("@"); s = P[0]; ana._stat_uygula(P[1]); ana._kam_mac = P[2] if P.size() > 2 else ""; await _k(8)
	match s:
		"toren_giris", "toren_giris_gec": ana._baslama_vurusu(-1, false); ana._toren().basla("giris", func(): ana.durum = "baslama"; ana.durum_sure = 1.2); await _k(45); if s.ends_with("_gec"): await gec()
		"toren_ikinci", "toren_ikinci_gec":
			ana.devre = 2; ana.sure = ana.HALF; ana._baslama_vurusu(1, false); ana._toren().basla("ikinci", func(): ana.durum_sure = 1.2); await _k(45); if s.ends_with("_gec"): await gec()
		"devre_arasi": _ornek_ist(); ana.durum = "devre"; ana._devre_paneli(); await _k(8)
		"duraklat": ana._duraklat(); await _k(8)
		"mac_oncesi": ana._baslama_yer(); ana._oncesi_ac(ana._oncesi_bilgi("Rastgele maç", 8), func(): pass, func(): pass); await _k(90)
		"gir_ana", "gir_panel":
			var ck := CanvasLayer.new(); ck.layer = 20; ana.add_child(ck); var gg = preload("res://scripts/giris.gd").new(); ck.add_child(gg); gg.kur(ana.veri); if s == "gir_panel": gg._menu_ac()
			await _k(30); _gecici_k = ck
		"kilit", "kilit_devam":   # telefon ekranı kapanıp açılır (gerçek bildirimlerle, ikişer kez)
			await _k(30); for w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_RESUMED]: get_tree().root.propagate_notification(w)
			await _k(10); if s == "kilit_devam": ana._devam(); await _k(20)
		"duraklat_devam", "devre_arasi_devam":   # çubuk, Koş ve Şut basılıyken ekran değişir; parmaklar panelde kalkar; panel kapanır
			var D: Dictionary = ana.hud._dugmeler(); dok(ana.hud._stick_yer(), true, 0); dok(D.kos[0], true, 1); dok(D.sut[0], true, 2); await _k(3)
			if s == "duraklat_devam": ana._duraklat()
			else: ana.devre = 2; ana.sure = ana.HALF; ana.durum = "devre"; ana._devre_paneli()
			await _k(8); dok(ana.hud._stick_yer(), false, 0); dok(D.kos[0], false, 1); dok(D.sut[0], false, 2); await _k(2)
			if s == "duraklat_devam": ana._devam()
			else:
				ana._ikinci_yari(); await _k(3)
				if ana.toren != null and ana.toren.aktif: await gec()
			await _k(12)
		"degisim2":   # çıkacak orta saha seçili: yalnız orta saha yedekleri açık
			get_tree().paused = true; var me = ana._ekran(); ana.cikanlar[1] = [{"ad": "Mert Şahin"}]; me.degisim(func(): pass); me._sec_saha = ana.ev.filter(func(q): return q.mevki == "O")[0]; me._degisim_ciz(""); await _k(8)
		"degisim": get_tree().paused = true; ana._ekran().degisim(func(): pass); await _k(8)
		"mac_sonu": _ornek_ist(); ana.durum = "bitti"; ana._mac_sonu_paneli(); await _k(10)
		"tac": ana.top.hiz = Vector3(0, 0, 8); ana._out_oldu(Vector3(10, 0.1, 34.6), r); await _k(70)
		"tac_vurus":   # top gerçekten dışarı vurulur (doğrudan _out_oldu çağırmak topun uçmasını gizliyordu)
			ana.top.position = Vector3(-9.0, 0.11, 32.0); await _k(8); ana.top.son_dokunan = ana.ev[7]; ana.top.hiz = Vector3(1.5, 7.0, 24.0); await _k(int(OS.get_environment("TV")) if OS.has_environment("TV") else 22)
		"tac_atis":   # atıcı yerinde bekler / topu elle atar (TA=1)
			ana.kontrol = ana.ev[7]; ana.top.position = Vector3(-9.0, 0.11, -32.0 if OS.get_environment("TZ_") == "uzak" else 32.0); ana.top.sahip = null; ana.top.son_dokunan = ana.dep[7]; ana.top.hiz = Vector3(1.0, 5.0, signf(ana.top.position.z) * 20.0); await _k(20)
			for q in 300: await _k(1); if ana.durum == "duran" and ana._atici == null and ana.toplayici.aktif.is_empty(): break
			await _k(20); if OS.has_environment("TA"): ana.hud.pas_bas = true; await _k(int(OS.get_environment("TA")))
		"dt_korner", "dt_tac", "dt_tacu", "dt_kale", "dt_serbest", "dt_penalti", "dt_korner_kay":   # kullanıcının duran topu: atıcının arkası; _kay: ekran kaydırılmış
			ana.demo = false; ana.top.sahip = null; ana.top.son_dokunan = ana.dep[5]
			match s:
				"dt_tac": ana._out_oldu(Vector3(-20, 0.1, 34.6), ana.dep[5])
				"dt_tacu": ana._out_oldu(Vector3(14, 0.1, -34.6), ana.dep[5])
				"dt_kale": ana._out_oldu(Vector3(-h * 53.0, 0.1, 12), ana.dep[5])
				"dt_serbest": ana._duran_baslat("serbest", 1, Vector3(h * 27.0, 0.11, 9))
				"dt_penalti": ana._duran_baslat("penalti", 1, Vector3(h * 41.5, 0.11, 0))
				_: ana._out_oldu(Vector3(h * 53.0, 0.1, 12), ana.dep[5])
			for q in 260: await _k(1); if ana._atici == null and ana.toplayici.aktif.is_empty(): break
			await _k(20)
			if s.ends_with("_kay"):
				dok(Vector2(560, 200), true, 4); for q in 10: var e := InputEventScreenDrag.new(); e.index = 4; e.position = Vector2(560 + q * 25, 200); e.relative = Vector2(25, 0); ana.get_viewport().push_input(e, true); await _k(1)
				dok(Vector2(810, 200), false, 4); await _k(12)
		"deg_cik", "deg_cak", "deg_gir", "vid_degisim":   # v1.1.0: oyuncu değişikliği sahnesi (çak); ana kamera yerinde kalır, köşede yayın penceresi
			ana.demo = false; ana.top.sahip = null; ana.top.son_dokunan = ana.dep[5]; ana.ev[7].position = Vector3(-2, 0, 18); ana._duran_baslat("serbest", 1, Vector3(h * 27.0, 0.11, 9))
			for q in 200: await _k(1); if ana._atici == null: break
			ana.deg_hak[1] = 5; var dp = ana.ev.filter(func(q): return q != ana.duran_oyuncu and q.mevki != "K" and not q.dis); dp.sort_custom(func(a, b): return a.position.z > b.position.z)
			print("VIDEO basla ", Engine.get_frames_drawn()); print("DEG istek=", ana.degisim_iste(dp[0], ana.deg_uygun_yedek(dp[0]))); await _k(3)
			var bk: String = {"deg_cik": "cik", "deg_cak": "cak", "deg_gir": "gir"}.get(s, ""); var n := 0
			while n < 900 and ana.degs.suruyor():
				await _k(1); n += 1
				if bk != "" and bk == ana.degs.faz and ana.degs.t > {"cik": 1.2, "cak": 0.45, "gir": 1.3}[bk]: break
			print("DEG faz=", ana.degs.faz, " kare=", n); print("VIDEO bitti ", Engine.get_frames_drawn())
		"skorbord", "vid_skorbord":   # yeni skorbord: bütün olaylar gerçek oyun yollarından; "skorbord" levha, "vid_" video
			if OS.get_cmdline_user_args().has("--hizli3b"): ana.get_viewport().scaling_3d_scale = 0.3
			var H = ana.hud; var levha: Image = null; var kr := 0; var vid: bool = s == "vid_skorbord"; ana.demo = false; ana.set_meta("oto", true); await _k(20); ana.sure = ana.HALF + ana.HALF * 0.4; ana.devre = 2
			ana.olaylar = [{"type": "goal", "min": 23, "player": "Ateş", "team": "home"}, {"type": "yellow", "min": 34, "player": "Koç", "team": "home"}, {"type": "goal", "min": 51, "player": "Uslu", "team": "away"}]; ana.skor = [1, 1]; await _k(40); print("VIDEO basla ", Engine.get_frames_drawn())
			var o1 = ana.ev[9]; var o2 = ana.dep[5]; var ADIM := [
				["gol", func(): ana._olay("goal", o1); ana.skor[0] += 1; H.gol_bant = {"kod": H.kod[0], "renk": H.renk[0], "yazi": H.yazi[0], "ad": "Mert Ateş", "dk": 64, "kk": false}; H._gb_t = 0.0, [8, 12, 18, 80], 170], ["sari", func(): ana._olay("yellow", o2); ana._hakem_kart(Color("#f0c14b"), o2), [5, 12, 40, 90], 105],
				["degis", func(): var L := [["cik", "Mert Şahin"], ["gir", "Kaan Öztürk"]]; ana._olay("sub", ana.ev[7]); for x in L: H.deg_bant.append({"faz": x[0], "ad": x[1], "kod": H.kod[0], "renk": H.renk[0], "yazi": H.yazi[0], "sira": ""}); H._db_t = 0.0, [10, 40, 66, 100], 140],
				["gol2", func(): ana._olay("goal", o2); ana.skor[1] += 1; H.gol_bant = {"kod": H.kod[1], "renk": H.renk[1], "yazi": H.yazi[1], "ad": "Abdurrahman Karamustafaoğlu", "dk": 67, "kk": true}; H._gb_t = 0.0, [9, 20, 60, 142], 170], ["var", func(): H.var_bant = "VAR KONTROLÜ"; H.var_alt = "Gol inceleniyor"; H.var_renk = Color("#8b5cf6"), [6, 14, 40, 60], 62],
				["iptal", func(): H.var_bant = "GOL İPTAL"; H.var_alt = "Ofsayt"; H.var_renk = Color("#d8443a"); ana.skor[1] -= 1; ana.olaylar.pop_back(), [5, 9, 16, 60], 90], ["kapan", func(): H.var_bant = "", [5, 10], 40],
				["kirmizi", func(): ana._olay("red", o2); ana._hakem_kart(Color("#d8443a"), o2), [12, 60], 105], ["uzatma", func(): ana.sure = ana.HALF * 2.0 + 2.0; ana.uzatma = ana.HALF * 4.0 / 45.0; ana.uzatma_verildi = true, [14, 50], 110],
				["ofsayt", func(): H.var_kutu = ""; H.var_bant = "OFSAYT"; H.var_alt = "Fark 0,23 m · Mert Şahin önde"; H.var_renk = Color("#d8443a"), [14, 40], 60], ["son", func(): H.var_kutu = "VAR"; H.var_bant = ""; ana._boya_renk[1][0] = Color("#f2b705"); ana._boya_renk[-1][0] = Color("#14181d"); ana.hud_tabela(), [14, 26, 36, 60], 70]]
			for A in ADIM:
				if A[0] == "ofsayt" or A[0] == "kapan": pass
				A[1].call(); var n := 0
				while n < A[3]:
					await _k(1); n += 1
					if not vid and n in A[2]:
						await RenderingServer.frame_post_draw; var im: Image = ana.get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); var g := int(im.get_width() * 0.40); var yk := int(im.get_height() * 0.27)
						if levha == null: levha = Image.create(g * 4, yk * 9, false, Image.FORMAT_RGB8)
						levha.blit_rect(im, Rect2i(0, 0, g, yk), Vector2i(kr % 4 * g, kr / 4 * yk)); kr += 1
			print("VIDEO bitti ", Engine.get_frames_drawn()); ana.remove_meta("oto")
			if levha != null: levha.save_jpg(K + "/levha.jpg", 0.9); print("LEVHA ", kr)
		"vid_mac":   # yayın kamerasında açık oyun (titreme ve hareket denetimi)
			ana.set_meta("oto", true); await _k(20); print("VIDEO basla ", Engine.get_frames_drawn()); await _k(210); print("VIDEO bitti ", Engine.get_frames_drawn()); ana.remove_meta("oto")
		"cizgi": ana.top.position = Vector3(12, 0.11, 33.2); ana.ev[7].position = Vector3(11, 0, 32.8); ana.top.sahip = ana.ev[7]; ana.kontrol = ana.ev[7]; ana._kam_otur = true; await _k(6)
		"kose1", "kose2", "kose3", "kose4":   # dört köşe, gerçek vuruşla (1-2 sağ, 3-4 sol; tek sayı yakın)
			var sg: float = h if s in ["kose1", "kose2"] else -h; ana.top.sahip = null; ana.top.position = Vector3(sg * 49.0, 0.11, 14.0 if s in ["kose1", "kose3"] else -14.0); ana.top.son_dokunan = ana.dep[5] if sg == h else ana.ev[3]; ana.top.hiz = Vector3(sg * 22.0, 4.0, 0)
			for q in 200: await _k(1); if ana.durum == "duran" and ana._atici == null and ana.toplayici.aktif.is_empty(): break
		"korner": ana.top.hiz = Vector3(8 * h, 0, 0); ana._out_oldu(Vector3(h * 53.0, 0.1, 12), r); await _k(70)
		"kale": ana.top.hiz = Vector3(-8 * h, 0, 0); ana._out_oldu(Vector3(-h * 53.0, 0.1, 12), r); await _k(60)
		"serbest": ana._duran_baslat("serbest", 1, Vector3(h * 26.0, 0.11, 6)); await _k(60)
		"penalti": ana._duran_baslat("penalti", 1, Vector3(h * 41.5, 0.11, 0)); await _k(60)
		"gol_tekrari":
			await _k(60); ana.top.position = Vector3(h * 53.0, 0.6, 0.5); ana.top.son_dokunan = ana.ev[9]; ana._gol_oldu(int(h)); var n := 0
			while ana.durum != "tekrar" and n < 150: await _k(1); n += 1
			await _k(20)
		"kam_kulube", "kam_tunel", "kam_kale", "kam_korner", "kam_hakem_kart", "kam_hakem_penalti", "kam_yan_bayrak", "kam_var", "kam_toplayici", "kam_toplayici2", "kam_sedye", "kam_sedye2", "kam_kameraman", "kam_foto", "kam_dorduncu", "kam_guvenlik", "kam_taraftar", "kam_taraftar2", "kam_seyirci", "kam_bayrak", "kam_forma", "kam_forma2":   # 30 Ara: yeni modellere yakın bakış
			await _k(20); var hk = ana.hakem; var bak := Vector3.ZERO; var yer := Vector3.ZERO
			match s:
				"kam_kulube": yer = Vector3(-12, 2.6, 31.5); bak = Vector3(-12, 0.9, 38.3)
				"kam_tunel": yer = Vector3(2.5, 2.2, 29.0); bak = Vector3(0, 1.3, 35.5)
				"kam_kale": yer = Vector3(44.0, 2.4, 6.0); bak = Vector3(52.5, 1.1, 0)
				"kam_korner": yer = Vector3(49.5, 1.6, 30.5); bak = Vector3(52.4, 0.8, 33.9)
				"kam_hakem_kart", "kam_hakem_penalti":
					hk.position = Vector3(5, 0, 5); hk.rotation.y = PI / 2; yer = Vector3(8.6, 1.6, 6.2); bak = Vector3(5, 1.2, 5)
					if s == "kam_hakem_kart": hk.kart_goster(Color("#f0c14b")); await _k(16)
					else: ana._hakem_gosterir(Vector3(10, 0, 5)); await _k(14)
				"kam_yan_bayrak": var y = ana.yan_hakemler[0]; ana._bayrak_kaldir(-10.0); await _k(16); yer = y.position + Vector3(0, 1.5, -3.6); bak = y.position + Vector3(0, 1.3, 0)
				"kam_seyirci": yer = Vector3(-24.0, 3.3, -38.6); bak = Vector3(-26.0, 4.3, -45.0)
				"kam_bayrak": yer = Vector3(-38.5, 4.2, -38.5); bak = Vector3(-41.2, 5.3, -44.3)
				"kam_forma", "kam_forma2":   # forma kumaşı yakından
					var fo = ana.ev[9] if s == "kam_forma" else ana.dep[8]; fo.position = Vector3(3, 0, 4); fo.rotation.y = PI * 0.5; fo.hiz = Vector3.ZERO; await _k(6); yer = Vector3(4.35, 1.35, 3.45); bak = Vector3(3, 1.12, 4)
				"kam_var": ana._var_monitor_kur(); yer = Vector3(2.8, 1.7, 33.0); bak = Vector3(4.5, 1.0, 36.6)
				"kam_kameraman": yer = Vector3(-13.0, 1.7, -32.0); bak = Vector3(-16.0, 1.1, -36.0)
				"kam_foto": yer = Vector3(50.5, 1.6, 14.5); bak = Vector3(55.1, 0.9, 16.5)
				"kam_guvenlik": yer = Vector3(44.5, 1.6, -32.0); bak = Vector3(48.0, 1.1, -36.1)
				"kam_taraftar": print("ON_SIRA ", ana.stadyum.on_sira); yer = Vector3(-8.0, 2.6, -35.0); bak = Vector3(-13.0, 2.6, -41.0)
				"kam_taraftar2": ana.stadyum.coskula(1.0, 20.0, 0.0); await _k(30); yer = Vector3(10.0, 2.4, -31.0); bak = Vector3(2.0, 2.6, -40.0)
				"kam_dorduncu": ana.durum = "duran"; ana.degisim_iste(ana.ev[9], ana.deg_uygun_yedek(ana.ev[9])); await _k(20); yer = Vector3(-2.6, 1.9, 31.6); bak = Vector3(-4.3, 1.7, 35.0)
				"kam_sedye", "kam_sedye2":   # 2: oyuncunun yanında, sedye yerde
					var sy = ana.saglik; var sk = ana.ev[6]; sk.position.x = 18.0 if s == "kam_sedye" else 9.0; ana._sakatlik_ver(sk); await _k(int(OS.get_environment("SD_K")) if OS.get_environment("SD_K") != "" else (90 if s == "kam_sedye" else 240))
					var mx: float = sy.orta(); yer = Vector3(mx - 3.5, 1.7, 30.8); bak = Vector3(mx, 0.7, 35.3)
				"kam_toplayici", "kam_toplayici2":
					ana.durum = "duran"; ana.toplayici.basla(Vector3(28.5, 0, 34.0), "tac", Vector3(30, 0.4, 35.5), Vector3(1, 0, 2), -1); await _k(8)
					if s == "kam_toplayici2": ana.toplayici.at(0.9, 0.11); await _k(int(OS.get_environment("TK_K")) if OS.get_environment("TK_K") != "" else 7)
					var tb = ana.toplayici._L[ana.toplayici.aktif.b].n if not ana.toplayici.aktif.is_empty() else ana.toplayici._L[7].n
					yer = tb.position + Vector3(-2.6, 1.5, -3.4); bak = tb.position + Vector3(0, 1.0, 0)
			var c := Camera3D.new(); c.fov = 55.0; ana.add_child(c); c.position = yer; c.look_at(bak); c.make_current(); C.append({"kam": s})
			for q in 3: await get_tree().process_frame; c.make_current()
			_gecici = c
		"vid_toplayici", "vid_sedye", "vid_tabela", "vid_kameraman":   # 30 Ara: video için (--write-movie ile); VIDEO basla/bitti satırları kesilecek kareleri verir
			await _k(20); var c := Camera3D.new(); c.fov = 52.0; ana.add_child(c); c.make_current(); _gecici = c
			if s == "vid_tabela":
				c.position = Vector3(-2.6, 1.9, 31.6); c.look_at(Vector3(-4.3, 1.6, 35.0)); print("VIDEO basla ", Engine.get_frames_drawn()); await _k(30)
				ana.durum = "duran"; ana.degisim_iste(ana.ev[9], ana.deg_uygun_yedek(ana.ev[9])); await _k(130)
			elif s == "vid_kameraman":
				c.position = Vector3(-12.6, 1.7, -32.4); c.look_at(Vector3(-16.0, 1.2, -36.0)); print("VIDEO basla ", Engine.get_frames_drawn()); await _k(150)
			elif s == "vid_toplayici":
				ana.durum = "duran"; ana.toplayici.basla(Vector3(28.5, 0, 34.0), "tac", Vector3(30, 0.4, 35.5), Vector3(1, 0, 2), -1); await _k(2)
				var tb = ana.toplayici._L[ana.toplayici.aktif.b].n; c.position = tb.position + Vector3(-2.6, 1.5, -3.4); c.look_at(tb.position + Vector3(0, 1.0, 0))
				print("VIDEO basla ", Engine.get_frames_drawn()); await _k(45); ana.toplayici.at(0.9, 0.11); await _k(70)
			else:
				var sy = ana.saglik; var sk = ana.ev[6]; sk.position = Vector3(15.0, 0, 30.0); ana._sakatlik_ver(sk); print("VIDEO basla ", Engine.get_frames_drawn())
				var n := 0
				while n < 600 and (sy.faz == "git" or n < 20 or (sy.faz == "yanda" and sy._t < 1.5)):
					var mx: float = sy.orta(); var hp: Vector3 = Vector3(mx - 3.2, 2.4, 29.2); c.position = hp if n == 0 else c.position.lerp(hp, 0.1); c.look_at(Vector3(mx + 0.6, 0.7, 34.9)); await _k(1); n += 1
			print("VIDEO bitti ", Engine.get_frames_drawn())
		"kam_avantaj", "vid_avantaj":   # 31 Ara: avantaj; hakem iki kolunu hücum yönüne uzatır, oyun sürer
			await _k(20); var c := Camera3D.new(); c.fov = 50.0; ana.add_child(c); c.make_current(); _gecici = c
			var d: float = ana.hy(1)
			c.position = Vector3(d * 1.0, 2.6, 10.5); c.look_at(Vector3(d * 3.0, 1.0, -1.0))
			print("VIDEO basla ", Engine.get_frames_drawn())
			ana._senaryo("avantaj")
			if s == "kam_avantaj": c.position = Vector3(d * 1.0, 2.2, 13.0); c.look_at(Vector3(d * 0.5, 1.1, 2.0))
			for q in (40 if s == "kam_avantaj" else 220):
				await _k(1); if s == "kam_avantaj": continue
				var tpz: Vector3 = ana.top.position; c.look_at(Vector3(lerpf(ana.hakem.position.x, tpz.x, 0.55), 1.0, lerpf(ana.hakem.position.z, tpz.z, 0.4)))
			print("VIDEO bitti ", Engine.get_frames_drawn())
		"vid_taraftar":   # 31 Ara: ön sıradaki üç boyutlu taraftarlar; gol coşkusunda zıplar
			await _k(20); var c := Camera3D.new(); c.fov = 52.0; ana.add_child(c); c.make_current(); _gecici = c
			c.position = Vector3(10.0, 2.4, -31.0); c.look_at(Vector3(2.0, 2.6, -40.0))
			print("VIDEO basla ", Engine.get_frames_drawn()); await _k(60); ana.stadyum.coskula(1.0, 8.0, 0.0)
			for q in 180: await _k(1); c.position.x -= 0.03; c.look_at(Vector3(2.0 - q * 0.02, 2.6, -40.0))
			print("VIDEO bitti ", Engine.get_frames_drawn())
		"kam_manken", "kam_slalom", "kam_istasyon", "vid_manken":   # 31 Ara: baraj mankeni ve antrenman seti
			await _k(10); var c := Camera3D.new(); c.fov = 52.0; ana.add_child(c); c.make_current(); _gecici = c
			if s in ["kam_manken", "vid_manken"]:
				ana._ant_basla("serbest"); await _k(40); var tp: Vector3 = ana.top.position; var u: Vector3 = Vector3(ana.SAHA_X, 0, 0) - tp; u.y = 0; u = u.normalized()
				c.position = tp - u * 4.5 + Vector3(0, 2.0, 0) + Vector3(-u.z, 0, u.x) * 1.2; c.look_at(tp + u * 9.0 + Vector3(0, 1.0, 0))
				if s == "vid_manken":
					print("VIDEO basla ", Engine.get_frames_drawn()); await _k(40)
					ana.duran_oyuncu.tek("Sut_1", 0.6, 1.25); await _k(14); ana.durum = "oyun"; ana.top.sahip = null; ana.top.vur(u * 22.0 + Vector3(0, 2.2, 0), Vector3.ZERO, ana.duran_oyuncu); ana._son_sut_takim = 1
					await _k(120); print("VIDEO bitti ", Engine.get_frames_drawn())
			elif s == "kam_slalom":
				ana._hrk_basla("slalom"); await _k(30); c.position = Vector3(-13.0, 2.6, 7.0); c.look_at(Vector3(6.0, 0.6, 0.0))
			else:
				ana._hrk_basla("slalom"); await _k(30); c.position = Vector3(-18.5, 2.0, -ana.SAHA_Z + 11.5); c.look_at(Vector3(-14.0, 0.3, -ana.SAHA_Z + 5.0))
			for q in 4: await get_tree().process_frame; c.make_current()
		"vid_slalom":   # 31 Ara: antrenman seti; slalom direkleri ve kenardaki ısınma istasyonu
			await _k(10); var c := Camera3D.new(); c.fov = 52.0; ana.add_child(c); c.make_current(); _gecici = c
			ana._hrk_basla("slalom"); ana.set_meta("oto", true); ana.kontrol = ana.HRK.atan; await _k(20)
			print("VIDEO basla ", Engine.get_frames_drawn())
			for q in 240:
				await _k(1); var t: float = q / 240.0
				c.position = Vector3(lerpf(-19.0, 14.0, t), lerpf(2.2, 3.0, t), lerpf(-ana.SAHA_Z + 12.0, 9.0, t)); c.look_at(Vector3(lerpf(-14.0, 20.0, t), 0.4, lerpf(-ana.SAHA_Z + 5.0, 0.0, t)))
			print("VIDEO bitti ", Engine.get_frames_drawn()); ana.remove_meta("oto")
		"kupa_toren", "vid_kupa":   # 31 Ara: lig şampiyonuna kupa töreni
			await _k(20); ana.durum = "bitti"; ana._toren().basla("son", func(): pass, 1); await _k(10); ana.toren.kupa_baslat(1, "lig")
			print("VIDEO basla ", Engine.get_frames_drawn())
			await _k(int(OS.get_environment("KP_K")) if OS.get_environment("KP_K") != "" else (210 if s == "kupa_toren" else 330))
			print("VIDEO bitti ", Engine.get_frames_drawn())
		"var_canli", "var_canli2":   # 30 Ara: VAR monitöründe pozisyon canlı (izle fazı; 2: tam ekran tekrar anı)
			await _k(30); print("SAHNE_VAR basla ", Time.get_ticks_msec()); ana._var_baslat("penalti", func(): pass, func(): pass, {"karar": "onay", "neden": ""}, {"p": ana.dep[4], "takim": 1})
			var n := 0
			while n < 3000 and not (ana.VAR.get("faz", "") == "izle" and ana.VAR.t > (1.3 if s == "var_canli" else 4.0)): await _k(1); n += 1
		_: await _k(40)   # mac: açık oyun
var _gecici: Camera3D
var _gecici_k: CanvasLayer
func cek(s: String):
	await RenderingServer.frame_post_draw; ana.get_viewport().get_texture().get_image().save_jpg(K + "/" + s + ".jpg", 0.88)
	if _gecici_k: _gecici_k.queue_free(); _gecici_k = null
	if _gecici: _gecici.queue_free(); _gecici = null; ana.kamera.make_current()
	var hud = ana.hud; C.append({"sahne": s, "kamera": ana._kam_ad(), "durum": ana.durum, "duraklatilmis": get_tree().paused, "mac_ekrani_gorunur": hud.is_visible_in_tree(), "cubuk_takili": hud._joy_id != -1, "kos_basili": hud.kos_basili, "sut_basili": hud.sut_basili, "duran_top": ana.duran_tur if ana.durum in ["duran", "baslama"] else "", "topu_kullanan_kontrolde": ana.kontrol == ana.duran_oyuncu})
	print("SAHNE ", C[-1])
