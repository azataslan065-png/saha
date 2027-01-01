# SAHA — Godot denemesi. Saha + stadyum, 11'e 11, top kontrolü, yapay zekâ (pres, yol kesme, destek), dokunmatik kontrol.
extends Node3D

const Top = preload("res://scripts/top.gd")
const Oyuncu = preload("res://scripts/oyuncu.gd")
const Hud = preload("res://scripts/hud.gd")
const Veri = preload("res://scripts/veri.gd")
const Giris = preload("res://scripts/giris.gd")
var bakim_ek   # scripts/bakim.gd
var ag_ol      # scripts/ag_olay.gd (çevrimiçi ortak olaylar, bağlantı kalitesi)
const Menu = preload("res://scripts/menu.gd")
const Ayarlar = preload("res://scripts/ayarlar.gd")
const Ses = preload("res://scripts/ses.gd")
const Nitelik = preload("res://scripts/nitelik.gd")
const KadroEsitle = preload("res://scripts/kadro_esitle.gd")

const SAHA_X := 52.5
const SAHA_Z := 34.0
var MAC_DAKIKA_SN := 4.0          # 1 oyun dakikası = 4 sn (90' ≈ 6 dk)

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
var dh                     # duran top hedefi (scripts/duran_hedef.gd)
var oyun_acik := true      # giriş ekranı açıkken maç akmaz
var giris_katman: CanvasLayer
var menu_katman: CanvasLayer
var menu
var ayarlar
var gunes: DirectionalLight3D
var ev_ad := "EV"
var dep_ad := "DEP"
var ev_tam := ""
var dep_tam := ""
var _mat := {1: {}, -1: {}}     # takım → forma/şort/tozluk malzemeleri (renk sonradan değişir)
var yon_k := 1                 # ev takımının hücum yönü (+1: x=+52,5 kalesine); devre arasında ters döner
var _ist := {"pas": 0, "sut": 0, "kapma": 0, "kaleci": 0, "out": 0}

func _olcum_test():   # yalnız test bayrakları
	for a in OS.get_cmdline_user_args():
		if a == "--yagmur-olc": var yt := Timer.new(); yt.wait_time = 0.5; yt.autostart = true; add_child(yt); var ys := [""]; yt.timeout.connect(func(): var z := "YAGMUR ses=%s sahada=%s oncesi=%s menu=%s" % [ses != null and ses._yagmur != null and ses._yagmur.playing, oyun_acik, oncesi != null and oncesi.acik, menu_katman != null and menu_katman.visible]; if z != ys[0]: ys[0] = z; print("BOT ", z))
		if a == "--gk-yakin":   # kaleciye yakın plan: yana, geriye yürüyüş ve iki yana plonjon
			var yk := {"t": 0.0, "o": null, "c": Camera3D.new()}; add_child(yk.c); yk.c.fov = 30.0
			get_tree().physics_frame.connect(func():
				if oyuncular.is_empty(): return
				if yk.o == null: yk.o = ev.filter(func(q): return q.mevki == "K")[0]; yk.c.current = true; hud.visible = false
				durum = "test"; var o = yk.o; yk.t += 1.0 / 60.0; var t: float = yk.t; var d := float(hy(o.takim)); top.sahip = null; top.hiz = Vector3.ZERO; top.position = Vector3(-d * SAHA_X + d * 14.0, 0.11, 0); Oyuncu.top_yeri = top.position
				if t < 0.05: o.position = Vector3(-d * (SAHA_X - 5.0), 0, 0)
				var h := Vector3(0, 0, 2.6) if t < 1.6 else (Vector3(0, 0, -2.6) if t < 3.2 else (Vector3(-d * 2.6, 0, 0) if t < 4.4 else Vector3.ZERO))
				if absf(t - 5.0) < 0.009: o.dal(Vector3(0, 0, 5.0)); print("DAL z+ ", o.simdiki)
				if absf(t - 7.0) < 0.009: o.position = Vector3(-d * (SAHA_X - 2.0), 0, 0); o.dal(Vector3(0, 0, -5.0)); print("DAL z- ", o.simdiki)
				o.surus(1.0 / 60.0, h, false)
				yk.c.position = Vector3(-d * SAHA_X + d * 13.0, 2.0, 0.01); yk.c.look_at(Vector3(-d * SAHA_X, 1.0, 0)))
		if a == "--ekran-yakin": get_tree().create_timer(1.5).timeout.connect(func(): hizmet._logo["x"] = load("res://assets/yazi/saha-logo.png"); stadyum.ekran_logo(hizmet, "x", "x")); get_tree().create_timer(3.0).timeout.connect(func(): stadyum.ekran_vp.get_texture().get_image().save_png("/tmp/ekran_vp.png"))
		if a == "--gk-olc":   # kaleci gövdesi topa dönük mü: her 0,1 sn ölçer, 20 sn'de bir özet
			var gt := Timer.new(); gt.wait_time = 0.1; gt.autostart = true; add_child(gt); var gs := {"n": 0, "yan": 0, "ters": 0}
			gt.timeout.connect(func():
				if durum != "oyun" and durum != "duran": return
				for q in oyuncular:
					if q.mevki != "K" or q.dis or top.sahip == q or q == duran_oyuncu or q.kilit > 0.0 or q.dalis > 0.0: continue
					var d: Vector3 = top.position - q.position; d.y = 0
					if d.length() < 1.0: continue
					var f := absf(wrapf(atan2(d.x, d.z) - q.rotation.y - q.model.rotation.y, -PI, PI)); gs.n += 1; gs.yan += int(f > 0.8); gs.ters += int(f > 1.57)
				if gs.n > 0 and gs.n % 400 < 2: print("GKOLC n=%d yan=%%%.1f ters=%%%.1f devre=%d" % [gs.n, 100.0 * gs.yan / gs.n, 100.0 * gs.ters / gs.n, devre]))
		if a.begins_with("--foto="):   # test: geçiş, tekrar ve VAR yayını sırasında ekranı kaydeder (iki cihazlı denemede konuk görüntüsü)
			var fz := Timer.new(); fz.wait_time = float(OS.get_environment("FOTO_SN")) if OS.has_environment("FOTO_SN") else 0.12; fz.autostart = true; add_child(fz); var fn := [0]
			fz.timeout.connect(func():
				if fn[0] < 90 and ((_gecis != null and _gecis.suruyor()) or not TEK.is_empty() or (_var_yayin != null and _var_yayin.acik)): fn[0] += 1; get_viewport().get_texture().get_image().save_jpg(a.substr(7) + "_%02d.jpg" % fn[0], 0.8))

# Açılışta kurulum karelere bölünür (acilis.gd "parcali" bayrağını koyar): duran açılış görüntüsü donmuş uygulama gibi görünmez. Testlerde bölünmez.
func _nefes():
	if has_meta("parcali"): await get_tree().process_frame

func _ready():
	_olcum_test()
	if has_meta("parcali"): set_process(false); set_physics_process(false)
	var _hz := Time.get_ticks_msec(); var _hs: int = preload("res://scripts/insan.gd").futbolcuya(preload("res://scripts/insan.gd").FUTBOLCU); print("HAREKET aktarildi=%d sure=%dms" % [_hs, Time.get_ticks_msec() - _hz])
	ayarlar = Ayarlar.new(); ayarlar.name = "Ayarlar"; add_child(ayarlar)
	for a in OS.get_cmdline_user_args():   # test: --ayar=anahtar=değer
		if a.begins_with("--ayar="):
			var kv := a.substr(7).split("=")
			var dv: Variant = kv[1]
			if kv[1].is_valid_float(): dv = float(kv[1])
			elif kv[1] in ["true", "false"]: dv = kv[1] == "true"
			ayarlar.yaz(kv[0], dv)
	ayarlar.degisti.connect(func(_k, _v): _ayar_uygula())
	oyn.m = self
	demo = OS.get_cmdline_user_args().has("--demo")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kam="): _serbest_kam = a.substr(6).split_floats(",")
		if a.begins_with("--foto-kam="): var ft = load("res://scripts/foto_test.gd").new(); ft.ana = self; ft.L = Array(FileAccess.get_file_as_string(a.substr(11)).strip_edges().split("\n")); add_child(ft)
		if a == "--hiz-olc": var ho = load("res://scripts/hiz_olc.gd").new(); ho.ana = self; (func(): add_child(ho)).call_deferred()
		if a == "--duran-ag": var dg = load("res://scripts/duran_ag.gd").new(); dg.ana = self; (func(): add_child(dg)).call_deferred()
		if a.begins_with("--sahne="): var sh = load("res://scripts/sahne.gd").new(); sh.ana = self; (func(): add_child(sh)).call_deferred()
		if a == "--yasam": var ys = load("res://scripts/yasam.gd").new(); ys.ana = self; (func(): add_child(ys)).call_deferred()   # sanal telefon denemesi
		if a == "--dkam-test": var dk = load("res://scripts/dkam_test.gd").new(); dk.ana = self; (func(): add_child(dk)).call_deferred()
		if a == "--hareket-test": var hk = load("res://scripts/hareket_test.gd").new(); hk.ana = self; (func(): add_child(hk)).call_deferred()
		if a == "--kam-tara": var kt = load("res://scripts/kam_tara.gd").new(); kt.ana = self; (func(): add_child(kt)).call_deferred()
		if a == "--tribun-olc": var to = load("res://scripts/tribun_olc.gd").new(); to.ana = self; (func(): add_child(to)).call_deferred()
		if a == "--yasam-test": var yt = load("res://scripts/yasam_test.gd").new(); yt.ana = self; (func(): add_child(yt)).call_deferred()
		if a == "--yasam-ag": var ya = load("res://scripts/yasam_ag.gd").new(); ya.ana = self; (func(): add_child(ya)).call_deferred()
		if a == "--dokun-test": var dk = load("res://scripts/dokun_test.gd").new(); dk.ana = self; (func(): add_child(dk)).call_deferred()
		if a == "--duran-test": var du = load("res://scripts/duran_test.gd").new(); du.ana = self; (func(): add_child(du)).call_deferred()
		if a == "--insan-test": var it = load("res://scripts/insan_test.gd").new(); it.ana = self; (func(): add_child(it)).call_deferred()
		if a == "--kam-olc": var ka = load("res://scripts/kam_olc.gd").new(); ka.ana = self; (func(): add_child(ka)).call_deferred()
		if a.begins_with("--denet="): _dnt = load("res://scripts/denet.gd").new(); _dnt.m = self; _dnt.bitis = float(a.substr(8))
		if a == "--cpu-olc": var co = load("res://scripts/cpu_olc.gd").new(); co.ana = self; (func(): add_child(co)).call_deferred()
		if a == "--cikis-test": var ct = load("res://scripts/cikis_test.gd").new(); ct.ana = self; (func(): add_child(ct)).call_deferred()
		if a == "--hudsuz": set_meta("hudsuz", true)
		if a.begins_with("--oyn-olc="): _olc = load("res://scripts/oyn_olc.gd").new(); _olc.m = self; _olc.bitis = float(a.split("=")[1])
	get_tree().node_added.connect(_kaydirma_gecir); RenderingServer.frame_pre_draw.connect(_3b_guncelle)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kam="): test_kam = a.substr(6)
	await _nefes(); _dunya(); _saha()
	await _nefes(); _stadyum(); await _nefes()
	gorunum.isleyici_ac(ayarlar)
	_kaleler(); await _nefes()
	top = Top.new(); top.name = "Top"; add_child(top)
	toplayici = preload("res://scripts/toplayici.gd").new(); add_child(toplayici); toplayici.kur(self, top.mesh.mesh, top.mesh.material_override)
	saglik = preload("res://scripts/saglik.gd").new(); add_child(saglik); saglik.kur()
	degs = preload("res://scripts/degisim_sahne.gd").new(); degs.ana = self; add_child(degs)
	top.gol.connect(_gol_oldu)
	top.direk.connect(_direk)
	top.out_oldu.connect(_out_oldu)
	await _nefes(); _takimlar(); await _nefes()
	kamera = Camera3D.new(); kamera.fov = 31.0; kamera.far = 600.0; add_child(kamera); kamera.current = true
	var cl := CanvasLayer.new(); add_child(cl)
	hud = Hud.new(); hud.ana = self; cl.add_child(hud)
	dh = preload("res://scripts/duran_hedef.gd").new(); add_child(dh); dh.kur(self)
	_mac_sifirla()
	_baslama_vurusu(-1)
	veri = Veri.new(); veri.name = "Veri"; veri.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(veri)
	ses = Ses.new(); ses.name = "Ses"; add_child(ses); ses.kur(veri, ayarlar)
	ayarlar.degisti.connect(func(_k, _v): ses.ayar_uygula(); ses.muzik_denetle())
	if demo: ses.mac_ortami(true)
	await _nefes()
	hizmet = preload("res://scripts/hizmet.gd").new(); add_child(hizmet); hizmet.kur(self)
	mv = preload("res://scripts/mac_veri.gd").new(); mv.ana = self; add_child(mv); mv.sifirla(); ag_ek = preload("res://scripts/ag_ekran.gd").new(); ag_ek.ana = self; add_child(ag_ek); ag_ol = preload("res://scripts/ag_olay.gd").new(); ag_ol.ana = self; add_child(ag_ol)
	var uy = preload("res://scripts/uyari.gd").new(); uy.ana = self; add_child(uy)
	bakim_ek = preload("res://scripts/bakim.gd").new(); bakim_ek.ana = self; add_child(bakim_ek)
	veri.google_sonuc.connect(func(r): _bildir("Google hesabın bağlandı. Sonraki girişlerde \"Google ile giriş\" yeterli." if r.durum == "ok" else ("Bu Google hesabı başka bir kullanıcıya bağlı; bağlanmadı." if r.durum == "baska" else "Google hesabı bağlanamadı (%s)." % r.get("kod", ""))))
	var km = preload("res://scripts/kol_menu.gd").new(); km.ana = self; add_child(km)
	arkadas = preload("res://scripts/arkadas.gd").new(); add_child(arkadas); arkadas.kur(self)
	veri.macta = func(): return oyun_acik
	veri.hazir.connect(_veri_hazir)
	veri.hata.connect(func(m): hud.veri_metni = "Veri: çevrimdışı (" + m + ")")
	hud.veri_metni = "Veri: test veritabanına bağlanıyor…"
	veri.baslat("res://araclar/ornek_veri.json" if OS.get_cmdline_user_args().has("--ornek") else "")
	var args := OS.get_cmdline_user_args()
	if args.has("--giris-goster") or not (demo or args.has("--giris-atla")):
		oyun_acik = false
		giris_katman = CanvasLayer.new(); giris_katman.layer = 10; add_child(giris_katman)
		var g = Giris.new(); giris_katman.add_child(g); g.bakim_ek = bakim_ek; g.kur(veri)
		g.girildi.connect(_giristen_sonra)
	if has_meta("parcali"): set_process(true); set_physics_process(true); await get_tree().process_frame; remove_meta("parcali")
	for x in args: if x.begins_with("--bot="): var bt = load("res://scripts/bot.gd").new(); bt.ana = self; bt.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(bt); bt.basla(x.substr(6))
	for x in args: if x.begins_with("--giris-bot="): _giris_bot(x.substr(12))
	if args.has("--menu-goster"):   # ekran görüntüsü testi: girişi atla, menüyü örnek veriyle aç
		var test_profil := ""
		for x in args:
			if x.begins_with("--profil="): test_profil = x
		if test_profil == "": veri.ad = "Azat Aslan"; veri.profil = "v_azat_aslan"; veri.kullanici_oturumu = true
		await get_tree().process_frame
		while veri.takimlar.is_empty() and veri.durum in ["bekliyor", "baglaniyor"]: await get_tree().process_frame   # sahte sunucudan veri gelene kadar
		var ids := []
		var t1: Dictionary = veri.takimlar[0] if veri.takimlar.size() > 0 else {}
		var oy: Array = t1.get("oyuncular", [])
		var yedek_adlar := ["Uçar", "Bozkurt", "Akın"]
		for i in oy.size() + 3:
			var id := "p%02d" % i; ids.append(id)
			var p: Dictionary = oy[i] if i < oy.size() else {"ad": yedek_adlar[i - oy.size()], "mevki": ["STP", "OOS", "SF"][i - oy.size()], "no": str(14 + i)}
			veri.havuz[id] = {"ad": p.ad, "mevki": {"GK": "KL", "CB": "STP", "RB": "SĞB", "LB": "SLB", "CM": "OOS", "RM": "SĞK", "LM": "SLK", "ST": "SF", "RW": "SĞA", "LW": "SLA"}.get(String(p.mevki), String(p.mevki)), "guc": 38 + (i * 7) % 20, "sahip": "v_azat_aslan", "formaNo": {"n": int(p.no) if String(p.no).is_valid_int() else 0, "u": "v_azat_aslan"}}
		veri.havuz["p09"]["kaptan"] = "v_azat_aslan"
		veri.havuz["p09"]["gelisim"] = {"u": "v_azat_aslan", "xp": 340}; veri.havuz["p10"]["gelisim"] = {"u": "v_azat_aslan", "xp": 120}   # gelişim gösterimi testi
		# transfer testi: satıştaki oyuncular, ilandaki ve başlangıç oyuncularım, kadro dışı
		var pz := [["Mertens", "OOS", 72, 1400], ["Kalkan", "KL", 61, 650], ["Sönmez", "SĞB", 58, 900], ["Arda", "SF", 77, 2600], ["Doğan", "STP", 64, 1100]]
		for j in pz.size(): veri.havuz["m%d" % j] = {"ad": pz[j][0], "mevki": pz[j][1], "guc": pz[j][2], "fiyat": pz[j][3], "satista": true}
		veri.havuz["m4"]["artirma"] = {"bas": 900, "adim": 50, "bitis": veri.simdi_ms() + 3600000, "teklif": {"u": "v_fehim", "ad": "Fehimspor FK", "tutar": 1100, "ts": 2}, "gecmis": {"a": {"u": "v_mazlum", "ad": "Mazlumspor FK", "tutar": 950, "ts": 1}, "b": {"u": "v_fehim", "ad": "Fehimspor FK", "tutar": 1100, "ts": 2}}}
		for j in 11: veri.havuz["p%02d" % j]["baslangic"] = true
		veri.havuz["p12"].erase("baslangic"); veri.havuz["p12"]["alisFiyat"] = 800; veri.havuz["p12"]["katilimKaybi"] = 70; veri.havuz["p12"]["macSayisi"] = 5; veri.havuz["p12"]["puanToplam"] = 36.5
		veri.havuz["p13"]["alisFiyat"] = 1200; veri.havuz["p13"]["katilimKaybi"] = 90; veri.havuz["p13"]["satisIlan"] = {"fiyat": 1110, "bitis": veri.simdi_ms() + 2400000, "sahip": "v_azat_aslan"}
		veri.havuz["d1"] = {"ad": "Yeni Transfer", "mevki": "SLA", "guc": 69, "sahip": "v_azat_aslan", "alisFiyat": 1500, "katilimKaybi": 60}
		veri.kayit = {"para": 12500, "takimId": "t1", "dizilis": "4-4-2", "kadro": {"ilk11": ids.slice(0, 11), "yedek": ids.slice(11)}}
		for x in args:
			if x.begins_with("--takim="): veri.kayit["takimId"] = x.substr(8)
		await get_tree().process_frame
		_menu_goster()
		if giris_katman: giris_katman.queue_free(); giris_katman = null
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
			if a == "--no-test":
				await get_tree().create_timer(4.0).timeout; menu.ayarlar.yaz("paraGor_" + veri.profil, veri.simdi_ms() - 4e6); menu.ek.bildirimler()
				await menu.ek.no_ata("p02", "77"); await menu.ek.no_ata("p03", "77"); await menu.ek.no_ata("p03", "120"); print("NO ", veri.havuz["p02"].get("formaNo"), " ", veri.havuz["p03"].get("formaNo"), " sunucu ", await veri._oku("oyuncuHavuzu/p02/formaNo")); await menu.ek.no_ata("p02", ""); print("NO silindi ", await veri._oku("oyuncuHavuzu/p02/formaNo"))
			if a == "--kol-test": _kol_test()
			if a == "--ara-test": _ara_test()
			if a.begins_with("--ek="): _ek_test(a.substr(5))
			if a.begins_with("--det="): menu._oyuncu_detay(a.substr(6))
			if a == "--teklif-sor": menu._teklif_sor("m4")
			if a == "--bildir": _bildir("⚖ Açık artırmayı kazandın: Doğan (1.150 SL)")
			if a.begins_with("--hemen-mac="): _mac_baslat(a.substr(12))
			if a == "--egitim":   # test: kontrol eğitimini aç (--egitim-adim=N ile N. adıma atla)
				set_meta("egt_test", true); _mac_baslat("ant:egitim")
				for b in OS.get_cmdline_user_args():
					if b.begins_with("--egitim-adim="): EGT.i = int(b.substr(14)); _egt_adim_kur()
			if a.begins_with("--ant="): set_meta("test_ant", true); _mac_baslat("ant:" + a.substr(6))
			if a == "--secim-test": (func(): await get_tree().create_timer(4.0).timeout; hizmet._takim_sec(veri.takimlar[1], func(): pass); await get_tree().create_timer(1.0).timeout; menu.emit_signal("_onay_sonuc", true)).call()
			if a == "--hizmet-test": veri.kullanici_oturumu = true; await veri.kayit_oku(); if menu: menu.tazele(); hizmet.basla()
			if a == "--kaydir-test": _kaydir_test()
			if a == "--vk-test": set_meta("vk_test", 0.0)
			if a == "--ikinci-yari-otomatik": set_meta("ikinci_oto", true)
			if a == "--durum-yaz": set_meta("dyaz", 0)
			if a == "--oto": set_meta("oto", true)
			if a == "--kond-olc": set_meta("kond_olc", [0.0, 0.0, 0.0])
			if a == "--sakat-test": get_tree().create_timer(6.0).timeout.connect(_sakat_test)
			if a == "--elde-test": get_tree().create_timer(5.0).timeout.connect(_elde_test)
			if a == "--pen-test": set_meta("pen_test", true); get_tree().create_timer(4.0).timeout.connect(func(): skor = [1, 1]; set_meta("pen_zorla", true); _mac_bitti())
			if a == "--talimat-test": get_tree().create_timer(4.0).timeout.connect(_talimat_test)
			if a == "--kam-test": get_tree().create_timer(3.0).timeout.connect(func(): hud.kamera_bas = true)
			if a == "--duzen-test": get_tree().create_timer(1.5).timeout.connect(func(): kontrol_duzen_ac(); hud._duzen_tmp = {"sut": {"x": 0.55, "y": 0.8}, "stick": {"x": 0.2, "y": 0.6}})
			if a == "--kontrol-test": get_tree().create_timer(4.0).timeout.connect(_kontrol_test)
			if a == "--gol-test": get_tree().create_timer(14.0).timeout.connect(func(): ev[9].ad = "Azat Aslan"; _gol_say(1, ev[9]))
			if a.begins_with("--ark-test="):   # arkadaş bölümü denemesi: adım adım eylemler
				set_meta("ag_test", true); veri.kullanici_oturumu = true; await veri.kayit_oku(); arkadas.basla(); await get_tree().create_timer(2.5).timeout
				match a.substr(11):
					"istek": await arkadas.istek_yanit("v_test", true); print("ARK arkadaslar=", arkadas.arkadaslar())
					"trn": menu._ac("arkadas"); await arkadas.trn_ac("T-1234"); await get_tree().create_timer(1.0).timeout; preload("res://scripts/arkadas_sayfa.gd").turnuva_ac(menu, arkadas)
					"trnoda": arkadas.trn_ac("T-1234"); await get_tree().create_timer(1.5).timeout; set_meta("oto_baslat", true); await arkadas.trn_oda(0, 0, arkadas.liste(arkadas.trn.tur)[0].merged({}) if arkadas.liste(arkadas.liste(arkadas.trn.tur)[0]).is_empty() else arkadas.liste(arkadas.liste(arkadas.trn.tur)[0])[0])
					"katil":
						while arkadas.davet == null: await get_tree().process_frame
						print("ARK davet geldi ", arkadas.davet); arkadas.davet_yanit(true)
					"rovans":
						while durum != "bitti": await get_tree().process_frame
						await get_tree().create_timer(3.0).timeout; rovans_iste(); print("ARK rövanş istendi")
			if a == "--klip-test": _klip_test()
			if a.begins_with("--ozel-test"): get_tree().create_timer(1.0).timeout.connect(_ozel_test)
			if a.begins_with("--tekrar-gec="): get_tree().create_timer(float(a.substr(13))).timeout.connect(func(): durum = "gol"; durum_sure = 0.0; skor[0] += 1; set_meta("gol_yiyen", -1))
			if a.begins_with("--var-gec="): get_tree().create_timer(float(a.substr(10))).timeout.connect(_var_gol_test.bind(false))
			if a == "--tekrar-test": get_tree().create_timer(4.0).timeout.connect(func(): durum = "gol"; durum_sure = 0.0; set_meta("gol_yiyen", -1))
			if a.begins_with("--var-test="):
				set_meta("var_test", a.get_slice("=", 1))
				match a.get_slice("=", 1):
					"pen": set_meta("var_pen_hata", true); set_meta("var_kacmaz", true)
					"kacan": set_meta("var_kacir", true)
					"kirmizi": set_meta("var_kirmizi", true); set_meta("var_kacmaz", true)
					"gol", "golok": get_tree().create_timer(5.0).timeout.connect(_var_gol_test.bind(a.ends_with("ok")))
				if a.get_slice("=", 1) in ["pen", "kacan", "kirmizi"]: get_tree().create_timer(6.0).timeout.connect(_var_faul_test.bind(a.get_slice("=", 1)))
	_ayar_uygula()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--senaryo="): _senaryo(a.substr(10)); set_meta("kam_ani", 20)
		if a.begins_with("--ekran="): _test_ekran(a.substr(8))
	kamera.position = Vector3(0, 18, 42); _kam_hedef = Vector3(0, 0, -2); kamera.look_at(_kam_hedef)

# ───────────────────────── DÜNYA ─────────────────────────
func _dunya():
	if OS.has_feature("mobile"): Engine.max_fps = 60   # oyun 60 adımla ilerler: 120 Hz ekranda fazlası aynı kareyi yeniden çizip ısıtıyordu
	gunes = DirectionalLight3D.new()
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
	gunes.shadow_blur = 1.0
	add_child(gunes)
	gorunum = preload("res://scripts/gorunum.gd").new(); add_child(gorunum); cevre = gorunum.kur(self, gunes)
	cevre_dugum = WorldEnvironment.new(); cevre_dugum.environment = cevre; add_child(cevre_dugum)

func _saha():
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new(); p.size = Vector2(150, 110)
	m.mesh = p
	var mat := ShaderMaterial.new(); mat.shader = load("res://scripts/cim.gdshader"); mat.set_shader_parameter("doku", load("res://assets/goruntu/cim.png")); mat.set_shader_parameter("doku2", load("res://assets/goruntu/cim.png")); mat.set_shader_parameter("gurultu", load("res://assets/goruntu/gurultu.png"))
	m.material_override = mat
	cim_mat = mat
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

var stadyum   # scripts/stadyum.gd: saha.html'in 5 stadı
func _stadyum():
	stadyum = preload("res://scripts/stadyum.gd").new(); add_child(stadyum)
	var ta := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("--stat="): ta = a.substr(7)
	if ta != "": stadyum.kur(ta)

# Maçın stadı (saha.html stadyumTemaBelirle): lig maçında ev sahibinin stadı, rastgele maçta seçilen, arkadaş maçında tarafsız
func _stat_uygula(tema: String, konuk_ev := false):
	if stadyum == null: return
	stadyum.kur(tema); hizmet.reklam_uygula(); hizmet.gol_hazirla(); if gorunum: gorunum._son = ["", "", -1.0]; _hava_su = ""
	var a: Array = _boya_renk[1]; var b: Array = _boya_renk[-1]
	if tema != "notr" and konuk_ev: stadyum.renk(b[0], b[1], a[0], a[1], kisa_kod(dep_tam) if hud else "", kisa_kod(ev_tam) if hud else "")
	if String(ayarlar.al("kalite", "orta")) != "dusuk": stadyum.kulube(load("res://assets/oyuncu.glb"), _mat, {1: yedekler[1].size(), -1: yedekler[-1].size() if yedekler[-1].size() > 0 else 5})
	if tema != "notr" and konuk_ev: pass
	else: stadyum.renk(a[0], a[1], b[0], b[1], kisa_kod(ev_tam) if hud else "", kisa_kod(dep_tam) if hud else "")
	stadyum.kalite(String(ayarlar.al("kalite", "orta")))
	var lt := [String(get_meta("ev_tid", "")), String(get_meta("dep_tid", ""))]; if tema != "notr" and konuk_ev: lt.reverse()
	stadyum.ekran_logo(hizmet, lt[0], lt[1])

func _kaleler():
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
		# kale direkleri (30 Ara, Model Üretme saha_kale): ön direklerin ortası kale çizgisinde, ağzı sahaya dönük. Topun direk çarpması top.gd'de.
		var km: Node3D = preload("res://scripts/insan.gd").nesne("kale"); km.name = "kale_%d" % (int(sx) + 1); add_child(km); km.position = Vector3(sx * (SAHA_X + 0.865), 0, 0); km.rotation.y = -sx * PI / 2.0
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
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY   # gölgeyi desenli eski ağ verir; görünen ağ yumuşak karışımla çizilir
			add_child(n)
			var g := MeshInstance3D.new(); var qg := QuadMesh.new(); qg.size = pc[0]; qg.subdivide_width = 14; qg.subdivide_depth = 8; g.mesh = qg; g.material_override = _ag_mat(pc[0]); g.position = pc[1]; g.rotation_degrees = pc[2]; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)

func _ag_mat(boyut: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://scripts/ag.gdshader"); m.set_shader_parameter("boyut", boyut); return m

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
	_hakemleri_kur(sahne)
	halka = MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 0.55; tm.outer_radius = 0.68; tm.rings = 32; tm.ring_segments = 6
	halka.mesh = tm; halka.scale = Vector3(1, 0.05, 1)
	halka.material_override = _malzeme(Color("#5fd0ff"), 0.4, 1.2)
	halka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halka)
	kontrol = ev[10]

# ───────────────────────── OYUN AKIŞI ─────────────────────────
func _baslama_vurusu(baslayan: int, duduk := true):   # duduk = false: önce maç öncesi ekranı ya da tören var, düdük santrada çalar
	if String(get_meta("mac_tur", "")) == "serbest" and ant_tur == "": baslayan = 1
	if _ilk_baslayan == -1 and devre == 1 and sure <= 0.0: _ilk_baslayan = baslayan
	if ses and duduk: ses.duduk(false)
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null; _atici = null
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
	if not AVT.is_empty() and is_instance_valid(AVT.i): avt_kart = [AVT.i, AVT.agir]   # avantajdan gol: kart golden sonra
	_avt_kart_goster()
	if ant_tur in HRK_TURLER: _hrk_kale_cikis(true); return
	if ant_tur != "": _ant_gol = true; return
	hud.titret(450, 0.9)
	if not PEN.is_empty():
		if PEN.faz == "ucusta" or PEN.faz == "hazir": _pen_sonuc("gol")
		return
	var atan: int = taraf * yon_k               # o kaleye hücum eden takım
	var son = top.son_dokunan
	if son != null and son.takim != atan and has_meta("blok"):   # savunmadan seken şut: gol, şutu atanındır (kendi kalesine sayılmaz)
		var bl: Array = get_meta("blok")
		if is_instance_valid(bl[0]) and bl[0].takim == atan and _zaman() - float(bl[1]) < 3.0: son = bl[0]
	if _dolayli != null and son == _dolayli:      # dolaylı serbest vuruştan doğrudan gol olmaz: kale vuruşu
		top.golde = false
		_out_oldu(Vector3(taraf * (SAHA_X + 1.0), Top.R, top.position.z), son)
		return
	if _var_uygun() and son != null and son.takim == atan and son != _penalti_vurucu:
		var oi = _var_ofs_incele(atan, son)
		var asist = _onceki_d if (_onceki_d != null and _onceki_d != son and _onceki_d.takim == atan) else null
		if (oi == null or not oi.ofsayt) and asist != null:
			var oa = _var_ofs_incele(atan, asist)
			if oa != null and (oa.ofsayt or oi == null): oi = oa
		var kf = _kacan if (_kacan != null and _kacan.i.takim == atan and sure - float(_kacan.t) < 15.0) else null
		if _kacan != null and _kacan.i.takim != atan: _kacan = null
		if kf != null:
			_kacan = null
			_var_baslat("gol", _gol_say.bind(atan, son), _gol_iptal_faul.bind(kf), {"karar": "iptal", "neden": "Gol öncesi faul"}, {"p": son, "takim": atan})
			return
		if oi != null and (oi.ofsayt or abs(oi.fark) < 0.6):
			_var_baslat("gol", _gol_say.bind(atan, son), _gol_iptal_ofs.bind(atan, oi), {"karar": "iptal" if oi.ofsayt else "onay", "neden": "Ofsayt" if oi.ofsayt else "", "ofsayt": oi}, {"p": son, "takim": atan, "onay_alt": "Ofsayt yok, gol geçerli"})
			return
	_gol_say(atan, son)

func _gol_iptal_faul(kf: Dictionary):
	hud.goster("GOL İPTAL · Gol öncesi faul", 1.8)
	top.golde = false
	_olay("foul", kf.i, {"player2": String(kf.m.ad)}); _kart_ver(kf.i, kf.agir)
	_duran_baslat("serbest", kf.m.takim, Vector3(clamp(kf.x, -SAHA_X + 3, SAHA_X - 3), 0, clamp(kf.z, -SAHA_Z + 2, SAHA_Z - 2)))

func _gol_iptal_ofs(atan: int, oi: Dictionary):
	hud.goster("GOL İPTAL · VAR", 1.8)
	top.golde = false
	istat[atan].ofsayt += 1; _olay("offside", oi.golcu)
	_ofs_temizle()
	_duran_baslat("serbest", -atan, Vector3(clamp(oi.atk_x, -SAHA_X + 3, SAHA_X - 3), 0, clamp(oi.atk_z, -SAHA_Z + 2, SAHA_Z - 2)), true)

# Skorbord kodları (saha.html kisaKod): adın ilk 3 harfi
static func kisa_kod(ad: String) -> String:
	var u := ad.strip_edges().replace("i", "İ").replace("ı", "I").to_upper(); var o := ""
	for c in u: if "ABCÇDEFGĞHIİJKLMNOÖPQRSŞTUÜVWXYZ".contains(c): o += c
	return o.substr(0, 3) if o != "" else "TKM"

static func yazi_rengi(z: Color, ikinci: Color) -> Color:   # kod yazısı şort rengi; okunmazsa siyah/beyaz
	if absf(z.get_luminance() - ikinci.get_luminance()) > 0.28: return ikinci
	return Color("#10161d") if z.get_luminance() > 0.5 else Color.WHITE

# Serbest maç (saha.html serbestMac): kendi 11'in ve rakip kaleci; süre ve devre yok
func _serbest() -> bool: return oyun_acik and ag_rol == "" and String(get_meta("mac_tur", "")) == "serbest" and ant_tur == ""

func hud_tabela():
	if ant_tur != "" or _serbest(): hud.kod = ["", ""]; return
	hud.kod = [kisa_kod(ev_tam if ev_tam != "" else ev_ad), kisa_kod(dep_tam if dep_tam != "" else dep_ad)]
	hud.renk = [_boya_renk[1][0], _boya_renk[-1][0]]; hud.yazi = [yazi_rengi(_boya_renk[1][0], _boya_renk[1][1]), yazi_rengi(_boya_renk[-1][0], _boya_renk[-1][1])]
	hud.skor_s = [skor[0], skor[1]]
	if stadyum: stadyum.ekran_yaz("%d - %d" % skor, _saat_metni())

func _gol_say(atan: int, son):
	hud_tabela()
	var gi := 0 if atan == 1 else 1
	hud.gol_bant = {"kod": hud.kod[gi], "renk": hud.renk[gi], "yazi": hud.yazi[gi], "ad": String(son.ad) if son != null else "", "dk": mac_dakika(), "kk": son != null and son.takim != atan}; hud._gb_t = 0.0
	ag_ol.yay("gb", {"i": gi, "ad": hud.gol_bant.ad, "dk": hud.gol_bant.dk, "kk": hud.gol_bant.kk})
	if atan == 1: skor[0] += 1
	else: skor[1] += 1
	_klip_ekle(atan, String(son.ad) if son != null else "")
	_moral_gol(atan)
	durum = "gol"; durum_sure = 3.5
	set_meta("gol_yiyen", -atan)
	hud.goster("GOL!", 3.0)
	ses.duduk(false); ses.tribun(0.28, 4.5); ses.olay("gol", atan == 1)
	if stadyum: stadyum.coskula(1.0, 6.0, float(-atan) if stadyum.tema == "notr" else 0.0); hizmet.gol_goster(_boya_renk[atan][0], _boya_renk[atan][1], String(son.ad) if son != null else "", String(son.havuz_id) if son != null else "", ev_tam if atan == 1 else dep_tam)
	if atan == 1: ses.tezahurat(true)
	if son != null and son.takim == atan:
		istat[atan].isabet += 1
		_oyist(son, "sutIs")
		var asist: String = String(_onceki_d.ad) if _onceki_d != null and _onceki_d != son and _onceki_d.takim == atan else ""
		en_kotu[1] = mini(en_kotu[1], skor[0] - skor[1]); en_kotu[-1] = mini(en_kotu[-1], skor[1] - skor[0]); gec_gol = (skor[0] - skor[1]) * atan in [0, 1] or gec_gol if mac_dakika() >= 85 else false
		_olay("pen_goal" if son == _penalti_vurucu else "goal", son, {"player2": "" if son == _penalti_vurucu else asist})
		_s("gol", son, {"fark": (skor[0] - skor[1]) * atan}); ses.anons_olay("goal", String(son.ad), {"ev": son.takim == 1, "no": int(son.forma_no) if String(son.forma_no).is_valid_int() else 0})
	elif son != null:
		_olay("og", son); _s("gol", son, {"kk": true, "fark": (skor[0] - skor[1]) * atan}); ses.anons_olay("og", String(son.ad))
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null
	if son != null and son.takim == atan:
		var sv := ["Sevinc_Kollar_Havada", "Sevinc_Yumruk", "Sevinc_2", "Sevinc_3", "Sevinc_1", "h_sevinc_diz", "h_sevinc_ziplama", "h_sevinc_ucak"]   # son üçü 30 Ara (Model Üretme)
		son.tek(sv[randi() % (sv.size() if son.tip >= 0 else 2)], 3.0)
	if stadyum: stadyum.kulube_gol(atan)

var toplayici   # scripts/toplayici.gd
var degs        # scripts/degisim_sahne.gd (oyuncu değişikliği sahnesi, çak)
var saglik      # scripts/saglik.gd (sağlık ekibi, sedye)
func _out_oldu(p: Vector3, son):
	var cikis_hiz: Vector3 = top.hiz
	if durum != "oyun": return
	if ant_tur in HRK_TURLER and not _ant_kuruluyor:
		if HRK.faz != "sonuc": _hrk_kale_cikis(false)
		return
	if ant_tur != "" and not _ant_kuruluyor:
		if ANT.faz == "ucusta" or ANT.faz == "hazir": _ant_sonuc("direk" if _ant_direk else "disari")
		return
	if not PEN.is_empty():
		if PEN.faz == "ucusta" or PEN.faz == "hazir": _pen_sonuc("disari")
		return
	_ist["out"] += 1
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null
	var son_takim: int = son.takim if son != null else 1
	var alan := -son_takim
	durum = "duran"; durum_sure = 1.2
	var nokta := Vector3(clamp(p.x, -SAHA_X, SAHA_X), Top.R, clamp(p.z, -SAHA_Z, SAHA_Z))
	if abs(p.z) > SAHA_Z:            # taç
		duran_tur = "tac"; nokta.z = sign(p.z) * (SAHA_Z - 0.4)
	else:
		var kendi_kalesi := -hy(alan) * SAHA_X   # alan takımın kendi kale çizgisi
		if sign(p.x) == sign(kendi_kalesi):
			duran_tur = "kale"; nokta = Vector3(sign(p.x) * (SAHA_X - 5.5), Top.R, 0.0)
		else:
			duran_tur = "korner"; nokta = Vector3(sign(p.x) * (SAHA_X - 0.6), Top.R, sign(p.z) * (SAHA_Z - 0.6))
	if alan == -1 and _serbest() and duran_tur != "kale":   # serbest maçta rakip saha oyuncusu yok
		alan = 1
		if duran_tur == "korner": duran_tur = "kale"; nokta = Vector3(sign(p.x) * (SAHA_X - 5.5), Top.R, 0.0)
	var takim = ev if alan == 1 else dep
	var en = null; var ed := 1e9
	for o in takim:
		if o.dis: continue
		if duran_tur == "kale" and o.mevki != "K": continue
		if duran_tur != "kale" and o.mevki == "K": continue
		var d: float = o.position.distance_to(nokta)
		if d < ed: ed = d; en = o
	var atc = _duran_atici(duran_tur, alan)
	if atc != null: en = atc
	if en == null:   # kalecisi atılan takım: kale vuruşunu en yakın oyuncu kullanır
		for o in takim: if not o.dis and (en == null or o.position.distance_to(nokta) < en.position.distance_to(nokta)): en = o
	duran_oyuncu = en
	_atici_yer(en, _atici_nokta(duran_tur, nokta))
	top.position = nokta; top.hiz = Vector3.ZERO; top.sahip = null; top.disarida = false
	if ant_tur == "": toplayici.basla(nokta, duran_tur, p, cikis_hiz)
	if alan == 1 and not demo: kontrol = en
	if duran_tur == "korner": istat[alan].korner += 1; _olay("corner", en)
	if duran_tur == "tac": canli_olay("throwin", alan); _yan_hakem_tac(nokta.x, alan); olaylar.append({"type": "throwin", "min": mac_dakika(), "player": "", "player2": "", "team": "home" if alan == 1 else "away"})
	if duran_tur == "kale" and _son_sut_takim == son_takim:
		ses.olay("kacti", son_takim == 1, {"yakin": abs(p.z) < 9.0}); _s("kacti", son, {"yakin": abs(p.z) < Top.KALE_YARI + 2.5 and p.y < 3.94})
	else: _s({"tac": "tac", "kale": "kale", "korner": "korner"}[duran_tur], en)
	if duran_tur == "korner": _s("kornerOnce", en)
	_son_sut_takim = 0
	set_meta("baraj", [])
	_korner_kur(alan)
	_degisim_uygula()

func _ek_test(n: String):   # menü ekleri (menu_ek.gd) ekran testi
	var t: float = veri.simdi_ms(); var g := 864e5; veri.kayit["kazancKayit"] = {"a": {"tur": "lig", "sonuc": "galibiyet", "tutar": 500, "ts": t - 36e5}, "b": {"tur": "ai", "sonuc": "maglubiyet", "tutar": 40, "ts": t - g, "geriAlindi": true}, "c": {"tur": "gorev", "sonuc": "3 gol at", "tutar": 70, "ts": t - 2 * g}}
	veri.kayit["harcamaKayit"] = {"a": {"tur": "satis", "tutar": 900, "oyuncu": "Kalkan", "ts": t - 3 * g}, "b": {"tur": "alis", "tutar": 1400, "oyuncu": "Mertens", "ts": t - 4 * g}}; veri.kayit["paraGecmis"] = {"a": {"once": 1000, "sonra": 1500, "not": "turnuva ödülü", "ts": t - 5 * g}}
	veri.kayit["sezonOdul"] = {"ornek": {"lig": "ornek", "tutar": 1750, "ts": t - 9 * g, "kalem": [{"ad": "Lig ikincisi +1000"}, {"ad": "Gol kralı +750"}]}}; veri.fikstur = {}
	var id: Array = veri.ham_takimlar.keys(); var S := [[2, 1], [0, 0], [1, 3], [2, 2]]; for i in 4: veri.fikstur["o%d" % i] = {"homeId": id[i % 2], "awayId": id[1 - i % 2], "played": true, "week": i + 1, "homeGoals": S[i][0], "awayGoals": S[i][1]}
	for i in 2: veri.fikstur["s%d" % i] = {"homeId": id[0], "awayId": id[1], "week": 5 + i, "date": "28.12.2026", "time": "20:00", "sahaOnayli": i == 0}
	veri.ham_takimlar["x1"] = {"name": "Boğazspor FK"}; veri.ham_takimlar["x2"] = {"name": "Yayla SK"}; veri.fikstur["ac"] = {"homeId": "x1", "awayId": "x2", "week": 5, "sahaOnayli": true}; veri.takim_sahipleri = {"t1": "v_azat_aslan"}
	menu._ac("lig")
	match n:
		"para": menu.ek.para_ac()
		"analiz": menu.ek.analiz("s0")
		"forma": menu.ek.forma_sec("s0")
		"renk": menu.ek.renk_ara("İç saha · Ana renk", "#0f5c3a", func(h): print("renk ", h))
		"kars": menu.ek.karsilastir("m0")
		"odul": menu._lig_alt = "basarim"; menu._ac("lig")
		"no": menu._oyuncu_detay("p09")
		"teklif": menu._teklif_sor("m4")
		"karar": veri.kayit["supheliKarar"] = {"q": {"ts": t, "baslik": "Maç sonucu geri alındı", "metin": "Şüpheli skor incelendi; kazanç geri alındı.", "tutar": 500}}; menu.ek.bildirimler()
		"serit": veri.durum = "cevrimdisi"; veri.kayit["askida"] = {"bitis": t + g, "not": "Bağlantıyı bilerek kesme"}; menu.ek.serit(menu._durum_k)
		"kol": menu._ac("kol")
		"ayar": menu._ayar_y = int(get_meta("ayar_y", 3300)); menu._ac("ayarlar")
		"al": menu._alt = "transfer"; menu._tr_alt = "al"; menu._ac("takim")

func _dok_f(p: Vector2):   # fareyle aynı dokunma
	for y in [true, false]: var e := InputEventMouseButton.new(); e.position = p; e.global_position = p; e.button_index = MOUSE_BUTTON_LEFT; e.pressed = y; get_viewport().push_input(e); await get_tree().process_frame; await get_tree().process_frame
func _dok(p: Vector2):   # testte gerçek dokunma: basma + bırakma
	for y in [true, false]: var e := InputEventScreenTouch.new(); e.position = get_viewport().get_screen_transform() * p; e.pressed = y; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func _giris_bot(k: String):   # "sifre:Ad:1234" ilk giriş; "dokun:0.5:0.9" sonraki açılışta ekranın o noktasına dokunur
	var P := k.split(":"); await get_tree().create_timer(2.5).timeout; var g = giris_katman.get_child(0)
	if P[0] == "sifre": g._menu_ac(); g.ad_g.text = P[1]; g.sifre_g.text = P[2]; g._giris_yap()
	else:
		print("GIRISBOT önce ad=", veri.hatirlanan_ad(), " üst=", get_viewport().gui_get_hovered_control(), " giriş=", g.get_global_rect(), " görünür=", g.is_visible_in_tree()); g.gui_input.connect(func(e): print("GIRISBOT olay ", e.get_class()))
		await _dok(get_viewport().get_visible_rect().size * Vector2(float(P[1]), float(P[2])))
		for c in get_tree().root.find_children("*", "Control", true, false): if c.is_visible_in_tree() and c.mouse_filter == Control.MOUSE_FILTER_STOP and c.get_global_rect().has_point(Vector2(640, 180)): print("GIRISBOT durduran ", c.get_path(), " ", c.get_class(), " katman=", c.get_canvas_layer_node().layer if c.get_canvas_layer_node() else 0, " ", c.get_global_rect())
		print("GIRISBOT kapalı mı ", get_viewport().gui_disable_input, " görünen=", get_viewport().get_visible_rect()); await _dok_f(get_viewport().get_visible_rect().size * Vector2(float(P[1]), float(P[2])))
	await get_tree().create_timer(6.0).timeout
	print("GIRISBOT ", k, " → menü=", menu_katman != null and menu_katman.visible, " ad=", veri.ad, " durum=", veri.durum, " ipucu=", g.ipucu.text if is_instance_valid(g) else "-", " panel=", g.panel.visible if is_instance_valid(g) else false); get_tree().quit()
func _ara_test():   # maç sonu ve devre arası ekranını P / Esc / geri kapatmamalı; eğitim metinleri atanmış tuşları göstermeli
	var bas := func(k: int): for y in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = y; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
	var km = get_children().filter(func(c): return c.has_method("_ara_ekran"))[0]
	_mac_baslat("serbest"); await get_tree().create_timer(2.0).timeout
	for x in ["devre", "bitti"]:
		durum = x; if x == "devre": _devre_paneli()
		else: _mac_sonu_paneli()
		for i in 6: await get_tree().process_frame
		for k in [KEY_P, KEY_ESCAPE]: await bas.call(k); print("ARA ", x, " ", OS.get_keycode_string(k), " panel açık=", mac_katman.visible, " menü=", menu_katman.visible, " durum=", durum)
		if x == "devre": km._notification(NOTIFICATION_WM_GO_BACK_REQUEST); print("ARA devre geri panel açık=", mac_katman.visible)
	km._notification(NOTIFICATION_WM_GO_BACK_REQUEST); for i in 4: await get_tree().process_frame
	print("ARA bitti geri menü=", menu_katman.visible, " oyun=", oyun_acik)
	for A in EGT_ADIM: print("ARA ", _egt_metin(A.kla))
	var sfa = preload("res://scripts/arkadas_sayfa.gd"); for t in ["T-1234", "1234", "https://x.y/saha.html?turnuva=T-4821", "SAHA mini turnuvama katıl! Turnuva: T-5555 https://x/?turnuva=T-5555"]: print("ARA kod ", sfa.turnuva_ayikla(t))
	get_tree().quit()
func _kol_test():   # kolla menü gezinme, tuş atama, maçta hareket ve duraklatma (sahte kol)
	hud.set_meta("kol_test", true)
	var bek := func(n): for i in n: await get_tree().process_frame
	var tus := func(b: int):
		for p in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = p; e.pressure = 1.0 if p else 0.0; Input.parse_input_event(e); await bek.call(3)
	var eks := func(a: int, d: float): var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = d; Input.parse_input_event(e); await bek.call(3)
	var km = find_children("*", "CanvasLayer", false, false).filter(func(c): return c.layer == 90)[0]
	await bek.call(5); menu._ac("takim"); await bek.call(3); await tus.call(JOY_BUTTON_RIGHT_SHOULDER); print("KOL sekme RB -> ", menu.sekme, " beklenen antrenman")
	await tus.call(JOY_BUTTON_RIGHT_SHOULDER); print("KOL sekme RB -> ", menu.sekme, " beklenen ayarlar")
	for i in 3: await tus.call(JOY_BUTTON_DPAD_DOWN)
	print("KOL odak ", km.odak, " aktif ", km.aktif)
	menu.ek.para_ac(); await bek.call(4); await tus.call(JOY_BUTTON_DPAD_DOWN); print("KOL pencere içinde: ", km.odak is Button and km.odak.text == "✕"); await tus.call(JOY_BUTTON_B); await bek.call(3)
	print("KOL geri pencereyi kapattı: ", menu.find_children("*", "Label", true, false).filter(func(l): return l.text == "Hesap hareketleri").is_empty())
	menu._ac("kol"); await bek.call(4); hud.kol_dinle = "pas"; await bek.call(3); await eks.call(9, 1.0); await eks.call(9, 0.0); print("KOL eksen atama pas=", hud.kol_harita.pas, " beklenen 218")
	hud.kol_dinle = "sut"; await bek.call(3); await tus.call(JOY_BUTTON_X); print("KOL yer değiştirme sut=", hud.kol_harita.sut, " mud=", hud.kol_harita.mud, " beklenen 2 1"); ayarlar.yaz("kolTus", {})
	_mac_baslat("serbest"); await bek.call(200); await eks.call(0, 0.9); await bek.call(4); print("KOL maçta joy=", hud.joy.snapped(Vector2(0.1, 0.1)))
	await eks.call(0, 0.0); await tus.call(JOY_BUTTON_START); await bek.call(6); print("KOL duraklat paused=", get_tree().paused); await tus.call(JOY_BUTTON_DPAD_DOWN); print("KOL duraklat odak=", km.odak.text if km.odak is Button else km.odak); await tus.call(JOY_BUTTON_START); await bek.call(4); print("KOL devam paused=", get_tree().paused)
	get_tree().quit()

# 3B sahne yalnız maçta ve maç öncesi ekranında çizilir: menü ve girişte hem saha görünmez hem pil/ısı korunur
func _process(_dt):
	if dh: dh.adim(_dt)
	if gorunum and oyun_acik and OS.has_feature("mobile") and ayarlar.al("otoKalite", true): gorunum.olcek_adim(_dt, durum != "oyun")
	_3b_guncelle()
	if ses and ses.yagmur_izin != oyun_acik: ses.yagmur_izin = oyun_acik; ses.yagmur(ses.yagmur_istek)   # hava sesi yalnız sahadayken: maç ayarları ekranında çalmaz
func _3b_guncelle():   # frame_pre_draw'da da çağrılır: maç açılırken tek kare boş (gri) sahne görünmesin
	var arayuz: bool = giris_katman != null or menu_katman == null or menu_katman.visible   # tam ekran arayüz üstte
	var g: bool = (arayuz and not (oyun_acik or demo or (oncesi != null and oncesi.acik) or (toren != null and toren.aktif) or has_meta("sahne_ac"))) or (_var_yayin != null and _var_yayin.acik) or (_klip != null and _klip.suruyor)
	if get_viewport().disable_3d != g: get_viewport().disable_3d = g

# KAYDIRMA: kart, düğme ve kutular dokunuşu kendinde tutuyordu; parmak onların üstünden başlayınca sayfa kaymıyordu. Kaydırılan alanın içindeki
# her öğe olayı üste geçirir (düğme yine basılır; parmak kayınca basma iptal olur). Kaydırma çubuğu, sürükle-bırak kartı ve yazı alanı hariç.
func _kaydirma_gecir(n: Node):
	if not (n is Control) or n.mouse_filter != Control.MOUSE_FILTER_STOP or n is Range or n is TextEdit or n is ScrollContainer or n.has_method("_get_drag_data"): return
	var u := n.get_parent()
	while u is Control:
		if u is ScrollContainer: n.mouse_filter = Control.MOUSE_FILTER_PASS; return
		u = u.get_parent()

func _kaydir_test():   # her sayfada her kaydırma alanını birçok noktadan parmakla sürükler, kaymayan noktayı yazar
	Input.emulate_touch_from_mouse = true
	var sayfa := [["takim", "kadro"], ["takim", "transfer:al"], ["takim", "transfer:sat"], ["takim", "transfer:piyasa"], ["takim", "forma"], ["antrenman", ""], ["rastgele", ""], ["ayarlar", ""], ["talimat", ""], ["geribildirim", ""], ["kol", ""], ["lig", ""], ["rehber", ""], ["yenilik", ""]]
	for s in sayfa:
		if s[1] != "": menu._alt = s[1].split(":")[0]
		if s[1].contains(":"): menu._tr_alt = s[1].split(":")[1]
		if s[0] == "rehber": menu.rehber_ac()
		elif s[0] == "yenilik": menu.yenilikler()
		else: menu._ac(s[0])
		for i in 6: await get_tree().process_frame
		var l: Array = menu.find_children("*", "ScrollContainer", true, false)
		for k in l:
			if not is_instance_valid(k) or not k.is_visible_in_tree(): continue
			var fazla: float = k.get_child(0).get_combined_minimum_size().y - k.size.y; var r: Rect2 = k.get_global_rect(); var ok := 0; var kotu := []
			if fazla < 4.0: print("KAYDIR %s boy yeterli (%.0f / %.0f)%s" % [s, k.get_child(0).size.y, k.size.y, "" if r.end.y <= get_viewport().get_visible_rect().size.y + 1 else " TAŞIYOR " + str(r.end.y)]); continue
			for gx in 6:
				for gy in 3:
					k.scroll_vertical = 0; await get_tree().process_frame
					var p := r.position + r.size * Vector2((gx + 0.5) / 6.0, 0.35 + gy * 0.28)
					_dokunus(p, true)
					for a in 6: p.y -= 14; _surukle(p, Vector2(0, -14)); await get_tree().process_frame
					var y: int = k.scroll_vertical if is_instance_valid(k) else 0
					_dokunus(p, false); await get_tree().process_frame
					if not is_instance_valid(k): kotu.append("SAYFA DEĞİŞTİ"); break
					if y > 10: ok += 1
					else: var c := get_viewport().gui_get_hovered_control(); kotu.append("%d,%d:%s" % [gx, gy, c.get_class() if c else "-"])
				if not is_instance_valid(k): break
			print("KAYDIR %s kayan=%d kotu=%s fazla=%.0f alt=%.0f" % [s, ok, kotu, fazla, r.end.y])
	print("KAYDIR bitti"); get_tree().quit()

func _dokunus(p: Vector2, b: bool):
	var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = b; e.position = get_viewport().get_screen_transform() * p; e.global_position = e.position; Input.parse_input_event(e)
func _surukle(p: Vector2, d: Vector2):
	var e := InputEventMouseMotion.new(); e.position = get_viewport().get_screen_transform() * p; e.global_position = e.position; e.relative = d; e.button_mask = MOUSE_BUTTON_MASK_LEFT; Input.parse_input_event(e)

func _physics_process(dt: float):
	_lobi_adim(dt)
	if oncesi != null and oncesi.acik: oncesi.adim(dt)
	if not oyun_acik or (_klip != null and _klip.suruyor): return
	if top: Oyuncu.top_yeri = top.position
	Oyuncu.penalti_bekle = null
	if durum == "duran" and duran_tur == "penalti" and duran_oyuncu != null:
		for q in (dep if duran_oyuncu.takim == 1 else ev): if q.mevki == "K" and not q.dis: Oyuncu.penalti_bekle = q; break
	if gorunum: gorunum.adim()
	_fps_t += dt
	_perf_adim(dt)
	if _fps_t > 0.5:
		_fps_t = 0.0
		hud.fps_metin = "%d FPS" % Engine.get_frames_per_second()
	if hud.kamera_bas:
		hud.kamera_bas = false
		_kamera_degistir()
	if ag_rol != "":
		if _bag_adim(dt): return
		_kurtar_adim(dt)
	if not mv.oynat.is_empty(): _ag_host_adim(dt); return   # maç sonu: arkada önemli anlar oynuyor
	if ag_rol != "" and ag_ek.durakli() and durum != "bitti": hud.yeniden_bas = false; _kamera(dt); return
	if ag_rol == "konuk":
		if hud.yeniden_bas: hud.yeniden_bas = false; _duraklat(); return
		_konuk_adim(dt); return
	if hud.yeniden_bas:
		hud.yeniden_bas = false
		if ag_rol != "":
			if durum != "bitti": _duraklat()
			return
		elif demo: _mac_sifirla(); _baslama_vurusu(-1); hud.goster("YENİ MAÇ", 1.2)
		elif durum != "bitti" and durum != "devre": _duraklat(); return
	if demo and int(sure * 60.0) % 1200 == 0 and durum == "oyun": print("dk %d skor %s %s" % [int(sure / MAC_DAKIKA_SN), skor, _ist])
	hud.skor = "%s  %d - %d  %s" % [ev_ad, skor[0], skor[1], dep_ad]
	hud_tabela()
	if kontrol != null and kontrol.ad != "": hud.oyuncu_metni = ("%s  %s" % [kontrol.forma_no, kontrol.ad]).strip_edges()
	hud.dakika = _saat_metni(); hud.ek_metin = "+%d" % int(round(uzatma / HALF * 45.0)) if uzatma_verildi and uzatma > 0.0 else ""
	if toren != null and toren.aktif:
		toren.adim(dt); _ag_host_adim(dt)
		return
	if ant_tur in HRK_TURLER:
		hud.skor = _hrk_metin; hud.dakika = ""
	elif _serbest(): hud.skor = "Serbest çalışma  ·  Gol %d" % skor[0]; hud.dakika = ""
	elif ant_tur != "":
		hud.skor = "%s  ·  %s %d / %d" % [ANT_AD.get(ant_tur, "Antrenman"), "Kurtarış" if ant_tur == "kurtaris" else "Başarı", ANT.gol, ANT.deneme]
		hud.dakika = ""
	faul_cd = max(0.0, faul_cd - dt)
	_avantaj_adim(dt); _manken_adim()
	for k in _kay_cd.keys(): _kay_cd[k] = max(0.0, _kay_cd[k] - dt)
	_kondisyon_adim(dt); _rakip_degisim(dt)
	_kayit_adim(dt)
	_var_kacan_kontrol()
	if hakem != null and not get_tree().paused: _hakemler_adim(dt)
	if durum == "oyun" and ant_tur == "":
		for t in [1, -1]: moral[t] += (moral_taban[t] - moral[t]) * min(1.0, dt * 0.012)
	_nit_t += dt
	if _nit_t > 0.5: _nit_t = 0.0; _nit_guncelle(); _hud_kond()
	_saat_adim(dt)
	_hava_deg_adim(dt)
	_duran_panel()
	_ag_host_adim(dt)
	_lig_canli_adim(dt)
	if has_meta("dyaz"):
		set_meta("dyaz", get_meta("dyaz") + 1)
		if get_meta("dyaz") % 1800 == 0: print("DURUM %s sure %.0f devre %d skor %s paused %s" % [durum, sure, devre, skor, get_tree().paused])
	if not toplayici.aktif.is_empty() and durum != "duran": toplayici.bitir()
	toplayici.adim(dt, duran_oyuncu)
	if saglik: saglik.adim(dt)
	match durum:
		"gol":
			durum_sure -= dt
			if durum_sure <= 0.0 and not _gol_tekrar_basla():
				_degisim_uygula()
				_baslama_vurusu(get_meta("gol_yiyen", -1))
		"tekrar":
			_gol_tekrar_adim(dt); _kamera(dt); return
		"baslama", "duran":
			durum_sure -= dt
			if not toplayici.aktif.is_empty(): durum_sure = maxf(durum_sure, 0.05)   # top gelmeden duran top kullanılmaz
			if degs.aktif(): durum_sure = maxf(durum_sure, 0.3)   # değişiklik bitmeden oyun başlamaz (saha.html degisimSuruyor)
			else: _duran_bekci(dt)
		"devre":
			durum_sure -= dt
			if (demo or has_meta("ikinci_oto")) and durum_sure <= 0.0: _ikinci_yari()
			_kamera(dt); return
		"bitti":
			durum_sure -= dt
			if demo and durum_sure <= 0.0: _mac_sifirla(); _baslama_vurusu(-1)
			_kamera(dt); return
		"var":
			if VAR.is_empty(): durum = "oyun"
			else: _var_adim(dt); _kamera(dt); return
	_kullanici(dt)
	_yapay_zeka(dt)
	_uzak_oyuncu(dt)
	degs.adim(dt)
	_top_kontrol(dt)
	if top.disarida and durum == "oyun" and ant_tur == "" and PEN.is_empty(): top.disarida = false   # yok sayılan çıkış yeniden bildirilir
	top.tutan = top.sahip != null and top.sahip.has_meta("elde_t")
	top.adim(dt)
	if _olc != null: _olc.adim(dt)
	if _dnt != null: _dnt.adim(dt)
	_dokunus_izle()
	if durum == "oyun" and ant_tur == "":
		for q in ev:
			if not q.dis: _oyist(q, "sn", dt)
		mv.adim(dt)
	if ant_tur in HRK_TURLER: _hrk_adim(dt)
	elif ant_tur == "egitim": _egt_adim(dt)
	elif ant_tur != "": _ant_adim(dt)
	elif not PEN.is_empty(): _pen_atis_adim(dt)
	_kamera(dt)
	if has_meta("hudsuz"): hud.visible = false
	if kontrol != null:
		halka.position = Vector3(kontrol.position.x, 0.03, kontrol.position.z)
	hud.kaleci = kontrol != null and kontrol.mevki == "K" and top.sahip != kontrol and not demo and not (_duran_bekliyor() and kontrol == duran_oyuncu)
	_oto_kontrol()
	var tp: bool = kontrol != null and top.sahip == kontrol
	hud.etiket = {"sut": "Baskı" if _baski_kosulu() else "Şut", "pas": "Kaleci" if _kaleci_cik_kosulu() else "Pas",
		"mud": "Çalım" if tp else "Müdahale", "kay": "Ara pas" if tp else "Kay"}
	hud.rakip_topta = durum == "oyun" and top.sahip != null and top.sahip.takim == -1
	hud.savunma = top.sahip == null and top.son_dokunan != null and top.son_dokunan.takim == -1 or (top.sahip != null and top.sahip.takim == -1)

# Takımın hücum yönü (x ekseninde +1/-1)
func hy(t: int) -> float:
	return float(t * yon_k)

# DURAN TOP BEKÇİSİ: taç, korner, kale vuruşu, serbest vuruş, penaltı ve başlama vuruşu hiçbir koşulda kilitlenmez.
# 1) Topu kullanacak oyuncu oyundan çıktıysa (kart, değişiklik, sakatlık) yerine yenisi geçer. 2) Sıra kullanıcıdaysa kontrol hep topu kullanacak oyuncudadır.
# 3) Ne olursa olsun DURAN_EN sn sonra top oyuna sokulur.
const DURAN_EN := 18.0
var _duran_top_t := 0.0
func _duran_bekci(dt: float):
	if ant_tur != "" or not PEN.is_empty() or _serbest(): _duran_top_t = 0.0; return
	if duran_oyuncu == null or duran_oyuncu.dis:
		var tk: int = duran_oyuncu.takim if duran_oyuncu != null else 1
		var en = null; var ed := 1e9
		for o in (ev if tk == 1 else dep):
			if o.dis or (duran_tur == "kale") != (o.mevki == "K"): continue
			var d: float = o.position.distance_to(top.position)
			if d < ed: ed = d; en = o
		if en == null:
			for o in (ev if tk == 1 else dep):
				if not o.dis: en = o; break
		if en == null: return
		var yer: Vector3 = _atici[1] if _atici != null else (_atici_nokta(duran_tur, top.position) if duran_tur in ["tac", "korner", "kale"] else Vector3(top.position.x - hy(tk) * 0.5, 0, top.position.z))
		duran_oyuncu = en; _atici_yer(en, yer); _duran_top_t = 0.0
		if _penalti_vurucu != null: _penalti_vurucu = en
	if duran_oyuncu.takim == 1 and not demo and not has_meta("oto") and kontrol != duran_oyuncu: kontrol = duran_oyuncu
	_duran_top_t = _duran_top_t + dt if durum_sure <= 0.0 else 0.0
	if _duran_top_t < DURAN_EN: return
	_duran_top_t = 0.0; _atici = null
	print("DURAN BEKCI ", duran_tur, " ", duran_oyuncu.takim)
	_duran_kullan(duran_oyuncu, Vector3.ZERO, 0.6 if duran_tur == "penalti" else -1.0, 0.0)

# Duran topu oyuna sokar (kullanıcı, çevrimiçi konuk ve bekçi aynı yoldan geçer). g: şut gücü, -1 = pas
func _duran_kullan(o, yon: Vector3, g: float, pen_yan: float, tur := "", st := "normal"):
	_duran_bos = 0.0; _duran_top_t = 0.0
	var H: Dictionary = _uzak_hedef(o) if ag_rol == "host" and o == kontrol2 else dh.al(o)
	if H.get("pas", false) or H.get("rol", false): H = {}   # taç, kale vuruşu ve panelden seçilen korner kendi yolundan
	durum = "oyun"; _duran_kam = 1.2
	if duran_tur == "penalti": _penalti_vur(o, true, pen_yan, g if g >= 0.0 else 0.5, H)   # penaltıda yalnız şut
	elif not H.is_empty() and H.kale and (g >= 0.0 or not _manken.is_empty() or ant_tur == "serbest"): _serbest_vur(o, yon, "hedef" if g < 0.0 or g > 0.16 else "alt", H)   # kısa dokunuş: barajın altından sert
	elif not H.is_empty() and not H.kale: _hedefe_vur(o, H, g)
	elif duran_tur == "korner" and o.takim == 1 and _korner_var != "" and g < 0.0: _korner_vur(o, _korner_var)
	elif duran_tur == "serbest" and g >= 0.0 and _dolayli == null and st == "normal" and (not get_meta("baraj", []).is_empty() or not _manken.is_empty()): _serbest_vur(o, yon, "ust" if g > 0.3 else "alt")
	elif duran_tur == "kale" and g >= 0.0: _kaleci_uzak(o, 18.0, 60.0, 24.0 + g * 30.0, yon.normalized() if yon.length() > 0.25 else Vector3.ZERO, 0.8 + g * 0.3, false)
	elif g >= 0.0: _sut(o, g, yon, false, st)
	else: _pas(o, yon, tur)
	_tac_at(o)
	if duran_tur in ["tac", "korner", "kale"]: _ofs_temizle()

# Kullanıcının seçtiği noktaya orta / uzun top: halkanın gösterdiği yere iner; en uygun arkadaş oraya koşar
func _hedefe_vur(o, H: Dictionary, g: float):
	var p: Vector3 = H.p; var b := Vector3(top.position.x, Top.R, top.position.z); var hava: bool = H.hava or g >= 0.0
	var v: Vector3 = dh.yer_hizi(b, p, hava) if hava != H.hava else H.v
	var al = null; var ed := 1e9
	for q in (ev if o.takim == 1 else dep):
		if q == o or q.dis or q.mevki == "K": continue
		var d: float = oyn.d2(q.position, p); if d < ed: ed = d; al = q
	if al != null and ed < 18.0:
		if o == kontrol and not demo: kontrol = al
		set_meta("pas_alici" if o.takim == 1 else "pas_alici2", [al, _zaman()]); _sv = {"p": o, "al": al, "t": _zaman()}
	istat[o.takim].pas += 1; _ist["pas"] += 1; mv.ekle(o, "pas"); set_meta("son_pas_yer", [o, o.position]); set_meta("son_pasci", o); _son_sut_takim = 0
	o.rotation.y = atan2(p.x - o.position.x, p.z - o.position.z); o.tek("Pas", 0.45, 1.3); o.vurus_bekle = 0.5
	ses.vurus(0.5 if hava else 0.35); _s("uzunPas" if hava else "pas", o); _ofs_hesapla(o.takim, o)
	top.sahip = null; top.vur(v, Vector3.ZERO, o)

func _uzak_hedef(o) -> Dictionary:   # çevrimiçi konuğun nişanı: [x, y, z, kalede mi, havadan mı]
	var n = _uzak.get("nh") if _uzak is Dictionary else null
	if not (n is Array) or n.size() < 5 or not (duran_tur in ["penalti", "serbest", "korner"]): return {}
	var p := Vector3(float(n[0]), float(n[1]), float(n[2])); var b := Vector3(top.position.x, Top.R, top.position.z)
	if int(n[3]) == 1: p = Vector3(hy(o.takim) * SAHA_X, clampf(p.y, Top.R, Top.KALE_H), clampf(p.z, -Top.KALE_YARI - 1.0, Top.KALE_YARI + 1.0)); return {"kale": true, "p": p, "tip": duran_tur, "hava": true, "v": dh._kale_hizi(duran_tur, b, p)}
	p = Vector3(clampf(p.x, -SAHA_X + 1.0, SAHA_X - 1.0), 0, clampf(p.z, -SAHA_Z + 1.0, SAHA_Z - 1.0)); return {"kale": false, "p": p, "tip": duran_tur, "hava": int(n[4]) == 1, "v": dh.yer_hizi(b, p, int(n[4]) == 1)}

func _duran_bekliyor() -> bool:
	return durum == "baslama" or durum == "duran"

# ───────────────────────── KULLANICI ─────────────────────────
func _kullanici(dt: float):
	if demo or kontrol == null or has_meta("oto"):
		return
	var j: Vector2 = _cubuk(hud.joy)
	var yon := Vector3(j.x, 0, j.y)
	if has_meta("vk_test") and durum == "oyun":   # test: topu alınca pas + hemen ikinci pas
		if top.sahip == kontrol and _zaman() - float(get_meta("vk_test")) > 1.0: set_meta("vk_test", _zaman()); hud.pas_bas = true
		elif top.sahip == null and not _vk_pas.is_empty() and _zaman() - _vk_pas[2] > 0.15: hud.pas_bas = true
	elif has_meta("vk_test") and kontrol == duran_oyuncu and durum_sure <= 0.0: hud.pas_bas = true
	kontrol.kos = hud.kos_basili
	if hud.kos_basili and not _kos_once:
		if _zaman() - _kos_t < 0.35: _iptal_t = _zaman() + 1.2
		_kos_t = _zaman()
	_kos_once = hud.kos_basili
	_verkac_adim(dt)
	if hud.degistir_bas:
		hud.degistir_bas = false
		if not (_duran_bekliyor() and kontrol == duran_oyuncu): _oyuncu_degistir()   # duran topta kontrol topu kullanacak oyuncudan ayrılmaz
	var toplu: bool = top.sahip == kontrol
	if ant_tur == "kafa" and not toplu:   # top havadayken Şut = kafa isteği (top baş hizasına gelince vurulur)
		if hud.sut_birakti >= 0.0 or hud.sut_basili or hud.pas_bas: HRK.kafaIstek = true
		hud.sut_birakti = -1.0; hud.pas_bas = false
		kontrol.surus(dt, yon * 8.0, false)
		if yon.length() < 0.1: kontrol.bak(top.position, dt)
		return
	if kontrol.mevki == "K" and toplu and kontrol.has_meta("elde_t"):
		_kullanici_kaleci_elde(dt, yon)
		return
	if kontrol.mevki == "K" and not toplu and not (_duran_bekliyor() and kontrol == duran_oyuncu):   # (kale vuruşunu kullanan kaleci aşağıda; önceden burada kalıp vuramıyordu)
		# kaleyi sen korursun (penaltı kurtarma): çizgide kay, tuşla seçtiğin yöne uç
		_kullanici_kaleci(dt, hud.joy)
		return
	if _duran_bekliyor():
		if kontrol == duran_oyuncu:
			if _atici_geliyor(kontrol, dt): hud.pas_bas = false; hud.sut_birakti = -1.0; return
			kontrol.hiz = Vector3.ZERO
			if yon.length() <= 0.2 and _dk_bak() != Vector3.ZERO: yon = _dk_bak()   # ekranı kaydırdıysa baktığı yöne kullanır
			var nh: Dictionary = dh.al(kontrol)
			if not nh.is_empty(): kontrol.rotation.y = lerp_angle(kontrol.rotation.y, atan2(nh.p.x - kontrol.position.x, nh.p.z - kontrol.position.z), minf(1.0, dt * 14.0))
			elif yon.length() > 0.2: kontrol.rotation.y = atan2(yon.x, yon.z)
			_duran_bos = _duran_bos + dt if durum_sure <= 0.0 and not hud.sut_basili else 0.0
			if ant_tur == "" and _duran_bos >= 2.0 and _duran_bos - dt < 2.0: hud.goster({"penalti": "Penaltı sende · Şut'a bas", "korner": "Korner sende · Pas ya da Şut'a bas", "tac": "Taç sende · Pas'a bas", "kale": "Kale vuruşu sende · Pas ya da Şut'a bas", "serbest": "Serbest vuruş sende · Pas ya da Şut'a bas"}.get(duran_tur, "Başlama vuruşu sende · Pas'a bas"), 3.0, true)
			if _duran_bos > 9.0 and duran_tur != "penalti" and ant_tur == "": hud.pas_bas = true   # 9 sn hiç dokunulmazsa en uygun arkadaşa oynanır (maç kilitlenmesin)
			if durum_sure <= 0.0 and (hud.pas_bas or hud.sut_birakti >= 0.0):
				var g: float = hud.sut_birakti
				hud.pas_bas = false; hud.sut_birakti = -1.0
				_duran_kullan(kontrol, yon, g, _kamera_dunya(hud.joy).z if duran_tur == "penalti" else 0.0, "", hud.sut_tur)
		else:
			hud.pas_bas = false; hud.sut_birakti = -1.0
		return
	if toplu:
		if not _sut_tampon.is_empty() and oyn.d2(top.position, kontrol.position) <= 1.25:   # tampondaki şut: top ayağa gelince ilk vuruş
			var tp: Dictionary = _sut_tampon; _sut_tampon = {}
			if _zaman() - float(tp.t) < 0.7 and hud.sut_birakti < 0.0: _sut(kontrol, tp.g, yon, ayarlar.al("yardim", "yari") == "tam"); return
		var bc = _beceri_adim(kontrol, dt)
		var is_v: Vector3 = oyn.insan(kontrol, 1, yon, hud.kos_basili, false, _iptal_t > _zaman(), dt)
		kontrol.surus(dt, bc * kontrol.hiz_kat if bc != null else is_v, true, true)
		if durum == "oyun" and oyn.d2(top.position, kontrol.position) > 1.25: return   # top ayaktan açık: komut bekler, yetişince vurur (top ayağa ışınlanmaz)
		if not _pas_tampon.is_empty():   # top gelmeden basılan pas (saha.html komutTampona, 0,9 sn)
			var pt: Array = _pas_tampon; _pas_tampon = []
			if _zaman() - pt[0] < 0.9 and not hud.pas_bas:
				if ayarlar.al("yardim", "yari") == "manuel": _pas_manuel(kontrol, yon)
				else: _pas(kontrol, yon, pt[1])
				return
		if hud.pas_bas:
			hud.pas_bas = false
			if ayarlar.al("yardim", "yari") == "manuel": _pas_manuel(kontrol, yon)
			else: _pas(kontrol, yon)
		elif hud.uzun_bas: hud.uzun_bas = false; _pas(kontrol, yon, "uzun")
		elif hud.kay_bas:
			hud.kay_bas = false
			_pas(kontrol, yon, "ara")
		elif hud.mud_bas:
			hud.mud_bas = false
			_beceri(kontrol, yon)
		elif hud.sut_birakti >= 0.0:
			var g2: float = hud.sut_birakti; hud.sut_birakti = -1.0
			_sut(kontrol, g2, yon, ayarlar.al("yardim", "yari") == "tam", hud.sut_tur)
			hud.sut_tur = "normal"
	else:
		var iptal := _iptal_t > _zaman()
		var baski: bool = _baski_kosulu() and not iptal
		var yakinda: bool = Vector2(top.position.x - kontrol.position.x, top.position.z - kontrol.position.z).length() < 12.0
		if hud.uzun_bas:
			hud.uzun_bas = false
			if yakinda: _pas_tampon = [_zaman(), "uzun"]
		if hud.pas_bas:
			hud.pas_bas = false
			if _verkac_dene(): hud.goster("Ver-kaç", 0.7)
			elif _kaleci_cik_kosulu(): _kaleci_cik()
			elif yakinda: _pas_tampon = [_zaman(), ""]
		if hud.mud_bas:
			hud.mud_bas = false
			_mudahale(kontrol)
		if hud.kay_bas:
			hud.kay_bas = false
			kontrol.kay()
		if hud.sut_birakti >= 0.0:
			if top.sahip == null and kontrol.position.distance_to(top.position) < 12.0: _sut_tampon = {"g": hud.sut_birakti, "yon": yon, "t": _zaman()}   # top gelmeden basılan şut: kafa / ilk vuruş
			hud.sut_birakti = -1.0; hud.sut_tur = "normal"
		var hedef: Vector3 = oyn.insan(kontrol, 1, yon, hud.kos_basili, (hud.sut_basili or hud.baski_basili) and baski, iptal, dt)   # BASKI: top rakipteyken Şut basılı tutulur
		kontrol.surus(dt, hedef, false, true)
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
# VER-KAÇ (saha.html verkacBaslat): pası verdikten sonra 0,38 sn içinde yeniden Pas → pasör savunma arkasına depar atar, alıcı topu
# alınca koşusunun önüne geri verir. Başkası dokunursa ya da 4 sn geçerse iptal. SÜPER İPTAL: Koş'a iki kez hızlıca bas → 1,2 sn yalnız çubuk.
var _pas_tampon := []
var _pas_zorla = null
var _vk_pas := []
var VK := {}
var _iptal_t := -9.0
var _kos_t := -9.0
var _kos_once := false
func _orta_uygun(t, o) -> bool: return t != o and not t.dis and t.mevki != "K" and t.position.x * hy(o.takim) > SAHA_X - 18.0 and absf(t.position.z) < 15.0

func _verkac_dene(t := 1) -> bool:
	if _vk_pas.size() != 3 or _vk_pas[0].takim != t or _vk_pas[1] == null or _zaman() - _vk_pas[2] > 0.38 or _vk_pas[0].mevki == "K": return false
	VK = {"pasor": _vk_pas[0], "alici": _vk_pas[1], "t": 0.0, "al": 0.0}; _vk_pas = []
	return true

func _verkac_adim(dt: float):
	if VK.is_empty(): return
	VK.t += dt
	var p = VK.pasor; var a = VK.alici
	if durum != "oyun" or VK.t > 4.0 or p.dis or a.dis or (top.sahip != null and top.sahip != a and top.sahip != p) or (VK.al > 0.0 and top.sahip != a): VK = {}; return
	if top.sahip == a:
		VK.al += dt
		if VK.al > 0.12:
			if has_meta("vk_test"): print("VK döndü t=%.2f mesafe=%.1f" % [VK.t, p.position.distance_to(a.position)])
			VK = {}; _pas_zorla = p; _pas(a, p.position - a.position); _pas_zorla = null

func _pas(o, yon: Vector3, tur := "") -> bool:
	if ant_tur == "pasAlis": _hrk_pas_ver(o, yon); return true
	var benim: bool = o == kontrol and not demo
	if o == kontrol: _egt_olay("pas")
	var orta: bool = tur == "ara" and oyn.insan_mi(o) and durum == "oyun" and o.position.x * hy(o.takim) > SAHA_X - 28.0 and absf(o.position.z) > 14.0   # YERDEN ORTA
	var P: Dictionary; var tercih: Vector3 = Vector3(yon.x, 0, yon.z).normalized() if yon.length() > 0.25 else Vector3.ZERO
	if (o.mevki == "K" and o.has_meta("elde_t")) or durum != "oyun" or oyn.d2(top.position, o.position) > 1.3: top.position = o.position + o.ileri() * 0.45 + Vector3(0, Top.R, 0)   # tek vuruşta top olduğu yerden oynanır (ayağa ışınlanmaz)
	if _pas_zorla != null:   # ver-kaç dönüşü: koşusunun önüne
		var zh: Vector3 = _pas_zorla.position + (_pas_zorla.hiz.normalized() * 6.0 if _pas_zorla.hiz.length() > 1.0 else Vector3.ZERO)
		P = {"al": _pas_zorla, "v": oyn.pas_hizi(o, zh, "ara"), "hedef": zh, "u": oyn.d2(zh, top.position)}
	else:
		P = oyn.pas_sec(o, tercih, "yerdenOrta" if orta else tur)
		if P.is_empty() and orta: P = oyn.pas_sec(o, tercih, "ara")
	if P.is_empty() and benim and durum == "oyun" and tercih != Vector3.ZERO and tur != "yerdenOrta":   # çubuk yönünde arkadaş yok: top o yöne, boşluğa oynanır
		var bo: Vector3 = top.position + tercih * (26.0 if tur == "uzun" else 15.0); bo.x = clampf(bo.x, -SAHA_X + 2.0, SAHA_X - 2.0); bo.z = clampf(bo.z, -SAHA_Z + 2.0, SAHA_Z - 2.0)
		if oyn.d2(bo, top.position) > 5.0: P = {"al": null, "v": oyn.pas_hizi(o, bo, tur if tur == "uzun" else "") * (1.0 if tur == "uzun" else 0.85), "hedef": bo, "u": oyn.d2(bo, top.position)}
	if P.is_empty():
		if o != duran_oyuncu or top.sahip == o: return false
		var ily: Vector3 = tercih if tercih != Vector3.ZERO else Vector3(hy(o.takim), 0, randf_range(-0.25, 0.25))   # duran topta uygun arkadaş yok: ileri (saha.html duranCalistir)
		P = {"al": null, "v": ily * 18.0 + Vector3.UP * 3.0, "hedef": o.position + ily * 25.0, "u": 25.0}
	var en = P.al; var v: Vector3 = P.v; var mesafe: float = P.u
	if tur == "uzun" : mesafe = maxf(mesafe, 33.0)
	if tur == "ara" and benim: hud.goster("Yerden orta" if orta else "Ara pas", 0.7)
	if en != null: oyn.pas_yolda(o, en, P.hedef); en.karar = 0.0
	if en != null and o.takim == 1 and oyn.insan_takimi(1): kontrol = en
	if en != null and o.takim == 1: set_meta("pas_alici", [en, _zaman()])
	if en != null and o.takim == -1 and ag_rol == "host": kontrol2 = en; set_meta("pas_alici2", [en, _zaman()])
	_ist["pas"] += 1; mv.ekle(o, "pas"); set_meta("son_pas_yer", [o, o.position])
	if not istat[o.takim].is_empty(): istat[o.takim].pas += 1
	if benim or (ag_rol == "host" and o == kontrol2): _vk_pas = [o, en, _zaman()]
	ses.vurus(0.5 if mesafe > 32.0 else 0.25)
	if o.mevki == "K": _s("kaleciPas", o)
	else: _s("uzunPas" if mesafe > 32.0 else "pas", o)
	_ofs_hesapla(o.takim, o)
	set_meta("son_pasci", o)
	if o.mevki == "K" and (o.has_meta("elde_t") or o.get_meta("el_atis", false)): o.tek("Kaleci_Elle_Atis", 0.7, 1.5)   # 30 Ara: kaleci topu elle atar
	elif mesafe > 32.0: o.vurus("Uzun_Top", "Pas", 0.55, 1.2)
	elif mesafe < 14.0 and Vector2(v.x, v.z).normalized().dot(Vector2(o.ileri().x, o.ileri().z)) < -0.55 and o.ap and o.ap.has_animation("h_topuk_pas"): o.tek("h_topuk_pas", 0.55, 1.3)   # 30 Ara: arkaya kısa pas topukla
	else: o.tek("Pas", 0.45, 1.3)
	o.vurus_bekle = 0.3; oyn.kilit = 0.28
	_sv = {"p": o, "al": en, "t": _zaman()}
	top.vur(v, Vector3.ZERO, o)
	return true

func _sut(o, guc: float, yon: Vector3, tam_yardim := false, tur := "normal"):
	if OS.get_cmdline_user_args().has("--sut-yaz"): print("SUT %.1f t=%d %s %s g=%.2f mev=%s durum=%s" % [sure, o.takim, o.no, o.position.snapped(Vector3.ONE * 0.1), guc, o.mevki, duran_tur])
	if o == kontrol: _egt_olay("sut"); _egt_olay(tur)
	if top.sahip != o and durum != "oyun" or oyn.d2(top.position, o.position) > 1.8: top.position = o.position + o.ileri() * 0.5 + Vector3(0, Top.R, 0)
	var hx: float = SAHA_X * hy(o.takim); var b: Vector3 = top.position; var ns: float = o.nSut; var kt: float = 0.72 + 0.28 * ns; var dd := hy(o.takim)
	var v: Vector3; var falso := Vector3.ZERO; var yd: Vector3
	if oyn.insan_mi(o):   # saha.html sut(): yön çubuğu (yoksa bakış); TAM yardımda kale köşesi
		yd = Vector3(yon.x, 0, yon.z).normalized() if yon.length() > 0.25 else o.ileri()
		if tam_yardim and absf(hx - b.x) < 35.0 and (hx - b.x) * dd > 0.0:
			var taraf: float = signf(yon.z) if absf(yon.z) > 0.2 else (-1.0 if b.z > 0.0 else 1.0)
			yd = Vector3(hx - b.x, 0, taraf * (Top.KALE_YARI - 0.9) - b.z).normalized()
		yd = yd.rotated(Vector3.UP, max(0.02, 1.0 - o.nIsb) * 0.22 * (0.6 + guc * 0.6) * (1.0 + oyn.tasima(o) * 0.3) * randf_range(-1.0, 1.0) * (0.5 if tam_yardim else 1.0) * (0.45 if tur == "kontrollu" else 1.0))
		var km: float = oyn.kale_mesafe(b.x, yd.x, dd); var sv: float
		match tur:
			"asirtma":   # top kalecinin üstünden yay çizerek kale ağzına düşer (güç mesafeyi ayarlar)
				var u: float = clampf(absf(hx - b.x) / maxf(0.15, absf(yd.x)) * (0.82 + guc * 0.3), 8.0, 38.0); var L: Vector2 = oyn.lob_hizi(u, 1.05 + u * 0.028)
				v = yd * L.x * ns + Vector3.UP * L.y; hud.goster("Aşırtma", 0.7)
			"plase":     # daha yavaş ama isabetli, uzak direğe kıvrılan iç ayak vuruşu
				sv = (16.0 + guc * 8.0) * kt; v = yd * sv + Vector3.UP * oyn.g_hedef(1.1 + guc * 1.6, sv, km)
				falso = Vector3(0, -3.4 if (yd.x * -b.z - yd.z * (hx - b.x)) > 0.0 else 3.4, 0); hud.goster("Plase", 0.7)
			"kontrollu": # yavaş, alçak, falsosuz; köşeye yerleştirmek için
				sv = (15.0 + guc * 9.0) * kt; v = yd * sv + Vector3.UP * oyn.g_hedef(0.5 + guc, sv, km); hud.goster("Kontrollü şut", 0.7)
			_:
				sv = (17.0 + guc * 14.0 + maxf(0.0, guc - 0.85) / 0.15 * 4.0) * kt
				v = yd * sv + Vector3.UP * oyn.g_hedef((2.2 + guc * 6.2) * (0.85 + ns * 0.15), sv, km)
				var f: Vector3 = o.ileri(); falso = Vector3(0, -(f.z * yd.x - f.x * yd.z) * 5.5 * (0.4 + guc), 0)   # nişan bakıştan saparsa kavis
	else:   # yapay zekâ (aiVurus)
		var kz: float = yon.z if absf(yon.z) > 1.0 or yon.z == 0.0 else (randf() - 0.5) * Top.KALE_YARI * (2.0 - (zor_kat if o.takim == -1 else 1.0)) * 1.2 * (1.35 - o.nIsb * 0.7)
		yd = Vector3(hx - b.x, 0, kz - b.z).normalized(); var ss := (24.0 + randf() * 7.0) * kt
		v = yd * ss + Vector3.UP * oyn.g_hedef(2.6, ss, oyn.kale_mesafe(b.x, yd.x, dd))
	_ist["sut"] += 1
	if not istat[o.takim].is_empty(): istat[o.takim].sut += 1
	_son_sut_takim = o.takim; _sut_no += 1; set_meta("son_sutcu", o)
	ses.vurus(0.8); _s("sut", o)
	set_meta("sut_k", [o.takim, o.position, Time.get_ticks_msec()])   # gol haritası: golü getiren şutun yeri (saha.html _sutGolK)
	_ofs_hesapla(o.takim, o)
	if o == _penalti_vurucu: _pen_bekle = 2.5
	var ty: float = top.position.y   # 30 Ara: topun yüksekliğine ve şut türüne göre Model Üretme hareketleri
	if tur == "asirtma" and o.ap and o.ap.has_animation("h_asirtma"): o.tek("h_asirtma", 0.7, 1.2)
	elif ty > 1.45 and ty < 2.4 and durum == "oyun" and o.ap and o.ap.has_animation("h_rovesata") and o.ileri().x * hy(o.takim) < -0.2: o.tek("h_rovesata", 1.0, 1.1)   # sırtı kaleye, top baş hizasında: röveşata
	elif ty > 0.55 and durum == "oyun" and o.ap and o.ap.has_animation("h_vole"): o.tek("h_vole", 0.7, 1.2)   # havadaki topa vole
	elif randi() % 2 == 0: o.tek("Kosarak_Sut" if o.hiz.length() > 2.0 else "Sut_1", 0.6, 1.25)
	else: o.vurus("Sut_Yeni" if randi() % 2 == 0 else "Plase_Yeni", "Sut_1", 0.6, 1.25)
	o.vurus_bekle = 0.4; oyn.kilit = 0.3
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
# GERİ PAS (Kural 12; saha.html _gkElleAlabilir): takım arkadaşının bilerek oynadığı (pas, şut, taç) topu kaleci elle alamaz.
# Araya başkası dokunduysa ya da top sekmeyse (blok, göğüs, kafa) alabilir.
const Oynanis := preload("res://scripts/oynanis.gd")
var oyn = Oynanis.new()
var _serbest_kam := PackedFloat64Array()   # test: --kam=x,y,z,hx,hy,hz,fov
var _olc = null   # test ölçümü (--oyn-olc)
var _sv := {}   # son bilinçli vuruş: {p, al: hedefteki arkadaş, t}
func _elle_alabilir(gk, son = null) -> bool:
	var s = son if son != null else top.son_dokunan
	return not (not _sv.is_empty() and s != null and s != gk and s.takim == gk.takim and _sv.p == s)
func _top_kontrol(dt: float):
	if durum == "gol" or durum == "bitti": return
	var s = top.sahip
	if s != null and s.mevki == "K" and s.has_meta("elde_t"):
		_kaleci_elde(s, dt)
		return
	if s != null:
		for r in oyuncular:
			if r.kayiyor > 0.0 and r.takim != s.takim and not r.dis and r.position.distance_to(top.position) < 2.2:
				_kayma_temas(r)
				if top.sahip != s or durum != "oyun": return
		oyn.sur(s, dt)
		return
	if durum == "duran" or durum == "baslama" or top.position.y > 3.0: return
	if oyn.kilit <= 0.0 and _hava_topu(): return
	if top.position.y > 2.6: return
	var en = null; var ed := 1e9
	for o in oyuncular:
		if o.dis or o.vurus_bekle > 0.0 or o.kayiyor > 0.0 or _iki_dokunus(o): continue
		if not _sv.is_empty() and _sv.p == o and _sv.al != null and _sv.al != o and top.son_dokunan == o and _zaman() - float(_sv.t) < 1.6 and not _sv.al.dis: continue   # pas yoldayken pasör topu geri almaz
		var d: float = Vector2(o.position.x - top.position.x, o.position.z - top.position.z).length()
		var menzil := 1.45; var hzy := Vector2(top.hiz.x, top.hiz.z).length()
		if o.mevki == "K" and _ceza_sahasinda(o, top.position) and _elle_alabilir(o):
			# saha.html: erişim 1,45 + güç·0,5 m, plonjonda +0,45 + güç·0,55; gövdeye göre (göğüs/baş hizası) ölçülür
			var kk: float = o.nKal
			menzil = 1.45 + kk * 0.5 + ((0.45 + kk * 0.55) if o.dalis > 0.0 else 0.0)
			var gyv: float = max(0.0, abs(top.position.y - 1.0) - 1.15)
			d = Vector2(d, gyv).length()
			if top.position.y > 2.4 + kk * 0.4: continue
			if Vector2(top.hiz.x, top.hiz.z).length() > 12.0 and d < menzil and int(o.get_meta("sut_no", -1)) != _sut_no:
				# KÖŞEYE SERT ŞUT: kaleci uzansa da yetişemeyebilir — karar şut başına bir kez
				o.set_meta("sut_no", _sut_no)
				var kose: float = max(0.0, (abs(top.position.z) - (Top.KALE_YARI - 1.6)) / 1.6)
				var kac: float = (0.12 + kose * 0.4 + (0.15 if top.position.y > 1.7 else 0.0) + (0.08 if o.dalis > 0.0 else 0.0)) * (1.25 - kk * 0.7)
				# (28 Ara denetimi) uzaktan şutta kalecinin vakti var; gövdesine gelen top içinden geçmez
				var um: float = Vector2(get_meta("sut_k")[1].x - o.position.x, get_meta("sut_k")[1].z - o.position.z).length() if has_meta("sut_k") else 16.0
				kac *= 1.35 if um < 13.0 else clampf(0.85 - (um - 14.0) * 0.05, 0.3, 0.85)   # ölçüm: 12 m ~%30, 18 m ~%20, 25 m ~%8 gol
				if absf(top.position.z - o.position.z) < 0.5 and top.position.y < 2.0: kac *= 0.85 if um < 14.0 else 0.35
				if randf() < kac: o.vurus_bekle = 0.55; continue
		elif top.position.y > 0.95 or not oyn.alabilir(o, d, hzy): continue   # diz hizasındaki top da ayakla karşılanır (saha.html 0,95 m)
		if d < menzil and d < ed: ed = d; en = o
	if en != null and (en.mevki != "K" or not _ceza_sahasinda(en, top.position) or not _elle_alabilir(en)):
		if _ofs_takim == en.takim and _ofs_aday.has(en): _ofs_cal(en); return
		if oyn.ilk_dokunus(en):
			_son_sut_takim = 0
			if en.takim == 1 and not demo and en.mevki != "K": kontrol = en
			return
	if en != null:
		var kk2: float = en.nKal
		var erisim: float = ed / (1.45 + kk2 * 0.5 + ((0.45 + kk2 * 0.55) if en.dalis > 0.0 else 0.0))
		var celme: float = clamp(0.08 + erisim * 0.55 + (0.18 if en.dalis > 0.0 else 0.0) - kk2 * 0.3 + max(0.0, top.hiz.length() - 20.0) * 0.02 + (1.0 - _hava_fizik().kaleci) * 1.2, 0.05, 0.9)
		if en.mevki == "K" and Vector2(top.hiz.x, top.hiz.z).length() > 12.0 and randf() < celme:   # sert şutta çelme (saha.html: erişime, dalışa ve hıza bağlı)
			if top.position.y > 1.75 and en.dalis <= 0.0: en.tek("h_kaleci_yumruk", 0.8, 1.6)   # 30 Ara: yüksek topu yumrukla uzaklaştırır
			if _son_sut_takim == -en.takim: _oyist(_sutcu(), "sutIs"); _oyist(en, "kurt")
			ses.olay("kurtaris", en.takim == 1); _s("kurtaris", en)
			top.hiz = Vector3(-top.hiz.x * 0.3, abs(top.hiz.y) * 0.3 + 2.0, top.hiz.z * 0.4 + randf_range(-4, 4))
			top.son_dokunan = en; en.vurus_bekle = 0.4
			return
		if en.mevki == "K" and _son_sut_takim == -en.takim and top.hiz.length() > 8.0:
			istat[-en.takim].isabet += 1
			_oyist(_sutcu(), "sutIs"); _oyist(en, "kurt")
			ses.olay("kurtaris", en.takim == 1); _s("kurtaris", en)
		elif en.mevki == "K" and durum == "oyun": _s("kaleciAldi", en)
		_son_sut_takim = 0; var son_d = top.son_dokunan
		top.sahip = en; top.son_dokunan = en
		if en.mevki == "K":
			var elle: bool = _ceza_sahasinda(en, top.position) and _elle_alabilir(en, son_d); _ist["kaleci"] += 1
			if elle: en.tek("Kaleci_Tutma_1" if top.position.y > 1.25 else "Kaleci_Top_Tutma", 0.8); en.set_meta("elde_t", 0.0); en.remove_meta("elde_say")
			_ofs_temizle()
			if en.takim == 1 and not demo and not has_meta("oto") and ant_tur == "":   # kullanıcının kalecisi: top, Pas ya da Şut'a basana kadar elde
				kontrol = en
				hud.goster("Kaleci topu tutuyor · Pas: elle at · Şut: uzağa vur" if elle else "Geri pas · Kaleci elle tutamaz: Pas ya da Şut", 2.2)
		if en.takim == 1 and not demo: kontrol = en if en.mevki != "K" else kontrol

func _ceza_sahasinda(o, p: Vector3) -> bool:
	var kale: float = -hy(o.takim) * SAHA_X
	return abs(p.x - kale) < 16.5 and abs(p.z) < 20.16

# ───────────────────────── YAPAY ZEKÂ ─────────────────────────
func _yapay_zeka(dt: float):
	var sahip = top.sahip
	oyn.m = self; oyn.adim(dt); _baskici = oyn.kov
	if ant_tur == "": oyn.itme(dt)
	for o in oyuncular:
		if o.dis: continue
		if o == kontrol and has_meta("oto") and ant_tur in HRK_TURLER: _hrk_oto(o, dt); continue
		if not VK.is_empty() and o == VK.pasor and o != kontrol and sahip != o and durum == "oyun":   # ver-kaç koşusu: savunmanın arkasına depar
			var vx: float = minf(o.position.x * hy(o.takim) + 15.0, SAHA_X - 7.0)
			var vd := Vector3(vx * hy(o.takim) - o.position.x, 0, -o.position.z * 0.12); o.hizli = false; o.hareketli = true; o.surus(dt, vd.normalized() * 8.4 * o.hiz_kat if vd.length() > 0.6 else Vector3.ZERO, false, true); continue
		if o.has_meta("hrk_kilit") or o.has_meta("hrk_hedef"): _hrk_ai(o, dt); continue
		if o == kontrol and not demo and not has_meta("oto"): continue
		if o == kontrol2 and ag_rol == "host" and not (_duran_bekliyor() and o == duran_oyuncu and durum_sure < -8.0): continue   # konuk 8 sn kullanmazsa yapay zekâ kullanır
		if _duran_bekliyor():
			_duran_ai(o, dt)
			continue
		if o.mevki == "K":
			_kaleci(o, dt)
			continue
		oyn.oyna(o, dt)

# talimat: dizilişteki sıraya göre (1-10; kaleci 0), Ayarlar > Maç > Oyuncu talimatları
func _talimat(o) -> String:
	var t = ayarlar.al("talimat", {})
	if not (t is Dictionary) or t.is_empty(): return ""
	return String(t.get(str(ev.find(o)), ""))

func _son_savunmaci(t: int) -> float:
	var takim = ev if t == 1 else dep
	var v := 0.0 if t == 1 else 0.0
	var ilk := true
	for o in takim:
		if o.mevki == "K" or o.dis: continue
		if ilk or (o.position.x < v if hy(t) > 0 else o.position.x > v): v = o.position.x; ilk = false
	return v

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
		if _karar[o] <= 0.0 and _karar[o] > -3.5 and o.has_meta("elde_t") and _en_yakin_rakip(o) < 11.0: return   # yakındaki rakip çekilene kadar bekler
		if _karar[o] <= 0.0:
			_karar[o] = 1.2
			var elde: bool = o.has_meta("elde_t"); o.remove_meta("elde_t")
			o.set_meta("el_atis", elde); var pv: bool = randf() < 0.5 and _pas(o, Vector3.ZERO); o.remove_meta("el_atis")
			if pv: return
			_kaleci_uzak(o, 18.0, 60.0, 38.0, Vector3.ZERO, 1.0, elde)
		return
	var hedef: Vector3 = _gk_yer(o, kale); var alarm := false
	# 30 Ara: BİRE BİR (Model Üretme h_kaleci_kapanma): topla gelen rakip yaklaşınca kaleci kollarını ve bacaklarını açıp kapanır (yalnız görüntü)
	var ts = top.sahip
	if ts != null and ts.takim != o.takim and o.kilit <= 0.0 and o.dalis <= 0.0 and float(o.get_meta("kapanma_t", -9.0)) < _zaman() - 3.0:
		var du: float = Vector2(ts.position.x - o.position.x, ts.position.z - o.position.z).length()
		if du < 4.2 and du > 1.6 and absf(ts.position.x - kale.x) < 15.0: o.set_meta("kapanma_t", _zaman()); o.tek("h_kaleci_kapanma", 0.7, 1.5)
	if float(_kaleci_cik_t.get(o.takim, 0.0)) > 0.0:   # KALECİYİ ÖNE ÇIKAR (saha.html kaleciCik): açıyı daraltmak için topa doğru
		_kaleci_cik_t[o.takim] -= dt
		var hh: Vector3 = top.position - o.position; hh.y = 0
		o.surus(dt, hh.normalized() * 6.5 if hh.length() > 1.2 else Vector3.ZERO, false)
		o.bak(top.position, dt)
		return
	# şut geliyor mu (saha.html _gkSutTahmin): kaleye doğru 9 m/sn'den hızlı top; 2,2 sn'ye kadar izlenir, kendi arkadaşının vuruşu sayılmaz
	var v: Vector3 = top.hiz; var sut := _gk_sut(o, kale) if o.dalis <= 0.0 and _pen_bekle <= 0.0 else Vector2.INF
	if sut != Vector2.INF:
		# TEPKİ SÜRESİ (saha.html 2026-10-04-B): kaleci şutu ancak 0,12-0,36 sn gecikmeyle fark eder; bu sürede eski açı kapatma hedefinde kalır
		if not o.has_meta("tepki"): o.set_meta("tepki", 0.12 + (1.0 - min(1.0, o.nKal)) * 0.2 + randf() * 0.06)
		if o.get_meta("tepki") > 0.0: o.set_meta("tepki", o.get_meta("tepki") - dt)
		else:
			alarm = true
			if abs(sut.x - o.position.z) > 0.9 and sut.y < 0.6:
				o.dal(Vector3(0, 0, clamp((sut.x - o.position.z) / max(sut.y, 0.25), -6.0, 6.0)), top.position.y < 0.6 and top.hiz.y < 2.0 and abs(sut.x - o.position.z) < 2.6)
				return
			hedef = Vector3(o.position.x, 0, sut.x)
	else:
		o.remove_meta("tepki")
		var cik = _gk_cik(o, kale)   # sahipsiz yavaş top ya da kale ağzına inen orta: toptan önce varabiliyorsa çıkar
		if cik != null: hedef = cik; alarm = true
	var fark: Vector3 = hedef - o.position; fark.y = 0
	o.kos = fark.length() > 3.0 or alarm
	var gh: float = 8.2 if alarm else min(0.4 + fark.length() * 2.6, 6.0)
	o.surus(dt, fark.normalized() * gh * (0.9 + o.nKal * 0.2) if fark.length() > 0.12 else Vector3.ZERO, false, true)
	o.bak(top.position, dt)

# Kalecinin uzağa vuruşu (saha.html havaPasi): bir arkadaşın önüne düşer; uygun arkadaş yoksa ileri uzaklaştırır
func _kaleci_uzak(o, mn: float, mx: float, ideal: float, yon: Vector3, guc := 1.0, elde := true):
	top.position = o.position + o.ileri() * 0.5 + Vector3(0, 0.45 if elde else Top.R, 0)
	var H: Dictionary = oyn.hava_pasi(o, mn, mx, ideal, yon); var v: Vector3
	if not H.is_empty():
		v = H.v; oyn.pas_yolda(o, H.al, H.hedef)
		if o.takim == 1 and oyn.insan_takimi(1): kontrol = H.al; set_meta("pas_alici", [H.al, _zaman()])
		if o.takim == -1 and ag_rol == "host": kontrol2 = H.al; set_meta("pas_alici2", [H.al, _zaman()])
	else:
		var d: Vector3 = yon if yon != Vector3.ZERO else Vector3(hy(o.takim), 0, (randf() - 0.5) * (1.1 - o.nKal * 0.7)).normalized()
		v = d * (19.0 + o.nKal * 8.0) * guc + Vector3.UP * (7.5 + o.nKal * 1.5)
	_ist["pas"] += 1; set_meta("son_pasci", o); set_meta("son_pas_yer", [o, o.position])
	if not istat[o.takim].is_empty(): istat[o.takim].pas += 1
	ses.vurus(0.5); _s("kaleciPas", o)
	if elde: o.tek("h_kaleci_degaj", 0.9, 1.7)   # 30 Ara: elden düşürüp havadan vurur
	else: o.vurus("Uzun_Top", "Sut_1", 0.6, 1.2)
	o.vurus_bekle = 0.9; oyn.kilit = 0.4
	_sv = {"p": o, "al": H.get("al"), "t": _zaman()}; top.vur(v, Vector3.ZERO, o); _ofs_temizle()

# Açı kapatma yeri (saha.html _gkHedef 3): top ile kale ortası arasında, kaleden 1,2-3 m önde; hedef süzülür, titremez
func _gk_yer(o, kale: Vector3) -> Vector3:
	var ic := -signf(kale.x); var u := Vector2(top.position.x - kale.x, top.position.z); var D := u.length(); var h: Vector3
	if D < 0.5 or u.x * ic <= 0.2: h = Vector3(kale.x + ic * 1.2, 0, clampf(top.position.z, -Top.KALE_YARI + 0.4, Top.KALE_YARI - 0.4))
	else:
		u /= D; var derin: float = 2.6 if D > 40.0 else (1.8 + (D - 20.0) * 0.04 if D > 20.0 else 1.2 + D * 0.03)
		derin = minf(3.0, derin * (0.9 + o.nKal * 0.2)); var kz: float = Top.KALE_YARI - 0.3 + o.nKal * 0.6
		h = Vector3(kale.x + u.x * derin, 0, clampf(u.y * derin, -kz, kz))
	var e = o.get_meta("gk_t") if o.has_meta("gk_t") else null
	if e == null or (e as Vector3).distance_to(h) > 12.0: e = h   # devre arasında yön değişince eski yer kullanılmaz
	e = (e as Vector3).lerp(h, minf(1.0, get_physics_process_delta_time() * 4.5)); o.set_meta("gk_t", e); return e

# Kaleye gelen şut: (kaleci hizasındaki z, kalan süre); yoksa INF
func _gk_sut(o, kale: Vector3) -> Vector2:
	var v: Vector3 = top.hiz; var yk := signf(kale.x)
	if top.sahip != null or v.x * yk < 4.0 or Vector2(v.x, v.z).length() < 9.0: return Vector2.INF
	var sd = top.son_dokunan
	if sd != null and sd != o and sd.takim == o.takim and not _sv.is_empty() and _sv.p == sd: return Vector2.INF   # arkadaşının pası; bloktan seken top sayılır
	var tk: float = (kale.x - top.position.x) / v.x
	if tk <= 0.0 or tk > 2.2 or absf(top.position.z + v.z * tk) > Top.KALE_YARI + 1.2: return Vector2.INF
	var tg: float = maxf(0.0, (o.position.x - top.position.x) / v.x)
	return Vector2(clampf(top.position.z + v.z * tg, -Top.KALE_YARI - 0.6, Top.KALE_YARI + 0.6), tg)

# Kaleci çıkışı (saha.html _gkHedef 2 ve 2b)
func _gk_cik(o, kale: Vector3):
	if durum != "oyun" or top.sahip != null: return null
	var ic := -signf(kale.x); var p: Vector3 = top.position; var vh := Vector2(top.hiz.x, top.hiz.z).length()
	if (p.x - kale.x) * ic > 0.0 and (p.x - kale.x) * ic < 16.5 and absf(p.z) < 20.15 and vh < 9.0 and p.y < 1.6:
		var dg := Vector2(p.x - o.position.x, p.z - o.position.z).length(); var dr := 1e9; var da := 1e9
		for q in oyuncular:
			if q.dis or q == o: continue
			var d := Vector2(p.x - q.position.x, p.z - q.position.z).length()
			if q.takim == o.takim: da = minf(da, d)
			else: dr = minf(dr, d)
		if dg < 11.0 and dg + 1.2 < dr and dg < da + 1.5: return Vector3(p.x, 0, p.z)
	if (p.x - kale.x) * ic > 45.0 or (top.son_dokunan != null and top.son_dokunan.takim == o.takim) or vh < 4.0 or vh > 26.0 or (p.y <= 2.25 and top.hiz.y <= 0.0): return null
	var v: Vector3 = top.hiz; var h := 1.0 / 60.0
	for i in 200:
		v.y -= Top.G * h; v *= maxf(0.0, 1.0 - Top.HAVA * v.length() * h); p += v * h
		if v.y < 0.0 and p.y <= 2.25:
			var der := (p.x - kale.x) * ic
			if der < 0.4 or der > 5.5 + o.nKal * 4.0 or absf(p.z) > 7.5 + o.nKal * 2.5: return null
			if Vector2(p.x - o.position.x, p.z - o.position.z).length() / 6.6 + 0.3 > (i + 1) * h: return null   # yetişemez: çizgide kalır
			return Vector3(p.x, 0, p.z)
	return null

func _duran_ai(o, dt: float):
	if o == duran_oyuncu:
		if _atici_geliyor(o, dt): return
		o.hiz = Vector3.ZERO
		if duran_tur in ["tac", "korner", "kale"]: _atici_bak(o)   # (29 Ara, nöbetçi buldu) kornerde saha dışına dönüyordu
		else: o.bak(top.position + Vector3(hy(o.takim) * 10.0, 0, -sign(top.position.z) * 10.0), dt)
		if duran_tur == "serbest" or duran_tur == "penalti": o.bak(Vector3(hy(o.takim) * SAHA_X, 0, 0), dt)
		if duran_tur == "korner" and durum_sure <= 0.0 and durum_sure > -3.5:   # koşucular yerine varmadan korner kullanılmaz (saha.html _kornerHazir)
			for q in _korner_rol.keys().slice(0, 3): if q.position.distance_to(_korner_rol[q]) > 3.0: return
		if durum_sure <= 0.0 and (o.takim == -1 or demo or has_meta("oto")):
			durum = "oyun"; _duran_kam = 1.2
			var kale := Vector3(hy(o.takim) * SAHA_X, 0, 0)
			match duran_tur:
				"korner":
					if _korner_var != "": _korner_vur(o, _korner_var)
					else: _pas(o, Vector3(0, 0, -signf(o.position.z)))
					_tac_at(o)
				"penalti": _penalti_vur(o, false, 0.0, 0.0)
				"serbest":
					_s("serbest", o)
					if _dolayli == null and not get_meta("baraj", []).is_empty() and abs(o.position.z) < 20.0: _serbest_vur(o, Vector3.ZERO, ["ust", "ust", "alt", "yan"][randi() % 4])
					elif _dolayli == null and o.position.distance_to(kale) < 30.0 and abs(o.position.z) < 20.0: _sut(o, randf_range(0.65, 0.85), Vector3(0, 0, randf_range(-1, 1)))
					else: _pas(o, (kale - o.position).normalized().lerp(Vector3(0, 0, randf_range(-1, 1)), 0.35))
				_: _pas(o, Vector3(hy(o.takim), 0, 0)); _tac_at(o)
			if duran_tur in ["tac", "korner", "kale"]: _ofs_temizle()   # Kural 11: taç, korner ve kale vuruşundan ofsayt olmaz
		return
	var hedef: Vector3 = oyn.duran_yer(o, duran_oyuncu.takim if duran_oyuncu != null else 0)
	if o.mevki == "K": hedef = Vector3(-hy(o.takim) * (SAHA_X - 1.0), 0, 0)
	hedef = _duran_hedef(o, hedef)
	var fark: Vector3 = hedef - o.position; fark.y = 0
	var kosar: bool = duran_tur == "korner" and fark.length() > 8.0   # kornerde ceza sahasına koşarak gelinir
	o.kos = kosar
	o.surus(dt, fark.normalized() * min(0.9 + fark.length() * 1.6, 7.6 if kosar else (7.0 if fark.length() > 10.0 else 6.0)) * o.hiz_kat if fark.length() > 0.35 else Vector3.ZERO, false, true)
	if fark.length() <= 0.5: o.bak(top.position, dt)

# ───────────────────────── KAMERA ─────────────────────────
func _kamera(dt: float):
	if _serbest_kam.size() == 7: kamera.position = Vector3(_serbest_kam[0], _serbest_kam[1], _serbest_kam[2]); kamera.look_at(Vector3(_serbest_kam[3], _serbest_kam[4], _serbest_kam[5])); kamera.fov = _serbest_kam[6]; return
	if _var_kamera(dt): return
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
	# YAYIN KAMERASI (saha.html _yayinKamerasiIc ve kare döngüsü birebir): kamera topun boyunu izler, eninin yarısı kadar kayar; topun
	# çevresinde ~50 m genişlik görünür. Seçilen açı (Yayın / Yakın / Arkadan / Kuşbakışı) santrada da aynıdır; açı maç içinde kendiliğinden değişmez.
	var otur: bool = _kam_otur or (has_meta("kam_ani") and int(get_meta("kam_ani")) > 0)   # maç / tekrar dönüşü: kamera süzülmeden yerinde başlar
	if has_meta("kam_ani"): set_meta("kam_ani", get_meta("kam_ani") - 1)
	var tp: Vector3 = top.position
	if ant_tur == "egitim" and kontrol != null and not EGT.is_empty() and EGT.get("hedef") != null: tp = (kontrol.position + EGT.hedef) * 0.5   # eğitimde hareket/koşu: oyuncu ve hedef halkası kadrajda
	elif top.sahip != null and not top.sahip.has_meta("elde_t"): tp = top.sahip.position   # süren oyuncu izlenir: dokunuş salınımı görüntüyü titretmez
	tp = Vector3(clampf(tp.x, -SAHA_X - 2.0, SAHA_X + 2.0), minf(tp.y, 6.0), clampf(tp.z, -SAHA_Z - 1.5, SAHA_Z + 1.5))   # kamera sahanın dışına giden topun peşinden gitmez
	if _kam_korner(): tp = tp.lerp(Vector3(signf(tp.x) * (SAHA_X - 11.0), 0, 0), 0.45)   # korner: kadraj top ile ceza sahasının arasına
	if otur or _duran_bekliyor() or absf(tp.x - _kam_top.x) > 14.0 or absf(tp.z - _kam_top.z) > 14.0: _kam_top = tp
	else: _kam_top = _kam_top.lerp(tp, 1.0 - exp(-dt * 9.0))
	_kam_on = 0.0 if otur else _kam_on + (clampf(top.hiz.x * 0.2, -3.5, 3.5) - _kam_on) * minf(1.0, dt * 0.8)
	var ek := kamera.unproject_position(tp) / Vector2(get_viewport().get_visible_rect().size) * 2.0 - Vector2.ONE
	if kamera.is_position_behind(tp) or absf(ek.x) > 0.82 or absf(ek.y) > 0.82: _kam_acil = true
	elif absf(ek.x) < 0.7 and absf(ek.y) < 0.7: _kam_acil = false
	_kam_bakz = _kam_top.z if otur else _kam_bakz + (_kam_top.z - _kam_bakz) * minf(1.0, dt * (6.0 if _kam_acil else 2.0))
	var cx := clampf(_kam_top.x + _kam_on, -SAHA_X + 10.0, SAHA_X - 10.0); var bz := clampf(tp.z, -SAHA_Z, SAHA_Z)
	var zc := minf(SAHA_Z + 17.0, bz * 0.5 + 36.0); var yk := 17.5 + maxf(0.0, bz * 0.5 + 36.0 - zc) * 0.18
	var vp := get_viewport().get_visible_rect().size; var asp: float = vp.x / maxf(1.0, vp.y)
	var fov := clampf(rad_to_deg(2.0 * atan(tan(atan(25.0 / Vector2(zc - bz, yk).length())) / asp)), 22.0, 70.0)
	var km := _kamera_modu(Vector3(cx, yk, zc), Vector3(cx, 0.6, _kam_bakz - clampf(_kam_bakz - 17.0, 0.0, 17.0) * 0.42), fov)   # top yakın çizgideyken bakış içeri kayar: altta tribün değil saha görünür
	var yer: Vector3 = km[0]; var bak: Vector3 = km[1]; fov = km[2]
	var kk: Array = _korner_kadraj(asp, yer) if _kam_korner() and _kam_ad() in ["yayin", "yakin"] else []
	if not kk.is_empty(): yer = kk[0]; bak = kk[1]; fov = kk[2]
	# Taç / korner: açı aynı kalır, bakış topu kullanacak oyuncu düğmelerin ve haritanın altında kalmayacak kadar ona döner
	var ek_h := Vector3.ZERO; var ek_y := Vector3.ZERO
	if _duran_bekliyor() and ant_tur == "" and duran_tur in ["korner", "tac"] and kk.is_empty():
		var bk: Vector3 = bak - Vector3(0, 0, 1.0) if duran_tur == "tac" and top.position.z > 0.0 and _kam_ad() == "yayin" else bak   # yakın çizgide taç: atıcı altta, saha üstte görünür
		var kd := _kadraj(yer, bk, fov, Vector3(tp.x if duran_tur == "tac" else clampf(top.position.x, -SAHA_X, SAHA_X), 0.4, clampf(top.position.z, -SAHA_Z, SAHA_Z)), asp); ek_h = kd[0] - bak; ek_y = kd[1] - yer
	_kam_ekb = ek_h if otur else _kam_ekb.lerp(ek_h, minf(1.0, dt * 3.5)); _kam_eky = ek_y if otur else _kam_eky.lerp(ek_y, minf(1.0, dt * 3.5))
	bak += _kam_ekb; yer += _kam_eky
	# DURAN TOP: penaltı, serbest vuruş ve kornerde kamera atıcının arkasına harmanlanır, vuruştan sonra seçilen açıya döner
	var dk := _duran_kamera()
	if dk.size() > 0: _kam_dson = dk
	_kam_dg += ((1.0 if dk.size() > 0 else 0.0) - _kam_dg) * minf(1.0, dt * (3.2 if dk.size() > 0 else 5.5))
	if otur: _kam_dg = 1.0 if dk.size() > 0 else 0.0
	if _kam_dg < 0.02: _kam_dg = 0.0
	elif _kam_dson.size() > 0: yer = yer.lerp(_kam_dson[0], _kam_dg); bak = bak.lerp(_kam_dson[1], _kam_dg); fov = lerpf(fov, _kam_dson[2], _kam_dg)
	if durum == "oyun": _duran_kam = max(0.0, _duran_kam - dt)
	yer = _tribun_ustu(yer)
	if otur: _kam_otur = false; kamera.position = yer; kamera.fov = fov
	else:
		kamera.position = _tribun_ustu(kamera.position.lerp(yer, minf(1.0, dt * ((9.0 if _kam_dg > 0.97 else 4.0) if _kam_dg > 0.0 else (5.0 if _kam_acil else 1.7)))))
		kamera.fov += (fov - kamera.fov) * minf(1.0, dt * (0.9 if _kam_ad() == "yayin" and _kam_dg == 0.0 else 9.0))
	if _kam_dg == 0.0 and _kam_ad() != "arkadan": bak.z = minf(bak.z, kamera.position.z - (kamera.position.y - bak.y) * (0.25 if _kam_ad() == "kus" else 0.55))   # hiçbir durumda dik aşağı / tribüne dönmez
	_kam_hedef = bak; kamera.look_at(bak)

var _kam_ekb := Vector3.ZERO
var _kam_eky := Vector3.ZERO
# p noktası düğmelerin ve haritanın dışındaki bölgeye (yatay ±0,42, alt 0,42) girene kadar kamera aynı yönde geri çekilir; yetmezse bakış hafifçe döner
# KORNER KADRAJI (29 Ara, AZAT: "vuruş yapılana kadar böyle kalıyor"): atıcıyı düğmelerden kaçırmak için kamera köşeye dönüyor, ekranı tribün
# dolduruyor, kale görünmüyordu. Artık atıcı, iki direk ve ceza sahası birlikte görünür; açının yönü aynı kalır. Köşe başına bir kez hesaplanır.
var _kk_on := {}
func _korner_kadraj(asp: float, yer0: Vector3) -> Array:
	var sx := signf(top.position.x); var sz := signf(top.position.z); var ad := "%s%d%d%.2f" % [_kam_ad(), sx, sz, asp]
	if _kk_on.has(ad): return _kk_on[ad]
	var at := Vector3(sx * 52.4, 0.9, sz * 33.9); var N := [Vector3(sx * SAHA_X, 2.4, -3.7), Vector3(sx * SAHA_X, 2.4, 3.7), Vector3(sx * SAHA_X, 0, -3.7), Vector3(sx * SAHA_X, 0, 3.7), Vector3(sx * 41.5, 0, 0), Vector3(sx * 47.0, 0.9, -sz * 9.0)]
	var iyi := []; var ep := 1e9
	for kx in [24.0, 32.0, 40.0]:
		for ky in ([18.0, 22.0, 26.0] if _kam_ad() == "yayin" else [12.0, 15.0]):
			var y := _tribun_ustu(Vector3(sx * kx, ky, (50.0 if _kam_ad() == "yayin" else 46.0) if sz > 0 else (30.0 if _kam_ad() == "yayin" else 20.0)))
			for bx in [30.0, 34.0, 38.0, 42.0, 46.0, 50.0]:
				for bz in [-18.0, -12.0, -6.0, 0.0, 6.0, 12.0, 18.0]:
					var b := Vector3(sx * bx, 0.6, bz); if b.z > y.z - 8.0: continue
					var T := Transform3D(Basis.IDENTITY, y).looking_at(b, Vector3.UP).affine_inverse()
					for f in [30.0, 35.0, 40.0, 45.0, 50.0, 56.0]:
						var p: float = f + 45.0 * absf((b - y).normalized().x); if p >= ep: continue
						var h := tan(deg_to_rad(f * 0.5)); var q := T * at; if q.z > -1.0: continue
						var u := Vector2(q.x / -q.z / (h * asp), q.y / -q.z / h)   # atıcı: çubuk, harita ve düğmelerin dışında
						if absf(u.x) > 0.88 or u.y > 0.72 or u.y < -0.86 or (u.y < -0.12 and (u.x < -0.5 or u.x > 0.47)) or (u.y < -0.3 and u.x > -0.24 and u.x < 0.29): continue
						var ok := true
						for n in N:
							var v := T * (n as Vector3); var w := Vector2(v.x / -v.z / (h * asp), v.y / -v.z / h)
							if v.z > -1.0 or absf(w.x) > 0.92 or w.y > 0.76 or w.y < -0.3 or (w.x > 0.47 and w.y < 0.2): ok = false; break
						if ok: ep = p; iyi = [y, b, f]
	_kk_on[ad] = iyi; return iyi
func _kadraj(yer: Vector3, bak: Vector3, fov: float, p: Vector3, asp: float) -> Array:
	var b := bak; var y := yer; var geri := Vector3(0, 0.45, 0)   # yalnız YÜKSELİR: geriye çekilince yakın tribünün içine giriyordu (28 Ara, taç)
	for i in 60:
		var t := Transform3D(Basis.IDENTITY, y).looking_at(b, Vector3.UP).affine_inverse() * p; var h := tan(deg_to_rad(fov * 0.5))
		if t.z < -0.5 and absf(t.x / -t.z / (h * asp)) <= 0.42 and -t.y / -t.z / h <= 0.42: break
		if i < 24: y += geri
		else: b = b.lerp(p, 0.04)
	return [b, y]
# Yakın tribün (z > 43) sıraları ve seyirciler: kamera hiçbir açıda aralarına giremez. Yükseklikler 5 stadyumun ölçümünden (--tribun-olc)
func _tribun_ustu(p: Vector3) -> Vector3:
	p.z = minf(p.z, 52.0)
	if p.z > 40.0: p.y = maxf(p.y, 5.0 + clampf(p.z - 42.0, 0.0, 10.0) * 0.75)
	return p
var _kam_otur := true        # bir sonraki karede kamera doğrudan yerine oturur
var _kam_top := Vector3.ZERO
var _kam_bakz := 0.0
var _kam_acil := false
var _kam_dg := 0.0           # duran top kamerasının ağırlığı
var _kam_dson := []
# DURAN TOP KAMERASI (29 Ara, AZAT: "Korner dahil duran top kullanırken kamera oyuncunun arkasındaki açıya geçer ve kullanıcı ekranı sağa sola
# kaydırabilmeli"). Yalnız topu KULLANICI kullanırken (çevrimiçi konukta da); rakibin duran topunda seçilen açı korunur. Vuruştan sonra seçilen açıya döner.
var _dk_aci := 0.0          # ekranı kaydırarak verilen dönüş (rad)
var _dk_anahtar := ""
var _konuk_duran := {}      # konuk: yöneten cihazdan gelen duran top {tip, takim}
const DK := {"korner": [9.0, 6.6, 50.0, 0.9], "tac": [7.5, 6.0, 54.0, 1.25], "kale": [10.0, 7.0, 50.0, 1.1], "serbest": [10.0, 6.2, 48.0, 1.3], "penalti": [12.5, 6.2, 42.0, 0.45]}   # geri, yükseklik, görüş, en çok dönüş
func _dk_tur() -> String:   # kullanıcının kullanacağı duran topun türü; yoksa ""
	if ag_rol == "konuk": return String(_konuk_duran.get("tip", "")) if int(_konuk_duran.get("takim", 0)) == 1 and DK.has(String(_konuk_duran.get("tip", ""))) else ""
	if durum != "duran" or duran_oyuncu == null or not DK.has(duran_tur): return ""
	if duran_tur == "penalti" or ant_tur != "": return duran_tur if duran_tur in ["korner", "penalti", "serbest"] else ""   # penaltıda rakip atarken de (kaleci sensin)
	return duran_tur if duran_oyuncu.takim == 1 and not demo and not has_meta("oto") else ""
func _dk_yon(tur: String) -> Vector3:   # kaydırmadan önceki bakış yönü
	var tp := Vector3(top.position.x, 0, top.position.z); var h: float = hy(-1 if ag_rol == "konuk" else (duran_oyuncu.takim if duran_oyuncu != null else 1)); var hd := Vector3(h * SAHA_X, 0, 0)
	match tur:
		"korner": hd = Vector3(signf(tp.x) * (SAHA_X - 7.0), 0, 0)
		"tac": hd = Vector3(tp.x + h * 9.0, 0, 0)
		"kale": hd = Vector3(0, 0, 0)
	var u := hd - tp; return u.normalized() if u.length() > 0.5 else Vector3(h, 0, 0)
func _dk_bak() -> Vector3:   # kaydırılmışsa kameranın baktığı yön (çubuğa dokunulmadan pas oraya gider)
	var t := _dk_tur(); return _dk_yon(t).rotated(Vector3.UP, _dk_aci) if t != "" and t != "penalti" and absf(_dk_aci) > 0.03 else Vector3.ZERO
func _duran_kamera() -> Array:
	var t := _dk_tur(); hud.kaydir_acik = t != "" and hud.is_visible_in_tree()
	if t == "": _dk_anahtar = ""; _dk_aci = 0.0; hud.kaydir = 0.0; return []
	var tp := Vector3(top.position.x, 0, top.position.z); var ky := "%s%d%d" % [t, roundi(tp.x), roundi(tp.z)]
	if ky != _dk_anahtar: _dk_anahtar = ky; _dk_aci = 0.0; hud.kaydir = 0.0
	var D: Array = DK[t]; _dk_aci = clampf(_dk_aci - hud.kaydir * 2.2, -D[3], D[3]); hud.kaydir = 0.0
	var u := _dk_yon(t).rotated(Vector3.UP, _dk_aci); var k: Vector3 = tp - u * float(D[0])
	var y: Vector3 = Vector3(clampf(k.x, -SAHA_X - 7.0, SAHA_X + 7.0), D[1], clampf(k.z, -SAHA_Z - 7.0, SAHA_Z + 7.0))
	return [y, tp + u * 7.5, D[2]]   # atıcı haritanın üstünde kalsın, ekranı tribün değil saha doldursun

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
			if duran_oyuncu != null: print("SENARYO penalti tur=%s vurucu=%s olay=%s" % [duran_tur, duran_oyuncu.no, olaylar])
		"avantaj", "vid_avantaj":   # 31 Ara: faule rağmen atak sürer, hakem avantaj verir
			durum = "oyun"; var d := hy(1)
			for q in dep: if q.mevki != "K": q.position = Vector3(d * 33.0, 0, -20.0 + q.no * 3.5)   # savunma hattı önde: ofsayt yok, topa uzak
			ev[8].position = Vector3(d * 6.0, 0, -4.0); ev[8].rotation.y = atan2(d, 0.0); ev[8].hiz = Vector3(d * 6.0, 0, 0)
			ev[9].position = Vector3(d * 14.0, 0, -2.0); dep[4].position = Vector3(d * 5.2, 0, -4.4)
			if hakem: hakem.position = Vector3(d * -2.0, 0, 6.0)
			top.sahip = ev[8]; top.position = ev[8].position + Vector3(d * 0.5, Top.R - ev[8].position.y, 0); top.son_dokunan = ev[8]
			set_meta("var_kacmaz", true); dep[4].tek("h_ayakta_mudahale" if dep[4].ap and dep[4].ap.has_animation("h_ayakta_mudahale") else "Kayma", 0.6)
			await get_tree().create_timer(0.35).timeout
			_faul(ev[8], dep[4], true); remove_meta("var_kacmaz")
			print("SENARYO avantaj avt=%s durum=%s" % [not AVT.is_empty(), durum])
		"serbest":   # kaleye ~25 m, sert olmayan faul → baraj
			durum = "oyun"; ev[8].position = Vector3(28.0, 0, -6.0); dep[4].position = Vector3(27.0, 0, -6.5)
			top.sahip = ev[8]; top.position = Vector3(28.5, Top.R, -6.0); top.son_dokunan = ev[8]
			set_meta("avantaj_yok", true); _faul(ev[8], dep[4], false); remove_meta("avantaj_yok")
			print("SENARYO serbest tur=%s baraj=%d olay=%s" % [duran_tur, get_meta("baraj", []).size(), olaylar])
		"ofsayt":    # ev[9] son ikinci savunmacının 4 m önünde; orta saha ona pas verir
			durum = "oyun"
			if OS.get_cmdline_user_args().has("--ofs-tekrar"): top.sahip = ev[6]; await get_tree().create_timer(1.8).timeout; durum = "oyun"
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
			print("SENARYO degisim istek=", degisim_iste(ev[8], deg_uygun_yedek(ev[8])), " sira=", deg_kuyruk.size(), " ad=", ev[8].ad)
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
	veri.sahiplik_oku()   # takım sahipleri ve maç kazancı tutarları (her girişte)
	var ev_t: Dictionary = takimlar[0]; var dep_t: Dictionary = takimlar[1]
	for a in OS.get_cmdline_user_args():
		for t in takimlar:
			if a == "--ev=" + t.id: ev_t = t
			if a == "--dep=" + t.id: dep_t = t
	_takimlari_kur(ev_t, dep_t)
	hud.veri_metni = "%s · %s" % [lig_adi, {"hazir": "test veritabanı", "ornek": "örnek veri (yerel)"}.get(veri.durum, veri.durum)]
	for a in OS.get_cmdline_user_args():   # ağ testi: odayı kendiliğinden kur / gir
		if a == "--mv-test":   # lig sonucu kayıtları: kartlar, sakatlık, hızlı mesaj, duraklatma, konuk değişikliği
			get_tree().create_timer(16.0).timeout.connect(func():
				if ag_rol == "host": _olay("yellow", ev[5]); _olay("yellow", dep[3]); _olay("red", dep[4]); mv.sakat[String(ev[7].ad)] = 1; ag_ek.gonder(0)
				else: ag_ek.gonder(5); if yedekler[-1].size() > 0: konuk_degisim(dep[8], yedekler[-1][0]))
			get_tree().create_timer(19.0).timeout.connect(func(): if ag_rol == "host": _duraklat())
			get_tree().create_timer(23.0).timeout.connect(func(): print("AG sure duraklıyken %.1f" % sure); if ag_rol == "host": _devam(); await get_tree().create_timer(6.0).timeout; _sut(ev[9], 0.6, Vector3.RIGHT); _olay("goal", ev[9]); skor[0] += 1; await get_tree().create_timer(6.0).timeout; devre = 2; sure = 2.0 * HALF - 2.0; durum = "oyun")
		if a == "--ag-ekran-test":   # hızlı mesaj ve "rakip duraklattı" ekranı (yalnız görünüm)
			get_tree().create_timer(4.0).timeout.connect(func(): ag_ek.kod = "x"; ag_ek.ben = "host"; ag_ek._ciz(); ag_ek.balon(0, false); ag_ek.balon(5, true); ag_ek.menu(); await get_tree().create_timer(1.5).timeout; ag_ek.menu(); ag_ek.d = {"konuk": {"aktif": true, "ad": "Fehim"}}; ag_ek._uygula())
		if a == "--son-test":   # maç sonu ekranı: gol, kart, ardından bitiş
			get_tree().create_timer(9.0).timeout.connect(func(): _olay("yellow", dep[4]); skor[0] += 1; _klip_ekle(1, "Ateş"); _olay("goal", ev[9], {"player2": String(ev[6].ad)}); await get_tree().create_timer(5.5).timeout; devre = 2; sure = 2.0 * HALF - 2.0; durum = "oyun")
		if a == "--kart-test": get_tree().create_timer(3.0).timeout.connect(func(): skor = [2, 1]; _olay("goal", ev[9]); _olay("pen_goal", ev[8]); _olay("goal", dep[9]); var g: Image = await preload("res://scripts/sonuc_kart.gd").uret(self, sonuc_verisi()); g.save_png("/tmp/sonuc_kart.png"); print("SONUC ", sonuc_verisi()))
		if a == "--bakim-test": bakim_ek.girdi = true
		if a == "--ag-ofs-test": get_tree().create_timer(9.0).timeout.connect(func(): if ag_rol == "host": durum = "oyun"; _senaryo("ofsayt"))
		if a == "--ag-gol-test":   # iki cihaz: değişiklik, kart, gol → konukta bant / ses / kart
			get_tree().create_timer(13.0).timeout.connect(func():
				if ag_rol != "host": return
				_hakem_kart(Color("#f0c14b"), ev[8]); deg_kuyruk.clear(); degisim_iste(ev[8], deg_uygun_yedek(ev[8]))
				await get_tree().create_timer(4.0).timeout
				durum = "oyun"; var g = ev[9]; g.position = Vector3(hy(1) * 44.0, 0, 2.0); g.rotation.y = atan2(hy(1), 0.0); for q in dep: if q.mevki == "K": q.position = Vector3(hy(1) * 51.0, 0, -14.0)
				top.sahip = g; top.position = g.position + Vector3(hy(1), 0.1, 0); _sut(g, 0.7, Vector3(hy(1), 0, 0)))
		if a == "--ag-foto":
			var ft := Timer.new(); ft.wait_time = 1.5; ft.autostart = true; add_child(ft); ft.timeout.connect(func(): if ag_rol != "": get_viewport().get_texture().get_image().save_jpg("/tmp/agf_%03d.jpg" % (Time.get_ticks_msec() / 1000)))
		if a == "--ag-son": get_tree().create_timer(14.0).timeout.connect(func(): devre = 2; sure = 2.0 * HALF - 3.0; durum = "oyun")
		if a.begins_with("--oda-bekle="):   # yalnız oda kur, menüde bekle (ekran görüntüsü)
			await oda_olustur(a.substr(12)); menu._ac("arkadas")
		if a == "--geri-don": set_meta("ag_test", true); await get_tree().create_timer(1.5).timeout; await _geri_don_kontrol()
		if a.begins_with("--oda-kur="):
			set_meta("ag_test", true); set_meta("oto_baslat", true)
			var k: String = await oda_olustur(a.substr(10))
			print("AG oda kuruldu %s" % k)
		if a.begins_with("--lig-gir="):   # lig maçı lobisi (iki cihaz testi); --lig-bekle: girdikten sonra lig sayfasında kal (ekran görüntüsü)
			if not OS.get_cmdline_user_args().has("--lig-bekle"): set_meta("ag_test", true)
			if OS.get_cmdline_user_args().has("--lig-gec"): set_meta("ag_girdi_test", true); await get_tree().create_timer(2.5).timeout
			await veri.fikstur_tazele()
			var hl: String = await lig_lobi_gir(a.substr(10))
			print("AG lig lobi %s hata='%s' sahip=%s" % [a.substr(10), hl, oda_sahibim])
			menu._ac("lig")
		if a.begins_with("--oda-gir="):
			set_meta("ag_test", true); set_meta("ag_girdi_test", true)
			await get_tree().create_timer(2.0).timeout
			var h: String = await oda_gir(a.substr(10))
			print("AG odaya girildi %s %s" % [a.substr(10), h])

func _klip_test():
	set_meta("klip_seyrek", true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--klip-ses="):   # yerel ses sunucusu: kayıt listesi + ogg kopyalar
			ses.kayit_liste = JSON.parse_string(FileAccess.get_file_as_string(a.substr(11))).klipler
			for k in ses.kayit_liste: ses.ogg[("kayit/" + String(k.d)).sha1_text().substr(0, 20)] = {"u": "http://127.0.0.1:8899/" + String(k.d).get_basename() + ".ogg"}
	set_meta("klip_ses_dok", true); await get_tree().create_timer(5.5).timeout; _s("sut", ev[9]); await get_tree().create_timer(1.5).timeout; _s("gol", ev[9], {"fark": 1}); skor[0] += 1; hud_tabela(); _klip_ekle(1, "Azat Aslan"); _olay("goal", ev[9]); var gt := Time.get_ticks_msec(); await get_tree().create_timer(6.0).timeout; mv.bekleyen = []; mv._ozet_al("gol", "Ateş", 1, gt)   # ağır çizimde gerçek zaman kayar: kayıt elle alınır
	var ad: String = await klip().kaydet(klipler[-1], func(_x): pass); print("KLIPTEST ", ad); await _medya_test(ad); get_tree().quit()
func _medya_test(ad: String):   # kaydedilen klip geri çözülür: çözücü ve kodlayıcı birlikte sınanır
	for d in [OS.get_system_dir(OS.SYSTEM_DIR_MOVIES), OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), OS.get_user_data_dir()]:
		if FileAccess.file_exists(d.path_join(ad)):
			var v: Dictionary = hizmet.medya._coz(d.path_join(ad)); print("COZ kare=", v.get("kare", []).size(), " bayt=", v.kare[0].size() if v.has("kare") else 0, " yol=", d.path_join(ad))
			if v.has("kare"): var f := FileAccess.open("user://coz.jpg", FileAccess.WRITE); f.store_buffer(v.kare[v.kare.size() / 2]); f.close()
			print("PAYLASTEST ", preload("res://scripts/paylas.gd").dosya(d.path_join(ad), "video/mp4", "SAHA deneme")); await get_tree().create_timer(30.0).timeout
			print("COZTEST")
			return

var _ozel   # scripts/ozel.gd: yöneticinin özel oyuncu görünümü
func ozel_uygula():
	if _ozel == null: _ozel = preload("res://scripts/ozel.gd").new(); add_child(_ozel); _ozel.kur(self)
	for q in oyuncular:   # görünüm oyuncunun kimliğine bağlıdır: aynı futbolcu her maçta aynı yüzle oynar
		var h = veri.havuz.get(q.havuz_id) if q.havuz_id != "" else null
		var oz: bool = h is Dictionary and h.get("gorunum") is Dictionary and not h.gorunum.is_empty() and String(ayarlar.al("kalite", "orta")) != "dusuk"
		if not oz and q.has_meta("ozel"): _ozel._geri(q)
		q.model_sec(-1 if oz else (Oyuncu.tip_sec(q.havuz_id if q.havuz_id != "" else (q.ad if q.ad != "" else "%d_%d" % [q.takim, q.no]), q.mevki == "K")))
		q.forma_tazele()
	_ozel.uygula(oyuncular)

func _ozel_test():   # görünüm testi: dört oyuncu yan yana, yakın kamera
	var G := [{}, {"saçStil": "afro", "sac": "#0f0c0b", "ten": "#7f5337", "sakal": "keci", "boy": 192, "chest": 0.7, "shoulder": 0.6, "armU": 0.7}, {"saçStil": "mohawk", "sac": "#d9bf8a", "ten": "#f0cfb4", "sakal": "kirli", "jawW": 0.7, "goz": "#3a6f93", "boy": 176}, {"saçStil": "uzun", "sac": "#8c3a1c", "ten": "#e2b692", "sakal": "top", "beardL": 1.5, "boy": 184, "waist": -0.5}, {"saçStil": "kazima", "ten": "#553524", "sakal": "yok", "belly": 0.8, "waist": 0.7, "boy": 170, "legL": -0.4, "krampon": "#2fae7a"}]
	for i in 5: veri.havuz["oz%d" % i] = {"ad": "Test", "mevki": "OOS", "guc": 70, "gorunum": G[i]}; ev[i + 4].havuz_id = "oz%d" % i
	ozel_uygula(); hud.visible = false; durum = "bitti"; set_physics_process(false)
	for q in oyuncular: q.visible = q in ev.slice(4, 9)
	for i in 5: var o = ev[i + 4]; o.position = Vector3(i * 0.95 - 1.9, 0, 0); o.rotation.y = 0.15; o.oynat("Atak_Bekleme")
	top.position = Vector3(0, 0.11, -3)
	var yk := OS.get_cmdline_user_args().has("--ozel-yakin")
	var tk := get_tree().create_timer(9999.0)
	while tk.time_left > 0.0: kamera.position = Vector3(0, 1.72, 2.6) if yk else Vector3(0, 1.3, 5.2); kamera.fov = 26.0 if yk else 30.0; kamera.look_at(Vector3(0, 1.66 if yk else 0.95, 0)); await get_tree().process_frame

func _takimlari_kur(ev_t: Dictionary, dep_t: Dictionary):
	set_meta("diz_a", String(ev_t.get("dizilis_kendi", ev_t.get("dizilis", "4-4-2")))); set_meta("diz_b", String(ayarlar.al("dizB", "")) if String(ayarlar.al("dizB", "")) != "" and ag_rol == "" else String(dep_t.get("dizilis", "4-4-2")))
	ev_ad = _kisa(ev_t.ad); dep_ad = _kisa(dep_t.ad)
	ev_tam = String(ev_t.ad); dep_tam = String(dep_t.ad)
	_dizilis_uygula(ev, String(ev_t.get("dizilis_kendi", ev_t.get("dizilis", "4-4-2"))))
	var diz_b: String = ayarlar.al("dizB", "") if ag_rol == "" else ""   # gerçek rakibin dizilişi kendi seçimidir
	_dizilis_uygula(dep, diz_b if diz_b != "" else String(dep_t.get("dizilis", "4-4-2")))
	# deplasman forması: iç saha rengi ev sahibine çok yakınsa deplasman forması giyilir
	var dep_renk: Color = dep_t.ic; var dep_sort: Color = dep_t.sort; var dep_2: Color = dep_t.get("ic2", Color.WHITE); var dep_d: String = dep_t.get("ic_desen", "duz")
	if _renk_farki(dep_t.ic, ev_t.ic) < 0.35: dep_renk = dep_t.dep; dep_sort = dep_t.sort_dep; dep_2 = dep_t.get("dep2", Color.BLACK); dep_d = dep_t.get("dep_desen", "duz")
	var fb: String = ayarlar.al("formaBen", ""); var fr: String = ayarlar.al("formaRakip", "")   # yalnız bu cihazda (saha.html formaBen/formaRakip)
	if fr == "ev": dep_renk = dep_t.ic; dep_sort = dep_t.sort; dep_2 = dep_t.get("ic2", Color.WHITE); dep_d = dep_t.get("ic_desen", "duz")
	elif fr == "dep" and dep_t.get("dep") != null: dep_renk = dep_t.dep; dep_sort = dep_t.sort_dep; dep_2 = dep_t.get("dep2", Color.BLACK); dep_d = dep_t.get("dep_desen", "duz")
	if fb == "dep" and ev_t.get("dep") != null: _boya(1, ev_t.dep, ev_t.sort_dep, ev_t.get("dep2", Color.BLACK), ev_t.get("dep_desen", "duz"))
	else: _boya(1, ev_t.ic, ev_t.sort, ev_t.get("ic2", Color.WHITE), ev_t.get("ic_desen", "duz"))
	_boya(-1, dep_renk, dep_sort, dep_2, dep_d)
	hud_tabela()
	for o in oyuncular: o.ad = ""; o.forma_no = ""; o.havuz_id = ""
	_isimler(ev, ev_t.oyuncular); _isimler(dep, dep_t.oyuncular)
	set_meta("ev_diz", String(ev_t.get("dizilis_kendi", "")))
	set_meta("ev_tid", String(ev_t.get("id", ""))); set_meta("dep_tid", String(dep_t.get("id", "")))   # mevki uyumu yalnız kendi kadrosu olan kullanıcıda (saha.html: benimKayit)
	_nitelik_ata()
	for t in [1, -1]:   # kulübe: ilk 11 dışındakiler (saha.html yedekler, en çok 7)
		var l: Array = (ev_t if t == 1 else dep_t).oyuncular
		var sahadaki := (ev if t == 1 else dep).map(func(o): return o.ad)
		yedekler[t] = l.filter(func(p): return not p.get("ilk11", false) and not sahadaki.has(p.ad)).slice(0, 7)
	ozel_uygula()

func _renk_farki(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()

const DESEN_KOD := {"duz": 0, "dikey": 1, "yatay": 2, "yarim": 3, "bant": 4, "capraz": 5}
var _boya_renk := {1: [Color.RED, Color.WHITE], -1: [Color.BLUE, Color.WHITE]}   # canlı yazım: gerçek forma renkleri (homeJer/awayJer, tabela.kit)
func _boya(t: int, forma: Color, sort: Color, forma2 := Color.WHITE, desen := "duz"):
	var m: Dictionary = _mat[t]
	_boya_renk[t] = [forma, sort]
	if m.has("Forma"):
		m["Forma"].set_shader_parameter("renk_a", forma); m["Forma"].set_shader_parameter("renk_b", forma2)
		m["Forma"].set_shader_parameter("desen", DESEN_KOD.get(desen, 0))
	if m.has("Tozluk"): m["Tozluk"].albedo_color = forma
	if m.has("Sort"): m["Sort"].albedo_color = sort
	for o in (ev if t == 1 else dep): o.forma_tazele()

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
	# giriş ekranı, kullanıcı kaydı okunup menü çizilene dek üstte kalır (önce kapatılınca arkadaki saha bir an görünüyordu)
	var gk = giris_katman.get_child(0); gk._mesgul = true; gk.ipucu.text = "Kadro yükleniyor…"
	await veri.kayit_oku()
	_menu_goster()
	await get_tree().process_frame; await get_tree().process_frame
	giris_katman.queue_free(); giris_katman = null
	if veri.ad != "": hud.goster("Hoş geldin " + String(veri.ad).split(" ")[0], 1.6)
	hizmet.basla(); arkadas.basla()
	_geri_don_kontrol()
	if not ayarlar.al("rehberGor", false) and menu:   # ilk girişte rehber bir kez (saha.html rehberIlkGiris)
		await get_tree().create_timer(2.5).timeout
		if menu and menu_katman.visible and not oyun_acik: menu.rehber_ac(); await menu.rehber_kapandi
	# kontrol eğitimi ilk girişte bir kez önerilir (saha.html egitimOner)
	if not ayarlar.al("egitimGoruldu", false) and menu:
		ayarlar.yaz("egitimGoruldu", true)
		await get_tree().create_timer(1.2).timeout
		if menu and await menu._onay("Kontrol eğitimi", [], "Kontrolleri birkaç dakikada, oynayarak öğrenmek ister misin? (Sonra Antrenman > Kontrol eğitimi'nden de açabilirsin.)", "Başla"):
			_mac_baslat("ant:egitim")

# ───────────────────────── MENÜ (adım 6) ─────────────────────────
func _menu_goster():
	if _maca_don: _maca_don.visible = false
	oyun_acik = false
	hud.visible = false
	if ses:
		ses._kapali = false; ses.mac_ortami(false)
		if not ses._yuklendi: ses.veri_yukle(); veri.gelisim_ayar_oku()
		else: ses.muzik_denetle()
	if menu_katman == null:
		menu_katman = CanvasLayer.new(); menu_katman.layer = 8; add_child(menu_katman)
		menu = Menu.new(); menu_katman.add_child(menu); menu.kur(veri, ayarlar); menu._main = self
		menu.mac_baslat.connect(_mac_baslat)
		if not has_meta("ekonomi_dongu"):   # yeniden girişte ikinci zamanlayıcı kurulmasın
			set_meta("ekonomi_dongu", true); var dongu := Timer.new(); dongu.wait_time = 5.0; dongu.autostart = true; add_child(dongu)
			dongu.timeout.connect(_ekonomi_dongu)
		menu.cikis_istendi.connect(_cikis); menu.kapat_istendi.connect(kapat)
		veri.hazir.connect(func(_t, _l): if menu: menu.tazele())
	else:
		menu_katman.visible = true; menu.tazele()

func _mac_baslat(tur: String):
	_kam_mac = ""
	var ant := ""; var rm := {}
	if tur.begins_with("rm:"): rm = JSON.parse_string(tur.substr(3)); tur = "rastgele"
	remove_meta("hizli_mac")
	for a in OS.get_cmdline_user_args(): if a.begins_with("--hemen-mac="): set_meta("hizli_mac", true)
	if tur.begins_with("ant:"): ant = tur.substr(4); tur = "rastgele"
	ant_tur = ""
	var takimlar: Array = veri.takimlar
	var ev_t: Dictionary = veri.benim_takim()
	if ev_t.is_empty() and takimlar.size() > 0: ev_t = takimlar[0]
	var dep_t: Dictionary = {}
	if tur == "rastgele":
		var digerleri := takimlar.filter(func(t): return t.id != ev_t.get("id", ""))
		if digerleri.size() > 0: dep_t = digerleri[randi() % digerleri.size()]
		for x in digerleri: if String(x.id) == String(rm.get("rakip", "")): dep_t = x
	if String(rm.get("hava", "")) != "": ayarlar.yaz("hava", rm.hava)
	if dep_t.is_empty():   # serbest maç ya da lig yok: antrenman takımı
		var ad_l := []
		for i in 11: ad_l.append({"ad": "Antrenman %d" % (i + 1), "no": str(i + 1), "mevki": ["KL", "STP", "STP", "STP", "STP", "OOS", "OOS", "OOS", "OOS", "SF", "SF"][i], "ilk11": true})
		dep_t = {"id": "_antrenman", "ad": "Antrenman", "ic": Color(0.55, 0.58, 0.62), "dep": Color(0.95, 0.95, 0.95), "sort": Color(0.2, 0.2, 0.22), "sort_dep": Color(0.2, 0.2, 0.22), "oyuncular": ad_l}
	if not ev_t.is_empty():
		ev_t = ev_t.duplicate(); ev_t["oyuncular"] = veri.benim_kadrom() if veri.benim_kadrom().size() > 0 else ev_t.oyuncular
		if veri.kendi_kadro_var(): ev_t["dizilis_kendi"] = veri.dizilis()
		set_meta("kur_ant", ant)
		_takimlari_kur(ev_t, dep_t)
	var tema := String(rm.get("stat", "notr"))
	for a in OS.get_cmdline_user_args(): if a.begins_with("--stat="): tema = a.substr(7)
	_stat_uygula(tema)
	_hava_mac = ""; _hava_uygula()
	menu_katman.visible = false
	hud.visible = true
	sure_ayarla(veri.mod_suresi("rastgele" if tur == "rastgele" else "hizli"))
	_mac_sifirla()
	ant_tur = ""
	if ant == "" and tur == "rastgele" and (not has_meta("hizli_mac") or OS.get_cmdline_user_args().has("--oncesi")):
		_baslama_yer(); _oncesi_ac(_oncesi_bilgi("Rastgele maç", int(veri.mod_suresi("rastgele"))), _mac_gir.bind(tur, ant, ev_t), _menu_goster)
		return
	_mac_gir(tur, ant, ev_t)

func _baslama_yer():   # maç öncesi ekranında arkada santra dizilişi
	_atici = null; VK = {}; var d := durum; _baslama_vurusu(-1, false); durum = d

func _mac_gir(tur: String, ant: String, ev_t: Dictionary):
	hud.duraklat_simge = true
	zor_kat = float(ayarlar.al("zor", 1.0)) * (dinamik_kat() if ant == "" else 1.0)
	set_meta("mac_tur", tur)
	if tur == "serbest" and ant == "":
		for o in dep: if o.mevki != "K": o.dis = true; o.visible = false; o.position = Vector3(0, 0, -60)
	_moral_sifirla(ant)
	_nit_guncelle()
	ses.ev_slug = Ses.slug(String(ev_t.get("ad", "")))
	ses.mac_ortami(true); ses.anlatim = ant == ""
	if ant == "": ses.mac_onu()
	var tr: bool = ant == "" and tur == "rastgele" and _toren_uygun()
	_baslama_vurusu(-1, not tr)
	oyun_acik = true
	if tr:
		_toren().basla("giris", func(): durum = "baslama"; durum_sure = 1.2; ses.duduk(false); _s("basla")); return
	if ant == "egitim": _egt_basla()
	elif ant in HRK_TURLER: _hrk_basla(ant)
	elif ant != "": _ant_basla(ant)
	else: _macta_sonra(2.6, func(): _s("basla"))

func _cikis(unut := true):
	ses.kapan()   # giriş ekranında menü müziği sürmesin; girişten sonra menü yeniden başlatır
	hizmet._basladi = false
	if oyun_acik: _mactan_cik()
	elif ag_rol != "" or oda_kod != "": oda_cik()
	hizmet.durdur(); arkadas.durdur(); bakim_ek.girdi = false
	veri.cikis(unut)
	if menu_katman: menu_katman.queue_free(); menu_katman = null; menu = null
	giris_katman = CanvasLayer.new(); giris_katman.layer = 10; add_child(giris_katman)
	var g = Giris.new(); giris_katman.add_child(g); g.bakim_ek = bakim_ek; g.kur(veri)
	g.girildi.connect(_giristen_sonra)

var _kalite_kurulu := ""
var _duran_bos := 0.0
var _dnt = null   # scripts/denet.gd
func _ayar_uygula():
	if hud: hud.fps_goster = ayarlar.al("fps", true)
	if hud:
		hud.hassas = float(ayarlar.al("dokunmaHassas", 1.0)); hud.saydam = float(ayarlar.al("dokSaydam", 1.0)); hud.boyut = float(ayarlar.al("dokBoyut", 1.0))
		var dz = ayarlar.al("dokDuzen", {})
		if not hud.duzen_modu: hud.duzen = dz if dz is Dictionary else {}
		var kt = ayarlar.al("kolTus", {})
		var kh = ayarlar.al("kolHareket", {}); hud.kol_hrk = hud.KOL_HRK.duplicate(); if kh is Dictionary: hud.kol_hrk.merge(kh, true)
		var tk = ayarlar.al("tuslar", {}); hud.tuslar = tk if tk is Dictionary else {}
		hud.kol_harita = hud.KOL_VARSAYILAN.duplicate()
		if kt is Dictionary:
			for k in kt: if hud.kol_harita.has(k): hud.kol_harita[k] = int(kt[k])
	var q: String = ayarlar.al("kalite", "orta")
	var ul: bool = q == "ultra" and RenderingServer.get_current_rendering_method() == "forward_plus"; var qg: String = "yuksek" if q == "ultra" else q
	if gunes:
		gunes.shadow_enabled = true
		gunes.directional_shadow_max_distance = {"dusuk": 55.0, "orta": 95.0, "yuksek": 120.0}[qg]
		gunes.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == "dusuk" else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	RenderingServer.directional_shadow_atlas_set_size({"dusuk": 1024, "orta": 2048, "yuksek": 4096}[qg], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if ul else (RenderingServer.SHADOW_QUALITY_SOFT_LOW if q == "dusuk" else RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM))
	if stadyum: stadyum.kalite(q)
	if cim_mat: cim_mat.set_shader_parameter("ayrinti", 0.0 if q == "dusuk" else 1.0)
	if gorunum: gorunum.kalite(q); if _kalite_kurulu != q: _kalite_kurulu = q; gorunum.kad_kur()
	_hava_uygula()

# PERFORMANS (adım 13): maçta gerçek kare hızı ölçülür; 8 sn ortalaması 26'nın altındaysa grafik kalitesi bir basamak iner (saha.html
# zayıf cihaz kipi). Maç sonunda ölçüm teşhis kaydına gider (diagnostics/logs, saha_perf). "Otomatik kalite" ayarıyla kapatılır.
var _perf := {"n": 0, "t": 0.0, "son": 0, "uzun": 0, "topn": 0, "topt": 0.0, "en": 999.0, "indi": 0}
func _perf_adim(_dt: float):
	var simdi := Time.get_ticks_usec(); var g: float = (simdi - int(_perf.son)) / 1000000.0; _perf.son = simdi
	if g <= 0.0 or g > 1.0 or not hud.visible: return   # duraklama / arka plan
	_perf.n = Engine.get_frames_drawn()
	if _perf.get("f0", 0) == 0: _perf["f0"] = _perf.n
	_perf.t += g
	if g > 0.1: _perf.uzun += 1
	if _perf.t < 8.0: return
	var fps: float = (_perf.n - _perf.f0) / _perf.t; _perf.topn += _perf.n - _perf.f0; _perf.topt += _perf.t; _perf.en = minf(_perf.en, fps); _perf["f0"] = _perf.n; _perf.t = 0.0
	if fps < 26.0 and fps > 1.0 and gorunum.kad >= gorunum.KAD[ayarlar.al("kalite", "orta")].size() - 1 and OS.has_feature("mobile") and ayarlar.al("otoKalite", true):
		var q: String = ayarlar.al("kalite", "orta")
		if q != "dusuk": ayarlar.yaz("kalite", "yuksek" if q == "ultra" else ("orta" if q == "yuksek" else "dusuk")); gorunum.isleyici_yaz(ayarlar.al("kalite")); _perf.indi += 1; hud.goster("Akıcılık için grafik kalitesi düşürüldü", 1.8, true)

func _perf_yaz():
	if _perf.topt < 20.0 or not OS.has_feature("mobile"): return
	ayarlar.yaz("sonFps", int(_perf.topn / _perf.topt))
	hizmet.kayit("saha_perf", "kasma" if _perf.topn / _perf.topt < 26.0 else "bilgi", "macPerformans: %d FPS (en düşük %d)" % [int(_perf.topn / _perf.topt), int(_perf.en)], {"fps": snappedf(_perf.topn / _perf.topt, 0.1), "enDusuk": snappedf(_perf.en, 0.1), "uzunKare": _perf.uzun, "sure": int(_perf.topt),
		"kalite": ayarlar.al("kalite", "orta"), "basamak": gorunum.kad, "indi": _perf.indi, "gpu": RenderingServer.get_video_adapter_name(), "ekran": str(DisplayServer.screen_get_size()), "bellekMB": int(OS.get_static_memory_usage() / 1048576)})
	_perf = {"n": 0, "t": 0.0, "son": 0, "uzun": 0, "topn": 0, "topt": 0.0, "en": 999.0, "indi": 0}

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
		if menu and not menu.has_meta("onay_acik"): menu.tazele_sessiz()
	var n: int = await veri.satislari_tamamla()
	if n > 0 and menu: menu.tazele_arka(); _bildir("Satış tamamlandı: SL hesabına geçti")
	var b: Array = await veri.artirma_denetle()
	for m in b: _bildir(m)
	if b.size() > 0: await veri.tazele_ekonomi(); if menu: menu.tazele_arka()
	_ekonomi_suruyor = false

# Menü üstünde kısa bildirim (saha.html sahaBildir)
var _bild := []            # sıradaki bildirimler: üst üste binmez, sırayla gösterilir (maçta da görünür)
var _bild_kat: CanvasLayer
func _bildir(m: String):
	if _bild.has(m) or _bild.size() > 6: return
	_bild.append(m)
	if _bild.size() == 1: _bildir_goster()
func _bildir_goster():
	if _bild_kat == null: _bild_kat = CanvasLayer.new(); _bild_kat.layer = 92; _bild_kat.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_bild_kat)
	var p := PanelContainer.new(); p.theme = SahaTema.yazi_temasi(); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", SahaTema.kutu(Color("#9be15d"), 14, Color(0, 0, 0, 0), 18, 9))
	var l := SahaTema.yazi(_bild[0], 17, Color("#06140b"), SahaTema.Y7); p.add_child(l); var g := get_viewport().get_visible_rect().size.x * 0.8
	if SahaTema.Y7.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x > g: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = g; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.offset_top = 70; p.grow_horizontal = Control.GROW_DIRECTION_BOTH; _bild_kat.add_child(p)
	await get_tree().create_timer(clampf(2.0 + _bild[0].length() * 0.03, 2.4, 5.2)).timeout
	p.queue_free(); _bild.pop_front()
	if not _bild.is_empty(): _bildir_goster()

# ═════════════════════════ MAÇ KURALLARI (adım 8) ═════════════════════════
# saha.html'den birebir: uzatmaVer / devreArasi / bitir (saat, uzatma), faul / kartVer / _kirmiziUygula / dogsoMu (Kural 12),
# kayarak müdahale teması (_kaymaAdim), aiKaymaDene, ofsaytHesapla / ofsaytCal (Kural 11), duran top (serbest, penaltı),
# oyuncu değişikliği (5 hak, ilk ölü topta), olayEkle (Puan Tablosu şeması), istatistik. VAR ayrı adımda (8b).
var HALF := 180.0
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
var _sut_no := 0                  # her şut/kafa/penaltıda artar (kaleci kaçış zarı şut başına bir kez)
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

# Maç süresi (dk, iki yarı toplamı): yönetici ayarı (saha.html sahaModSuresiDk); futbol saati 90 dakikaya ölçeklenir
func sure_ayarla(dk: float):
	for a in OS.get_cmdline_user_args(): if a.begins_with("--sure-dk="): dk = float(a.substr(10))
	dk = clampf(dk, 1.0, 90.0); HALF = dk * 30.0; MAC_DAKIKA_SN = HALF / 45.0

func _mac_sifirla():
	_kam_otur = true
	_ofs_no += 1; if TEK.has("ofs"): TEK = {}; _ofs_cizgi_sil(); hud.var_kutu = "VAR"; hud.var_ekran = false; hud.tekrar_gizle = false; halka.visible = true
	if mv: mv.sifirla()
	en_kotu = {1: 0, -1: 0}; gec_gol = false
	_yon_ayarla(1)
	devre = 1; uzatma = 0.0; uzatma_verildi = false; durma = {1: 0.0, 2: 0.0}
	istat = {1: bos_istat(), -1: bos_istat()}; olaylar = [{"type": "match_start", "min": 1, "player": "", "player2": "", "team": "home"}]; faul_cd = 0.0; AVT = {}; avt_kart = []; _manken_temizle(); oyist = {}; PEN = {}; hud.pen_tablo = {}; _kayit = []; klipler = []; _ofs_anlar = []; _kacan = null; VAR = {}; TEK = {}; _konuk_tk = false; hud.tekrar_gizle = false; hud.var_ekran = false
	if _gecis != null: _gecis.iptal()
	if stadyum: stadyum.gol(false)
	toplayici.sifirla()
	if saglik: saglik.sifirla()
	if degs: degs.bitir()
	if _var_yayin != null: _var_yayin.kapat()
	_tekrar_dugme(false)
	hud.var_bant = ""
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null; _pen_bekle = 0.0; _son_d = null; _onceki_d = null; _son_sut_takim = 0
	deg_hak = {1: 5, -1: 5}; deg_kuyruk = []; cikanlar = {1: [], -1: []}; _kay_cd = {}
	for o in oyuncular:
		o.sari = 0; o.dis = false; o.visible = true
	_hava_deg_kur()
	skor = [0, 0]; sure = 0.0; _mac_bas_ms = Time.get_unix_time_from_system() * 1000.0; _kayit_yapildi = false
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
	if ant_tur != "" or _serbest(): return       # antrenmanda süre ve devre yok
	if not PEN.is_empty() and PEN.faz != "bitti": return   # penaltı atışlarında saat durur
	var durdu := durum == "duran" or durum == "gol" or durum == "var" or durum == "tekrar"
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

var _canli_ol := {}   # CANLI OLAY ŞERİDİ: Puan Tablosu'na giden son olay (tabela.ol)
func canli_olay(k: String, t: int, p := "", p2 := ""): _canli_ol = {"k": k, "t": t, "p": p.left(40), "p2": p2.left(40), "ts": Time.get_unix_time_from_system() * 1000.0}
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
	if p != null and tur in ["foul", "yellow", "red", "yellow2red", "offside", "corner", "pen_awarded", "goal", "pen_goal", "og", "post", "sub"]: canli_olay(tur, -p.takim if tur == "og" else p.takim, String(p.ad), String(o.player2))
	olaylar.append(o); mv.olay(tur, p)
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
	if _toren_uygun(): _toren().basla("devre", _devre_paneli)
	else: _devre_paneli()

func _ikinci_yari():
	_panel_kapat()
	_degisim_uygula()
	for o in oyuncular: if not o.dis: o.visible = true
	var tr: bool = _toren_uygun()
	_baslama_vurusu(-_ilk_baslayan, not tr)
	if tr: _toren().basla("ikinci", func(): durum_sure = 1.2; ses.duduk(false))
	ses.tribun(0.18, 5.0); ses.stat_anons(["_ikinci"], true); _s("ikinci")

func _mac_bitti():
	if _pen_atis_gerekli(): _pen_atis_baslat(); return
	var ek_dk := int(round(uzatma / HALF * 45.0))
	if not olaylar.any(func(o): return o.type == "extra_time" and o.half == 2):
		olaylar.append({"type": "extra_time", "min": 90, "extraMin": ek_dk, "half": 2, "player": "", "player2": "", "team": "home"})
	olaylar.append({"type": "match_end", "min": 90, "player": "", "player2": "", "team": "home"})
	durum = "bitti"; durum_sure = 4.0
	if not demo and ant_tur == "" and ag_rol == "" and String(get_meta("mac_tur", "")) != "serbest": _gecmis_yaz(skor[0], skor[1])   # dinamik zorluk yalnız yapay zekâ maçlarından öğrenir
	if not demo and ant_tur == "": _gelisim_mac_sonu(); _yorgunluk_yaz(); _mac_sonu_kayit()
	if ag_rol == "host": _lig_sonuc_yaz()
	_perf_yaz()
	ses.mac_sonu(sign(skor[0] - skor[1])); _s("son"); _baglam_son(lig_fk if lig_fk != null else null)
	if demo or OS.get_cmdline_user_args().has("--durum-yaz"):
		print("BITTI skor %s istat %s ek %s" % [skor, istat, _ist])
		for o in olaylar: print("  OLAY ", o)
	top.sahip = null
	if not demo:
		if _toren_uygun(): _toren().basla("son", func(): pass, sign(skor[0] - skor[1]))
		_mac_sonu_paneli()

# TÖRENLER ve MAÇ ÖNCESİ (adım 13b-2): çevrimdışı maçlarda; test akışında (--oto, --hemen-mac) kapalı, --toren ile açılır
var toren = null
var hizmet
var arkadas   # scripts/arkadas.gd
var mv        # scripts/mac_veri.gd: ısı ve şut haritası, oyuncu puanı, özet, havuz istatistiği
var en_kotu := {1: 0, -1: 0}   # maçtaki en kötü skor farkı (geri dönüş) ve sonucu değiştiren son dakika golü
var gec_gol := false
const Baglam = preload("res://scripts/baglam.gd")
var ag_ek     # scripts/ag_ekran.gd: hızlı mesaj, karşılıklı duraklatma
var _kalite_son := ""
var lig_son = null          # maç sonu ekranı ve paylaşım: biten lig maçı (lig_fk yazımdan sonra silinir)
var oncesi = null
func _toren_uygun() -> bool:
	return not demo and ant_tur == "" and ag_rol != "konuk" and (menu_katman != null) and (not (has_meta("oto") or has_meta("ag_test")) or OS.get_cmdline_user_args().has("--toren")) and (not has_meta("hizli_mac") or OS.get_cmdline_user_args().has("--toren"))

# Maçın oyuncusu (saha.html sahaOyuncuMacPuani / sahaMvpHesapla)
func mac_puani(o) -> float: return mv.oyuncu_puani(o)

func mac_mvp() -> Dictionary:
	if ag_rol == "konuk":   # tek kaynak: maçı yöneten cihazın hesabı
		var sv = oda_veri.get("son", {}).get("mvp") if oda_veri is Dictionary and oda_veri.get("son") is Dictionary else null
		return {"ad": String(sv.ad), "p": float(sv.get("p", 0)), "t": 1 if int(sv.get("t", 0)) == 0 else -1} if sv is Dictionary and sv.get("ad") else {}
	var en := {}
	for o in oyuncular:
		if o.ad == "" or String(o.ad).begins_with("Antrenman"): continue
		var p := mac_puani(o)
		if en.is_empty() or p > en.p: en = {"ad": String(o.ad), "p": p, "t": o.takim}
	return en

func sonuc_paylasilir() -> bool: return ant_tur == "" and veri.profil != "" and veri.durum == "hazir" and get_meta("mac_tur", "") != "serbest"

# Sonucu lig sohbetine kart olarak yazar (saha.html macSonucuPaylas)
func sonuc_verisi() -> Dictionary:   # saha.html _macPaylasVeri: ev sahibi solda; sohbet kartı ve sonuç görseli bunu kullanır
	var ters: bool = lig_son != null and not lig_son.benTarafHome; var ev_k := -1 if ters else 1; var hx := func(c: Color): return "#" + c.to_html(false)
	var gl := func(t: int): return olaylar.filter(func(e): var tr := "home" if t == 1 else "away"; return (e.type in ["goal", "pen_goal"] and e.team == tr) or (e.type == "og" and e.team != tr)).map(func(e): return "%s %d'%s" % [String(e.player).split(" ")[-1], e.min, " (k.k.)" if e.type == "og" else (" (p)" if e.type == "pen_goal" else "")]).slice(0, 12)
	var mvo := mac_mvp(); var ad := {1: ev_tam, -1: dep_tam}; var sk := {1: skor[0], -1: skor[1]}
	var v := {"tur": "lig" if lig_son != null else ("arkadas" if ag_rol != "" else "ai"), "ev": ad[ev_k], "dep": ad[-ev_k], "evSkor": sk[ev_k], "depSkor": sk[-ev_k], "evGol": gl.call(ev_k), "depGol": gl.call(-ev_k), "sahip": String(veri.kayit.get("ad", "")),
		"ts": int(Time.get_unix_time_from_system() * 1000.0), "evRenk": hx.call(_boya_renk[ev_k][0]), "depRenk": hx.call(_boya_renk[-ev_k][0])}
	if not mvo.is_empty(): v["mvp"] = {"ad": mvo.ad, "p": mvo.p}
	if PEN.has("sonuc") and PEN.sonuc is Array: v["pen"] = PEN.sonuc if not ters else [PEN.sonuc[1], PEN.sonuc[0]]
	if lig_son != null:
		v["matchId"] = lig_son.matchId; var m = veri.fikstur.get(lig_son.matchId)
		if m is Dictionary and int(m.get("week", 0)) > 0: v["hafta"] = int(m.week)
	return v
func _takim_yonetici(tid: String) -> String:   # takımın sahibinin adı
	if tid == "": return ""
	if String(veri.kayit.get("takimId", "")) == tid: return String(veri.kayit.get("ad", ""))
	var u := String(veri.takim_sahipleri.get(tid, "")); if u == "": return ""
	var a = await veri._oku("kullanicilar/%s/ad" % u); return String(a) if a is String else ""
func sonuc_paylas() -> bool:
	var v := sonuc_verisi(); var lig: Dictionary = lig_son if lig_son != null else {}; var ts: int = v.ts; var oda: Dictionary = ag_oda if v.tur == "arkadas" and ag_oda is Dictionary else {}
	var et := String(lig.get("homeId", "")); var dt := String(lig.get("awayId", ""))
	if lig.is_empty(): et = String(oda.get("sahipTakim", "")) if not oda.is_empty() else String(veri.kayit.get("takimId", "")); dt = String(oda.get("konukTakim", "")) if not oda.is_empty() else ""
	var ea: String = await _takim_yonetici(et); var da: String = await _takim_yonetici(dt)
	if not oda.is_empty(): ea = ea if ea != "" else String(oda.get("sahipAd", "")); da = da if da != "" else String(oda.get("konukAd", ""))
	for x in [["evSahip", ea], ["depSahip", da], ["evTakimId", et], ["depTakimId", dt]]: if x[1] != "" and x[1] != "<null>": v[x[0]] = x[1]
	var id := ("c%d" if not lig.is_empty() else "gc%d") % ts + str(randi() % 10000)
	var c := {"user": v.sahip, "text": "SAHA · %s %d - %d %s" % [v.ev, v.evSkor, v.depSkor, v.dep], "ts": ts, "isDev": false, "source": "fixture" if not lig.is_empty() else "general", "sahaMac": v}
	if not lig.is_empty(): c["matchId"] = lig.matchId
	# saha.html _yolCevir: maç yorumu sahaVeri/leagues altına, genel sohbet paylasilan/genelSohbet'e yazılır
	return await veri._yaz(("sahaVeri/leagues/%s/matches/%s/comments/%s" % [lig.ligId, lig.matchId, id]) if not lig.is_empty() else "paylasilan/genelSohbet/" + id, c)

# 1080×1080 sonuç kartını (scripts/sonuc_kart.gd) Resimler klasörüne kaydeder; dönen: dosya adı ("" başarısız)
var son_dosya := ""   # son kaydedilen görselin tam yolu (paylaşım penceresi için)
func sonuc_gorsel() -> String:
	var v := sonuc_verisi(); var im: Image = await preload("res://scripts/sonuc_kart.gd").uret(self, v); if im == null: return ""
	var ad := "saha-%s-%d-%d-%s.png" % [kisa_kod(String(v.ev)), v.evSkor, v.depSkor, kisa_kod(String(v.dep))]
	for d in [OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), OS.get_user_data_dir()]:
		if d != "" and im.save_png(d.path_join(ad)) == OK: son_dosya = d.path_join(ad); return ad
	return ""

# Maç içinden kadro: menü açılır, altta "Maça dön" (saha.html macIcindeKadroAc)
var _maca_don: CanvasLayer
func mac_ici_kadro():
	if menu_katman == null: return
	mac_katman.visible = false; menu_katman.process_mode = Node.PROCESS_MODE_ALWAYS; menu_katman.visible = true; menu._ac("takim")
	if _maca_don == null:
		_maca_don = CanvasLayer.new(); _maca_don.layer = 20; _maca_don.process_mode = Node.PROCESS_MODE_ALWAYS; add_child(_maca_don)
		var T := preload("res://scripts/tema.gd"); var b := Button.new(); b.text = "Maça dön"; b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); b.offset_left = -110; b.offset_right = 110; b.offset_top = -72; b.offset_bottom = -16; T.dugme_zemin(b, T.grad(28, 24, 10), T.ACTX, 21, T.Y9); _maca_don.add_child(b)
		b.pressed.connect(func(): ses.tus(); _maca_don.visible = false; menu_katman.visible = false; _ekran().duraklat())
	_maca_don.visible = true

func _toren():
	if toren == null: toren = preload("res://scripts/toren.gd").new(); add_child(toren); toren.kur(self)
	return toren

func dizilis_adi(tk: int) -> String: return String(get_meta("diz_b" if tk == -1 else "diz_a", "4-4-2"))

# maç öncesi ekranındaki figür: sahadaki modelin aynısı, takımın maç forması
func figur_yap(tk: int):
	var o = Oyuncu.new(); o.takim = tk; o.mevki = "O"; add_child(o); o.kur(load("res://assets/oyuncu.glb"), _mat[tk]); o.halka = null
	return o

func _oncesi_ac(b: Dictionary, gir: Callable, geri: Callable):
	if oncesi == null:
		var kt := CanvasLayer.new(); kt.layer = 5; add_child(kt)
		oncesi = preload("res://scripts/mac_oncesi.gd").new(); kt.add_child(oncesi); oncesi.kur(self)
	menu_katman.visible = false; hud.visible = false; halka.visible = false; oyun_acik = false
	for o in oyuncular: o.oynat("Atak_Bekleme")
	if hakem: hakem.visible = false
	oncesi.ac(b, func():
		if hakem: hakem.visible = true
		hud.visible = true; halka.visible = true; gir.call(), geri, func(): _ekran().ayarlar(func(): _panel_kapat(); _hava_uygula()))

func _oncesi_bilgi(tur: String, dk: int) -> Dictionary:
	var zr := ""
	for z in [[0.9, "Kolay"], [1.0, "Normal"], [1.12, "Zor"]]: if absf(float(ayarlar.al("zor", 1.0)) - z[0]) < 0.01: zr = z[1]
	return {"stat": stadyum.TEMALAR[stadyum.tema], "hava": _hava_aktif(), "tur": tur, "dk": dk, "zor": zr, "hakem": hizmet.hakem_adi(), "ev_id": String(get_meta("ev_tid", "")), "dep_id": String(get_meta("dep_tid", "")), "ev": {"ad": ev_tam, "kod": kisa_kod(ev_tam), "renk": _boya_renk[1][0]}, "dep": {"ad": dep_tam, "kod": kisa_kod(dep_tam), "renk": _boya_renk[-1][0]}}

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
	_ofs_foto(t, d, cizgi, top_x, pasci)

func _ofs_cal(p):
	_bayrak_kaldir(p.position.x)
	istat[p.takim].ofsayt += 1
	_olay("offside", p)
	ses.duduk(false); ses.olay("ofsayt", p.takim == 1); _s("ofsayt", p)
	if has_meta("test_ofs"): print("SENARYO OFSAYT CALINDI no=%d" % p.no)
	var rakip: int = -p.takim; var tk := _ofs_tekrar_hazirla(p)
	_ofs_temizle()
	_duran_baslat("serbest", rakip, Vector3(clamp(p.position.x, -SAHA_X + 3, SAHA_X - 3), 0, clamp(p.position.z, -SAHA_Z + 2, SAHA_Z - 2)), true)
	if not tk.is_empty():
		_ofs_no += 1; var no := _ofs_no
		get_tree().create_timer(1.7, false).timeout.connect(func(): if no == _ofs_no and oyun_acik and durum == "duran" and duran_tur == "serbest" and TEK.is_empty() and VAR.is_empty(): _ofs_tekrar_basla(tk))

# OFSAYT POZİSYON TEKRARI (saha.html ofsaytTekrarBasla / tekrarOynat): bayraktan sonra pozisyon yavaş oynar; pasın çıktığı karede her şey
# 4,6 sn donar, mavi (son ikinci savunmacı) ve kırmızı (hücumcu) çizgi çekilir, fark metre olarak yazılır; kamera önce yan hakem açısı, sonra yakın.
const OFS_DONDUR := 4.6
var _ofs_no := 0
func _ofs_tekrar_hazirla(p) -> Dictionary:
	if not bool(ayarlar.al("tekrar", true)) or ant_tur != "" or demo or _kayit.size() < 30: return {}
	var sn = null
	for i in range(_ofs_anlar.size() - 1, -1, -1): if _ofs_anlar[i].takim == p.takim: sn = _ofs_anlar[i]; break
	if sn == null: return {}
	var e = null; var sz := 0.0
	for x in sn.poz:
		if x[0] == p: e = x
		if x[0] == sn.savunan: sz = x[2]
	if e == null: return {}
	var pi: int = oyuncular.find(p); var en := -1; var ed := 1e9
	for k in _kayit.size():
		var f: Dictionary = _kayit[k]; var m: float = Vector2(f.t.x - sn.top.x, f.t.z - sn.top.z).length() + Vector2(f.p[pi * 3] - e[1], f.p[pi * 3 + 1] - e[2]).length()
		if m < ed: ed = m; en = k
	if en < 0 or ed > 3.0: en = maxi(0, _kayit.size() - 40)
	var bas := maxi(0, en - 50)
	return {"veri": _kayit.slice(bas), "dur_kare": float(en - bas), "sav_x": sn.cizgi * sn.d, "atk_x": e[1], "atk_z": e[2], "sav_z": sz, "d": sn.d, "fark": e[1] * sn.d - sn.cizgi, "ad": String(p.ad).split(" ")[-1] if String(p.ad) != "" else "hücumcu", "takim": p.takim}
func _ofs_tekrar_basla(T: Dictionary):
	var geri := oyuncular.map(func(q): return [q.position, q.rotation.y, q.hiz]); var hk := ([hakem] + yan_hakemler).filter(func(x): return x != null)
	TEK = {"kf": 0.0, "bas": 0.0, "bekle": true, "kam": [kamera.position, top.position], "ofs": T, "dur": 0.0, "geri": geri, "top": [top.position, top.hiz, top.sahip], "sure": durum_sure, "kayit": _kayit, "hk": hk.map(func(x): return [x, x.position, x.rotation.y])}
	set_meta("gol_yiyen", T.takim)   # tekrarı serbest vuruşu kazanan taraf geçebilir
	_kayit = T.veri; durum = "tekrar"; hud.tekrar_gizle = true; hud.pas_bas = false; hud.sut_birakti = -1.0
	if has_meta("test_ofs"): print("SENARYO OFSAYT TEKRARI kare=%d dur=%d fark=%.2f" % [T.veri.size(), T.dur_kare, T.fark])
	var r: Array = _boya_renk[-T.takim]
	gecis().oynat(r[0], r[1], func():
		if durum == "tekrar" and TEK.has("ofs"): TEK.bekle = false; hud.ekran_etiket = "TEKRAR"; hud.var_ekran = true; halka.visible = false; _tekrar_dugme(true))
func _ofs_kamera(T: Dictionary, dur: float, dt: float) -> Array:
	var lx: float = (T.sav_x + T.atk_x) / 2.0; var sz: float = signf(T.atk_z) if T.atk_z != 0.0 else 1.0; var yakin := dur > 2.0 and dur < OFS_DONDUR + 0.4
	var hp := Vector3(lx, 3.4, T.atk_z - sz * 9.0) if yakin else Vector3(lx - T.d * 1.5, 11.0, -sz * (SAHA_Z + 9.0)); var hl := Vector3(lx, 0.7, T.atk_z) if yakin else Vector3(lx, 0.5, T.atk_z * 0.4)
	if not TEK.has("ok"): TEK["ok"] = [hp, hl]
	var k := minf(1.0, dt * 2.6); TEK.ok = [TEK.ok[0].lerp(hp, k), TEK.ok[1].lerp(hl, k)]
	return [TEK.ok[0], TEK.ok[1], 42.0]
func _ofs_cizgiler(T: Dictionary):
	for c in _var_cizgi: c.queue_free()
	_var_cizgi = [_cizgi(T.sav_x, Color("#2ec4ff")), _cizgi(T.atk_x, Color("#ff3b3b"))]
	for x in [[T.atk_x, T.atk_z, Color("#ff3b3b")], [T.sav_x, T.sav_z, Color("#2ec4ff")]]:
		var m := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 0.55; tm.outer_radius = 0.72; tm.rings = 28; m.mesh = tm; m.scale.y = 0.05; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = x[2]; m.material_override = mt
		m.position = Vector3(x[0], 0.05, x[1]); add_child(m); _var_cizgi.append(m)
func _ofs_cizgi_sil():
	for c in _var_cizgi: c.queue_free()
	_var_cizgi = []
func _ofs_tekrar_adim(dt: float):
	var T: Dictionary = TEK.ofs; var onceki := int(TEK.kf) if TEK.has("bir") else -1; TEK["bir"] = true; var gec: bool = TEK.get("gec", false)
	if ag_rol == "host" and int(T.takim) == 1 and _uzak.get("c") is Dictionary and _uzak_yeni(_uzak.c, "tgec") > 0: gec = true
	if TEK.kf >= T.dur_kare and TEK.dur < OFS_DONDUR:
		if TEK.dur == 0.0: _ofs_cizgiler(T); hud.var_kutu = ""; hud.var_bant = "OFSAYT"; hud.var_alt = ("Fark %.2f m · %s önde" % [maxf(0.05, T.fark), T.ad]).replace(".", ","); hud.var_renk = Color("#d8443a")
		TEK.dur += dt; TEK.kf = T.dur_kare; if onceki != int(TEK.kf) or TEK.dur <= dt: _kayit_kare(TEK.kf, onceki, 0.0)
	else: TEK.kf = minf(TEK.kf + dt * KAYIT_HZ * 0.55, _kayit.size() - 1.0); _kayit_kare(TEK.kf, onceki, 0.55)
	TEK.kam = _ofs_kamera(T, TEK.dur, dt)
	if (TEK.kf >= _kayit.size() - 1 and TEK.dur >= OFS_DONDUR) or gec:   # pas karesi son kareyse de önce donar
		TEK["bitiyor"] = true; _tekrar_dugme(false); var r: Array = _boya_renk[-T.takim]
		gecis().oynat(r[0], r[1], func(): if durum == "tekrar" and TEK.has("ofs"): _ofs_tekrar_bitir())
func _ofs_tekrar_bitir():   # oyuncular serbest vuruş düzenine döner
	var E := TEK; _ofs_cizgi_sil(); _kayit = E.kayit; TEK = {}; hud.var_kutu = "VAR"; hud.var_bant = ""; hud.var_alt = ""; hud.var_ekran = false; hud.tekrar_gizle = false; hud.ekran_etiket = "VAR · TEKRAR"; hud.pas_bas = false; hud.sut_birakti = -1.0; halka.visible = true
	for i in mini(oyuncular.size(), E.geri.size()): var q = oyuncular[i]; q.an_birak(); q.visible = not q.dis; q.position = E.geri[i][0]; q.rotation.y = E.geri[i][1]; q.hiz = E.geri[i][2]
	for x in E.hk: x[0].position = x[1]; x[0].rotation.y = x[2]
	top.position = E.top[0]; top.hiz = E.top[1]; top.sahip = E.top[2]; durum = "duran"; durum_sure = E.sure
	_kam_otur = true
	if has_meta("test_ofs"): print("SENARYO OFSAYT TEKRARI BITTI durum=%s atici=%s" % [durum, duran_oyuncu != null])

# Her karede topa son dokunanı izler: ofsayt, dolaylı serbest vuruş ve asist için (saha.html topaDokundu)
func _dokunus_izle():
	var p = top.son_dokunan
	if p == null or p == _son_d: return
	_onceki_d = _son_d; _son_d = p
	if _onceki_d != null and has_meta("son_pasci") and get_meta("son_pasci") == _onceki_d:
		if _onceki_d.takim == p.takim: _oyist(_onceki_d, "pasOk")
		remove_meta("son_pasci")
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
	if ant_tur == "savunma" and HRK.get("faz", "") == "kosu": _hrk_sonuc(false, "FAUL"); return
	if ant_tur != "": return
	if durum != "oyun": return
	var dg := _dogso(magdur, ihlalci)
	faul_cd = 8.0
	# HAKEM GÖREMEDİ (saha.html): uzaktaki olayı bazen kaçırır; VAR'ın inceleyeceği "ciddi kaçırılan olay" böyle oluşur
	if ihlalci != null and not magdur.dis and hakem != null and _var_uygun() and not has_meta("var_kacmaz"):
		var uz: float = Vector2(magdur.position.x - hakem.position.x, magdur.position.z - hakem.position.z).length()
		var pk: float = clamp((uz - 10.0) / 60.0, 0.0, 0.22) * (0.6 if agir else 1.0)
		if randf() < pk or has_meta("var_kacir"):
			remove_meta("var_kacir")
			var dd := hy(magdur.takim); var kx: float = magdur.position.x; var kz: float = magdur.position.z
			_kacan = {"m": magdur, "i": ihlalci, "agir": agir, "x": kx, "z": kz, "t": sure, "kutuda": kx * dd > SAHA_X - 16.5 and abs(kz) < 20.15, "dogso": dg}
			_dusur(magdur, agir)
			return
	# AVANTAJ (31 Ara, AZAT: "Avantaj için gerekenleri uygula"): faule uğrayan takım topu sürdürebiliyorsa hakem düdük çalmaz
	if ihlalci != null and dg != "dogso" and not has_meta("avantaj_yok") and _avantaj_uygun(magdur):
		_avantaj_baslat(magdur, ihlalci, agir, dg); return
	_faul_karar(magdur, ihlalci, agir, dg, magdur.position.x, magdur.position.z, true)

func _faul_karar(magdur, ihlalci, agir: bool, dg: String, x: float, z: float, dus: bool):
	if dus: _dusur(magdur, agir)
	istat[-magdur.takim].faul += 1
	var d := hy(magdur.takim)
	var ic_gercek: bool = x * d > SAHA_X - 16.5 and abs(z) < 20.15
	var sinir: float
	var px := x * d; var bx := SAHA_X - 16.5; var az: float = abs(z)
	if ic_gercek: sinir = min(px - bx, 20.15 - az)
	elif az < 20.15: sinir = bx - px
	elif px > bx: sinir = az - 20.15
	else: sinir = Vector2(bx - px, az - 20.15).length()
	# hakem çizgiye 1 m'den yakın faulde yeri yanlış görebilir (VAR yokken hakem kararı geçerli)
	var pen: bool = (not ic_gercek) if (ihlalci != null and (sinir < 1.0 and randf() < 0.35 or has_meta("var_pen_hata"))) else ic_gercek
	remove_meta("var_pen_hata")
	if ihlalci != null and pen != ic_gercek and _var_uygun():
		ses.duduk(false)
		var fx: float = clamp(x, -SAHA_X + 3, SAHA_X - 3); var fz: float = clamp(z, -SAHA_Z + 2, SAHA_Z - 2)
		var spot := Vector3(d * (SAHA_X - 11.0), 0, 0)
		if pen:   # hakem penaltı verdi, faul dışarıda
			hud.goster("PENALTI · Hakem noktayı gösterdi", 1.5); _hakem_gosterir(spot)
			_var_baslat("penalti", _bos, _var_pen_yok.bind(magdur, ihlalci, agir, Vector3(fx, 0, fz)), {"karar": "iptal", "neden": "Faul ceza sahası dışında"}, {"p": magdur, "takim": magdur.takim})
		else:     # hakem serbest vuruş verdi, faul içeride
			hud.goster("Faul — serbest vuruş", 1.2)
			_var_baslat("penalti", _var_pen_var.bind(magdur, ihlalci, agir, spot), _bos, {"karar": "onay", "neden": ""}, {"p": magdur, "takim": magdur.takim, "onay_alt": "Faul ceza sahası içinde"})
		return
	ses.duduk(false)
	ses.olay("penalti" if pen else "faul", magdur.takim == 1, {"ihlalci_dep": ihlalci != null and ihlalci.takim == -1, "dep_lehine": magdur.takim == -1})
	_s("penalti" if pen else "faul", magdur)
	if ihlalci != null:
		_olay("pen_awarded" if pen else "foul", ihlalci, {"player2": String(magdur.ad)})
		_kart_ver(ihlalci, agir, ("dogsoSari" if pen else "dogsoKirmizi") if dg == "dogso" else ("spa" if dg == "spa" and not pen else ""))
	if randf() < (0.12 if agir else 0.035) + (0.03 if magdur.kond < 45.0 else 0.0):   # saha.html: sert faulde daha sık, yorgunda biraz daha
		_macta_sonra(0.9, _sakatlik_ver.bind(magdur))
	if pen: _hakem_gosterir(Vector3(d * (SAHA_X - 11.0), 0, 0))
	if pen: _duran_baslat("penalti", magdur.takim, Vector3(d * (SAHA_X - 11.0), 0, 0))
	else: _duran_baslat("serbest", magdur.takim, Vector3(clamp(x, -SAHA_X + 3, SAHA_X - 3), 0, clamp(z, -SAHA_Z + 2, SAHA_Z - 2)))

# ── AVANTAJ ──
# Hakem faulü görür ama düdük çalmaz: faule uğrayan oyuncu sendeler, top takım arkadaşına doğru yuvarlanır, hakem iki kolunu
# hücum yönüne uzatır (h_hakem_avantaj). 2,5 sn içinde top rakibe geçerse faul ilk yerinde verilir; atak sürerse kart ilk
# duran topta gösterilir (saha.html'deki avantaj modelinin aynısı: magdur, ihlalci, takim, t; bekleyen kart).
const AVANTAJ_SURE := 2.5
var AVT := {}
var avt_kart := []

func _avantaj_uygun(m) -> bool:
	if has_meta("avantaj_zorla"): return true
	if ant_tur != "" or not PEN.is_empty() or top == null: return false
	var d := hy(m.takim); var px: float = m.position.x * d
	if px < -8.0: return false                                                         # kendi yarısının derininde avantaj yok
	if px > SAHA_X - 16.5 and abs(m.position.z) < 20.15: return false                  # ceza sahasında penaltı daha iyi
	if top.sahip != null and top.sahip.takim != m.takim: return false
	if top.position.distance_to(m.position) > 3.0 and top.sahip == null: return false
	var yon: Vector3 = m.hiz if Vector2(m.hiz.x, m.hiz.z).length() > 1.0 else m.ileri(); yon.y = 0.0
	if yon.length() < 0.1: yon = Vector3(d, 0, 0)
	yon = yon.normalized()
	if yon.x * d < -0.3: return false                                                  # geriye giderken düşen oyuncu: atak yok
	var L: Vector3 = top.position + yon * 6.0
	var ta := 99.0; var tr := 99.0
	for q in ev + dep:
		if q.dis or q == m: continue
		var u := Vector2(q.position.x - L.x, q.position.z - L.z).length()
		if q.takim == m.takim: ta = minf(ta, u)
		else: tr = minf(tr, u)
	return ta < 9.0 and ta + 2.0 < tr

func _avantaj_baslat(m, i, agir: bool, dg: String):
	AVT = {"m": m, "i": i, "agir": agir, "dg": dg, "takim": m.takim, "x": m.position.x, "z": m.position.z, "t": AVANTAJ_SURE}
	var yon: Vector3 = m.hiz if Vector2(m.hiz.x, m.hiz.z).length() > 1.0 else m.ileri(); yon.y = 0.0
	if yon.length() < 0.1: yon = Vector3(hy(m.takim), 0, 0)
	yon = yon.normalized()
	if top.sahip == m:   # top ayağından çıkar, hücum yönündeki en yakın arkadaşa doğru yuvarlanır
		var hd = null; var hu := 1e9
		for q in (ev if m.takim == 1 else dep):
			if q == m or q.dis or q.mevki == "K": continue
			var f: Vector3 = q.position - top.position; f.y = 0.0; var fu := f.length()
			if fu > 2.0 and fu < 16.0 and f.normalized().dot(yon) > 0.55 and fu < hu: hu = fu; hd = q
		var hz := 6.0
		if hd != null: var f2: Vector3 = hd.position - top.position; f2.y = 0.0; yon = f2.normalized(); hz = clampf(hu * 0.9 + 2.5, 5.0, 11.0)
		top.sahip = null; top.vur(yon * hz + Vector3(0, 0.2, 0), Vector3.ZERO, m)
	AVT["sd"] = top.son_dokunan
	if is_instance_valid(i): i.vurus_bekle = maxf(i.vurus_bekle, 1.8); i.hiz *= 0.3   # faul yapan müdahalenin sonunda dengesiz: topa hemen uzanamaz
	m.tek("h_topallama" if m.ap and m.ap.has_animation("h_topallama") else "Faul_Dusme", 0.7, 1.4); m.vurus_bekle = 0.8   # sendeler, düşmez
	hud.goster("AVANTAJ", 2.0, true); _s("avantaj", m)
	if hakem != null:
		if hakem.tip >= hakem.INSAN: hakem.rotation.y = atan2(yon.x, yon.z)
		hakem.hakem_hareket("h_hakem_avantaj", 1.8)

func _avantaj_adim(dt: float):
	if AVT.is_empty(): return
	if durum != "oyun": return
	AVT.t -= dt
	var s = top.sahip; var sd = top.son_dokunan
	var kayip: bool = (s != null and s.takim != AVT.takim) or (s == null and sd != null and sd != AVT.sd and sd.takim != AVT.takim)
	if kayip:   # avantaj işlemedi: faul ilk yerinde
		var a := AVT; AVT = {}
		if not is_instance_valid(a.m) or not is_instance_valid(a.i): return
		hud.goster("Avantaj işlemedi · Faul", 1.4, true)
		_faul_karar(a.m, a.i, a.agir, a.dg, a.x, a.z, false)
	elif AVT.t <= 0.0:   # atak sürdü: kart ilk duran topta
		var a := AVT; AVT = {}
		if is_instance_valid(a.i): avt_kart = [a.i, a.agir]

func _avt_kart_goster():
	AVT = {}
	if avt_kart.is_empty(): return
	var k: Array = avt_kart; avt_kart = []
	get_tree().create_timer(0.9).timeout.connect(func():
		if is_instance_valid(k[0]) and not k[0].dis and durum != "oyun": _kart_ver(k[0], k[1]))

# ── BARAJ MANKENİ (31 Ara, AZAT: "Baraj mankeni uygula") ──
# Serbest vuruş antrenmanında rakip oyuncu yok; barajı sarı antrenman mankenleri kurar (toptan 7 m, 0,6 m aralık, 4 manken).
# Top mankene çarparsa seker ("Barajda kaldı"); barajın üstünden ya da yanından falsolu vuruş (serbest vuruş nişanı) açık.
var _manken := []          # Node3D listesi
var _mk_top := Vector3.INF # topun önceki karedeki yeri (hızlı topta çarpışma atlanmasın)
const MANKEN_R := 0.27
const MANKEN_Y := 1.8

func _manken_kur(nokta: Vector3, n := 4):
	_manken_temizle()
	var kale := Vector3(SAHA_X, 0, 0); var u: Vector3 = kale - nokta; u.y = 0; u = u.normalized(); var dik := Vector3(-u.z, 0, u.x)
	for i in n:
		var m: Node3D = preload("res://scripts/insan.gd").nesne("manken"); m.name = "manken_%d" % i; add_child(m)
		m.position = nokta + u * 7.0 + dik * ((i - (n - 1) / 2.0) * 0.6); m.rotation.y = atan2(-u.x, -u.z)   # yüzü topa dönük
		_manken.append(m)
	_mk_top = Vector3.INF

func _manken_temizle():
	for m in _manken: if is_instance_valid(m): m.queue_free()
	_manken = []; _mk_top = Vector3.INF

func _manken_adim():
	if _manken.is_empty() or top == null: return
	var a: Vector3 = _mk_top; var b: Vector3 = top.position; _mk_top = b
	if a == Vector3.INF or durum != "oyun" or top.sahip != null or b.y > MANKEN_Y + 0.1: return
	for m in _manken:
		if not is_instance_valid(m): continue
		var c: Vector2 = Vector2(m.position.x, m.position.z); var p0 := Vector2(a.x, a.z); var p1 := Vector2(b.x, b.z)
		var seg := p1 - p0; var t := 0.0 if seg.length_squared() < 1e-6 else clampf((c - p0).dot(seg) / seg.length_squared(), 0.0, 1.0)
		var yk: Vector2 = p0 + seg * t
		var h: float = lerpf(a.y, b.y, t)
		if yk.distance_to(c) < MANKEN_R + Top.R and h < MANKEN_Y:
			var nn := (yk - c); nn = nn.normalized() if nn.length() > 0.02 else -Vector2(top.hiz.x, top.hiz.z).normalized()
			var v := Vector2(top.hiz.x, top.hiz.z); var vn := v.dot(nn)
			if vn >= 0.0: continue
			v = (v - 1.5 * vn * nn).rotated(randf_range(-0.25, 0.25)) * 0.5
			top.position = Vector3(c.x + nn.x * (MANKEN_R + Top.R + 0.02), maxf(Top.R, h), c.y + nn.y * (MANKEN_R + Top.R + 0.02))
			top.vur(Vector3(v.x, maxf(0.4, absf(top.hiz.y) * 0.3), v.y), Vector3.ZERO, null)
			_son_sut_takim = 0; ses.vurus(0.35); hud.goster("Barajda kaldı", 1.0, true); _mk_top = top.position
			var tw := create_tween(); tw.tween_property(m, "rotation:x", -0.12, 0.08); tw.tween_property(m, "rotation:x", 0.0, 0.35)   # manken sallanır
			return

# Faulde düşüş (30 Ara): öne ya da geriye düşer, sert faulde yerde acıyla kıvranır, sonra ayağa kalkar
func _dusur(m, agir: bool):
	m.tek("h_dusus_one" if randf() < 0.4 and m.ap and m.ap.has_animation("h_dusus_one") else "Faul_Dusme", 1.2)   # kilit zamanlayıcıdan uzun: kalkma atlanmasın
	get_tree().create_timer(1.05).timeout.connect(func():
		if not is_instance_valid(m) or m.dis or durum == "oyun" and m.kilit <= 0.0: return
		if agir and m.ap.has_animation("h_yerde_agri"):
			m.tek("h_yerde_agri", 1.8); get_tree().create_timer(1.75).timeout.connect(func(): if is_instance_valid(m) and not m.dis: m.tek("Ayaga_Kalkma", 0.9, 1.4))
		else: m.tek("Ayaga_Kalkma", 0.9, 1.4))

func _kart_ver(p, agir: bool, ozel := ""):
	var ist: Dictionary = istat[p.takim]
	if ozel == "dogsoKirmizi": _kirmizi(p, p.sari); return
	if ozel == "dogsoSari" or (ozel == "spa" and randf() < 0.7):
		if p.sari >= 1: _kirmizi(p, p.sari); return
		p.sari += 1; ist.sari += 1; _olay("yellow", p); _hakem_kart(Color("#f0c14b"), p); _kart_ses("sari", p); return
	var onceki: int = p.sari
	var r := randf()
	var kirmizi_esik := 0.05 if agir else 0.0
	var sari_esik := 0.42 if agir else 0.10
	if has_meta("var_kirmizi"): remove_meta("var_kirmizi"); r = kirmizi_esik * 0.7 if agir else r
	if r < kirmizi_esik and onceki < 1 and r / kirmizi_esik > 0.6 and _var_uygun() and hakem != null:
		var kalir: bool = r / kirmizi_esik < 0.8
		call_deferred("_var_baslat", "kirmizi", _kirmizi.bind(p, onceki), _var_sari.bind(p), {"karar": "onay" if kalir else "iptal", "neden": "" if kalir else "Müdahale kırmızı kart gerektirmiyor"}, {"p": p, "takim": p.takim, "onay_alt": "Müdahale kırmızı kartlık"})
		return
	if r < kirmizi_esik or (p.sari >= 1 and r < sari_esik): _kirmizi(p, onceki)
	elif r < sari_esik:
		p.sari += 1; ist.sari += 1; _olay("yellow", p); _hakem_kart(Color("#f0c14b"), p); _kart_ses("sari", p)

func _kirmizi(p, onceki: int):
	p.sari = 2; p.dis = true; istat[p.takim].kirmizi += 1
	_olay("yellow2red" if onceki >= 1 else "red", p)
	_hakem_kart(Color("#d8443a"), p)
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
			var ks: float = clamp(0.8 * r.nKap / max(0.6, rakip.nSur) * (0.55 if arkadan else 1.0), 0.3, 0.95)
			var zar := randf()
			if zar < ks:
				_sek(r, y, hz); rakip.vurus_bekle = 0.6
			else: _faul(rakip, r, true)
		else: _sek(r, y, hz)
	elif rakip != null and hz > 2.5 and bacak.call(rakip.position) < 0.5:
		r.kayma_vurdu = true
		_faul(rakip, r, true)

func _sek(r, y: Vector3, hz: float):
	ses.vurus(0.25); _s("kayma", r); _oyist(r, "kap")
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
	if randf() > (0.15 if o.sari > 0 else 0.4) * min(1.3, o.nKap) * dt: return
	_kay_cd[o] = 8.0
	o.rotation.y = atan2(t.x, t.z)
	o.kay()

# ── duran top: serbest vuruş / penaltı ──
func _duran_baslat(tur: String, takim: int, nokta: Vector3, dolayli := false):
	if not AVT.is_empty() and takim != AVT.takim and tur in ["tac", "kale", "korner", "serbest"] and AVT.t > 0.0 and is_instance_valid(AVT.m) and is_instance_valid(AVT.i):
		var a := AVT; AVT = {}; hud.goster("Avantaj işlemedi · Faul", 1.4, true)   # top kısa sürede dışarı gitti: faul ilk yerinde
		_faul_karar(a.m, a.i, a.agir, a.dg, a.x, a.z, false); return
	_avt_kart_goster()
	if _serbest() and tur != "kale": takim = 1
	durum = "duran"; durum_sure = 1.8 if tur == "serbest" else 2.2
	duran_tur = tur
	if tur in ["kale", "serbest", "penalti"]: canli_olay({"kale": "goalkick", "serbest": "freekick", "penalti": "penalty"}[tur], takim)
	_ofs_temizle(); _dolayli = null; _penalti_vurucu = null
	var tk = ev if takim == 1 else dep
	var en = null; var ed := 1e9
	for o in tk:
		if o.dis or (o.mevki == "K") != (tur == "kale"): continue
		var dd: float = o.position.distance_to(nokta)
		if tur == "penalti" and o.mevki == "F": dd -= 30.0                            # penaltıyı forvet kullanır
		if ant_tur == "korner" and tur == "korner" and has_meta("korner_atici") and o == get_meta("korner_atici"): dd -= 1000.0
		if has_meta("pen_atici") and o == get_meta("pen_atici"): dd -= 1000.0         # penaltı atışlarında sıradaki atıcı
		if dd < ed: ed = dd; en = o
	if en == null:   # kaleci yoksa en yakın oyuncu (önceden duran top hiç kurulmuyor, oyun bekliyordu)
		for o in tk: if not o.dis and (en == null or o.position.distance_to(nokta) < en.position.distance_to(nokta)): en = o
	if en == null: return
	var atc = _duran_atici(tur, takim)
	if atc != null: en = atc
	duran_oyuncu = en
	var kale := Vector3(hy(takim) * SAHA_X, 0, 0)
	var geri: Vector3 = (nokta - kale); geri.y = 0; geri = geri.normalized()
	_atici_yer(en, Vector3(nokta.x, 0, nokta.z) + geri * 0.7)
	en.rotation.y = atan2(-geri.x, -geri.z)
	top.sahip = null; top.position = Vector3(nokta.x, Top.R, nokta.z); top.hiz = Vector3.ZERO; top.donus = Vector3.ZERO
	top.disarida = false; top.golde = false; top.son_dokunan = en; _son_d = en
	if dolayli: _dolayli = en
	if tur == "penalti":
		_penalti_vurucu = en; remove_meta("pen_secim")
		if ant_tur == "" and PEN.is_empty():
			_atici = null; en.position = Vector3(nokta.x, 0, nokta.z) + geri * 0.75   # atıcı topun tam arkasında hazır
			for q in (dep if takim == 1 else ev):   # kaleci kale ortasında, topa dönük; savunan kullanıcı kaleciyi yönetir
				if q.mevki != "K" or q.dis: continue
				q.position = Vector3(hy(takim) * (SAHA_X - 0.4), 0, 0); q.hiz = Vector3.ZERO; q.dalis = 0.0; q.rotation.y = atan2(nokta.x - q.position.x, 0.0)
				if takim == -1 and not demo and not has_meta("oto"): kontrol = q; hud.goster("PENALTI · çubukla atlayacağın yanı seç", 2.4)
	set_meta("baraj", _baraj_kur(takim, nokta) if tur == "serbest" else [])
	_baraj_atis = -9.0; _baraj_zipladi = false
	if tur == "serbest" and takim == -1 and not demo and not get_meta("baraj").is_empty(): durum_sure = 3.2   # baraj seçimi ve geri sayım
	_korner_kur(takim)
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

# Duran top kullanıcısı (saha.html duranAtici): Kadro > Duran toplar'da seçilen oyuncu sahadaysa o; yoksa sahadaki en uygun (güç × mevki)
func _duran_atici(tip: String, takim: int):
	if ant_tur != "" or not (tip in ["penalti", "serbest", "korner", "tac"]) or has_meta("pen_atici"): return null
	var l: Array = (ev if takim == 1 else dep).filter(func(o): return not o.dis and o.mevki != "K" and not o.sakat)
	if takim == 1 and veri.kendi_kadro_var():
		var id := String(veri.duran_top().get(tip, ""))
		if id != "":
			for o in l: if o.havuz_id == id and (tip != "tac" or o.position.distance_to(top.position) <= 22.0): return o   # seçili taççı sahanın öbür ucundaysa en yakın oyuncu atar
	var en = null; var ep := -1.0
	for o in l:
		var h = veri.havuz.get(o.havuz_id) if o.havuz_id != "" else null
		var m = h.get("mevki") if h is Dictionary else {"D": "STP", "O": "OOS", "F": "SF"}.get(o.mevki, "OOS")
		var p: float = o.guc * veri.duran_mevki_kat(m, tip) - (o.position.distance_to(top.position) * 0.25 if tip == "tac" else 0.0)   # taçta yakınlık da sayılır (oyun beklemesin)
		if p > ep: ep = p; en = o
	return en

# Atıcı topun başına ışınlanmaz, koşarak gelir (saha.html _aticiyiYaklastir); varana dek vuruş yapılmaz, en çok 9 sn
var _atici = null
# Taç, korner ve kale vuruşunda atıcı TOPUN DIŞ tarafında durur, yüzü sahaya dönüktür (28 Ara, Gemini buldu: içeride durup tribüne bakıyordu)
func _atici_nokta(tur: String, n: Vector3) -> Vector3:
	match tur:
		"tac": return Vector3(n.x, 0, signf(n.z) * (SAHA_Z + 0.35))
		"korner": return Vector3(n.x + signf(n.x) * 0.5, 0, n.z + signf(n.z) * 0.5)
	return Vector3(n.x + signf(n.x) * 0.7, 0, n.z)   # kale vuruşu
func _atici_bak(o):
	if ant_tur != "" or not (duran_tur in ["tac", "korner", "kale"]): return
	var h := Vector3(o.position.x, 0, 0) if duran_tur == "tac" else (Vector3(signf(o.position.x) * 44.0, 0, 0) if duran_tur == "korner" else Vector3.ZERO)
	h -= o.position; o.rotation.y = atan2(h.x, h.z)
# Taç, korner ve kale vuruşunu kullanan, başkası dokunmadan topa yeniden dokunamaz (en çok 5 sn; top ortada kalırsa oyun kilitlenmesin)
var _iki := [null, 0.0]
func _iki_dokunus(o) -> bool: return _iki[0] == o and top.son_dokunan == o and _zaman() < float(_iki[1])
func _tac_at(o):   # taç elle atılır (önceden ayakla pas vuruşu oynuyordu)
	if ant_tur == "" and duran_tur in ["tac", "korner", "kale"]: _iki = [o, _zaman() + 5.0]
	if duran_tur != "tac" or ant_tur != "": return
	_dolayli = o   # Kural 15: taçtan başkasına değmeden giren top gol değil (rakip kale: kale vuruşu, kendi kalesi: korner)
	o.tek("Tac_Atisi", 0.8, 1.2); o.ap.seek(1.4, true)   # eller tepede; bırakma anı 1,5 sn
	var uc := maxf(0.5, 2.0 * top.hiz.y / 9.8); top.position.y = 1.9; top.hiz.y = maxf(top.hiz.y - 1.8 / uc, -0.5)   # top elden çıkar, aynı yere düşer
func _atici_yer(o, yer: Vector3):
	_atici = null; o.hiz = Vector3.ZERO
	if ant_tur != "" or not PEN.is_empty() or o.position.distance_to(yer) < 1.2: o.position = yer; _atici_bak(o); return
	var u: Vector3 = o.position - yer; u.y = 0   # sahanın öbür ucundaki oyuncu: kalan yolu 3-4 sn'de alacağı uzaklıktan başlar (oyun 9 sn beklemesin)
	if u.length() > 24.0: o.position = yer + u.normalized() * 24.0
	_atici = [o, yer, 0.0]

func _atici_geliyor(o, dt: float) -> bool:
	var a = _atici
	if a == null: return false
	if a[0] != o: _atici = null; return false
	a[2] += dt
	var d: Vector3 = a[1] - o.position; d.y = 0
	if d.length() < 0.45 or a[2] > 5.0: o.position = a[1]; o.hiz = Vector3.ZERO; _atici = null; _atici_bak(o); return false
	o.surus(dt, d.normalized() * minf(8.6 if d.length() > 4.0 else 6.0, d.length() * 3.0 + 1.0), false, true)
	durum_sure = maxf(durum_sure, 0.7); return true

# Kaleye 32 m'den yakın serbest vuruşta savunan takım 9,15 m'ye 3-4 kişilik baraj kurar
func _baraj_kur(takim: int, nokta: Vector3) -> Array:
	var kale := Vector3(hy(takim) * SAHA_X, 0, 0)
	var m: float = Vector2(kale.x - nokta.x, nokta.z).length()
	if m > 30.0: return []
	var n := 4   # saha.html duvarKur: toptan 7 m, 4 kişi, 0,8 m aralık
	if takim == -1 and not demo: n = clampi(int(ayarlar.al("barajKisi", 4)), 3, 5)   # kullanıcının barajı: panelden seçilen sayı
	var sav := (dep if takim == 1 else ev).filter(func(o): return not o.dis and o.mevki != "K")
	var u: Vector3 = (kale - nokta); u.y = 0; u = u.normalized(); var tb := nokta + u * 7.0
	sav.sort_custom(func(a, b): return a.position.distance_to(tb) < b.position.distance_to(tb))
	var dik := Vector3(-u.z, 0, u.x)
	var l := []
	for i in min(n, sav.size()):
		var yr: Vector3 = nokta + u * 7.0 + dik * ((i - (n - 1) / 2.0) * 0.8); yr.y = 0.0; l.append([sav[i], yr])
		sav[i].position = yr; sav[i].hiz = Vector3.ZERO; sav[i].rotation.y = atan2(nokta.x - yr.x, nokta.z - yr.z)   # baraj düdükle birlikte dizilidir
	return l

# Duran top bekleyişinde bir oyuncunun gideceği yer (serbest: 9,15 m kuralı ve baraj; penaltı: ceza sahası ve yay dışı)
func _duran_hedef(o, hedef: Vector3) -> Vector3:
	var tp := Vector3(top.position.x, 0, top.position.z)
	if duran_tur == "korner" and _korner_rol.has(o): return _korner_rol[o]
	if duran_tur == "serbest":
		for b in get_meta("baraj", []):
			if b[0] == o: return b[1]
		if duran_oyuncu != null and o.takim != duran_oyuncu.takim:
			var f: Vector3 = hedef - tp; f.y = 0
			if f.length() < 9.4: hedef = tp + (f.normalized() if f.length() > 0.1 else Vector3(0, 0, 1)) * 9.4
	elif duran_tur == "penalti" and duran_oyuncu != null:
		var d := hy(duran_oyuncu.takim)
		if o.mevki == "K" and o.takim != duran_oyuncu.takim: return Vector3(d * (SAHA_X - 0.4), 0, 0)
		var dl := oyuncular.filter(func(q): return q.mevki != "K" and not q.dis and q != duran_oyuncu)   # herkes 21 m çizgisinde yan yana
		return Vector3(d * (SAHA_X - 21.0), 0, clampf((dl.find(o) - (dl.size() - 1) / 2.0) * 3.2, -SAHA_Z + 2.0, SAHA_Z - 2.0))
	elif duran_tur == "kale" and duran_oyuncu != null and o.takim != duran_oyuncu.takim and o.mevki != "K":   # Kural 16: vuruşa kadar rakip ceza sahasının dışında
		var s2 := signf(top.position.x)
		if maxf(hedef.x * s2, o.position.x * s2) > SAHA_X - 17.5 and absf(hedef.z) < 21.0: hedef.x = s2 * (SAHA_X - 18.5)
	return hedef

# ── oyuncu değişikliği (saha.html oyuncuDegistir; seçilen değişiklik ilk ölü topta uygulanır) ──
# OYUN ALANI (saha.html _degSahaGrup / _degYedekGrup / _degUyumlu): yedek yalnız aynı alandaki (kaleci, defans, orta saha, forvet) oyuncunun yerine girer
const ALAN_AD := ["kaleci", "defans", "orta saha", "forvet"]
func deg_alan(o) -> int: return maxi(0, "KDOF".find(String(o.mevki)))
func deg_yedek_alan(y: Dictionary) -> int: var m := String(y.get("mevki", "")).strip_edges(); return -1 if m == "" else KadroEsitle.mevki_grup(m)   # -1: mevkisi bilinmiyor, kaleci dışında her yere
func deg_uyumlu(o, y: Dictionary) -> bool: var g := deg_yedek_alan(y); return deg_alan(o) != 0 if g == -1 else deg_alan(o) == g
func deg_uygun_yedek(o) -> int:   # aynı alandaki ilk yedek; yoksa (sakatlık, yorgunluk) kaleci olmayan ilk yedek
	var L: Array = yedekler[o.takim]
	for i in L.size(): if deg_uyumlu(o, L[i]): return i
	if deg_alan(o) != 0: for i in L.size(): if deg_yedek_alan(L[i]) != 0: return i
	return -1

# RAKİBİN DEĞİŞİKLİĞİ (saha.html kondisyonIsle): 55. dakikadan sonra yorulan (kondisyon < 42) rakip oyuncu ilk ölü topta yedekle değişir
var _rak_deg_t := 0.0
func _rakip_degisim(dt: float):
	_rak_deg_t -= dt
	if _rak_deg_t > 0.0 or ant_tur != "" or ag_rol != "" or _serbest() or not PEN.is_empty(): return
	_rak_deg_t = 1.0
	if mac_dakika() < 55 or deg_hak[-1] - deg_kuyruk.filter(func(k): return k.p.takim == -1).size() <= 0: return
	var L := dep.filter(func(q): return q.mevki != "K" and not q.dis and q.kond < 42.0 and not deg_kuyruk.any(func(k): return k.p == q))
	if L.is_empty(): return
	L.sort_custom(func(a, b): return a.kond < b.kond); var yi := deg_uygun_yedek(L[0])
	if yi >= 0: degisim_iste(L[0], yi)

func degisim_iste(p, yedek_i: int) -> String:
	var t: int = p.takim
	if p.dis: return "Atılan oyuncunun yeri doldurulamaz"
	if deg_hak[t] - deg_kuyruk.filter(func(k): return k.p.takim == t).size() <= 0: return "Değişiklik hakkı kalmadı"
	if deg_kuyruk.any(func(k): return k.p == p): return "Bu oyuncu zaten sırada"
	var y: Dictionary = yedekler[t][yedek_i]
	if (deg_alan(p) == 0) != (deg_yedek_alan(y) == 0): return "Kalecinin yerine yalnız kaleci girer" if deg_alan(p) == 0 else "Yedek kaleci yalnız kaleye girer"
	yedekler[t].remove_at(yedek_i)
	deg_kuyruk.append({"p": p, "yedek": y})
	if durum != "oyun": _degisim_uygula()
	return ""

func _degisim_uygula():
	for k in deg_kuyruk:
		var p = k.p; var y: Dictionary = k.yedek
		if p.dis or deg_hak[p.takim] <= 0: continue
		var cikan: String = p.ad; var eski_no := String(p.forma_no)
		if stadyum and stadyum.has_method("tabela_goster"): stadyum.tabela_goster(String(p.forma_no), String(y.get("no", "")))   # 30 Ara: dördüncü hakem tabelayı kaldırır
		cikanlar[p.takim].append({"ad": cikan, "no": p.forma_no, "id": p.havuz_id, "kond": p.kond})
		p.ad = String(y.get("ad", "")); p.forma_no = String(y.get("no", "")); p.havuz_id = String(y.get("id", "")); p.sari = 0
		var ti: int = (ev if p.takim == 1 else dep).find(p)
		var sl: Array = KadroEsitle.SAHA_SLOT.get(String(get_meta("ev_diz", "")), [])
		Nitelik.ata(p, ti, veri.havuz, veri.gelisim_ayar, sl[ti] if p.takim == 1 and ti < sl.size() else "")
		p.ivme_kat = Nitelik.ivme(p)
		_nit_taban(p); p.kond = 100.0; p.sakat = false   # giren oyuncu dinç ve sağlam
		_nit_guncelle()
		deg_hak[p.takim] -= 1
		durma[devre] += 30.0
		_olay("sub", p, {"player2": cikan})
		hud_tabela(); var di := 0 if p.takim == 1 else 1
		for x in [["cik", cikan], ["gir", String(p.ad)]]: hud.deg_bant.append({"faz": x[0], "ad": x[1], "kod": hud.kod[di], "renk": hud.renk[di], "yazi": hud.yazi[di], "sira": ""}); ag_ol.yay("dg", {"i": di, "faz": x[0], "ad": x[1]})
		ses.olay("degisiklik", p.takim == 1); _s("degisiklik", p); ses.anons_olay("sub", String(p.ad), {"cikan": cikan})
		if deg_kuyruk.size() == 1 and ag_rol == "" and ant_tur == "" and not demo: _degisim_sahnesi.call_deferred(p, eski_no)
	if not deg_kuyruk.is_empty(): ozel_uygula()
	deg_kuyruk = []
# Tek değişiklik sahneyle yapılır; aynı duraklamada birden çok değişiklik, santra, devre arası ve topu kullanacak oyuncu hızlı geçer (saha.html _degTopluBaslat)
func _degisim_sahnesi(p, eski_no: String):
	if durum != "duran" or p == duran_oyuncu or (_atici is Array and p in _atici) or p.dis or p.mevki == "K" or not PEN.is_empty() or _serbest(): p.forma_tazele(); return
	degs.basla(p, eski_no)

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
	hud.birak()   # paneldeki dokunuş maça taşınmaz
	if ag_rol != "" and ag_ek.d.get(ag_ek.ben) is Dictionary and ag_ek.d[ag_ek.ben].get("aktif", false): (func(): ag_ek.yaz(false)).call_deferred()
	elif ag_rol != "": ag_ek._uygula.call_deferred()
	if mac_katman: mac_katman.visible = false
	if is_inside_tree(): get_tree().paused = false

func _duraklat():
	if ag_rol == "": get_tree().paused = true
	else: ag_ek.yaz(true)
	_ekran().duraklat()

func _devam():
	_panel_kapat()

func _devre_paneli():
	_ekran().devre()

func _mac_sonu_paneli():
	_ekran().mac_sonu()

var mac_no := 0
func _macta_sonra(sn: float, f: Callable):   # yalnız aynı maç sürerken çalışır; maçtan çıkılınca düşer
	var n := mac_no; get_tree().create_timer(sn).timeout.connect(func(): if n == mac_no and oyun_acik: f.call())
# UYGULAMADAN ÇIKIŞ: sesler susar, maç ve oda bırakılır, sunucuya çevrimdışı yazılır, sonra işlem gerçekten kapanır
var _kapaniyor := false
func kapat():
	if _kapaniyor: return
	_kapaniyor = true; AudioServer.set_bus_mute(0, true); ses.kapan()
	var aktifti: bool = hizmet._basladi; hizmet._basladi = false   # maçtan çıkış "çevrimiçi" yazmasın: yavaş ağda "çevrimdışı"nın üstüne biniyordu
	if oyun_acik: _mactan_cik()
	elif ag_rol != "" or oda_kod != "": oda_cik()
	if aktifti: hizmet.cevrimdisi_hemen()
	arkadas.durdur()
	var t := Time.get_ticks_msec()
	while not veri.hemen_bitti() and Time.get_ticks_msec() - t < 2000: await get_tree().process_frame
	print("KAPAT cevap=%s oyun=%s" % [veri.kap_sonuc, oyun_acik])
	if OS.has_feature("android"): _bekci = Thread.new(); _bekci.start(_bekci_is)   # ana döngü bitince zamanlayıcı çalışmaz: yedek ayrı iş parçacığında
	get_tree().quit()
static var _bekci: Thread
static func _bekci_is(): OS.delay_msec(1200); OS.kill(OS.get_process_id())
func _notification(w):
	if w in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_inside_tree(): print("YASAM ", {NOTIFICATION_APPLICATION_PAUSED: "arka", NOTIFICATION_APPLICATION_RESUMED: "on", NOTIFICATION_APPLICATION_FOCUS_IN: "odak+", NOTIFICATION_APPLICATION_FOCUS_OUT: "odak-"}[w], " mac=", oyun_acik, " durum=", durum, " durak=", get_tree().paused)
	if w == NOTIFICATION_APPLICATION_PAUSED: AudioServer.set_bus_mute(0, true)   # arka planda hiçbir ses kalmaz
	elif w == NOTIFICATION_APPLICATION_RESUMED and not _kapaniyor: AudioServer.set_bus_mute(0, false)
	# EKRAN KAPANDI / UYGULAMA ARKAYA GİTTİ: maç durur, dönünce DURAKLATILDI ekranı açılır; "Devam et" kaldığı yerden sürdürür.
	# KÖK NEDEN (28 Ara, sanal telefonda görüldü): bildirim ağaçta dolaşırken add_child reddedilir; oyun durur ama duraklatma ekranı hiç eklenemezdi.
	# Bu yüzden burada yalnız durdurulur, ekran bir sonraki adımda (call_deferred) açılır; dönüşte bir kez daha bakılır.
	if w == NOTIFICATION_APPLICATION_PAUSED and _arka_uygun():
		_arka = true
		if ag_rol == "": get_tree().paused = true
		else: hizmet.ek_yaz = ag_ek.arka_kaydi()   # çevrimiçi: rakip "maçı duraklattı" ekranını hemen görür
		_arka_panel.call_deferred()
	elif w == NOTIFICATION_APPLICATION_RESUMED: _arka_panel.call_deferred()
var _arka := false
func _arka_uygun() -> bool: return oyun_acik and not _arka and not _kapaniyor and not get_tree().paused and not (durum in ["bitti", "devre"]) and (ag_rol != "" or not (toren != null and toren.aktif)) and ant_tur != "egitim" and mac_katman_hazir()
func _arka_panel():
	if not _arka or _kapaniyor: return
	_arka = false
	if not oyun_acik or durum == "bitti": get_tree().paused = false; return
	if mac_katman_hazir(): _duraklat()
func mac_katman_hazir() -> bool: return not demo and (mac_katman == null or not mac_katman.visible)
func _mactan_cik():
	if toren != null and toren.aktif: toren.bitis = Callable(); toren.bitir()
	if toren != null and toren.konukta: toren.konuk_bitir()
	if oncesi != null and (oncesi.acik or oncesi.visible): oncesi.kapat()
	if _gecis != null: _gecis.iptal()
	for o in oyuncular: o.visible = true
	hud.gol_bant = {}; hud.deg_bant = []
	# maçtan kalan her şey durur: bekleyen zamanlayıcılar (mac_no), tekrar, VAR, penaltı serisi, gol gösterisi, top
	mac_no += 1; _ofs_no += 1
	if not TEK.is_empty(): _ofs_cizgi_sil()
	for o in oyuncular: o.an_birak(); o.serbest = false; o.hiz = Vector3.ZERO
	TEK = {}; VAR = {}; PEN = {}; hud.pen_tablo = {}; _kacan = null
	hud.var_bant = ""; hud.var_alt = ""; hud.var_kutu = "VAR"; hud.var_ekran = false; hud.tekrar_gizle = false; halka.visible = true
	if _var_yayin != null: _var_yayin.kapat()
	if _monitor: _monitor.visible = false
	if stadyum: stadyum.gol(false)
	toplayici.sifirla(); top.hiz = Vector3.ZERO; top.sahip = null; durum = "kapali"
	if has_meta("korner_atici"): remove_meta("korner_atici")
	if _ds_panel: _ds_panel.visible = false; _ds_anahtar = ""
	if ant_tur == "egitim": _egt_temizle()
	ant_tur = ""
	_hrk_temizle(); HRK = {}
	mv.oynat_dur()
	_panel_kapat()
	if ag_rol != "": oda_cik()
	hud.duraklat_simge = false
	_menu_goster()
	hizmet.aktif_simdi()   # sunucuda "maçta" görünmesin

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
	if mv:
		if tur in ["sut", "kafa"] and p != null: var sp: Array = get_meta("son_pas_yer", []); mv.sut(p, tur, sp[0] if sp.size() > 0 else null, sp[1] if sp.size() > 0 else Vector3.INF)
		mv.soz(tur, p)
	var v := {"dk": mac_dakika(), "ad": String(p.ad) if p != null else ""}
	for k in ek: v[k] = ek[k]
	ses.spk(tur, v)

func _kart_ses(tur: String, p):
	if tur == "sari" and p != null and not p.dis:   # 30 Ara: sarı kart gören itiraz eder (dosyada olup oynamayan hareket)
		get_tree().create_timer(0.3).timeout.connect(func(): if is_instance_valid(p) and not p.dis and p.kilit <= 0.2: p.tek("Itiraz", 1.6, 1.1))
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
	if son != null: _olay("post", son)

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
	_manken_temizle()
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
			for q in _korner_rol: q.position = _korner_rol[q]; q.hiz = Vector3.ZERO   # antrenmanda hücumcular yerinde başlar
		"serbest":
			var sn := Vector3(SAHA_X - (18.0 + randf() * 10.0), 0, randf_range(-14.0, 14.0))
			_duran_baslat("serbest", 1, sn); _manken_kur(sn)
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
	if basari and kontrol != null: veri.gelisim_antrenman(String(kontrol.havuz_id))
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
# ÇUBUK EKRANA GÖRE (28 Ara denetimi): yön sabit yayın açısına göre okunuyordu; "Arkadan" açısında yukarı itince oyuncu sola koşuyordu.
# Yayın / Yakın / Kuşbakışı: ekran yukarısı -z (değişmez). Arkadan: ekran yukarısı hücum yönü. Atıcı arkası kamerada kameranın baktığı yön.
func _kam_ileri() -> float: return hy(1) * (-1.0 if ag_rol == "konuk" else 1.0)
func _cubuk(j: Vector2) -> Vector2:
	if j == Vector2.ZERO: return j
	if _kam_dg > 0.5 and _duran_bekliyor(): var w := _kamera_dunya(j); return Vector2(w.x, w.z)
	if _kam_ad() != "arkadan": return j
	var f := _kam_ileri()
	return Vector2(-j.y * f, j.x * f)

func _kamera_dunya(j: Vector2) -> Vector3:
	var cam: Camera3D = get_viewport().get_camera_3d()
	var sag: Vector3 = cam.global_transform.basis.x if cam else Vector3(1, 0, 0)
	var ileri: Vector3 = -cam.global_transform.basis.z if cam else Vector3(0, 0, -1)
	sag.y = 0; ileri.y = 0
	return sag.normalized() * j.x + ileri.normalized() * -j.y

# PENALTI (saha.html duranCalistir 'penalti'): atıcının isabeti köşeyi, kalecinin gücü doğru köşeyi okuma olasılığını belirler.
# İnsan atıcı: top seçilen noktaya sapmasız gider. Kaleci: kullanıcıysa çubukla seçtiği yana, değilse tahminle; vuruştan 0,11-0,30 sn sonra atlar.
const NITELIK_VARSAYILAN := 0.4
func _penalti_vur(o, insan: bool, secim_z: float, guc: float, H := {}):
	var GH: float = Top.KALE_YARI
	var isb: float = o.nIsb
	var pz: float; var py: float
	if insan:
		pz = clamp(secim_z * GH * 1.05, -(GH + 1.4), GH + 1.4)
		py = clamp(0.3 + guc * 1.9, Top.R, Top.KALE_H + 0.6)
		if not H.is_empty(): pz = H.p.z; py = H.p.y   # halkanın gösterdiği nokta (saha.html PENALTI NİŞANI %100)
	else:
		pz = (-1.0 if randf() < 0.5 else 1.0) * GH * (0.35 + randf() * (0.5 + (1.0 - isb) * 0.45))
		py = 0.3 + randf() * 1.2
	var kale_x: float = hy(o.takim) * SAHA_X
	var sav = null
	for q in (dep if o.takim == 1 else ev):
		if q.mevki == "K" and not q.dis: sav = q
	_ist["sut"] += 1
	if not istat[o.takim].is_empty(): istat[o.takim].sut += 1
	_son_sut_takim = o.takim; _sut_no += 1; set_meta("son_sutcu", o)
	ses.vurus(0.8); _s("sut", o)
	_pen_bekle = 2.5
	o.tek("Sut_1", 0.6, 1.25); o.vurus_bekle = 0.4
	top.sahip = null
	if H.is_empty(): top.position = Vector3(o.position.x, Top.R, o.position.z) + o.ileri() * 0.45
	top.position.y = Top.R
	top.vur(_hedef_hiz(top.position, Vector3(kale_x, py, pz), 30.0 if H.is_empty() else 25.0 + 7.0 * clampf(guc, 0.0, 1.0)), Vector3.ZERO, o)
	if sav != null:
		var kk: float = sav.nKal
		var insan_gk: bool = sav.takim == 1 and not demo and not has_meta("oto") and sav == kontrol
		var sec = get_meta("pen_secim") if insan_gk and has_meta("pen_secim") else null
		if sav.takim == -1 and ag_rol == "host" and has_meta("pen_secim2"): sec = get_meta("pen_secim2")
		var oh = get_meta("pen_hedef") if insan_gk and has_meta("pen_hedef") else null
		remove_meta("pen_secim"); remove_meta("pen_secim2"); remove_meta("pen_hedef")
		var taraf: float; var boy: float
		if sec != null: taraf = sign(sec) if sec != 0.0 else 1.0; boy = 1.2 + abs(sec) * 2.2
		else:
			var dogru := randf() < 0.28 + kk * 0.42
			taraf = sign(pz) if dogru else -sign(pz); boy = min(3.4, abs(pz) * (0.8 + randf() * 0.35))
		var hedef_z: float = taraf * min(3.4, boy)
		if oh != null: hedef_z = clampf(oh.x, -3.4, 3.4); sav.set_meta("dal_y", clampf(oh.y, 0.1, Top.KALE_H))   # kaleci mavi halkanın olduğu yere atlar
		_macta_sonra((110.0 + (1.0 - min(1.0, kk)) * 190.0) / 1000.0, _pen_dal.bind(sav, hedef_z))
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

# ═════════════════════════ BECERİ VE TOP SÜRME ALIŞTIRMALARI (adım 10b) ═════════════════════════
# saha.html HRK_TURLER / hrkKur / hrkAdim / _hrkYeniAdim / _hrkSurusAdim / hrkSonuc / _hrkSeriSonuc / _hrkKaleCikis birebir:
# pasAlis (sarı halkadaki arkadaşa pas, 10'luk seri), slalom (7 kapı, kapı dışı +2 sn), kapiAvi (sırayla 8 kapı), hizSurus (45 m koridor),
# topKoruma (8,5 m'lik karede 20 sn), hedefSut (kalecisiz kalede hedef halka: hedef 3, kale 1 puan, 10 şut), kafa (kanattan orta, 10 orta),
# savunma (topla gelen rakibi ceza sahasına girmeden durdur). En iyi skorlar cihazda (user://hrk_eniyi.json).
const HRK_TURLER := ["pasAlis", "slalom", "kapiAvi", "hizSurus", "topKoruma", "hedefSut", "kafa", "savunma"]
const HRK_SERI := ["hedefSut", "kafa"]
const HRK_AD := {"pasAlis": "Pas isabeti", "slalom": "Slalom", "kapiAvi": "Kapı avı", "hizSurus": "Hızlı top sürme", "topKoruma": "Topu koru", "hedefSut": "Şut isabeti", "kafa": "Kafa vuruşu", "savunma": "Savunma"}
const HRK_HEDEFLER := [[-1, 1, "üst sol"], [1, 1, "üst sağ"], [-1, -1, "alt sol"], [1, -1, "alt sağ"], [0, 1, "üst orta"]]
var HRK := {}
var _hrk_nesne: Array = []
var _hrk_metin := ""

func _hrk_basla(tur: String):
	ant_tur = tur
	HRK = {"tur": tur, "faz": "yok", "t": 0.0, "deneme": 0, "basari": 0, "sureTop": 0.0, "puan": 0, "seriBitti": false, "kapi": 0, "ceza": 0.0, "kayipT": 0.0}
	_hrk_kur()

func _hrk_temizle():
	for m in _hrk_nesne:
		if is_instance_valid(m): m.queue_free()
	_hrk_nesne = []
	for o in oyuncular:
		o.remove_meta("hrk_hedef"); o.remove_meta("hrk_kilit")

func _hrk_halka(renk: Color, r: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = r * 0.78; t.outer_radius = r; t.rings = 28
	m.mesh = t; m.scale = Vector3(1, 0.05, 1)
	m.material_override = _malzeme(renk, 0.4, 1.2); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m); _hrk_nesne.append(m)
	return m

# ANTRENMAN SETİ (31 Ara, AZAT: "Antrenman setini uygula"): alıştırmaların konileri, slalom direkleri, diskleri, engelleri ve
# çeviklik merdiveni Model Üretme'nin antrenman_seti modelinden gelir (huni, slalom_diregi, disk, engel, merdiven).
var _ant_set: Node3D
func _ant_parca(ad: String, renk := Color(0, 0, 0, 0)) -> Node3D:
	if _ant_set == null or not is_instance_valid(_ant_set): _ant_set = preload("res://scripts/insan.gd").nesne("antrenman_seti")
	var kay: Node = _ant_set.find_child(ad, true, false)
	if kay == null: return Node3D.new()
	var n: Node3D = kay.duplicate(); n.position = Vector3.ZERO; n.name = "ant_" + ad; n.set_meta("ant", ad)
	if renk.a > 0.0:   # alıştırmanın rengi (ör. kapı avında sarı huni): dokunun üstüne renk verilir
		for mi: MeshInstance3D in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
			for si in mi.mesh.get_surface_count():
				var mt = mi.get_active_material(si)
				if mt is BaseMaterial3D: var mk: BaseMaterial3D = mt.duplicate(); mk.albedo_color = renk; mi.set_surface_override_material(si, mk)
	return n

func _hrk_koni(renk: Color, r: float, h: float, p: Vector3, ad := "huni") -> Node3D:
	var m := _ant_parca(ad, renk if ad == "huni" else Color(0, 0, 0, 0))
	if ad == "huni": m.scale = Vector3.ONE * clampf(h / 0.4, 1.4, 2.0)   # modelin 30 cm'lik hunisi alıştırmada biraz büyük görünsün
	m.position = Vector3(p.x, 0.0, p.z); add_child(m); _hrk_nesne.append(m)
	return m

# alıştırma alanının kenarında ısınma istasyonu: çeviklik merdiveni, üç engel, diskler
func _ant_istasyon(p: Vector3):
	var mr := _ant_parca("merdiven"); mr.position = p; mr.rotation.y = PI / 2.0; add_child(mr); _hrk_nesne.append(mr)
	for i in 3: var e := _ant_parca("engel"); e.position = p + Vector3(-2.0 + i * 1.4, 0, 2.4); add_child(e); _hrk_nesne.append(e)
	for i in 6: var dk := _ant_parca("disk"); dk.position = p + Vector3(-2.5 + i * 1.0, 0, -1.8 + (0.5 if i % 2 else 0.0)); add_child(dk); _hrk_nesne.append(dk)

func _hrk_gizle(o):
	o.dis = true; o.visible = false; o.position = Vector3(0, 0, -60.0); o.hiz = Vector3.ZERO

func _hrk_goster(o, p: Vector3, yon: Vector3):
	o.dis = false; o.visible = true; o.position = p; o.hiz = Vector3.ZERO; o.kayiyor = 0.0; o.dalis = 0.0; o.vurus_bekle = 0.0
	o.rotation.y = atan2(yon.x, yon.z)

# _hrkTopBasina: oyuncuyu topun arkasına, hedef yönüne dönük koyar
func _hrk_top_basina(c, bx: float, bz: float, gx: float, gz: float):
	var g := Vector3(gx, 0, gz).normalized()
	_hrk_goster(c, Vector3(bx, 0, bz) - g * 0.65, g)
	top.sahip = null; top.position = Vector3(bx, Top.R, bz); top.hiz = Vector3.ZERO; top.donus = Vector3.ZERO
	top.son_dokunan = c; _son_d = c

func _hrk_kur():
	_hrk_temizle(); _manken_temizle()
	_ant_kuruluyor = true
	durum = "oyun"; _ofs_temizle(); _dolayli = null; _penalti_vurucu = null; _pen_bekle = 0.0
	top.sahip = null; top.hiz = Vector3.ZERO; top.donus = Vector3.ZERO; top.golde = false; top.disarida = false
	for o in oyuncular: _hrk_gizle(o)
	var saha := ev.filter(func(p): return p.mevki != "K")
	var oyn = saha[6] if saha.size() > 6 else saha[0]                  # orta saha oyuncusu topu alır
	var d := 1.0
	_hrk_goster(oyn, Vector3(-14.0 * d, 0, 0), Vector3(d, 0, 0))
	top.position = Vector3(-14.0 * d + d * 0.9, Top.R, 0); top.son_dokunan = oyn; _son_d = oyn
	kontrol = oyn; HRK.atan = oyn
	var dep_saha := dep.filter(func(q): return q.mevki != "K")
	var dep_k = null
	for q in dep: if q.mevki == "K": dep_k = q
	match HRK.tur:
		"pasAlis":
			var yer := []
			var adaylar := saha.filter(func(p): return p != oyn).slice(0, 3)
			for i in adaylar.size():
				var p = adaylar[i]
				var ac := deg_to_rad(-50.0 + i * 50.0 + randf_range(-12.0, 12.0)); var r := 12.0 + randf() * 16.0
				var x := -14.0 * d + d * cos(ac) * r; var z: float = clamp(sin(ac) * r, -SAHA_Z + 4.0, SAHA_Z - 4.0)
				_hrk_goster(p, Vector3(x, 0, z), oyn.position - Vector3(x, 0, z)); p.set_meta("hrk_kilit", Vector3(x, 0, z)); yer.append(p)
			oyn.set_meta("hrk_kilit", Vector3(-14.0 * d, 0, 0))
			HRK.hedef = yer[randi() % yer.size()]
			var h := _hrk_halka(Color("#f2c230"), 1.6); h.position = Vector3(HRK.hedef.position.x, 0.04, HRK.hedef.position.z); HRK.halka = h
			_hrk_panel("Pas isabeti · %d/10" % (HRK.deneme + 1), "Sarı halkadaki arkadaşına pas at · isabet %d/%d" % [HRK.basari, HRK.deneme])
		"hedefSut":
			if HRK.seriBitti or HRK.deneme == 0: HRK.deneme = 0; HRK.basari = 0; HRK.puan = 0; HRK.seriBitti = false
			var u := 16.0 + randf() * 10.0; var bz0 := randf_range(-12.0, 12.0); var bx0 := d * (SAHA_X - u)
			_hrk_top_basina(oyn, bx0, bz0, d * SAHA_X - bx0, -bz0)
			var hd: Array = HRK_HEDEFLER[randi() % HRK_HEDEFLER.size()]
			HRK.hedefN = {"z": hd[0] * (Top.KALE_YARI - 0.75), "y": (Top.KALE_H - 0.62) if hd[1] > 0 else 0.62, "ad": hd[2]}
			var hm := _hrk_halka(Color("#f2c230"), 0.6); hm.scale = Vector3(1, 0.08, 1); hm.rotation = Vector3(0, 0, PI / 2)
			(hm.mesh as TorusMesh).inner_radius = 0.42
			hm.position = Vector3(d * (SAHA_X - 0.05), HRK.hedefN.y, HRK.hedefN.z); HRK.halka = hm
			var en_s := _hrk_en_iyi()
			_hrk_panel("Şut isabeti · şut %d/10" % (HRK.deneme + 1), "Hedef: %s köşe (3 puan, kale 1) · puan %d%s" % [hd[2], HRK.puan, (" · en iyi %d" % int(en_s)) if en_s > 0 else ""])
		"kafa":
			if HRK.seriBitti or HRK.deneme == 0: HRK.deneme = 0; HRK.basari = 0; HRK.puan = 0; HRK.seriBitti = false
			var fv = saha[9] if saha.size() > 9 else saha[saha.size() - 1]
			var kenar := 1.0 if randf() < 0.5 else -1.0
			var orc = saha[7] if saha.size() > 7 and saha[7] != fv else saha[1]
			if fv != oyn: _hrk_gizle(oyn)
			_hrk_goster(fv, Vector3(d * (SAHA_X - 10.0 - randf() * 3.0), 0, randf_range(-3.0, 3.0)), Vector3(d, 0, 0)); HRK.fvYer = fv.position
			kontrol = fv; HRK.atan = fv
			var ox := d * (SAHA_X - 11.0); var oz := kenar * (SAHA_Z - 9.0)
			_hrk_top_basina(orc, ox, oz, fv.position.x - ox, fv.position.z - oz); orc.set_meta("hrk_kilit", orc.position); HRK.ortaci = orc
			if dep_k: _hrk_goster(dep_k, Vector3(d * (SAHA_X - 1.0), 0, 0), Vector3(-d, 0, 0))
			HRK.vurdu = false; HRK.kafaIstek = false
			var en_k := _hrk_en_iyi()
			_hrk_panel("Kafa vuruşu · orta %d/10" % (HRK.deneme + 1), "Top yaklaşırken Şut'a bas · gol %d/%d%s" % [HRK.basari, HRK.deneme, (" · en iyi %d" % int(en_k)) if en_k > 0 else ""])
		"savunma":
			var df = saha[2] if saha.size() > 2 else oyn
			if df != oyn: _hrk_gizle(oyn)
			_hrk_goster(df, Vector3(-d * (SAHA_X - 22.0), 0, 0), Vector3(d, 0, 0)); kontrol = df; HRK.atan = df
			var at = dep_saha[8] if dep_saha.size() > 8 else dep_saha[0]
			var az := randf_range(-10.0, 10.0)
			_hrk_top_basina(at, -d * (SAHA_X - 42.0), az, -d, 0); at.set_meta("hrk_hedef", at.position); HRK.rakip = at; HRK.zigZ = az; HRK.zigT = 0.0
			top.sahip = at
			_hrk_panel("Savunma · deneme %d" % (HRK.deneme + 1), "Rakip birazdan topla geliyor")
		"kapiAvi":
			HRK.kapi = 0; HRK.kayipT = 0.0; HRK.kapiNesne = []; HRK.g = {}
			_hrk_kapi_yeni(oyn)
			var en_ka := _hrk_en_iyi()
			_hrk_panel("Kapı avı · deneme %d" % (HRK.deneme + 1), "Sarı konili kapıdan topla geç (her yönden) · 8 kapı%s" % ((" · en iyi %.1f sn" % en_ka) if en_ka > 0 else ""))
		"hizSurus":
			HRK.kayipT = 0.0; HRK.bas = -30.0 * d; HRK.bitis = 15.0 * d
			_hrk_goster(oyn, Vector3(HRK.bas - d * 0.9, 0, 0), Vector3(d, 0, 0)); top.position = Vector3(HRK.bas, Top.R, 0)
			for xi in 10:
				for z in [-3.0, 3.0]: _hrk_koni(Color("#35c3ff"), 0.24, 0.6, Vector3(HRK.bas + d * xi * 5.0, 0, z), "disk" if xi % 2 else "huni")
			var bh := _hrk_halka(Color("#2fae7a"), 2.2); bh.position = Vector3(HRK.bitis, 0.04, 0)
			var en_h := _hrk_en_iyi()
			_hrk_panel("Hızlı top sürme · deneme %d" % (HRK.deneme + 1), "Koridordan çıkmadan bitişe depar%s" % ((" · en iyi %.1f sn" % en_h) if en_h > 0 else ""))
		"topKoruma":
			HRK.kayipT = 0.0; HRK.kapT = 0.0; HRK.merkez = Vector3(-14.0 * d, 0, 0); HRK.yari = 8.5
			for k in [[-1, -1], [-1, 0], [-1, 1], [0, -1], [0, 1], [1, -1], [1, 0], [1, 1]]:
				_hrk_koni(Color("#ff7a1a"), 0.26, 0.7, HRK.merkez + Vector3(k[0] * HRK.yari, 0, k[1] * HRK.yari))
			var df2 = dep_saha[5] if dep_saha.size() > 5 else dep_saha[0]
			_hrk_goster(df2, HRK.merkez + Vector3(d * 7.5, 0, 6.0), Vector3(-d, 0, 0)); HRK.defBas = df2.position; df2.set_meta("hrk_hedef", HRK.defBas); HRK.def = df2
			_hrk_panel("Topu koru · deneme %d" % (HRK.deneme + 1), "Kareden çıkmadan topu 20 sn rakibe kaptırma")
		_:   # slalom
			HRK.kapilar = []; HRK.kapi = 0; HRK.ceza = 0.0; HRK.kayipT = 0.0
			for i in 7:
				var gx := -6.0 * d + d * i * 7.0; var gz := 5.0 if i % 2 else -5.0
				for o in [-1.7, 1.7]: _hrk_koni(Color("#ff7a1a"), 0.28, 0.75, Vector3(gx, 0, gz + o), "slalom_diregi")
				HRK.kapilar.append(Vector2(gx, gz))
			HRK.bitis = -6.0 * d + d * 7.0 * 7.0
			var bt := _hrk_halka(Color("#2fae7a"), 2.2); bt.position = Vector3(HRK.bitis, 0.04, 0)
			var en_sl := _hrk_en_iyi()
			_hrk_panel("Slalom · deneme %d" % (HRK.deneme + 1), "Kapılardan topla geç%s" % ((" · en iyi %.1f sn" % en_sl) if en_sl > 0 else ""))
	_ant_istasyon(Vector3(-14.0, 0, -SAHA_Z + 5.0))
	_ant_kuruluyor = false
	HRK.faz = "hazir"; HRK.t = 0.0
	HRK.sut_say = istat[1].sut + istat[-1].sut
	if demo or has_meta("oto"): kontrol = HRK.atan

func _hrk_kapi_yeni(o):
	for m in HRK.get("kapiNesne", []):
		if is_instance_valid(m): m.queue_free(); _hrk_nesne.erase(m)
	HRK.kapiNesne = []
	var px: float = o.position.x; var pz: float = o.position.z; var x := 0.0; var z := 0.0; var n := 0
	while true:
		x = -14.0 + randf_range(-18.0, 18.0); z = randf_range(-15.0, 15.0); n += 1
		var u := Vector2(x - px, z - pz).length()
		if n >= 40 or (u >= 9.0 and u <= 22.0): break
	var a := atan2(z - pz, x - px) + (randf() - 0.5) * 1.2
	var nx := cos(a); var nz := sin(a); var tx := -nz; var tz := nx
	for k in [-1.6, 1.6]: HRK.kapiNesne.append(_hrk_koni(Color("#f2c230"), 0.3, 0.8, Vector3(x + tx * k, 0, z + tz * k)))
	var h := _hrk_halka(Color("#f2c230"), 0.9); h.position = Vector3(x, 0.04, z); HRK.kapiNesne.append(h)
	HRK.g = {"x": x, "z": z, "nx": nx, "nz": nz, "tx": tx, "tz": tz, "once": null}

func _hrk_panel(baslik: String, satir: String):
	_hrk_metin = baslik + ("   " + satir if satir != "" else "")

func _hrk_en_iyi() -> float:
	if not FileAccess.file_exists("user://hrk_eniyi.json"): return 0.0
	var j = JSON.parse_string(FileAccess.get_file_as_string("user://hrk_eniyi.json"))
	return float(j.get(HRK.tur, 0)) if j is Dictionary else 0.0

func _hrk_en_iyi_yaz(deger: float):
	var j = {}
	if FileAccess.file_exists("user://hrk_eniyi.json"): j = JSON.parse_string(FileAccess.get_file_as_string("user://hrk_eniyi.json"))
	if not (j is Dictionary): j = {}
	j[HRK.tur] = deger
	var f := FileAccess.open("user://hrk_eniyi.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(j)); f.close()

# Süre rekoru (küçük iyidir)
func _hrk_rekor(sure: float) -> bool:
	var en := _hrk_en_iyi()
	var rekor: bool = en <= 0.0 or sure < en
	if rekor: _hrk_en_iyi_yaz(snappedf(sure, 0.1))
	return rekor

func _hrk_sonuc(basari: bool, metin: String):
	if HRK.faz == "sonuc": return
	HRK.deneme += 1
	if basari: HRK.basari += 1
	if HRK.tur == "pasAlis" and basari: HRK.sureTop += HRK.t
	if basari and HRK.get("atan") != null: veri.gelisim_antrenman(String(HRK.atan.havuz_id))
	HRK.faz = "sonuc"; HRK.t = 0.0
	if basari: ses.tribun(0.2, 1.4)
	else: ses.ohh(0.5)
	if HRK.tur == "pasAlis":
		var ort: float = HRK.sureTop / HRK.basari if HRK.basari > 0 else 0.0
		var puan := int(round(float(HRK.basari) / max(1, HRK.deneme) * 100.0))
		_hrk_panel(("✓ " if basari else "✗ ") + metin, "İsabet %d/%d (%%%d)%s%s" % [HRK.basari, HRK.deneme, puan, (" · ort. %.1f sn" % ort) if ort > 0.0 else "", " · seri bitti, yeniden" if HRK.deneme >= 10 else ""])
	else: _hrk_panel(("✓ " if basari else "✗ ") + metin, "Yeni deneme hazırlanıyor")
	_hrk_test("%s %s" % ["BASARI" if basari else "BASARISIZ", metin])

func _hrk_seri_sonuc(basari: bool, puan: int, metin: String):
	if HRK.faz == "sonuc": return
	HRK.deneme += 1
	if basari: HRK.basari += 1
	HRK.puan += puan
	if basari and HRK.get("atan") != null: veri.gelisim_antrenman(String(HRK.atan.havuz_id))
	HRK.faz = "sonuc"; HRK.t = 0.0; HRK.seriBitti = HRK.deneme >= 10
	if basari: ses.tribun(0.2, 1.4)
	else: ses.ohh(0.5)
	var en := _hrk_en_iyi(); var deger: float = HRK.basari if HRK.tur == "kafa" else HRK.puan; var rekor := false
	if HRK.seriBitti and deger > en: rekor = true; _hrk_en_iyi_yaz(deger)
	var ozet: String = ("Gol %d/%d" % [HRK.basari, HRK.deneme]) if HRK.tur == "kafa" else ("Puan %d · şut %d/10" % [HRK.puan, HRK.deneme])
	_hrk_panel(("✓ " if basari else "✗ ") + metin, ozet + ((" · YENİ REKOR!" if rekor else " · seri bitti" + ((" (en iyi %d)" % int(en)) if en > 0 else "")) if HRK.seriBitti else ""))
	_hrk_test("%s %s" % ["BASARI" if basari else "BASARISIZ", metin])

func _hrk_test(m: String):
	if has_meta("test_ant"): print("HRK %s %s  (%d/%d) vurdu=%s" % [HRK.tur, m, HRK.basari, HRK.deneme, HRK.get("vurdu", "-")])

# Top kaleye girdi ya da kale çizgisinden/yan çizgiden çıktı
func _hrk_kale_cikis(kale_ici: bool):
	match HRK.tur:
		"hedefSut":
			if kale_ici and HRK.faz == "ucusta":
				var H: Dictionary = HRK.hedefN
				var d1 := Vector2(top.position.z - H.z, top.position.y - H.y).length()
				if d1 < 0.62: _hrk_seri_sonuc(true, 3, "HEDEF! +3")
				else: _hrk_seri_sonuc(true, 1, "KALEDE +1")
			else: _hrk_seri_sonuc(false, 0, "DIŞARI")
		"kafa":
			if kale_ici and HRK.faz == "ucusta" and HRK.vurdu: _hrk_seri_sonuc(true, 1, "GOL!")
			else: _hrk_seri_sonuc(false, 0, "ORTA DOĞRUDAN GİRDİ (sayılmaz)" if kale_ici else "DIŞARI")
		"savunma":
			if kale_ici: _hrk_sonuc(false, "GOL YEDİN")
			else: _hrk_sonuc(true, "UZAKLAŞTIRDIN" if top.son_dokunan != null and top.son_dokunan.takim == 1 else "TOP DIŞARI ÇIKTI")
		_: _hrk_sonuc(false, "TOP DIŞARI ÇIKTI")
	top.hiz = Vector3.ZERO

# _ortaYukseklik: yatay u metrede topun yüksekliği (oyunun fiziği); ulaşamazsa -1
func _orta_yukseklik(vh: float, vy: float, u: float) -> float:
	var x := 0.0; var y := Top.R; var a := vh; var b := vy; var dt := 1.0 / 60.0
	for i in 400:
		b -= Top.G * dt
		var va := Vector2(a, b).length(); var kd: float = max(0.0, 1.0 - Top.HAVA * va * dt)
		a *= kd; b *= kd
		var nx := x + a * dt; var ny := y + b * dt
		if nx >= u: return y + (ny - y) * (u - x) / max(1e-6, nx - x)
		x = nx; y = ny
		if y < Top.R: return -1.0
	return -1.0

func _hrk_kafa_vur(o):
	HRK.kafaIstek = false; HRK.vurdu = true
	var gx: float = hy(o.takim) * SAHA_X
	var d := _kamera_dunya(hud.joy)
	var ux: float = gx - top.position.x
	var tz: float
	if abs(d.x) > 0.15 and d.x * hy(o.takim) > 0.0: tz = top.position.z + d.z / d.x * ux
	else: tz = -(Top.KALE_YARI - 0.8) if top.position.z > 0.0 else (Top.KALE_YARI - 0.8)
	var sap: float = max(0.05, 1.0 - o.nIsb) * 1.4
	tz = clamp(tz + randf_range(-1.0, 1.0) * sap, -(Top.KALE_YARI + 1.2), Top.KALE_YARI + 1.2)
	var ty: float = clamp(0.5 + randf() * 1.3, 0.3, Top.KALE_H + 0.4)
	top.sahip = null
	top.vur(_hedef_hiz(top.position, Vector3(gx, ty, tz), 15.0 + o.nSut * 3.0), Vector3.ZERO, o)
	o.tek("Kafa_1", 0.7); o.vurus_bekle = 0.4
	ses.vurus(0.45); _s("kafa", o)
	_ist["sut"] += 1; istat[1].sut += 1; _son_sut_takim = o.takim; _sut_no += 1; set_meta("son_sutcu", o)

# Alıştırma yapay zekâsı: hedefe koş (topu varsa sürerek); savunma rakibi ve top koruma rakibi
func _hrk_ai(o, dt: float):
	if o.has_meta("hrk_kilit"):
		var k: Vector3 = o.get_meta("hrk_kilit")
		o.position = Vector3(k.x, 0, k.z); o.hiz = Vector3.ZERO
		o.surus(dt, Vector3.ZERO, false); o.bak(top.position, dt)
		return
	var h: Vector3 = o.get_meta("hrk_hedef")
	var f: Vector3 = h - o.position; f.y = 0
	var toplu: bool = top.sahip == o
	var v: Vector3 = f.normalized() * min(f.length() * 3.0, 4.6 if toplu else 6.0) if f.length() > 0.3 else Vector3.ZERO
	o.surus(dt, v, toplu)
	if v.length() < 0.1: o.bak(top.position, dt)

func _hrk_adim(dt: float):
	if HRK.is_empty() or HRK.faz == "yok": return
	HRK.t += dt
	var sahip = top.sahip
	if HRK.faz == "sonuc":
		if HRK.t > (3.5 if HRK.seriBitti else 1.8):
			if HRK.tur == "pasAlis" and HRK.deneme >= 10: HRK.deneme = 0; HRK.basari = 0; HRK.sureTop = 0.0
			_hrk_kur()
		return
	var o = HRK.atan
	var hiz: float = Vector2(o.hiz.x, o.hiz.z).length() + Vector2(top.hiz.x, top.hiz.z).length()
	var topta: bool = sahip == o
	var thiz := Vector2(top.hiz.x, top.hiz.z).length()
	match HRK.tur:
		"pasAlis":
			if HRK.halka: HRK.halka.material_override.emission_energy_multiplier = 0.6 + 0.9 * (0.5 + 0.5 * sin(HRK.t * 6.0))
			# pasör kilitliyken top ayağının önünde onunla döner
			if HRK.faz == "hazir" and sahip == null and top.son_dokunan == o and thiz < 3.0 and o.position.distance_to(top.position) < 2.2:
				top.sahip = o
			if HRK.faz == "hazir" and sahip != o and thiz > 3.0: HRK.faz = "ucusta"; HRK.ucT = HRK.t
			if HRK.faz == "ucusta" and sahip != null and sahip != o: _hrk_sonuc(sahip == HRK.hedef, "İSABET" if sahip == HRK.hedef else "YANLIŞ OYUNCU"); return
			if HRK.faz == "ucusta" and sahip == o and HRK.t - HRK.ucT > 1.0: HRK.faz = "hazir"
			if HRK.t > 12.0: _hrk_sonuc(false, "SÜRE DOLDU")
		"hedefSut":
			if HRK.halka:
				var s2 := 1.0 + sin(HRK.t * 5.0) * 0.06; HRK.halka.scale = Vector3(s2, 0.08, s2)
			if HRK.faz == "hazir":
				if istat[1].sut + istat[-1].sut > HRK.sut_say and thiz > 6.0: HRK.faz = "ucusta"; HRK.ucT = HRK.t; return
				if HRK.t > 25.0: _hrk_seri_sonuc(false, 0, "ŞUT ÇEKMEDİN")
				return
			if HRK.t - HRK.ucT > 4.0 or (HRK.t - HRK.ucT > 0.8 and thiz < 1.2): _hrk_seri_sonuc(false, 0, "KAÇTI")
		"kafa":
			kontrol = o   # orta yapan topa sahipken kontrol ona geçmesin: kafa vuracak oyuncu kullanıcıda kalır
			if HRK.faz == "hazir":
				if hud.joy.length() < 0.2: o.position = Vector3(HRK.fvYer.x, 0, HRK.fvYer.z)
				if HRK.t > 1.4:   # orta: top oyuncunun hizasına geldiğinde baş yüksekliğinde (1,45 m) olacak şekilde
					var c = HRK.ortaci
					var dx: float = o.position.x - top.position.x; var dz: float = o.position.z - top.position.z
					var us: float = max(0.01, Vector2(dx, dz).length()); var vh: float = clamp(us * 0.95, 18.0, 28.0)
					var lo := 1.0; var hi := 30.0; var vy := 8.0
					for it in 32:
						vy = (lo + hi) / 2.0
						var y := _orta_yukseklik(vh, vy, us)
						if y < 0.0 or y < 1.45: lo = vy
						else: hi = vy
					top.sahip = null
					top.vur(Vector3(dx / us * vh, vy, dz / us * vh), Vector3.ZERO, c)
					c.tek("Pas", 0.6, 1.2); ses.vurus(0.5)
					HRK.faz = "ucusta"; HRK.ucT = HRK.t; HRK.vurdu = false; HRK.kafaIstek = has_meta("oto")
				return
			var yd := Vector2(top.position.x - o.position.x, top.position.z - o.position.z).length()
			if not HRK.vurdu and HRK.kafaIstek and yd < 1.5 and top.position.y > 0.5 and top.position.y < 2.6: _hrk_kafa_vur(o); return
			if not HRK.vurdu and sahip == o and HRK.t - HRK.ucT > 0.3: _hrk_seri_sonuc(false, 0, "TOPU KONTROL ETTİN · Şut'a top gelmeden bas"); return
			if sahip != null and sahip.mevki == "K": _hrk_seri_sonuc(false, 0, "KURTARIŞ"); return
			if HRK.t - HRK.ucT > 5.0 or (HRK.t - HRK.ucT > 1.6 and thiz < 1.5 and top.position.y < 0.4): _hrk_seri_sonuc(false, 0, "KAÇTI")
		"savunma":
			var A = HRK.rakip
			if HRK.faz == "hazir":
				A.set_meta("hrk_hedef", A.position)
				if HRK.t > 1.5: HRK.faz = "kosu"; HRK.t = 0.0; HRK.zigT = 0.0
				_hrk_panel("Savunma · deneme %d" % (HRK.deneme + 1), "Rakip birazdan topla geliyor · başarı %d/%d" % [HRK.basari, HRK.deneme])
				return
			HRK.zigT += dt
			if HRK.zigT > 1.4: HRK.zigT = 0.0; HRK.zigZ = clamp(A.position.z + (-1.0 if randf() < 0.5 else 1.0) * (3.0 + randf() * 5.0), -14.0, 14.0)
			if top.son_dokunan == A or top.son_dokunan == null: A.set_meta("hrk_hedef", Vector3(-(SAHA_X - 12.0), 0, HRK.zigZ))
			if (sahip != null and sahip.takim == 1) or (top.son_dokunan != null and top.son_dokunan.takim == 1): _hrk_sonuc(true, "TOPU KAPTIN · %.1f sn" % HRK.t); return
			if abs(A.position.x) > SAHA_X - 16.5 and abs(A.position.z) < 20.2 and top.son_dokunan == A: _hrk_sonuc(false, "CEZA SAHASINA GİRDİ"); return
			_hrk_panel("Savunma · %.1f sn" % HRK.t, "Ceza sahasına girmeden topu kap · başarı %d/%d" % [HRK.basari, HRK.deneme])
			if HRK.t > 25.0: _hrk_sonuc(true, "RAKİP İLERLEYEMEDİ")
		"topKoruma":
			var D = HRK.def
			if HRK.faz == "hazir":   # rakip, kullanıcı topu sürmeye başlayana (ya da 2,5 sn) kadar yerinde bekler
				D.set_meta("hrk_hedef", HRK.defBas)
				_hrk_panel("Topu koru · hazır", "Topu sürmeye başlayınca rakip baskıya gelir")
				if (topta and hiz > 0.5) or HRK.t > 2.5: HRK.faz = "kosu"; HRK.t = 0.0; HRK.kapT = 0.0; top.son_dokunan = o
				return
			D.set_meta("hrk_hedef", top.position)
			var m: Vector3 = HRK.merkez
			if max(max(abs(o.position.x - m.x), abs(o.position.z - m.z)), max(abs(top.position.x - m.x), abs(top.position.z - m.z))) > HRK.yari + 0.6: _hrk_sonuc(false, "KAREDEN ÇIKTIN"); return
			var dd := Vector2(top.position.x - D.position.x, top.position.z - D.position.z).length(); var od := Vector2(top.position.x - o.position.x, top.position.z - o.position.z).length()
			if sahip == D or (dd < 0.9 and od > dd + 0.2): HRK.kapT += dt
			else: HRK.kapT = max(0.0, HRK.kapT - dt * 2.0)
			if HRK.kapT > 0.3 or top.son_dokunan == D: _hrk_sonuc(false, "TOP KAPTIRILDI · %.1f sn" % HRK.t); return
			var kalan: float = max(0.0, 20.0 - HRK.t)
			_hrk_panel("Topu koru · %.1f sn" % kalan, "Kareden çıkmadan topu tut · başarı %d/%d" % [HRK.basari, HRK.deneme])
			if kalan <= 0.0: _hrk_sonuc(true, "TOPU KORUDUN")
		"hizSurus", "kapiAvi", "slalom":
			if HRK.faz == "hazir" and topta and hiz > 0.5: HRK.faz = "kosu"; HRK.t = 0.0
			if HRK.faz != "kosu": return
			if not topta:
				HRK.kayipT += dt
				if HRK.kayipT > (1.5 if HRK.tur == "hizSurus" else 2.0): _hrk_sonuc(false, "TOP KAYBEDİLDİ"); return
			else: HRK.kayipT = 0.0
			var en := _hrk_en_iyi()
			if HRK.tur == "hizSurus":
				if abs(o.position.z) > 3.2 or abs(top.position.z) > 3.4: _hrk_sonuc(false, "KORİDOR DIŞI"); return
				_hrk_panel("Hızlı top sürme · %.1f sn" % HRK.t, "%d m kaldı%s" % [max(0, int(round(HRK.bitis - o.position.x))), (" · en iyi %.1f" % en) if en > 0 else ""])
				if o.position.x - HRK.bitis >= 0.0 and topta: _hrk_sonuc(true, ("YENİ REKOR " if _hrk_rekor(HRK.t) else "BİTTİ ") + "%.1f sn" % HRK.t)
				elif HRK.t > 60.0: _hrk_sonuc(false, "SÜRE DOLDU")
			elif HRK.tur == "kapiAvi":
				var G: Dictionary = HRK.g
				var rx: float = o.position.x - G.x; var rz: float = o.position.z - G.z
				var a: float = rx * G.nx + rz * G.nz; var b: float = rx * G.tx + rz * G.tz
				if G.once != null and sign(a) != sign(G.once) and abs(b) < 1.6 and topta:
					HRK.kapi += 1; ses.tribun(0.08, 0.5)
					if HRK.kapi >= 8: _hrk_sonuc(true, ("YENİ REKOR " if _hrk_rekor(HRK.t) else "BİTTİ ") + "%.1f sn" % HRK.t); return
					_hrk_kapi_yeni(o)
				else: G.once = a
				_hrk_panel("Kapı avı · %.1f sn" % HRK.t, "Kapı %d/8%s" % [HRK.kapi, (" · en iyi %.1f" % en) if en > 0 else ""])
				if HRK.t > 120.0: _hrk_sonuc(false, "SÜRE DOLDU")
			else:   # slalom
				if HRK.kapi < HRK.kapilar.size():
					var k: Vector2 = HRK.kapilar[HRK.kapi]
					if o.position.x - k.x >= 0.0:
						if abs(o.position.z - k.y) > 1.7 or not topta: HRK.ceza += 2.0; ses.ohh(0.35)
						else: ses.tribun(0.08, 0.5)
						HRK.kapi += 1
				var sure: float = HRK.t + HRK.ceza
				_hrk_panel("Slalom · %.1f sn" % sure, "Kapı %d/7%s%s" % [min(HRK.kapi, 7), (" · ceza +%d sn" % int(HRK.ceza)) if HRK.ceza > 0 else "", (" · en iyi %.1f" % en) if en > 0 else ""])
				if HRK.kapi >= 7 and o.position.x - HRK.bitis >= -1.0 and topta: _hrk_sonuc(true, ("YENİ REKOR " if _hrk_rekor(sure) else "BİTTİ ") + "%.1f sn" % sure)
				elif HRK.t > 90.0: _hrk_sonuc(false, "SÜRE DOLDU")

# Pas isabetinde pas, çubuğun gösterdiği yöne en yakın (en çok 34°) alıcıya yerden gider; yardım başka alıcıya çevirmez,
# yön kimseyi göstermiyorsa top o yöne gider (isabetsiz pas). (saha.html _hrkPasVer)
func _hrk_pas_ver(o, yon: Vector3):
	if yon.length() < 0.1: yon = o.ileri()
	var en = null; var bd := 0.6; var a0 := atan2(yon.x, yon.z)
	for m in ev:
		if m == o or m.dis or not m.has_meta("hrk_kilit"): continue
		var a := wrapf(atan2(m.position.x - top.position.x, m.position.z - top.position.z) - a0, -PI, PI)
		if abs(a) < bd: bd = abs(a); en = m
	var h: Vector3 = en.position if en != null else top.position + yon.normalized() * 20.0
	var f: Vector3 = h - top.position; f.y = 0
	var u: float = max(0.01, f.length())
	var v0: float = min(oyn.yer_pas_hizi(u, oyn.pas_varis(u)), 26.0)   # oyunun yerden pas hızı (alıcıya ~5 m/sn varır)
	top.sahip = null
	top.vur(f / u * v0 + Vector3.UP * 0.3, Vector3.ZERO, o)
	o.tek("Pas", 0.45, 1.3); o.vurus_bekle = 0.3
	ses.vurus(0.3)

# TEST SÜRÜCÜSÜ (yalnız --oto): kullanıcının yerine alıştırmayı amacına uygun oynar
func _hrk_oto(o, dt: float):
	if HRK.is_empty() or HRK.faz == "sonuc":
		if o.has_meta("hrk_kilit"): _hrk_ai(o, dt)
		else: o.surus(dt, Vector3.ZERO, top.sahip == o)
		return
	var topta: bool = top.sahip == o
	var hedef := Vector3.ZERO
	match HRK.tur:
		"pasAlis":
			_hrk_ai(o, dt)
			if HRK.faz == "hazir" and HRK.t > 0.8 and topta: _pas(o, HRK.hedef.position - o.position)
			return
		"kafa":
			o.position = Vector3(HRK.fvYer.x, 0, HRK.fvYer.z); o.surus(dt, Vector3.ZERO, false); o.bak(top.position, dt); return
		"topKoruma":
			o.surus(dt, Vector3.ZERO, topta); return
		"hedefSut":
			if HRK.t > 0.6 and topta and HRK.faz == "hazir":
				_sut(o, 0.6, Vector3(0, 0, HRK.hedefN.z / 4.0))
				return
			hedef = top.position - o.position
		"savunma":
			hedef = top.tahmin(0.3) - o.position
		"slalom":
			if not topta: hedef = top.position - o.position
			elif HRK.kapi < HRK.kapilar.size():
				var k: Vector2 = HRK.kapilar[HRK.kapi]; hedef = Vector3(k.x + 2.5, 0, k.y) - o.position
			else: hedef = Vector3(HRK.bitis + 2.0, 0, 0) - o.position
		"hizSurus":
			hedef = (top.position - o.position) if not topta else Vector3(HRK.bitis + 3.0, 0, 0) - o.position
		"kapiAvi":
			if not topta: hedef = top.position - o.position
			else:
				var G: Dictionary = HRK.g
				var n := Vector3(G.nx, 0, G.nz)
				var yan: float = (o.position - Vector3(G.x, 0, G.z)).dot(n)
				hedef = Vector3(G.x, 0, G.z) - n * sign(yan) * 3.0 - o.position
	hedef.y = 0
	o.kos = false
	o.surus(dt, hedef.normalized() * (4.4 if topta else 7.0) if hedef.length() > 0.2 else Vector3.ZERO, topta)

# ═════════════════════════ AYARLARIN ETKİLERİ (adım 11) ═════════════════════════
var zor_kat := 1.0

# DİNAMİK ZORLUK (saha.html dinamikKatHesapla): yapay zekâya karşı son 5 maçın sonucuna ve gol farkına göre rakip ±%10
func dinamik_kat() -> float:
	if not ayarlar.al("dinamikZor", false): return 1.0
	var L: Array = _gecmis().filter(func(x): return x.get("tur") == "ai")
	L = L.slice(max(0, L.size() - 5))
	if L.size() < 2: return 1.0
	var p := 0.0
	for x in L:
		var f: float = float(x.get("ben", 0)) - float(x.get("rak", 0))
		p += sign(f) + clamp(f, -3.0, 3.0) * 0.15
	return snappedf(clamp(1.0 + p * 0.025, 0.9, 1.1), 0.001)

func _gecmis() -> Array:
	if not FileAccess.file_exists("user://gecmis.json"): return []
	var j = JSON.parse_string(FileAccess.get_file_as_string("user://gecmis.json"))
	return j if j is Array else []

func _gecmis_yaz(ben: int, rak: int):
	var L := _gecmis()
	L.append({"tur": "ai", "ben": ben, "rak": rak, "ts": int(Time.get_unix_time_from_system())})
	L = L.slice(max(0, L.size() - 30))
	var f := FileAccess.open("user://gecmis.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(L)); f.close()

# Manuel pas (saha.html pasManuel): top çubuğun yönüne gider; hız o yöndeki (±35°) en uygun arkadaşın uzaklığına göre; yoksa normal pas
func _pas_manuel(o, yon: Vector3):
	var d: Vector3 = (yon if yon.length() > 0.2 else o.ileri()); d.y = 0; d = d.normalized()
	var al = null; var al_u := 16.0; var en := 1e9
	for m in ev:
		if m == o or m.mevki == "K" or m.dis: continue
		var v: Vector3 = m.position - o.position; v.y = 0
		var u := v.length()
		if u < 3.0 or u > 55.0: continue
		var cs := v.dot(d) / u
		if cs < cos(0.62): continue
		var puan := u * (2.0 - cs)
		if puan < en: en = puan; al = m; al_u = u * cs
	if al == null: _pas(o, yon); return
	var v2: Vector3
	d = d.rotated(Vector3.UP, (maxf(0.0, 1.1 - o.nPas) * 1.2 + _hava_fizik().sapma) * (randf() - 0.5))
	v2 = d * oyn.yer_pas_hizi(al_u, oyn.pas_varis(al_u)) + Vector3.UP * 0.5
	_ist["pas"] += 1; istat[o.takim].pas += 1; mv.ekle(o, "pas"); set_meta("son_pas_yer", [o, o.position])
	_ofs_hesapla(o.takim, o)
	set_meta("son_pasci", o)
	ses.vurus(0.5 if al_u > 32.0 else 0.25); _s("uzunPas" if al_u > 32.0 else "pas", o)
	o.tek("Pas", 0.45, 1.3); o.vurus_bekle = 0.3
	oyn.pas_yolda(o, al, o.position + d * al_u); oyn.kilit = 0.28
	_sv = {"p": o, "al": al, "t": _zaman()}; top.vur(v2, Vector3.ZERO, o)
	if not demo: kontrol = al

func _kam_korner() -> bool: return ant_tur == "" and duran_tur == "korner" and _duran_bekliyor()
# KAMERA MODLARI (saha.html kameraModUygula): Yayın / Yakın / Arkadan / Kuşbakışı; görüş açısı kameranın gerçek uzaklığına göre
func _kamera_modu(yer: Vector3, bak: Vector3, fov: float) -> Array:
	var m: String = _kam_ad()
	if m == "yayin": return [yer, bak, fov]
	var b: Vector3 = top.position; var bz: float = clamp(b.z, -SAHA_Z, SAHA_Z); var s := 1.0
	var gen := 32.0
	if m != "kus" and _kam_korner():   # korner: aynı yönden, ceza sahası da görünecek kadar geriden
		var kx: float = signf(b.x) * SAHA_X; var hu: float = _kam_ileri()
		if m == "yakin": return [Vector3(kx * 0.88, 13.0, maxf(bz * 0.4, bz) + 13.0), Vector3(kx * 0.88, 0.8, bz * 0.45), 46.0]
		if signf(kx) == hu: return [Vector3(hu * (SAHA_X - 41.0), 12.5, bz * 0.50), Vector3(hu * (SAHA_X - 4.0), 0.8, bz * 0.62), 48.0]
		return [Vector3(-hu * (SAHA_X + 8.0), 10.0, bz * 0.62), Vector3(-hu * (SAHA_X - 14.0), 0.8, bz * 0.52), 62.0]
	match m:
		"yakin": yer = Vector3(clamp(b.x, -SAHA_X + 6.0, SAHA_X - 6.0), 6.2, bz + s * 15.0); bak = Vector3(b.x, 0.9, bz); gen = 32.0
		"arkadan":
			var y: float = _kam_ileri()
			yer = Vector3(clamp(b.x - y * 17.0, -SAHA_X - 8.0, SAHA_X + 8.0), 7.5, bz * 0.75); bak = Vector3(b.x + y * 12.0, 0.8, bz * 0.9); gen = 44.0
		"kus": yer = Vector3(clamp(b.x * 0.85, -SAHA_X + 10.0, SAHA_X - 10.0), 46.0, bz * 0.4 + s * 16.0); bak = Vector3(b.x * 0.9, 0, bz * 0.6); gen = 70.0
	var uz: float = max(5.0, yer.distance_to(bak))
	var vp := get_viewport().get_visible_rect().size
	var asp: float = vp.x / max(1.0, vp.y)
	var hf := 2.0 * atan(tan(atan((gen / 2.0) / uz)) / asp)
	return [yer, bak, clamp(rad_to_deg(hf), 30.0, 75.0)]

# ═════════════════════════ NİTELİKLER VE GELİŞİM (adım 12a) ═════════════════════════
# Her oyuncuya gücüne göre nitelik (saha.html nitelikAta); kendi takımında dizilişteki yer koduna göre mevki uyumu
func _nitelik_ata():
	var slotlar: Array = KadroEsitle.SAHA_SLOT.get(String(get_meta("ev_diz", "")), [])
	var uk := _takim_uyum_kat()
	for t in [1, -1]:
		var takim: Array = ev if t == 1 else dep
		for i in takim.size():
			var o = takim[i]
			Nitelik.ata(o, i, veri.havuz, veri.gelisim_ayar, slotlar[i] if t == 1 and i < slotlar.size() else "", uk if t == 1 else 1.0)
			o.ivme_kat = Nitelik.ivme(o)
			_nit_taban(o)
	_hiz_katlari()

func _hiz_katlari():
	var hh: float = _hava_fizik().hiz
	for q in ev + dep: q.hiz_kat = q.nHiz * _kond_carpan(q) * (zor_kat if q.takim == -1 else 1.0) * hh

const NIT_AD := ["nHiz", "nSut", "nPas", "nSur", "nKap", "nIsb", "nKal"]
func _nit_taban(o):
	o.nit0 = {}
	for k in NIT_AD: o.nit0[k] = o.get(k)
	var h = veri.havuz.get(o.havuz_id) if o.havuz_id != "" else null
	o.kaptan = h is Dictionary and h.get("kaptan") != null and h.get("kaptan") == h.get("sahip")
	o.kaptan_bant(o.kaptan)
	o.sakat = false
	var antr: bool = String(get_meta("kur_ant", "")) != "" or ant_tur != ""
	o.kond = 100.0 if antr else veri.guncel_kond(h)   # sahaBaslangicKond: maçlar arası yorgunluk

# kondCarpan: 100 → 1,00, 25 → 0,74; sakat ×0,55
func _kond_carpan(o) -> float:
	return (0.74 + (o.kond - 25.0) / 75.0 * 0.26) * (0.55 if o.sakat else 1.0)

# ── MORAL (saha.html MORAL): takım morali -1..1; tabanı son 5 lig sonucu, golle değişir, yavaşça tabana döner; nitelikler en çok ±%5 ──
var moral := {1: 0.0, -1: 0.0}
var moral_taban := {1: 0.0, -1: 0.0}
var _nit_t := 0.0
func _moral_sifirla(ant: String):
	if ant != "":
		moral = {1: 0.0, -1: 0.0}; moral_taban = {1: 0.0, -1: 0.0}; return
	moral_taban = {1: veri.takim_formu(String(get_meta("ev_tid", ""))), -1: veri.takim_formu(String(get_meta("dep_tid", "")))}
	moral = moral_taban.duplicate()

func _moral_gol(t: int):
	if ant_tur != "": return
	var fark: int = (skor[0] - skor[1]) * t
	moral[t] = min(1.0, moral[t] + 0.18 + (0.08 if fark == 0 else 0.0))   # eşitleyen gol daha çok moral verir
	moral[-t] = max(-1.0, moral[-t] - 0.22)

# moral + kaptan bandı (kaptan sahadayken pas ve şut ×1,02) + kondisyon → etkin nitelik ve hız
func _nit_guncelle():
	for t in [1, -1]:
		var takim: Array = ev if t == 1 else dep
		var mk: float = 1.0 + clamp(moral[t], -1.0, 1.0) * 0.05
		var kap: bool = false
		for q in takim:
			if q.kaptan and not q.dis: kap = true
		for q in takim:
			if q.nit0.is_empty(): continue
			for k in NIT_AD: q.set(k, q.nit0[k] * mk)
			if kap:
				q.nPas *= 1.02; q.nSut *= 1.02
	_hiz_katlari()

# kondisyonIsle: depar 0,82/sn yorar, hareket 0,25/sn, durunca 0,8/sn toparlanır (kaleci hariç)
func _kondisyon_adim(dt: float):
	if ant_tur != "" or durum != "oyun": return
	for q in ev + dep:
		if q.dis or q.mevki == "K": continue
		var d: float = -0.82 if q.hizli else (-0.25 if q.hareketli else 0.8)   # saha.html kondisyonIsle: kovalayan/depar, hareket, durma
		q.kond = clamp(q.kond + d * dt, 25.0, 100.0)
		if has_meta("kond_olc"):
			var m: Array = get_meta("kond_olc"); m[0 if d < -0.5 else (1 if d < 0.0 else 2)] += dt

# sakatlikVer: faulde nadiren; sakat oyuncu topallar, hakkı varsa en uygun yedekle ilk ölü topta değişir
func _sakatlik_ver(p):
	if p == null or not is_instance_valid(p) or p.mevki == "K" or p.sakat or p.dis or ant_tur != "" or ag_rol != "": return   # çevrimiçi maçta sakatlık olmaz (saha.html)
	p.sakat = true; mv.sakat[String(p.ad)] = 1; _hiz_katlari()
	hud.goster("SAKATLIK", 2.0)
	_bildir("🩹 %s sakatlandı" % String(p.ad))
	if saglik: saglik.cagir(p)
	var t: int = p.takim
	if deg_hak[t] - deg_kuyruk.filter(func(k): return k.p.takim == t).size() <= 0: return
	for k in deg_kuyruk:
		if k.p == p: return
	var liste: Array = yedekler[t]
	if liste.is_empty(): return
	var yi := deg_uygun_yedek(p)
	if yi >= 0: degisim_iste(p, yi)

# OYUNCU İSTATİSTİĞİ (saha.html OYIST): sahada kalınan süre, isabetli şut, başarılı pas, kapma, kurtarış → maç sonu gelişim XP'si
var oyist := {}
func _oyist(o, k: String, ek := 1.0):
	if o == null: return
	var a: Dictionary = oyist.get(o, {"sn": 0.0, "sutIs": 0, "pasOk": 0, "kap": 0, "kurt": 0, "id": ""})
	a[k] = a.get(k, 0) + ek; a["id"] = o.havuz_id
	oyist[o] = a
	if mv and k in ["pasOk", "kap"]: mv.ekle(o, k, ek)

# gelisimMacSonu: kendi takımın her oyuncusuna maçtaki katkısına göre XP (en çok 60); antrenman ve serbest maçta yok
func _gelisim_mac_sonu():
	if demo or ant_tur != "" or get_meta("mac_tur", "") == "serbest" or veri.profil == "": return
	var sonuc_ek := 8.0 if skor[0] > skor[1] else (4.0 if skor[0] == skor[1] else 0.0)
	var toplam: float = max(60.0, 2.0 * HALF)
	var harita := {}
	for o in oyist:
		var st: Dictionary = oyist[o]
		if o.takim != 1 or String(st.id) == "" or float(st.sn) < 30.0: continue
		var xp: float = 8.0 + 22.0 * min(1.0, st.sn / toplam) + 3.0 * st.sutIs + 0.4 * st.pasOk + 1.5 * st.kap + 2.0 * st.kurt + sonuc_ek
		harita[String(st.id)] = min(60, int(round(xp)))
	if has_meta("test_ant") or has_meta("dyaz"): print("GELISIM ", harita, " oyist ", oyist.values().map(func(a): return [a.id, int(a.sn), a.sutIs, a.pasOk, a.kap, a.kurt]))
	veri.gelisim_ekle(harita, "mac")

func _sutcu():
	return get_meta("son_sutcu") if has_meta("son_sutcu") else null

# takimUyumCarpan: birlikte oynadıkça artan takım uyumu (kullanicilar/<profil>/uyum) kendi takımında pas ve sürmeyi %96..%106 yapar; antrenmanda yok
func _takim_uyum_kat() -> float:
	if String(get_meta("kur_ant", "")) != "" or ant_tur != "" or veri.kayit.is_empty(): return 1.0
	var u = veri.kayit.get("uyum", {})
	if not (u is Dictionary): u = {}
	var ids := []
	for o in ev:
		if o.havuz_id != "": ids.append(o.havuz_id)
	if ids.is_empty(): return 0.96
	var t := 0.0
	for id in ids: t += min(1.0, float(u.get(id, 0)) / 10.0)
	return 0.96 + 0.10 * t / ids.size()

# sahaYorgunlukYaz: sahadaki ve oyundan çıkan kendi oyuncularımın maç sonu kondisyonu
func _yorgunluk_yaz():
	var l := []
	for q in ev:
		if not q.dis and q.havuz_id != "": l.append([q.havuz_id, q.kond])
	for c in cikanlar[1]:
		if String(c.get("id", "")) != "": l.append([c.id, float(c.get("kond", 100))])
	if has_meta("kond_olc"): print("KOND_OLC ", get_meta("kond_olc"))
	if has_meta("dyaz"): print("YORGUN ", l.map(func(x): return [x[0], int(x[1])]))
	veri.yorgunluk_yaz(l)

# HUD kondisyon kutusu (saha.html KONDİSYON / DEĞİŞİKLİK / MORAL)
func _hud_kond():
	if kontrol == null or ant_tur != "" or demo:
		hud.kond = -1.0; return
	hud.kond = kontrol.kond
	hud.deg_hak = deg_hak[1]
	var mv: float = moral[1]
	hud.moral = "Yüksek ▲" if mv > 0.33 else ("Düşük ▼" if mv < -0.33 else "Normal")

func _sakat_test():
	var p = ev[5]
	var once: float = p.hiz_kat
	_sakatlik_ver(p)
	print("SAKAT_TEST ad=%s sakat=%s hiz %.2f→%.2f kuyruk=%d" % [p.ad, p.sakat, once, p.hiz_kat, deg_kuyruk.size()])
	_degisim_uygula()
	print("SAKAT_TEST sonra ad=%s sakat=%s kond=%d hak=%d" % [p.ad, p.sakat, int(p.kond), deg_hak[1]])

# ── KALECİ TOPU ELİNDE (saha.html gkEldeAdim): top göğüs hizasında, rakip alamaz.
#    KURAL 12.3 (IFAB 2025/26): kaleci topu elinde 8 sn'den fazla tutarsa rakip, kalecinin bulunduğu tarafa en yakın köşeden korner kullanır.
func _kaleci_elde(g, dt: float):
	var hedef: Vector3 = g.position + g.ileri() * 0.34 + Vector3(0, 1.02, 0)
	top.position = top.position.lerp(hedef, clamp(16.0 * dt, 0.0, 1.0)); top.hiz = g.hiz
	if durum != "oyun" or ant_tur != "":
		g.remove_meta("elde_t"); return
	var t: float = float(g.get_meta("elde_t")) + dt
	g.set_meta("elde_t", t)
	if g == kontrol and not demo and not has_meta("oto"):   # son 3 saniyede geri sayım
		var kal := int(ceil(8.0 - t))
		if t > 5.0 and kal > 0 and kal != int(g.get_meta("elde_say", -1)):
			g.set_meta("elde_say", kal); hud.goster("KALECİ · %d sn içinde Pas ya da Şut" % kal, 0.9)
	if t > 8.0:
		g.remove_meta("elde_t"); g.remove_meta("elde_say")
		ses.duduk(false)
		hud.goster("8 SANİYE · KORNER", 1.6)
		_out_oldu(Vector3(-hy(g.takim) * (SAHA_X + 1.0), Top.R, (1.0 if g.position.z >= 0.0 else -1.0) * 10.0), g)

func _kullanici_kaleci_elde(dt: float, yon: Vector3):
	var g = kontrol
	if float(g.get_meta("elde_t")) > 0.35 and yon.length() > 0.1:   # ceza sahası içinde yürür; elle taşıyarak dışarı çıkamaz
		g.surus(dt, yon.normalized() * 4.2 * min(1.0, yon.length()), true)
		var kale: float = -hy(g.takim) * SAHA_X
		g.position.x = kale + clamp(g.position.x - kale, -15.9, 15.9)
		g.position.z = clamp(g.position.z, -19.6, 19.6)
	else:
		g.surus(dt, Vector3.ZERO, true)
	if hud.pas_bas:   # elle atış: en uygun arkadaşa
		hud.pas_bas = false
		g.remove_meta("elde_t"); g.remove_meta("elde_say")
		_pas(g, yon)
		g.tek("Pas", 0.45, 1.3)
	elif hud.sut_birakti >= 0.0:   # uzağa vuruş (yarım vole)
		var guc: float = hud.sut_birakti; hud.sut_birakti = -1.0
		g.remove_meta("elde_t"); g.remove_meta("elde_say")
		var k2 := 0.6 + minf(1.0, guc) * 0.4
		_kaleci_uzak(g, 16.0, 30.0 + k2 * 35.0, 22.0 + k2 * 30.0, yon.normalized() if yon.length() > 0.25 else Vector3(hy(g.takim), 0, 0), k2)

func _elde_test():
	var g = ev[0]
	durum = "oyun"
	g.position = Vector3(-hy(1) * (SAHA_X - 6.0), 0, 2.0)
	top.sahip = g; top.son_dokunan = g; g.set_meta("elde_t", 0.0); kontrol = g
	print("ELDE_TEST basla durum=%s" % durum)
	for i in 10:
		await get_tree().create_timer(1.0).timeout
		print("ELDE_TEST t=%d durum=%s tur=%s sahip=%s top_y=%.2f elde=%s" % [i + 1, durum, duran_tur, top.sahip.ad if top.sahip else "-", top.position.y, g.get_meta("elde_t", -1.0)])

# ═════════════════════════ HAKEMLER (adım 8c; saha.html hakemleriGuncelle / resmiHareket) ═════════════════════════
# Orta hakem siyah, yan hakemler sarı formalı; aynı oyuncu modeli. Oyun mantığında yer almazlar (oyuncular dizisinde değiller).
var hakem = null
var yan_hakemler := []
const YAN_Z := [SAHA_Z + 0.75, -SAHA_Z - 1.8]

func _hakemleri_kur(sahne: PackedScene):
	var hm := _forma(Color(0.106, 0.11, 0.125), Color(0.08, 0.082, 0.098), Color(0.106, 0.11, 0.125))
	var ym := _forma(Color(0.91, 0.84, 0.29), Color(0.106, 0.11, 0.125), Color(0.106, 0.11, 0.125))
	var konum := [Vector3(0, 0, 10), Vector3(-20, 0, YAN_Z[0]), Vector3(20, 0, YAN_Z[1])]
	for i in 3:
		var r = Oyuncu.new()
		r.takim = 0; r.mevki = "H"; r.name = "Hakem%d" % i
		add_child(r)
		r.kur(sahne, hm if i == 0 else ym)
		r.position = konum[i]; r.rotation.y = PI if i == 1 else 0.0
		r.hiz_kat = 1.0; r.ivme_kat = 0.4      # kalkış ~3,6 m/sn² (saha.html resmiHareket)
		r.set_meta("yh", konum[i])
		if i == 0: hakem = r
		else: yan_hakemler.append(r); r.bayrak_tak()

# resmiHareket: hedefe yaklaşırken yavaşlar; orta hakem hızlıyken koşu yönüne, yavaşken topa bakar; yan hakem yavaşken sahaya dönük yan adım atar
func _resmi_hareket(r, hedef: Vector3, hiz: float, dt: float, bak: Vector3, yan: bool):
	if r.kilit > 0.0 and String(r.simdiki).begins_with("h_"):   # kart, penaltı, VAR, bayrak hareketi sürerken durur
		r.surus(dt, Vector3.ZERO, false); r.isaret_adim(dt); return
	var d: Vector3 = hedef - r.position; d.y = 0
	var uz := d.length()
	var istenen := 0.0
	if uz > 0.35: istenen = min(hiz, uz * 1.25, 4.2 if (yan and uz < 6.0) else 99.0)
	r.kos = istenen > 5.0
	var once: float = r.rotation.y
	r.surus(dt, d.normalized() * istenen if uz > 0.01 else Vector3.ZERO, false)
	var sp: float = r.hiz.length()
	var b: Vector3 = bak - r.position; b.y = 0
	var hedef_aci: float = atan2(b.x, b.z) if b.length() > 0.1 else once
	var esik := 3.5 if yan else 3.0
	if sp > esik:
		var k: float = min(1.0, (sp - esik) / 1.5)
		hedef_aci = lerp_angle(hedef_aci, atan2(r.hiz.x, r.hiz.z), k)
	r.rotation.y = lerp_angle(once, hedef_aci, clamp(dt * 6.0, 0.0, 1.0))
	r.isaret_adim(dt)

# yumuşatılmış hedef (1 sn)
func _hk_yumusat(r, h: Vector3, dt: float, tau: float) -> Vector3:
	var y: Vector3 = r.get_meta("yh")
	y = y.lerp(h, 1.0 - exp(-dt / tau)); r.set_meta("yh", y)
	return y

# ofsayt çizgisi: savunan takımın son ikinci oyuncusu ya da top (hangisi kale çizgisine yakınsa); orta çizgiyi geçmez
func _ofs_cizgi_x(i: int) -> float:
	# i = 0: -x yarısı, 1: +x yarısı; o yarının kalesini savunan takım
	var sav: Array = ev if hy(1) * (-1.0 if i == 0 else 1.0) < 0.0 else dep
	var xs := []
	for q in sav:
		if not q.dis: xs.append(q.position.x)
	xs.sort()
	if i == 1: xs.reverse()
	var cz: float = xs[1] if xs.size() > 1 else 0.0
	var bx: float = top.position.x
	return clamp(min(cz, bx), -SAHA_X + 1.0, 0.0) if i == 0 else clamp(max(cz, bx), 0.0, SAHA_X - 1.0)

func _hakemler_adim(dt: float):
	var bx: float = top.position.x; var bz: float = top.position.z
	var sahip = top.sahip
	var ht: int = sahip.takim if sahip != null else (top.son_dokunan.takim if top.son_dokunan != null else 1)
	var yon: float = hy(ht)
	# ÇAPRAZ SİSTEM: hücum edenin 5 m gerisinde, topun o yarıdaki yan hakemin karşı tarafında ~12 m yanında
	var sy := -1.0 if bx < 0.0 else 1.0
	var tz: float = bz + sy * 12.0
	if abs(clamp(tz, -SAHA_Z + 4.0, SAHA_Z - 4.0) - bz) < 7.0: tz = bz - sy * 9.0
	var tx: float = bx - yon * 5.0
	var dt_tur := ""
	if durum == "duran" and duran_tur != "tac" and duran_oyuncu != null:
		var dd: float = hy(duran_oyuncu.takim)
		var gx: float = dd * SAHA_X
		var yan_s := -1.0 if bz > 0.0 else 1.0
		match duran_tur:
			"korner": tx = gx - dd * 17.0; tz = yan_s * 8.0; dt_tur = "k"
			"penalti": tx = gx - dd * 13.0; tz = (1.0 if bz >= 0.0 else -1.0) * 5.0 + (-5.0 if abs(bz) < 0.5 else 0.0); dt_tur = "p"
			"kale": tx = bx + dd * 42.0; tz = yan_s * 10.0; dt_tur = "g"
			"serbest":
				var baraj: Array = get_meta("baraj", [])
				if not baraj.is_empty():
					var u := Vector2(gx - bx, -bz).normalized()
					tx = bx + u.x * 6.0 + (-u.y) * 5.0 * yan_s; tz = bz + u.y * 6.0 + u.x * 5.0 * yan_s; dt_tur = "s"
		if dt_tur != "" and abs(tz - bz) < 2.0: tz += 3.0
	tx = clamp(tx, -SAHA_X + 5.0, SAHA_X - 5.0); tz = clamp(tz, -SAHA_Z + 4.0, SAHA_Z - 4.0)
	var Y := _hk_yumusat(hakem, Vector3(tx, 0, tz), dt, 1.0)
	var g := Y
	for q in oyuncular:   # oyuncuya basma
		if q.dis: continue
		var dv: Vector3 = g - q.position; dv.y = 0
		var dl := dv.length()
		if dl < 1.6: g += dv * ((1.6 - dl) / max(0.2, dl))
	var hp: Vector3 = hakem.position
	var uz_h := Vector2(g.x - hp.x, g.z - hp.z).length()
	var git: bool = hakem.get_meta("git", false)
	if (uz_h < 1.5) if git else (uz_h > 5.0): git = not git
	hakem.set_meta("git", git)
	var hz_h := 2.4 if uz_h < 8.0 else (4.6 if uz_h < 18.0 else 7.4)
	var hh: Vector3 = g if git else hp
	if not git:   # dururken üstüne gelen oyuncudan çekilir
		for q in oyuncular:
			if q.dis: continue
			var dv2: Vector3 = hp - q.position; dv2.y = 0
			var dl2 := dv2.length()
			if dl2 < 1.8: hh += dv2 * ((2.6 - dl2) / max(0.2, dl2))
	hakem.hiz_kat = hz_h / Oyuncu.SPRINT if hz_h > Oyuncu.KOSU else 1.0
	if VAR.is_empty(): _resmi_hareket(hakem, hh, hz_h, dt, top.position, false)   # VAR'da orta hakemi _var_adim yönetir
	# yan hakemler: kendi yarısında ofsayt çizgisi (0,4 m ölü bölge)
	var o0 := _ofs_cizgi_x(0); var o1 := _ofs_cizgi_x(1)
	if dt_tur == "k" or dt_tur == "p":
		if bx < 0.0: o0 = -SAHA_X + 0.5
		else: o1 = SAHA_X - 0.5
	for i in 2:
		var r = yan_hakemler[i]
		var hx: float = o0 if i == 0 else o1
		var px: float = r.position.x
		var yg: bool = r.get_meta("git", false)
		if (abs(hx - px) < 0.15) if yg else (abs(hx - px) > 0.4): yg = not yg
		r.set_meta("git", yg)
		if yg: r.set_meta("hx", hx)
		var hedef := Vector3(float(r.get_meta("hx", px)), 0, YAN_Z[i])
		r.hiz_kat = 8.0 / Oyuncu.SPRINT
		_resmi_hareket(r, hedef, 8.0, dt, Vector3(r.position.x, 0, 0), true)
		r.position.z = clamp(r.position.z, -36.5, 36.5)

# kartta hakem kolunu kaldırıp kartı gösterir
func _hakem_kart(renk: Color, p = null):
	var ki := -1 if p == null else (0 if p.takim == 1 else 1); var kad := "" if p == null else String(p.ad); var kno := "" if p == null else String(p.forma_no)
	hud.kart(renk, ki, kad, kno); ag_ol.yay("kr", {"c": "#" + renk.to_html(false), "i": ki, "ad": kad, "no": kno})
	if hakem: hakem.kart_goster(renk, 1.8)

# penaltıda kolunu penaltı noktasına uzatır
func _hakem_gosterir(nokta: Vector3):
	if hakem == null: return
	var d: Vector3 = nokta - hakem.position; d.y = 0
	if d.length() > 0.1 and hakem.tip >= hakem.INSAN: hakem.rotation.y = atan2(d.x, d.z)   # noktaya döner, kolunu uzatır
	if hakem.hakem_hareket("h_hakem_penalti", 1.6): return
	hakem.isaret((d.normalized() + Vector3(0, -0.15, 0)).normalized(), Vector3.ZERO, 2.2)

# ofsaytta YALNIZCA o yarıdaki yan hakem bayrağı havaya kaldırır
func _bayrak_kaldir(x: float):
	for i in yan_hakemler.size():
		if (x <= 0.0) if i == 0 else (x >= 0.0):
			if not yan_hakemler[i].hakem_hareket("h_yardimci_bayrak", 2.6): yan_hakemler[i].isaret(Vector3(-0.1, 1.0, 0.15), Vector3.ZERO, 2.6)

# TAÇ: topun çıktığı yarıdaki yan hakem bayrağı kaldırır, sonra taçı kullanacak takımın hücum yönüne indirir
func _yan_hakem_tac(x: float, takim: int):
	for i in yan_hakemler.size():
		if not ((x <= 0.5) if i == 0 else (x >= -0.5)): continue
		var r = yan_hakemler[i]
		r.isaret(Vector3(-0.1, 1.0, 0.15), Vector3.ZERO, 0.8)
		get_tree().create_timer(0.8).timeout.connect(func(): r.isaret(Vector3(hy(takim), 0.08, 0), Vector3.ZERO, 1.6))

func _var_pen_yok(m, i, agir: bool, n: Vector3):
	_olay("foul", i, {"player2": String(m.ad)}); _kart_ver(i, agir)
	hud.goster("PENALTI YOK · Faul ceza sahası dışında · serbest vuruş", 2.0)
	_duran_baslat("serbest", m.takim, n)

func _var_pen_var(m, i, agir: bool, spot: Vector3):
	_olay("pen_awarded", i, {"player2": String(m.ad)}); _kart_ver(i, agir)
	hud.goster("PENALTI · VAR: faul ceza sahası içinde", 2.0)
	_hakem_gosterir(spot)
	_duran_baslat("penalti", m.takim, spot)

func _var_sari(p):
	if p.sari >= 1: _kirmizi(p, p.sari); return
	p.sari += 1; istat[p.takim].sari += 1; _olay("yellow", p); _hakem_kart(Color("#f0c14b"), p); _kart_ses("sari", p)

# ═════════════════════════ KONUM KAYDI + VAR (adım 8d; saha.html VAR / varBaslat / varAdim / varOfsaytIncele) ═════════════════════════
# Kayıt: 30 Hz, son 5 sn — top konumu ve her oyuncunun x, z, yön açısı. VAR tekrarı ve gol tekrarı bundan oynatılır.
const KAYIT_HZ := 30.0
const KAYIT_KARE := 150
var _kayit := []
var _kayit_t := 0.0
var klipler := []   # maçın golleri: gol klibi kaydı için konum kayıtları (en çok 12)
var _klip
func klip():
	if _klip == null: _klip = preload("res://scripts/klip.gd").new(); add_child(_klip); _klip.kur(self)
	return _klip
func _klip_ekle(atan: int, ad: String):
	if _kayit.size() < 20 or demo: return
	if klipler.size() >= 12: klipler.pop_front()
	klipler.append({"kayit": _kayit.duplicate(), "ad": ad.strip_edges().split(" ")[-1] if ad.strip_edges() != "" else "", "dk": mac_dakika(), "skor": [skor[0], skor[1]], "kod": hud.kod.duplicate(), "renk": hud.renk.duplicate(), "yazi": hud.yazi.duplicate(), "gi": 0 if atan == 1 else 1, "ts": Time.get_ticks_msec()})

func _kayit_adim(dt: float, zorla := false):
	if (durum != "oyun" and not zorla) or ant_tur != "": return
	_kayit_t += dt
	if _kayit_t < 1.0 / KAYIT_HZ: return
	_kayit_t = 0.0
	var p := PackedFloat32Array()
	p.resize(oyuncular.size() * 3)
	for i in oyuncular.size():
		var q = oyuncular[i]
		p[i * 3] = q.position.x; p[i * 3 + 1] = q.position.z; p[i * 3 + 2] = q.rotation.y
	_kayit.append({"t": top.position, "p": p, "dis": oyuncular.map(func(q): return q.dis), "an": oyuncular.map(func(q): return q.an_kaydi())})
	if _kayit.size() > KAYIT_KARE: _kayit.pop_front()

# pas anının fotoğrafı (yan hakem 0,4 m payı göremez; VAR görür)
var _ofs_anlar := []
func _ofs_foto(t: int, d: float, cizgi: float, top_x: float, pasci):
	var sav := []
	for o in (dep if t == 1 else ev):
		if not o.dis: sav.append(o)
	sav.sort_custom(func(a, b): return a.position.x * d > b.position.x * d)
	_ofs_anlar.append({"takim": t, "d": d, "cizgi": cizgi, "top_x": top_x, "t": sure, "atan": pasci, "savunan": sav[1] if sav.size() > 1 else null,
		"poz": oyuncular.map(func(q): return [q, q.position.x, q.position.z, q.rotation.y]), "top": top.position})
	if _ofs_anlar.size() > 4: _ofs_anlar.pop_front()

func _var_ofs_incele(gt: int, golcu):
	if golcu == null or golcu.takim != gt: return null
	for i in range(_ofs_anlar.size() - 1, -1, -1):
		var sn: Dictionary = _ofs_anlar[i]
		if sn.takim != gt or sure - float(sn.t) > 15.0: return null
		if sn.atan == golcu: continue
		var e = null
		for r in sn.poz:
			if r[0] == golcu: e = r; break
		if e == null: return null
		var px: float = e[1] * sn.d; var fark: float = px - sn.cizgi
		return {"sn": sn, "golcu": golcu, "fark": fark, "ofsayt": px > 0.0 and px > sn.top_x and fark > 0.0, "sav_x": sn.cizgi * sn.d, "atk_x": e[1], "atk_z": e[2]}
	return null

# VAR AÇIK MI: ayar, maç oynanıyor, antrenman değil, önceki incelemeden 2 sn geçmiş
var VAR := {}
var _var_son := -99.0
var _kacan = null
func _var_uygun() -> bool:
	return bool(ayarlar.al("var", true)) and ant_tur == "" and VAR.is_empty() and durum in ["oyun", "duran"] and Time.get_ticks_msec() / 1000.0 - _var_son > 2.0

const VAR_BASLIK := {"gol": ["GOL", "GOL İNCELENİYOR"], "penalti": ["PENALTI", "OLASI PENALTI"], "kirmizi": ["KIRMIZI KART", "OLASI KIRMIZI KART"], "kacan": ["OLAY", "OLASI İHLAL"]}

# tur: gol | penalti | kirmizi | kacan; karar = {karar: onay|iptal, neden, ofsayt?}; onay/iptal kararın uygulanması
func _var_baslat(tur: String, onay: Callable, iptal: Callable, karar: Dictionary, kim: Dictionary):
	if hakem == null: (onay if karar.karar == "onay" else iptal).call(); return
	VAR = {"tur": tur, "onay": onay, "iptal": iptal, "karar": karar, "kim": kim, "faz": "bekle", "t": 0.0, "onceki": durum,
		"monitor": Vector3(4.5, 0, SAHA_Z + 1.9)}
	durum = "var"
	ses.duduk(false)
	hud.var_bant = "VAR KONTROLÜ"; hud.var_alt = VAR_BASLIK[tur][1]; hud.var_renk = Color("#8b5cf6")
	_var_monitor_kur()
	_s("var", kim.get("p"))
	if has_meta("test_ant") or has_meta("dyaz") or has_meta("var_test"): print("VAR basla tur=%s karar=%s neden=%s" % [tur, karar.karar, karar.get("neden", "")])

var _monitor: Node3D
var _mon_vp: SubViewport; var _mon_kam: Camera3D; var _mon_ekran: MeshInstance3D; var _mon_mat: ShaderMaterial; var _mon_yazi: Label3D
const MON_DON := 3   # modelin ekran UV'si 90° dönük: görüntü düz dursun diye çevrilir
# Monitör canlı görüntüsü: açıkken tekrar kamerasını izler; kapalıyken ekran karanlık ve "VAR" yazar
func _mon_canli(ac: bool):
	if _mon_vp == null: return
	_mon_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if ac else SubViewport.UPDATE_DISABLED
	_mon_mat.set_shader_parameter("t", _mon_vp.get_texture() if ac else null); _mon_mat.set_shader_parameter("acik", ac)
	_mon_yazi.visible = not ac
func _var_monitor_kur():
	if _monitor: _monitor.visible = true; return
	_monitor = Node3D.new(); add_child(_monitor)
	_monitor.position = Vector3(4.5, 0, SAHA_Z + 2.6)
	# 30 Ara: Model Üretme saha_var_monitor (ekranı sahaya dönük); eski kutular yalnız model yüklenemezse
	var vm: Node3D = preload("res://scripts/insan.gd").nesne("var_monitor")
	if vm != null:
		vm.rotation.y = PI; _monitor.add_child(vm)
		_mon_yazi = Label3D.new(); _mon_yazi.text = "VAR"; _mon_yazi.font_size = 64; _mon_yazi.modulate = Color("#c4b5fd"); _mon_yazi.position = Vector3(0, 1.18, -0.36); _mon_yazi.rotation.y = PI; _mon_yazi.outline_size = 0; _monitor.add_child(_mon_yazi)
		# 30 Ara (AZAT: "VAR ekranı, hakem izlerken pozisyonu canlı olarak gösterecek"): ekran yüzeyine tekrar kamerasının görüntüsü düşer.
		# Telefonu yormasın diye düşük çözünürlük ve yalnız hakem izlerken çizilir.
		_mon_vp = SubViewport.new(); _mon_vp.size = Vector2i(384, 216); _mon_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; _mon_vp.msaa_3d = Viewport.MSAA_DISABLED; _monitor.add_child(_mon_vp)
		_mon_kam = Camera3D.new(); _mon_kam.fov = 52.0; _mon_vp.add_child(_mon_kam)
		for mi: MeshInstance3D in vm.find_children("*", "MeshInstance3D", true, false):
			if String(mi.name).begins_with("ekran"):
				var em := ShaderMaterial.new(); em.shader = Shader.new(); em.set_shader_parameter("don", int(OS.get_environment("MON_DON")) if OS.get_environment("MON_DON") != "" else MON_DON)
				em.shader.code = "shader_type spatial;\nrender_mode unshaded;\nuniform sampler2D t : source_color, filter_linear;\nuniform bool acik = false;\nuniform int don = 1;\nvoid fragment(){ vec2 u = UV; if (don == 1) u = vec2(u.y, 1.0 - u.x); else if (don == 2) u = vec2(1.0 - u.x, 1.0 - u.y); else if (don == 3) u = vec2(1.0 - u.y, u.x); ALBEDO = acik ? texture(t, u).rgb * 1.08 : vec3(0.02, 0.02, 0.03); }"
				_mon_ekran = mi; _mon_mat = em; mi.material_override = em
		return
	var ayak := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(0.08, 1.2, 0.08); ayak.mesh = am; ayak.position.y = 0.6
	ayak.material_override = _malzeme(Color(0.12, 0.12, 0.14), 0.0, 0.0); _monitor.add_child(ayak)
	var ek := MeshInstance3D.new(); var em := BoxMesh.new(); em.size = Vector3(0.95, 0.6, 0.07); ek.mesh = em; ek.position.y = 1.45
	ek.material_override = _malzeme(Color(0.05, 0.05, 0.07), 0.0, 0.0); _monitor.add_child(ek)
	var yazi := Label3D.new(); yazi.text = "VAR"; yazi.font_size = 64; yazi.modulate = Color("#c4b5fd"); yazi.position = Vector3(0, 1.45, -0.04); yazi.rotation.y = PI
	yazi.outline_size = 0; _monitor.add_child(yazi)

var _var_geri := []
var _var_cizgi: Array = []
func _var_adim(dt: float):
	VAR.t += dt
	var mon: Vector3 = VAR.monitor
	for q in oyuncular:   # oyuncular yavaşça durur
		if not q.dis and not VAR.faz in ["izle", "gecis"]: q.surus(dt, Vector3.ZERO, q == top.sahip)
	match VAR.faz:
		"bekle":   # VAR odası inceliyor; hakem kulaklığını dinler
			if not VAR.has("kul"): VAR["kul"] = hakem.hakem_hareket("h_hakem_kulaklik", 4.0)
			_resmi_hareket(hakem, hakem.position, 0.0, dt, top.position, false)
			if VAR.t > 4.2:
				VAR.faz = "git"; VAR.t = 0.0
				hud.var_bant = "SAHA KENARI İNCELEMESİ"; hud.var_alt = "Hakem monitöre gidiyor"
				if not hakem.hakem_hareket("h_hakem_var", 1.6): hakem.isaret(Vector3(0.6, 0.9, 0), Vector3(-0.6, 0.9, 0), 1.0)
		"git":
			hakem.hiz_kat = 1.0
			_resmi_hareket(hakem, mon, 6.5, dt, mon + Vector3(0, 0, 1), false)
			if hakem.position.distance_to(mon) < 0.8 or VAR.t > 9.0:
				VAR.faz = "gecis"; VAR.t = 0.0
				gecis().oynat(Color("#6d3df0"), Color.WHITE, func():
					if VAR.get("faz", "") != "gecis": return
					VAR.faz = "izle"; VAR.t = 0.0
					hud.var_bant = "HAKEM POZİSYONU İZLİYOR"; hud.var_alt = "TEKRAR · YAVAŞ ÇEKİM"; hud.var_ekran = true
					_var_tekrar_hazirla(); VAR["kes"] = true; _mon_canli(true)
					var_yayin().ac("OFSAYT ÇİZGİSİ" if VAR.has("kam") else "TEKRAR · YAVAŞ ÇEKİM"))
		"gecis": _resmi_hareket(hakem, mon, 0.0, dt, mon + Vector3(0, 0, 1), false)
		"izle":
			_resmi_hareket(hakem, mon, 0.0, dt, mon + Vector3(0, 0, 1), false)
			_var_tekrar_adim(dt)
			if _mon_kam:   # monitörde tekrarın canlı görüntüsü; ilk 2,6 sn ve son 1,4 sn ana kamera hakemin omzunun üstünden monitörü gösterir
				var rk: Array = VAR.get("kam", VAR.get("kam_tek", []))
				if rk.size() >= 2: _mon_kam.global_position = rk[0]; _mon_kam.look_at(rk[1])
				var omuz: bool = VAR.t < 2.6 or VAR.t > 5.8
				if omuz != VAR.get("omuz", false): VAR["omuz"] = omuz; VAR["kes"] = true; hud.var_ekran = not omuz
			if VAR.t > 7.2:
				VAR.faz = "gecis"
				gecis().oynat(Color("#6d3df0"), Color.WHITE, func(): if VAR.get("faz", "") == "gecis": _var_karar_goster())
		"karar":
			_resmi_hareket(hakem, mon + Vector3(-3, 0, -8), 4.6, dt, top.position, false)
			if VAR.t > 2.8: _var_bitir()

var _var_yayin
func var_yayin():
	if _var_yayin == null:
		_var_yayin = preload("res://scripts/var_ekran.gd").new(); add_child(_var_yayin); _var_yayin.kur(self)
		if hizmet.var_ark is Texture2D: _var_yayin.ark = hizmet.var_ark; _var_yayin.ark_renk = hizmet.var_ark_renk
	return _var_yayin

func _var_karar_goster():
	_mon_canli(false)
	_var_tekrar_bitir()
	VAR.faz = "karar"; VAR.t = 0.0
	var ip: bool = VAR.karar.karar == "iptal"
	var b: Array = VAR_BASLIK[VAR.tur]
	match VAR.tur:
		"gol": hud.var_bant = "GOL İPTAL" if ip else "GOL GEÇERLİ"
		"penalti": hud.var_bant = "PENALTI YOK" if ip else "PENALTI"
		"kirmizi": hud.var_bant = "KART SARIYA ÇEVRİLDİ" if ip else "KIRMIZI KART"
		_: hud.var_bant = "KARAR DEĞİŞTİ" if ip else "İHLAL VAR"
	hud.var_alt = String(VAR.karar.get("neden", "")) if ip else String(VAR.kim.get("onay_alt", "Karar: " + b[0]))
	hud.var_renk = Color("#d8443a") if ip else Color("#2fae7a")
	hakem.isaret(Vector3(0.6, 0.9, 0), Vector3(-0.6, 0.9, 0), 1.2)
	ses.duduk(false); VAR["mvt"] = 1
	if has_meta("test_ant") or has_meta("dyaz") or has_meta("var_test"): print("VAR karar %s" % hud.var_bant)
	hud.var_ekran = false; VAR["kes"] = true; var_yayin().kapat()

func _var_bitir():
	var V := VAR; mv.var_karar(V)
	VAR = {}; _var_son = Time.get_ticks_msec() / 1000.0
	hud.var_bant = ""; hud.var_ekran = false
	_mon_canli(false)
	if _monitor: _monitor.visible = false
	durum = V.onceki
	(V.onay if V.karar.karar == "onay" else V.iptal).call()

# Tekrar: ofsayt incelemesinde pas anı dondurulur ve iki çizgi çekilir (mavi: son savunmacı, kırmızı: hücumcu);
# diğerlerinde son 3,5 sn yarı hızda oynatılır.
func _var_tekrar_hazirla():
	_var_geri = oyuncular.map(func(q): return [q.position, q.rotation.y, q.hiz, q.visible])
	VAR["top_geri"] = top.position
	var of = VAR.karar.get("ofsayt")
	if of != null:
		for r in of.sn.poz:
			var q = r[0]
			if q.dis: continue
			q.tekrar_poz(Vector3(r[1], 0, r[2]), r[3], 0.0, 1.0)
		top.position = of.sn.top
		_var_cizgi = [_cizgi(of.sav_x, Color("#3b82f6")), _cizgi(of.atk_x, Color("#ef4444"))]
		VAR["kam"] = [Vector3(of.atk_x, 13.0, SAHA_Z + 16.0), Vector3(of.atk_x, 0, of.atk_z * 0.4)]
	else:
		VAR["kare"] = max(0, _kayit.size() - 105)
		VAR["kf"] = float(VAR.kare)

func _cizgi(x: float, renk: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.09, 0.02, SAHA_Z * 2.0); m.mesh = b
	var mat := StandardMaterial3D.new(); mat.albedo_color = renk; mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.material_override = mat
	m.position = Vector3(x, 0.03, 0); add_child(m)
	return m

func _var_tekrar_adim(dt: float):
	if VAR.has("kam") or _kayit.is_empty() or not VAR.has("kf"): return
	var onceki := int(VAR.kf) if VAR.t >= 0.05 else -1
	VAR.kf = min(float(_kayit.size() - 1), VAR.kf + dt * KAYIT_HZ * 0.5)
	_kayit_kare(VAR.kf, onceki, 0.5)
	var c: Vector3 = top.position
	VAR["kam_tek"] = [Vector3(c.x - 9.0, 4.2, c.z + 11.0), c]

func _var_tekrar_bitir():
	for q in oyuncular: q.an_birak()
	for j in oyuncular.size():
		if j < _var_geri.size():
			var g: Array = _var_geri[j]
			var q = oyuncular[j]
			q.position = g[0]; q.rotation.y = g[1]; q.hiz = g[2]; q.visible = g[3]
	if VAR.has("top_geri"): top.position = VAR.top_geri
	for c in _var_cizgi: c.queue_free()
	_var_cizgi = []
	VAR.erase("kam"); VAR.erase("kam_tek")

# VAR kamerası: ofsayt incelemesinde yüksek yan açı, tekrarda topu izleyen alçak açı, diğer fazlarda hakemi izler
func _var_kamera(dt: float) -> bool:
	if not TEK.is_empty():
		if TEK.kam.size() > 2: kamera.position = TEK.kam[0]; kamera.fov = TEK.kam[2]; kamera.look_at(TEK.kam[1])
		return true
	if VAR.is_empty(): return false
	var yer: Vector3; var bak: Vector3
	if VAR.get("omuz", false) and _monitor:   # hakemin sağ omzunun üstünden monitöre: ekranda pozisyon oynar
		var mp: Vector3 = _monitor.global_position; bak = mp + Vector3(0, 1.15, 0); yer = mp + Vector3(0.9, 1.75, -1.6)
	elif VAR.has("kam"): yer = VAR.kam[0]; bak = VAR.kam[1]
	elif VAR.has("kam_tek"): yer = VAR.kam_tek[0]; bak = VAR.kam_tek[1]
	else:
		bak = hakem.position + Vector3(0, 1.2, 0); yer = bak + Vector3(-4.0, 3.0, 9.0).lerp(Vector3(-7.0, 3.2, -6.0), clampf((hakem.position.z - 10.0) / 14.0, 0.0, 1.0))   # kenara gelince saha tarafından bakar: tünel ve kulübe önünü kapatmaz
	kamera.position = yer if VAR.get("kes", false) else kamera.position.lerp(yer, clamp(dt * 3.0, 0.0, 1.0)); VAR["kes"] = false
	kamera.look_at(bak)
	return true

# hakemin kaçırdığı olay (saha.html varKacanKontrol): oyun durduğunda ya da 6 sn sonra; ceza sahası, sert ya da gol fırsatını engelleyen ihlal VAR'a gider
func _var_kacan_kontrol():
	if _kacan == null or not _var_uygun(): return
	var k: Dictionary = _kacan
	var gecen: float = sure - float(k.t)
	if not (durum == "duran" or gecen > 6.0): return
	_kacan = null
	if not (k.kutuda or k.agir or k.dogso == "dogso"): return
	var m = k.m; var i = k.i
	if k.kutuda:
		_var_baslat("kacan", _kacan_pen.bind(k), _bos, {"karar": "onay", "neden": ""}, {"p": i, "takim": m.takim, "onay_alt": "Ceza sahasında faul · penaltı"})
	else:
		_var_baslat("kacan", _kacan_serbest.bind(k), _bos, {"karar": "onay", "neden": ""}, {"p": i, "takim": m.takim, "onay_alt": "Kaçırılan ihlal cezalandırıldı"})

func _bos(): pass

func _kacan_pen(k: Dictionary):
	var m = k.m; var i = k.i
	_olay("pen_awarded", i, {"player2": String(m.ad)}); _kart_ver(i, k.agir, "dogsoSari" if k.dogso == "dogso" else "")
	_duran_baslat("penalti", m.takim, Vector3(hy(m.takim) * (SAHA_X - 11.0), 0, 0))

func _kacan_serbest(k: Dictionary):
	var m = k.m; var i = k.i
	_olay("foul", i, {"player2": String(m.ad)}); _kart_ver(i, true, "dogsoKirmizi" if k.dogso == "dogso" else "")
	if durum != "duran": _duran_baslat("serbest", m.takim, Vector3(clamp(k.x, -SAHA_X + 3, SAHA_X - 3), 0, clamp(k.z, -SAHA_Z + 2, SAHA_Z - 2)))

func _var_gol_test(gecerli: bool):
	durum = "oyun"
	var g = ev[9]
	var d := hy(1)
	var cizgi := 20.0
	var foto_x: float = (cizgi + (-0.3 if gecerli else 0.25)) * d
	var sav := []
	for q in dep: sav.append(q)
	_ofs_anlar = [{"takim": 1, "d": d, "cizgi": cizgi, "top_x": 5.0, "t": sure, "atan": ev[7], "savunan": dep[2],
		"poz": oyuncular.map(func(q): return [q, foto_x if q == g else (cizgi * d if q == dep[2] else q.position.x), q.position.z, q.rotation.y]), "top": Vector3(5.0 * d, 0.11, 0)}]
	g.position = Vector3(d * (SAHA_X - 8.0), 0, 1.0)
	top.son_dokunan = g; _onceki_d = ev[7]
	top.position = Vector3(d * (SAHA_X + 0.5), 0.5, 0.5)
	print("VAR_TEST gol cagir yon_k=%d" % yon_k)
	_gol_oldu(int(d) * yon_k)

func _var_faul_test(tur: String):
	durum = "oyun"
	var d := hy(1)
	var m = ev[9]; var i = dep[3]
	m.position = Vector3(d * (SAHA_X - 15.8), 0, 4.0)     # ceza sahası çizgisine 0,7 m
	i.position = m.position - Vector3(d * 0.8, 0, 0)
	hakem.position = Vector3(-d * 10.0, 0, -20.0)           # kaçan testi için uzakta
	if tur == "kirmizi":
		_kart_ver(i, true)
		_duran_baslat("serbest", 1, m.position)
	else:
		set_meta("avantaj_yok", true); _faul(m, i, true); remove_meta("avantaj_yok")
	print("VAR_TEST %s durum=%s tur=%s kacan=%s" % [tur, durum, duran_tur, _kacan != null])
	for k in 6:
		await get_tree().create_timer(4.0).timeout
		print("VAR_TEST t=%d durum=%s tur=%s olay=%s" % [(k + 1) * 4, durum, duran_tur, olaylar.slice(-2).map(func(o): return o.get("type", o.get("tur", "")))])

# ═════════ GOL TEKRARI (saha.html tekrarBasla): son ~3,3 sn 0,4 hızla; Pas ya da Şut ile geçilir; Ayarlar > Gol tekrarı ═════════
var TEK := {}
var _gecis
# Geçiş animasyonu YALNIZ pozisyon tekrarı ve VAR içindir (AZAT, 27 Ara): maç başında, tünelde, törende kullanılmaz
func gecis():
	if _gecis == null: _gecis = preload("res://scripts/gecis.gd").new(); add_child(_gecis)
	return _gecis

# "Tekrarı Geç" düğmesi ve kartı (saha.html torenGec / tekrarKart): online maçta tekrarı golü atan taraf geçer, diğeri kart görür
var _tek_kat: CanvasLayer
var _tek_gec: Button
var _tek_kart: Label
func _tekrar_dugme(goster: bool):
	if not goster:
		if _tek_kat: _tek_kat.visible = false
		return
	if _tek_kat == null:
		var T := preload("res://scripts/tema.gd")
		_tek_kat = CanvasLayer.new(); _tek_kat.layer = 3; add_child(_tek_kat)
		_tek_gec = Button.new(); _tek_gec.text = "Tekrarı Geç  ▶"; T.dugme_zemin(_tek_gec, T.kutu(Color(0.04, 0.055, 0.07, 0.72), 26, Color(1, 1, 1, 0.35), 24, 8), Color.WHITE, 20, T.Y8)
		_tek_gec.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); _tek_gec.offset_left = -206; _tek_gec.offset_right = -18; _tek_gec.offset_top = 14; _tek_gec.offset_bottom = 66; _tek_kat.add_child(_tek_gec)
		_tek_gec.pressed.connect(func():
			get_tree().call_group("ses", "tus"); _tek_gec.visible = false
			if ag_rol == "konuk": _ag_n["tgec"] = int(_ag_n.get("tgec", 0)) + 1; _ag_girdi_t = 1.0
			else: TEK["gec"] = true)
		var kp := PanelContainer.new(); kp.add_theme_stylebox_override("panel", T.kutu(Color(0.62, 0.09, 0.13, 0.92), 14, Color(1, 1, 1, 0.25), 18, 8)); kp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kp.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); kp.offset_top = 14; kp.grow_horizontal = Control.GROW_DIRECTION_BOTH; _tek_kat.add_child(kp)
		_tek_kart = T.yazi("", 15, Color.WHITE, T.Y7); _tek_kart.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kp.add_child(_tek_kart)
	var atan: int = _konuk_hak if ag_rol == "konuk" else -int(get_meta("gol_yiyen", -1)); var ofs: bool = _konuk_ofs_tk if ag_rol == "konuk" else TEK.has("ofs")   # ofsaytta serbest vuruşu kazanan, golde atan taraf geçer
	var gecer: bool = ag_rol == "" or (atan == 1) == (ag_rol == "host")
	_tek_gec.visible = gecer; _tek_kart.get_parent().visible = ag_rol != ""
	_tek_kart.text = ("Tekrarı geçebilirsin" if gecer else ("Rakip izliyor · tekrarı serbest vuruşu kazanan taraf geçebilir" if ofs else "Rakip izliyor · tekrarı golü atan taraf geçebilir"))
	_tek_kat.visible = true

func _gol_tekrar_basla() -> bool:
	if not bool(ayarlar.al("tekrar", true)) or _kayit.size() < 20 or ant_tur != "": return false
	var bas: int = max(0, _kayit.size() - 100); var son: Dictionary = _kayit[_kayit.size() - 1]
	TEK = {"kf": float(bas), "bas": float(bas), "bekle": true, "kam": [kamera.position, top.position], "xs": sign(son.t.x) if absf(son.t.x) > 0.01 else 1.0, "zs": sign(son.t.z) if absf(son.t.z) > 0.01 else 1.0}
	durum = "tekrar"
	hud.tekrar_gizle = true
	if has_meta("dyaz") or has_meta("var_test"): print("TEKRAR basla kare=%d sure=%.1f" % [_kayit.size(), sure])
	hud.pas_bas = false; hud.sut_birakti = -1.0
	var at: int = -int(get_meta("gol_yiyen", -1)); var r: Array = _boya_renk[at]
	gecis().oynat(r[0], r[1], func():
		if durum == "tekrar" and not TEK.is_empty(): TEK.bekle = false; hud.ekran_etiket = "TEKRAR"; hud.var_ekran = true; halka.visible = false; _tekrar_dugme(true))
	return true

func _gol_tekrar_bitir():
	halka.visible = true
	for q in oyuncular: q.an_birak()
	TEK = {}; hud.var_ekran = false; hud.tekrar_gizle = false; hud.ekran_etiket = "VAR · TEKRAR"
	hud.pas_bas = false; hud.sut_birakti = -1.0
	for q in oyuncular: q.visible = not q.dis
	durum = "gol"
	_degisim_uygula()
	_baslama_vurusu(get_meta("gol_yiyen", -1))
	_kam_otur = true

# Tekrar kamerası (saha.html _tekrarKameraUygula): kale arkası → kenardan yüksek takip → topu izleyen yakın çekim
func _tekrar_aci(u: float, xs: float, zs: float, b: Vector3) -> Array:
	if u < 0.34: return [Vector3(xs * (SAHA_X + 7.0), 2.4, b.z * 0.35 - zs * 3.0), Vector3(b.x, 1.0, b.z), 46.0]
	if u < 0.67: return [Vector3(b.x - xs * 4.0, 10.0, zs * (SAHA_Z + 6.0)), Vector3(b.x, 0.8, b.z), 40.0]
	return [Vector3(b.x - xs * 6.5, 2.3, b.z - zs * 4.5), Vector3(b.x, 0.9, b.z), 50.0]

func _gol_tekrar_adim(dt: float):
	if TEK.get("bekle", false) or TEK.get("bitiyor", false): return
	if TEK.has("ofs"): _ofs_tekrar_adim(dt); return
	var onceki := int(TEK.kf) if TEK.has("bir") else -1
	TEK["bir"] = true
	TEK.kf = minf(TEK.kf + dt * KAYIT_HZ * 0.4, _kayit.size() - 1.0)
	var gec: bool = TEK.get("gec", false)
	if ag_rol == "host" and int(get_meta("gol_yiyen", -1)) == 1 and _uzak.get("c") is Dictionary and _uzak_yeni(_uzak.c, "tgec") > 0: gec = true
	if TEK.kf >= _kayit.size() - 1 or gec:
		TEK["bitiyor"] = true; _tekrar_dugme(false)
		var r: Array = _boya_renk[-int(get_meta("gol_yiyen", -1))]
		gecis().oynat(r[0], r[1], func(): if durum == "tekrar": _gol_tekrar_bitir())
		return
	_kayit_kare(TEK.kf, onceki, 0.4)
	TEK.kam = _tekrar_aci((TEK.kf - TEK.bas) / maxf(1.0, _kayit.size() - TEK.bas), TEK.xs, TEK.zs, top.position)

# Kayıttaki kareyi sahneye uygular; iki kayıt karesi arasında konum ve yön yumuşakça ilerler
func _kayit_kare(kf: float, onceki: int, hiz: float):
	var i := int(kf); var u := kf - i
	var k: Dictionary = _kayit[i]; var pk: Dictionary = _kayit[max(0, i - 1)]; var gk: Dictionary = _kayit[mini(_kayit.size() - 1, i + 1)]
	var p: PackedFloat32Array = k.p; var pp: PackedFloat32Array = pk.p; var gp: PackedFloat32Array = gk.p
	for j in oyuncular.size():
		if j * 3 + 2 >= p.size(): continue
		var q = oyuncular[j]
		if i != onceki:
			q.visible = not k.dis[j]
			var h := Vector2(p[j * 3] - pp[j * 3], p[j * 3 + 1] - pp[j * 3 + 1]).length() * KAYIT_HZ
			if k.has("an") and k.an[j][0] != "": q.kilit = 0.0; q.kosu_egil(String(k.an[j][0]) in ["Kosu", "Top_Surme"], h)
			else: q.tekrar_poz(Vector3(p[j * 3], 0, p[j * 3 + 1]), p[j * 3 + 2], h, hiz)
		if k.has("an") and gk.has("an"): q.an_uygula(k.an[j], gk.an[j], u, i != onceki)
		q.position = Vector3(lerpf(p[j * 3], gp[j * 3], u), q.position.y, lerpf(p[j * 3 + 1], gp[j * 3 + 1], u)); q.rotation.y = lerp_angle(p[j * 3 + 2], gp[j * 3 + 2], u)
	top.position = k.t.lerp(gk.t, u)

# ═════════ BERABERLİKTE PENALTI ATIŞLARI (saha.html PEN / penAtis*) ═════════
# Lig dışı maç berabere biterse (Ayarlar > Penaltı atışları seçimine göre) takımlar sırayla 5'er atış kullanır; yetişemeyecek
# duruma düşen olursa erken biter; sonra tek atışlık sudden death. Atıcılar şut gücüne göre sıralanır. Rakip atarken kaleyi sen korursun.
# Skor değişmez (maç berabere kayıtlı kalır); sonuç maç sonu ekranında "Penaltılar 4 - 3".
var PEN := {}
func _pen_atis_gerekli() -> bool:
	if not PEN.is_empty() or skor[0] != skor[1] or ant_tur != "" or demo: return false
	var tur := String(get_meta("mac_tur", ""))
	if tur == "serbest" or tur == "lig": return false
	var s := String(ayarlar.al("penAtis", "kapali"))
	if has_meta("pen_zorla"): s = "hepsi"
	var arkadas: bool = tur == "arkadas"
	return s == "hepsi" or (s == "arkadas" and arkadas) or (s == "rastgele" and not arkadas)

func _pen_atis_baslat():
	PEN = {"a": [], "b": [], "sira": 0, "faz": "ara", "t": -1.4, "atici_sira": {1: 0, -1: 0}, "ani": false, "istat": istat.duplicate(true)}
	ses.duduk(true)
	_s("penSeriBas")
	hud.pen_tablo = {"a": [], "b": [], "baslik": "PENALTILAR", "ev": ev_ad, "dep": dep_ad}
	if has_meta("dyaz") or has_meta("pen_test"): print("PEN basla")

func _pen_atici_sec(t: int):
	var l := (ev if t == 1 else dep).filter(func(q): return q.mevki != "K" and not q.dis)
	l.sort_custom(func(x, y): return x.nSut > y.nSut)
	if l.is_empty(): return null
	var i: int = PEN.atici_sira[t]; PEN.atici_sira[t] = i + 1
	return l[i % l.size()]

func _pen_atis_kur():
	var t: int = 1 if PEN.sira % 2 == 0 else -1
	top.golde = false; top.disarida = false
	for o in oyuncular:
		if o.dis: continue
		o.position = o.taban; o.hiz = Vector3.ZERO; o.kayiyor = 0.0; o.dalis = 0.0; o.vurus_bekle = 0.0
	var atici = _pen_atici_sec(t)
	if atici == null: _pen_atis_bitir(); return
	set_meta("pen_atici", atici)
	_duran_baslat("penalti", t, Vector3(hy(t) * (SAHA_X - 11.0), 0, 0))
	remove_meta("pen_atici")
	if t == -1 and not has_meta("oto"):   # rakip atarken kontrol kendi kalecinde
		for q in ev:
			if q.mevki == "K": kontrol = q
	PEN.faz = "hazir"; PEN.t = 0.0; PEN.duran_vardi = durum == "duran"; PEN.atici = atici; PEN.gk_dokundu = false

func _pen_atis_adim(dt: float):
	PEN.t += dt
	match PEN.faz:
		"ara":
			if PEN.t > 0.0: _pen_atis_kur()
		"hazir":
			if durum == "duran": PEN.duran_vardi = true
			if PEN.duran_vardi and durum != "duran": PEN.faz = "ucusta"; PEN.t = 0.0; return
			if PEN.t > 40.0: _pen_sonuc("zaman")
		"ucusta":
			if top.sahip != null and top.sahip.mevki == "K": _pen_sonuc("kurtaris"); return
			var sd = top.son_dokunan
			if sd != null and sd.mevki == "K": PEN.gk_dokundu = true
			elif sd != null and (sd != PEN.atici or PEN.gk_dokundu): _pen_sonuc("kurtaris" if PEN.gk_dokundu else "kesildi"); return
			var hiz := Vector2(top.hiz.x, top.hiz.z).length()
			if PEN.t > 0.8 and hiz < 1.2 and top.position.y < 0.4: _pen_sonuc("kurtaris" if PEN.gk_dokundu else "kesildi"); return
			if PEN.t > 3.5: _pen_sonuc("zaman")
		"sonuc":
			if PEN.t > 1.8:
				if _pen_karar(): _pen_atis_bitir()
				else: PEN.faz = "ara"; PEN.t = 0.0

func _pen_sonuc(s: String):
	if PEN.faz != "ucusta" and PEN.faz != "hazir": return
	var gol := s == "gol"
	(PEN.a if PEN.sira % 2 == 0 else PEN.b).append(gol)
	PEN.sira += 1; PEN.faz = "sonuc"; PEN.t = 0.0
	top.hiz = Vector3.ZERO; durum = "duran"; durum_sure = 99.0   # top oynanmaz
	if gol: ses.tribun(0.25, 1.8)
	var et: String = "GOL!" if gol else ({"kurtaris": "KURTARIŞ!", "disari": "DIŞARI"}.get(s, "KAÇTI"))
	hud.pen_tablo = {"a": PEN.a, "b": PEN.b, "baslik": et, "ev": ev_ad, "dep": dep_ad}
	_s("penSeriGol" if gol else ("penSeriKurtaris" if s == "kurtaris" else "penSeriKacti"))
	if not PEN.ani and PEN.a.size() == 5 and PEN.b.size() == 5 and not _pen_karar(): PEN.ani = true; _s("penSeriAni")
	if has_meta("dyaz") or has_meta("pen_test"): print("PEN atis %d %s a=%s b=%s" % [PEN.sira, s, PEN.a, PEN.b])

# true: atışlar bitti. 5'er atış içinde biri yetişemezse erken biter; sonra çiftler halinde tek atış.
func _pen_karar() -> bool:
	var na: int = PEN.a.size(); var nb: int = PEN.b.size()
	var ga: int = PEN.a.count(true); var gb: int = PEN.b.count(true)
	if na <= 5 and nb <= 5:
		if ga > gb + (5 - nb) or gb > ga + (5 - na): return true
		if na == 5 and nb == 5: return ga != gb
		return false
	return na == nb and ga != gb

func _pen_atis_bitir():
	var ga: int = PEN.a.count(true); var gb: int = PEN.b.count(true)
	PEN.sonuc = [ga, gb]; PEN.faz = "bitti"
	istat = PEN.istat   # atışlar maç istatistiğine yazılmaz
	_s("penSeriBitti")
	hud.pen_tablo = {"a": PEN.a, "b": PEN.b, "baslik": "%s KAZANDI" % (ev_ad if ga > gb else dep_ad), "ev": ev_ad, "dep": dep_ad}
	if has_meta("dyaz") or has_meta("pen_test"): print("PEN bitti %d-%d" % [ga, gb])
	_macta_sonra(1.8, _pen_mac_bitir)

func _pen_mac_bitir():
	hud.pen_tablo = {}
	_mac_bitti()

# ═════════ HAVA DURUMU (saha.html HAVALAR / havaUygula / havaEfektleri) ═════════
# Görsel: gökyüzü, sis, ışık; yağmurda düşen damlalar + ıslak parlak çim + yağmur sesi; karda kar taneleri + karlı zemin + turuncu top.
# Projektörler (gece/akşam) ışığı yukarıdan, soğuk beyaz verir. Oynanışı değiştirmez. Ayarlar > Görüntü > Hava (varsayılan: gece).
var cevre: Environment
var cevre_dugum: WorldEnvironment
var gorunum   # scripts/gorunum.gd: ışık, gökyüzü, son işleme
var cim_mat: ShaderMaterial
var _yagis: Dictionary = {}
var _hava_su := ""
const HAVALAR := {
	"gunduz": {"ust": Color(0.32, 0.52, 0.82), "ufuk": Color(0.72, 0.8, 0.9), "gun": 0.72, "renk": Color(1.0, 0.96, 0.9), "ort": 0.62, "sis": 0.0, "aci": -52.0},
	"aksam": {"ust": Color(0.26, 0.27, 0.4), "ufuk": Color(0.7, 0.55, 0.48), "gun": 0.6, "renk": Color(1.0, 0.9, 0.8), "ort": 0.55, "sis": 0.0015, "aci": -40.0},
	"gece": {"ust": Color(0.02, 0.035, 0.08), "ufuk": Color(0.06, 0.09, 0.16), "gun": 0.55, "renk": Color(0.88, 0.92, 1.0), "ort": 0.58, "sis": 0.0, "aci": -68.0},
	"sisli": {"ust": Color(0.6, 0.65, 0.64), "ufuk": Color(0.62, 0.66, 0.65), "gun": 0.34, "renk": Color(0.95, 0.96, 0.97), "ort": 0.7, "sis": 0.0075, "aci": -55.0},
	"yagmur": {"ust": Color(0.27, 0.31, 0.36), "ufuk": Color(0.36, 0.4, 0.45), "gun": 0.32, "renk": Color(0.8, 0.85, 0.9), "ort": 0.62, "sis": 0.005, "aci": -58.0},
	"kar": {"ust": Color(0.7, 0.75, 0.8), "ufuk": Color(0.78, 0.81, 0.84), "gun": 0.4, "renk": Color(0.96, 0.97, 1.0), "ort": 0.68, "sis": 0.004, "aci": -55.0},
}
# HAVA OYNANIŞI ETKİLER (saha.html HAVA_FIZIK): surt yerde sürtünme, sekme/yatay sekme, hiz koşu hızı, sapma/uzunSapma pas sapması, kaleci tutma
const HAVA_FIZIK := {
	"gunduz": {"surt": 1.0, "sekme": 1.0, "yatay": 0.86, "hiz": 1.0, "sapma": 0.0, "uzunSapma": 0.0, "kaleci": 1.0},
	"aksam": {"surt": 1.0, "sekme": 1.0, "yatay": 0.86, "hiz": 1.0, "sapma": 0.0, "uzunSapma": 0.0, "kaleci": 1.0},
	"gece": {"surt": 1.0, "sekme": 1.0, "yatay": 0.86, "hiz": 1.0, "sapma": 0.0, "uzunSapma": 0.0, "kaleci": 1.0},
	"yagmur": {"surt": 0.7, "sekme": 0.72, "yatay": 0.95, "hiz": 0.97, "sapma": 0.035, "uzunSapma": 0.02, "kaleci": 0.88},
	"kar": {"surt": 1.65, "sekme": 0.5, "yatay": 0.72, "hiz": 0.9, "sapma": 0.04, "uzunSapma": 0.03, "kaleci": 0.95},
	"sisli": {"surt": 1.0, "sekme": 1.0, "yatay": 0.86, "hiz": 0.99, "sapma": 0.01, "uzunSapma": 0.09, "kaleci": 0.97},
}
var _hava_mac := ""        # maça özgü hava (oda havası / maç içi değişim); kullanıcının kendi ayarı değişmez, maç bitince geri döner
var _hava_ilk := ""
var _hava_arg := Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("--hava="))
func _hava_aktif() -> String:
	if _hava_arg.size() > 0: return _hava_arg[0].substr(7)
	var k := _hava_mac if _hava_mac != "" else String(ayarlar.al("hava", "gece"))
	return k if HAVALAR.has(k) else "gece"
func _hava_fizik() -> Dictionary:
	return HAVA_FIZIK.get(_hava_aktif(), HAVA_FIZIK.gunduz)
func _top_fizik_uygula():
	if top == null: return
	var f := _hava_fizik(); top.surt_k = f.surt; top.sekme_k = f.sekme; top.yatay_k = f.yatay

func _hava_uygula():
	if cevre == null or top == null or top.mesh == null or cim_mat == null: return
	if not HG.is_empty(): return   # kademeli geçiş sürerken görüntüyü geçiş yönetir
	_top_fizik_uygula()
	var k := _hava_aktif()
	if not HAVALAR.has(k): k = "gece"
	if k == _hava_su: return
	_hava_su = k
	gorunum.hava(k, k, 0.0)
	cim_mat.set_shader_parameter("islak", 1.0 if k == "yagmur" else 0.0)
	cim_mat.set_shader_parameter("kar", 1.0 if k == "kar" else 0.0)
	var tm: ShaderMaterial = top.mesh.material_override
	tm.set_shader_parameter("govde", Vector3(0.98, 0.45, 0.08) if k == "kar" else Vector3(0.95, 0.95, 0.95))   # karda turuncu top
	_yagis_kur("yagmur", k == "yagmur")
	_yagis_kur("kar", k == "kar")
	if ses: ses.yagmur(k == "yagmur")

func _yagis_kur(tur: String, acik: bool):
	if not acik:
		if _yagis.has(tur): _yagis[tur].emitting = false; _yagis[tur].visible = false
		return
	if _yagis.has(tur):
		_yagis[tur].visible = true; _yagis[tur].emitting = true; return
	var dusuk: bool = String(ayarlar.al("kalite", "orta")) == "dusuk"
	var p := CPUParticles3D.new()
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(SAHA_X + 30.0, 1.0, SAHA_Z + 28.0)
	p.position = Vector3(0, 30.0, 0)
	p.direction = Vector3(0, -1, 0); p.gravity = Vector3.ZERO
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if tur == "yagmur":
		p.amount = 2200 if dusuk else 5200
		p.lifetime = 1.35; p.initial_velocity_min = 20.0; p.initial_velocity_max = 28.0; p.spread = 4.0
		var b := QuadMesh.new(); b.size = Vector2(0.022, 0.62); p.mesh = b; p.amount = int(p.amount * 1.7)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 5.0; m.distance_fade_max_distance = 16.0
		var yg := Gradient.new(); yg.offsets = PackedFloat32Array([0.0, 0.35, 0.8, 1.0]); yg.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]); var yt := GradientTexture2D.new(); yt.gradient = yg; yt.fill_from = Vector2(0, 0); yt.fill_to = Vector2(0, 1); yt.width = 4; yt.height = 64
		m.albedo_texture = yt; m.albedo_color = Color(0.72, 0.78, 0.85, 0.3)
	else:
		p.amount = 4000 if dusuk else 11000
		p.lifetime = 12.0; p.initial_velocity_min = 1.6; p.initial_velocity_max = 3.4; p.spread = 18.0
		var q := QuadMesh.new(); q.size = Vector2(0.14, 0.14); p.mesh = q
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new(); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5); gt.width = 32; gt.height = 32
		m.albedo_texture = gt; m.albedo_color = Color(1, 1, 1, 0.95)
	p.material_override = m
	p.preprocess = p.lifetime
	add_child(p)
	_yagis[tur] = p

func _talimat_test():
	var eski = ayarlar.al("talimat", {})
	top.position = Vector3(hy(1) * 20.0, 0.11, 5.0)
	for t in [{}, {"1": "bindir", "4": "geride", "9": "derin", "10": "arkaya", "7": "kutuya"}]:
		ayarlar.yaz("talimat", t)
		print("TALIMAT %s" % [[1, 4, 7, 9, 10].map(func(i): return "%d:%s x=%.1f z=%.1f" % [i, _talimat(ev[i]), oyn.blok(ev[i], 1).x * hy(1), oyn.blok(ev[i], 1).z])])
	ayarlar.yaz("talimat", eski)

# kameraDegistir: sıradaki kamera açısı (yayın → yakın → arkadan → kuşbakışı), adı kısa süre görünür
const KAM_SIRA := [["yayin", "Yayın"], ["yakin", "Yakın"], ["arkadan", "Arkadan"], ["kus", "Kuşbakışı"]]
var _kam_mac := ""   # maç içinde düğmeyle seçilen açı: yalnız o maç; her maç Ayarlar'daki kamerayla (varsayılan geniş açılı Yayın) başlar
func _kam_ad() -> String: return _kam_mac if _kam_mac != "" else String(ayarlar.al("kamera", "yayin"))
func _kamera_degistir():
	var su := _kam_ad()
	var i := 0
	for j in KAM_SIRA.size():
		if KAM_SIRA[j][0] == su: i = j
	var y: Array = KAM_SIRA[(i + 1) % KAM_SIRA.size()]
	_kam_mac = y[0]
	hud.goster("Kamera: " + String(y[1]), 1.3)

# Ayarlar > Dokunmatik kontroller > Kontrol yerleşimini düzenle: menü gizlenir, maç ekranı düğmeleri sürüklenir
func kontrol_duzen_ac():
	if menu_katman: menu_katman.visible = false
	hud.visible = true; hud.savunma = false; hud.kaleci = false
	if not hud.duzen_bitti.is_connected(_kontrol_duzen_bitti): hud.duzen_bitti.connect(_kontrol_duzen_bitti)
	_duzen_once = {"dokSaydam": ayarlar.al("dokSaydam", 1.0), "dokBoyut": ayarlar.al("dokBoyut", 1.0)}
	hud.duzen_ac()

var _duzen_once := {}
func _kontrol_duzen_bitti(kaydet: bool, v: Dictionary):
	if kaydet: ayarlar.yaz("dokDuzen", v)
	else: for k in _duzen_once: ayarlar.yaz(k, _duzen_once[k])   # Vazgeç: parlaklık ve boyut da eski hâline döner
	hud.visible = oyun_acik
	if menu_katman: menu_katman.visible = true
	if menu and kaydet: menu._ac("ayarlar")

# ═════════ KONTROL SETİ (adım 11c; saha.html tb-sut/tb-kos/tb-pas/tb-mud/tb-kay, beceri, mudahale, kaleciCik, kontrol geçişi) ═════════
func _baski_kosulu(o = kontrol) -> bool:
	if o == null or durum != "oyun" or top.sahip == o: return false
	if Vector2(o.position.x - top.position.x, o.position.z - top.position.z).length() < 1.7: return false
	if top.sahip != null: return top.sahip.takim != o.takim and not top.sahip.has_meta("elde_t")
	return top.son_dokunan != null and top.son_dokunan.takim != o.takim

# rakip topla kalemize 32 m'den yakınken Pas düğmesi "Kaleci" olur
var _kaleci_cik_t := {1: 0.0, -1: 0.0}
func _kaleci_cik_kosulu(t := 1) -> bool:
	if (kontrol if t == 1 else kontrol2) == null or durum != "oyun" or demo: return false
	if top.sahip == null or top.sahip.takim == t or top.sahip.has_meta("elde_t"): return false
	return abs(top.position.x - (-hy(t) * SAHA_X)) < 32.0

func _kaleci_cik(t := 1):
	_kaleci_cik_t[t] = 1.6
	if t != 1: return
	hud.goster("Kaleci çıkıyor", 0.7)

const B_SURE := {"topuk": 0.42, "makas": 0.75, "roulette": 0.55}
# ÇALIM (saha.html beceri): yön yoksa dönerek geçer (roulette), geri çekersen topuk, yana makas; önündeki rakipleri bir kez geçme şansı
func _beceri(p, yon: Vector3):
	if p.mevki == "K" or p.has_meta("beceri") or float(p.get_meta("bcd", 0.0)) > _zaman(): return
	if p == kontrol: _egt_olay("beceri")
	var f: Vector3 = p.ileri()
	var tur := "roulette"; var yan := Vector3.ZERO
	if yon.length() > 0.3:
		var w: Vector3 = yon.normalized(); var dt_: float = w.dot(f)
		if dt_ < -0.45: tur = "topuk"
		elif dt_ < 0.55: tur = "makas"; yan = w
	if yan == Vector3.ZERO: yan = Vector3(-f.z, 0, f.x) * (1.0 if randf() < 0.5 else -1.0)
	p.set_meta("beceri", {"tur": tur, "t": 0.0, "sure": B_SURE[tur], "f": f, "yan": yan, "ry": p.rotation.y})
	p.set_meta("bcd", _zaman() + 1.1)
	var ba: String = {"topuk": "h_topuk_cekme", "makas": "h_makas", "roulette": "h_roulette"}[tur]   # 30 Ara: çalımın kendi hareketi (önceden yalnız gövde dönüyordu)
	if p.ap and p.ap.has_animation(ba): p.tek(ba, B_SURE[tur], p.ap.get_animation(ba).length / B_SURE[tur])
	var gecti := false
	for r in (dep if p.takim == 1 else ev):
		if r.dis or r.mevki == "K": continue
		if r.position.distance_to(p.position) > 3.2: continue
		var sans: float = clamp(0.42 + (p.nSur - 1.0) * 0.9 - (r.nKap - 1.0) * 0.6 + (0.08 if tur == "roulette" else 0.0), 0.15, 0.9)
		if randf() < sans: r.set_meta("kap_kilit", _zaman() + 0.95); gecti = true
	hud.goster({"topuk": "Topuk çekme", "makas": "Makas", "roulette": "Dönerek geçti"}[tur], 0.8)
	if gecti: _s("calim", p)

func _beceri_adim(p, dt: float):
	if not p.has_meta("beceri"): return null
	var B: Dictionary = p.get_meta("beceri")
	B.t += dt
	if B.t >= B.sure or durum != "oyun":
		p.remove_meta("beceri"); return null
	var u: float = B.t / B.sure
	var azami := 6.5
	match B.tur:
		"topuk":
			return -B.f * azami * (0.25 if u < 0.35 else 0.9)
		"makas":
			if u < 0.45: return B.f * azami * 0.35
			return (B.yan * 0.8 + B.f * 0.2).normalized() * azami * 1.25
	return B.f * azami * 0.85   # roulette

# AYAKTA MÜDAHALE (saha.html mudahale): rakip top sahibine 2,4 m içinde; başarı nKap / nSur'a bağlı; arkadan girerse çoğunlukla sert faul
func _mudahale(p):
	if float(p.get_meta("mud_cd", 0.0)) > _zaman(): return
	p.set_meta("mud_cd", _zaman() + 1.1)
	var s = top.sahip
	if s == null: return
	if s.has_meta("elde_t") and s.takim != p.takim: hud.goster("Kaleci topu tutuyor", 0.7); return
	if s.takim != p.takim and s.position.distance_to(p.position) < 2.4:
		var sans: float = clamp(0.62 * p.nKap / max(0.6, s.nSur), 0.2, 0.9)
		var rel: Vector3 = p.position - s.position; rel.y = 0
		var arkadan: bool = rel.dot(s.ileri()) < -0.5
		p.tek("h_ayakta_mudahale", 0.45, 2.0)   # 30 Ara: ayakta müdahale hareketi (önceden pas vuruşu oynuyordu)
		if randf() < sans:
			_ist["kapma"] += 1
			ses.vurus(0.2); _s("kapma", p); _oyist(p, "kap")
			var dy: Vector3 = p.hiz.normalized() if p.hiz.length() > 0.5 else p.ileri(); var mv2: Vector3 = p.position + dy * 0.8 - top.position; mv2.y = 0
			var mu := mv2.length(); var uz2: bool = p == kontrol2 and ag_rol == "host"
			if mu > 2.2 or top.position.y > 0.6 or uz2: top.position = p.position + dy * 0.7 + Vector3(0, Top.R, 0); mv2 = dy * 3.0
			else: mv2 = mv2 / maxf(mu, 0.05) * clampf(mu / 0.2, 4.0, 9.0) + dy * 1.5
			top.vur(mv2, Vector3.ZERO, p); p.vurus_bekle = 0.0; s.vurus_bekle = 1.0 if uz2 else 0.5; oyn.kilit = 0.18; p.ilk = true
			if uz2: top.sahip = p
			hud.goster("Top kapıldı", 0.8)
		elif arkadan and randf() < 0.6:
			_faul(s, p, true)
		else:
			hud.goster("Müdahale boşa gitti", 0.7)
	elif s.takim == p.takim and s != p and p.position.distance_to(top.position) < 2.0:   # top yanındaki arkadaştaysa kontrol ona geçer
		if p == kontrol2 and ag_rol == "host": kontrol2 = s
		elif p == kontrol and s.mevki != "K": kontrol = s

func _zaman() -> float:
	return Time.get_ticks_msec() / 1000.0

# KONTROL GEÇİŞİ (saha.html): top fiilen bir arkadaşın ayağındaysa kontrol ona geçer; değilse topa en yakın oyuncu
# (yeni aday 2,4 m'den yakınsa ya da eskisinden 3 m daha yakınsa). Kaleci topu ayağında tutarken kontrol kalecide kalır.
func _oto_kontrol():
	if demo or has_meta("oto") or durum != "oyun" or ant_tur != "" or not PEN.is_empty(): return
	if kontrol != null and kontrol.mevki == "K" and (top.sahip == kontrol or kontrol.position.distance_to(top.position) < 2.6): return
	if kontrol != null and kontrol.has_meta("beceri"): return
	var sh = top.sahip
	if sh != null and has_meta("pas_alici"): remove_meta("pas_alici")
	if sh == null and has_meta("pas_alici") and _zaman() - float(get_meta("pas_alici")[1]) < 3.0: return   # pas yoldayken kontrol alıcıda kalır
	if sh != null and sh.takim == 1 and sh.mevki != "K" and kontrol != sh:
		kontrol = sh; return
	var en = null; var ed := 1e9
	for q in ev:
		if q.dis or q.mevki == "K": continue
		var d: float = q.position.distance_to(top.position)
		if d < ed: ed = d; en = q
	if en == null or en == kontrol: return
	var eski: float = kontrol.position.distance_to(top.position) if kontrol != null and not kontrol.dis else 99.0
	if ed < 2.4 or eski - ed > 3.0: kontrol = en

func _kontrol_test():
	var d := hy(1)
	for tur in ["asirtma", "plase", "kontrollu", "normal"]:
		durum = "oyun"
		var p = ev[9]; kontrol = p
		p.position = Vector3(d * (SAHA_X - 20.0), 0, 3.0); p.rotation.y = atan2(d, 0); p.hiz = Vector3.ZERO
		top.sahip = p; top.position = p.position + Vector3(d * 0.5, Top.R, 0)
		_sut(p, 0.7, Vector3.ZERO, false, tur)
		var v: Vector3 = top.hiz
		await get_tree().create_timer(1.6).timeout
		print("KONTROL sut %s v=(%.1f,%.1f,%.1f) top_x=%.1f y=%.2f z=%.1f skor=%s" % [tur, v.x, v.y, v.z, top.position.x * d, top.position.y, top.position.z, skor])
	# çalım
	durum = "oyun"
	var c = ev[8]; kontrol = c
	c.position = Vector3(0, 0, 0); c.rotation.y = atan2(d, 0); top.sahip = c; top.position = c.position + Vector3(d * 0.5, Top.R, 0)
	dep[5].position = c.position + Vector3(d * 2.0, 0, 0.3)
	_beceri(c, Vector3.ZERO)
	print("KONTROL calim beceri=%s rakip_kilit=%s" % [c.get_meta("beceri", {}).get("tur", "-"), dep[5].has_meta("kap_kilit")])
	await get_tree().create_timer(0.8).timeout
	# ara pas
	durum = "oyun"; c.remove_meta("beceri")
	top.sahip = c; top.position = c.position + Vector3(d * 0.5, Top.R, 0); kontrol = c
	_pas(c, Vector3(d, 0, 0), "ara")
	print("KONTROL arapas alici=%s v=(%.1f,%.1f)" % [kontrol.ad, top.hiz.x * d, top.hiz.z])
	# müdahale
	await get_tree().create_timer(1.0).timeout
	durum = "oyun"
	var r = dep[6]; var m = ev[6]; kontrol = m
	r.position = Vector3(-d * 5.0, 0, 5.0); m.position = r.position + Vector3(d * 1.2, 0, 0)
	top.sahip = r; top.position = r.position
	var k := 0
	for i in 20:
		m.remove_meta("mud_cd"); top.sahip = r
		if i == 0: print("KONTROL dbg uz=%.2f sahip=%s takim r=%d m=%d cd=%s" % [r.position.distance_to(m.position), top.sahip.ad if top.sahip else "-", r.takim, m.takim, m.get_meta("mud_cd", -1)])
		_mudahale(m)
		if top.sahip == m: k += 1
	print("KONTROL mudahale 20 denemede %d kapma (beklenen ~%.0f)" % [k, 20 * clamp(0.62 * m.nKap / max(0.6, r.nSur), 0.2, 0.9)])

# ═════════════════════════ ÇEVRİMİÇİ MAÇ (adım 12; saha.html oda netkodu: odaNetBaslat / odaNetDurumYaz / odaNetGirdiYaz / odaUzakEylemIsle / _odaNetPaketAl / odaNetKareAdimla) ═════════════════════════
# YÖNETEN cihaz (host) bütün fiziği, yapay zekâyı, hakemi ve saati çalıştırır; ~12 kez/sn sahaOdalar/<kod>/net/durum yazar. KONUK simülasyon yapmaz:
# girdisini net/girdi'ye yazar (eylemler artan SAYAÇLARLA - kaybolmaz, iki kez işlenmez) ve gelen durumu uyarlanır bir tamponla geriden, iki paket
# arasında doğrusal ara değerle çizer. A takımı = ev (yönetenin oyuncusu), B takımı = dep (konuğun oyuncusu). Paket biçimi saha.html ile aynı alanlar.
var canli: Node
var ag_rol := ""                 # "" | "host" | "konuk"
var ag_kod := ""
var ag_oda := {}
var kontrol2 = null              # yönetende: konuğun kontrol ettiği B oyuncusu
var _ag_dinle = null
var _ag_yaz_t := 0.0
var _ag_girdi_t := 0.0
var _uzak := {}
var _uzak_al := -99.0
var _uzak_sayac = null
var _uzak_sut := false
var _uzak_sut_t := 0.0
var _ag_n := {}                  # konuk: eylem sayaçları
var _ag_sut_bas := false
var _ag_st := ""
var _ag_son_gonder := 0.0
var _ag_tampon := []
var _ag_ofs = null
var _ag_ekler := []
var _ag_gecikme := 150.0
var _ag_son_t := 0.0
var _ag_son_al := 0.0
var _uzak_tampon := {}            # konuğun top gelmeden bastığı şut
var _ag_bitti_goster := false
var _ag_duran_imza := ""

func _ag_kur():
	if canli: return
	canli = load("res://scripts/canli.gd").new(); add_child(canli); canli.kur(veri)

# oda: sahaOdalar/<kod> verisi; sahibim: odayı ben mi kurdum
func ag_mac_baslat(kod: String, oda: Dictionary, sahibim: bool):
	_kam_mac = ""
	_ag_kur()
	if String(oda.get("simHost", "sahip")) == "konuk":   # GÜÇLÜ CİHAZ YÖNETİR: yöneten giren cihazsa A takımı onundur (saha.html _odaTers / _odaAlan)
		oda = oda.duplicate(); for x in ["", "Ad", "Takim", "Taraf", "Kadro", "Puan"]: var g = oda.get("sahip" + x); oda["sahip" + x] = oda.get("konuk" + x); oda["konuk" + x] = g
		sahibim = not sahibim
	ag_kod = kod; ag_oda = oda; _rov_bas = maxf(float(oda.get("basTs", 0)), float(oda.get("rovansBasla", 0))); _rov_ben = false
	_lig_baglam(oda)
	if has_meta("lig_lobi"): remove_meta("lig_lobi")
	ag_rol = "host" if sahibim else "konuk"
	_oda_mac_dinle.call_deferred()
	var bul := func(tid): return veri.takimlar.filter(func(t): return t.id == String(tid))
	var a_l: Array = bul.call(oda.get("sahipTakim", "")); var b_l: Array = bul.call(oda.get("konukTakim", ""))
	var A: Dictionary = a_l[0] if a_l.size() else (veri.takimlar[0] if veri.takimlar.size() else {})
	var B: Dictionary = b_l[0] if b_l.size() else (veri.takimlar[1] if veri.takimlar.size() > 1 else A)
	if A.id == B.id and veri.takimlar.size() > 1: B = veri.takimlar.filter(func(t): return t.id != A.id)[0]
	set_meta("kur_ant", "")
	A = A.duplicate(); B = B.duplicate(); _oda_kadro_uygula(A, oda.get("sahipKadro"), sahibim); _oda_kadro_uygula(B, oda.get("konukKadro"), false)
	_takimlari_kur(A, B)
	menu_katman.visible = false
	hud.visible = true
	sure_ayarla(float(oda.get("sureDk", veri.mod_suresi("lig" if lig_fk != null else "arkadas"))))
	_mac_sifirla()
	hud.duraklat_simge = true
	zor_kat = 1.0
	set_meta("mac_tur", "lig" if lig_fk != null else "arkadas"); set_meta("ikinci_oto", true)   # lig maçında penaltı atışı olmaz
	if oda.get("hava") != null: _hava_mac = String(oda.hava); _hava_uygula(); _hava_ilk = _hava_mac
	_moral_sifirla("arkadas_ag")
	_nit_guncelle()
	ag_ol.basla(); ses.mac_ortami(true); ses.anlatim = true; _uzak_tampon = {}; _kaleci_cik_t = {1: 0.0, -1: 0.0}; VK = {}; _vk_pas = []
	_ag_tampon = []; _ag_ofs = null; _ag_ekler = []; _ag_son_t = 0.0; _ag_bitti_goster = false
	_uzak = {}; _uzak_al = -99.0; _uzak_sayac = null; _uzak_sut = false; _ag_n = {}; _ag_sut_bas = false
	if _ag_dinle: _ag_dinle.durdur(); _ag_dinle = null
	var kok := "sahaOdalar/%s/net" % kod
	if ag_rol == "host":
		kontrol2 = _en_yakin(dep); _uzak_dg = 0
		_ag_dinle = canli.dinle(kok + "/girdi")
		_ag_dinle.degisti.connect(_ag_girdi_al)
		_baslama_vurusu(-1, false)
	else:
		kontrol = null
		_ag_dinle = canli.dinle(kok + "/durum")
		_ag_dinle.degisti.connect(_ag_paket_al)
		durum = "baslama"; durum_sure = 99.0
	ag_ek.basla(kod, ag_rol); _ag_dg = null
	remove_meta("hukmen")
	var ev_b: bool = lig_fk != null and not lig_fk.benTarafHome   # lig maçı: ev sahibinin stadı; arkadaş maçı: tarafsız
	_stat_uygula(stadyum.takim_temasi(String((B if ev_b else A).get("ad", ""))) if lig_fk != null else "notr", ev_b)
	# maç öncesi ekranı iki cihazda da açılır (15 sn sonra kendiliğinden girilir); yöneten girince konuk da girer. Ardından tören.
	var gir := func():
		if ag_kod != kod: return
		oyun_acik = true; _bag_basla(); _aktif_oda_yaz()
		if _geri_don != null: _geri_don_uygula(); return
		hud.goster("%s · %s - %s" % ["LİG MAÇI" if lig_fk != null else "ARKADAŞ MAÇI", String(oda.get("sahipAd", "")), String(oda.get("konukAd", ""))], 2.2)
		if ag_rol == "host":
			if _toren_uygun(): _baglam_on(); _toren().basla("giris", func(): durum = "baslama"; durum_sure = 1.2; ses.duduk(false); _s("basla"))
			else: ses.duduk(false)
		elif has_meta("ag_test"): print("AG konuk maça girdi")
	if _geri_don != null or (has_meta("ag_test") and not OS.get_cmdline_user_args().has("--toren")): gir.call()
	else:
		var bl := _oncesi_bilgi("Lig maçı" if lig_fk != null else "Arkadaş maçı", int(HALF / 30.0)); bl["cevrimici"] = true
		if ag_rol == "konuk": _baslama_yer(); durum = "baslama"
		_oncesi_ac(bl, gir, Callable())
	if has_meta("ag_test"): print("AG basla rol=%s kod=%s A=%s B=%s" % [ag_rol, kod, A.get("ad", ""), B.get("ad", "")])
	if has_meta("ag_test"):
		var zm := Timer.new(); zm.wait_time = 2.0; zm.autostart = true; add_child(zm)
		zm.timeout.connect(_ag_test_yaz)

# ODA KADROSU (saha.html _odaKadroPaket / _odaKadroCoz): odayı kuran ve giren güncel ilk 11'ini, yedeklerini ve dizilişini odaya yazar
func _oda_kadro():
	if not veri.kendi_kadro_var(): return null
	var k: Array = veri.benim_kadrom(); var ad := []; var ids := []; ad.resize(11); ids.resize(11); ad.fill(""); ids.fill(""); var yed := []
	for p in k:
		var y := int(p.get("yer", -1))
		if y >= 0: ad[y] = String(p.ad); ids[y] = String(p.get("id", ""))
		elif p.has("id"): yed.append(String(p.id))
	if ids.all(func(x): return x == ""): return null
	return {"adlar": ad, "ids": ids, "yedek": yed, "diz": veri.dizilis(), "ts": Time.get_unix_time_from_system() * 1000.0}
func _oda_kadro_uygula(t: Dictionary, k, benim: bool):
	if not (k is Dictionary): return
	var ids: Array = veri._dizi(k.get("ids", [])); var ad: Array = veri._dizi(k.get("adlar", [])); var L := []
	for i in mini(11, maxi(ids.size(), ad.size())):
		var id := String(ids[i]) if i < ids.size() and ids[i] != null else ""; var b: Dictionary = veri._oyuncu_bilgi(id) if id != "" else {}
		if b.is_empty() and i < ad.size() and ad[i] != null and String(ad[i]) != "": b = {"ad": String(ad[i]), "no": "", "mevki": "", "id": ""}
		if not b.is_empty(): b["ilk11"] = true; b["yer"] = i; L.append(b)
	if L.is_empty(): return
	for id in veri._dizi(k.get("yedek", [])): var b2: Dictionary = veri._oyuncu_bilgi(String(id)); if not b2.is_empty(): b2["ilk11"] = false; b2["yer"] = -1; L.append(b2)
	t["oyuncular"] = L
	if DIZILISLER.has(String(k.get("diz", ""))): t["dizilis"] = String(k.diz); if benim: t["dizilis_kendi"] = String(k.diz)

func _en_yakin(takim: Array):
	var en = null; var ed := 1e9
	for q in takim:
		if q.dis or q.mevki == "K": continue
		var d: float = q.position.distance_to(top.position)
		if d < ed: ed = d; en = q
	return en

# ── YÖNETEN: konuğun girdisi ──
func _ag_girdi_al(v):
	if v is Dictionary:
		_uzak = v; _uzak_al = _zaman(); ag_ol.geldi(); ag_ol.girdi_rtt(float(v.get("e", 0)), float(v.get("eh", 0)))
		if v.get("q") != null: ag_ol.qB = clampi(int(v.q), 0, 4)
	var g = v.get("dg") if v is Dictionary else null   # konuğun değişiklik isteği {s: sıra, i: oyuncu, y: yedeğin adı}
	if g is Dictionary and int(g.get("s", 0)) != _uzak_dg:
		_uzak_dg = int(g.s); var i := int(g.get("i", -1)); var Y: Array = yedekler[-1].map(func(y): return String(y.get("ad", ""))); var n := Y.find(String(g.get("y", "")))
		if i >= 0 and i < oyuncular.size() and oyuncular[i].takim == -1 and n >= 0: var h := degisim_iste(oyuncular[i], n); if has_meta("ag_test"): print("AG konuk değişikliği %s %s" % [g, h])

var _uzak_dg := 0
var _ag_dg = null
func konuk_degisim(p, y: Dictionary):   # konuk: isteği yönetene gönderir, top oyundan çıkınca uygulanır
	_ag_dg = {"s": int(_ag_dg.s if _ag_dg else 0) + 1, "i": oyuncular.find(p), "y": String(y.get("ad", ""))}; deg_hak[-1] -= 1; yedekler[-1].erase(y); _ag_girdi_yaz(); hud.goster("Değişiklik isteği gönderildi · top oyundan çıkınca yapılacak", 2.2)
func benim_no() -> int: return -1 if ag_rol == "konuk" else 1
func kaleci_rengi(t: int) -> Color: return Color(0.15, 0.8, 0.35) if t == 1 else Color(0.95, 0.8, 0.1)
func sort_rengi(t: int) -> Color: return _boya_renk[t][1]
func _uzak_yeni(c: Dictionary, k: String) -> int:
	var d: int = clampi(int(c.get(k, 0)) - int(_uzak_sayac.get(k, 0)), 0, 3)
	_uzak_sayac[k] = max(int(_uzak_sayac.get(k, 0)), int(c.get(k, 0)))
	return d

# konuğun oyuncusu: otomatik kontrol geçişi (saha.html kuralı) + hareket + eylemler (odaUzakEylemIsle)
func _uzak_oyuncu(dt: float):
	if ag_rol != "host": return
	var sh = top.sahip
	if kontrol2 == null or kontrol2.dis: kontrol2 = _en_yakin(dep)
	if sh != null and sh.takim == -1 and sh.mevki != "K": kontrol2 = sh
	elif sh == null and not (has_meta("pas_alici2") and _zaman() - float(get_meta("pas_alici2")[1]) < 3.0):
		var en = _en_yakin(dep)
		if en != null and kontrol2 != null and en != kontrol2:
			var ed: float = en.position.distance_to(top.position); var eski: float = kontrol2.position.distance_to(top.position)
			if ed < 2.4 or eski - ed > 3.0: kontrol2 = en
	if sh != null and has_meta("pas_alici2"): remove_meta("pas_alici2")
	var k = kontrol2
	if k == null: return
	var u: Dictionary = _uzak if _zaman() - _uzak_al < 1.5 else {}   # 1,5 sn'den eski girdi yok sayılır (bağlantı kopunca sonsuza koşmasın)
	if u.is_empty():
		_uzak_sut = false
		if durum == "oyun": k.surus(dt, Vector3.ZERO, top.sahip == k)
		return
	var c: Dictionary = u.get("c", {}) if u.get("c") is Dictionary else {}
	if _uzak_sayac == null: _uzak_sayac = c.duplicate()   # ilk paket: geçmiş basışlar yeniden oynatılmaz
	var yon := Vector3(float(u.get("x", 0.0)), 0, float(u.get("y", 0.0)))
	if yon.length() > 1.0: yon = yon.normalized()
	k.kos = int(u.get("kos", 0)) == 1
	var sb := _uzak_yeni(c, "sb"); var sr := _uzak_yeni(c, "sr")
	if sb > 0 and not _uzak_sut: _uzak_sut = true; _uzak_sut_t = 0.0
	if _uzak_sut: _uzak_sut_t += dt
	var sut_g := -1.0
	if (sr > 0 or int(u.get("sut", 0)) == 0) and _uzak_sut:
		_uzak_sut = false; sut_g = clamp(_uzak_sut_t / 0.9, 0.08, 1.0)
	var pas := _uzak_yeni(c, "pas"); var ara := _uzak_yeni(c, "ara"); var mud := _uzak_yeni(c, "mud"); var kay := _uzak_yeni(c, "kay")
	var bec := _uzak_yeni(c, "bec"); var deg := _uzak_yeni(c, "deg"); var uzun := _uzak_yeni(c, "uzun"); var kal := _uzak_yeni(c, "kal")
	var st := String(u.get("st", "")); if st == "": st = "normal"
	if deg > 0 and not (_duran_bekliyor() and k == duran_oyuncu):
		var en2 = null; var ed2 := 1e9
		for q in dep:
			if q == k or q.mevki == "K" or q.dis: continue
			var d2: float = q.position.distance_to(top.position)
			if d2 < ed2: ed2 = d2; en2 = q
		if en2: kontrol2 = en2; k = en2
	if durum == "duran" and duran_tur == "penalti" and duran_oyuncu != null and duran_oyuncu.takim == 1 and yon.length() > 0.25: set_meta("pen_secim2", clampf(yon.z, -1.0, 1.0))   # konuk kalecisinin atlayacağı yan
	if durum != "oyun":
		if _duran_bekliyor() and duran_oyuncu != null and duran_oyuncu.takim == -1 and duran_oyuncu != k and duran_oyuncu.mevki != "K": kontrol2 = duran_oyuncu; k = duran_oyuncu   # konuğun duran topunu kullanan oyuncu konukta
		if durum == "duran" and duran_oyuncu == k and _atici_geliyor(k, dt): return
		if (durum == "duran" or durum == "baslama") and duran_oyuncu == k and durum_sure <= 0.0 and (pas > 0 or ara > 0 or uzun > 0 or kay > 0 or sut_g >= 0.0):   # başlama vuruşu / duran top: konuk kullanır
			_duran_kullan(k, yon, sut_g, yon.z, "uzun" if uzun > 0 else ("ara" if ara > 0 or kay > 0 else ""), st)
		return
	var toplu: bool = top.sahip == k
	if toplu and not _uzak_tampon.is_empty():   # top gelmeden basılan şut: ilk vuruş / kafa
		var tp: Dictionary = _uzak_tampon; _uzak_tampon = {}
		if _zaman() - float(tp.t) < 0.7 and sut_g < 0.0: _sut(k, tp.g, yon); return
	if toplu:
		var bc = _beceri_adim(k, dt)
		var iv: Vector3 = oyn.insan(k, -1, yon, k.kos, false, false, dt)
		k.surus(dt, bc * k.hiz_kat if bc != null else iv, true, true)
		if pas > 0: _pas(k, yon)
		elif uzun > 0: _pas(k, yon, "uzun")
		elif ara > 0 or kay > 0: _pas(k, yon, "ara")
		elif mud > 0 or bec > 0: _beceri(k, yon)
		elif sut_g >= 0.0: _sut(k, sut_g, yon, false, st)
	else:
		var kk: bool = k.kos
		var rakip_topta: bool = top.sahip != null and top.sahip.takim == 1 and k.position.distance_to(top.position) > 1.7
		if pas > 0 or kal > 0:
			if pas > 0 and _verkac_dene(-1): pass
			elif _kaleci_cik_kosulu(-1): _kaleci_cik(-1)
		if sut_g >= 0.0 and top.sahip == null and k.position.distance_to(top.position) < 12.0: _uzak_tampon = {"g": sut_g, "t": _zaman()}
		if mud > 0: _mudahale(k)
		if kay > 0:
			if top.sahip != null and top.sahip.takim == -1: _pas(top.sahip, yon, "ara")   # top takımımda: Ara pas
			else: k.kay()
		k.surus(dt, oyn.insan(k, -1, yon, kk, (_uzak_sut or int(u.get("bk", 0)) == 1) and rakip_topta, false, dt), false, true)
		if yon.length() < 0.1: k.bak(top.position, dt)

# ── YÖNETEN: durum paketi (odaNetDurumYaz alanları) ──
func _y2(n: float) -> float: return round(n * 100.0) / 100.0

func _ag_diz(liste: Array) -> Array:
	var a := []
	for p in liste:
		if p == null or p.dis or not p.visible: a.append_array([-999, -999, 0]); continue
		a.append_array([_y2(p.position.x), _y2(p.position.z), _y2(p.rotation.y)])
	return a

func _ag_host_adim(dt: float):
	if ag_rol != "host": return
	_ag_yaz_t += dt; ag_ol.tazele()
	var tr: bool = toren != null and toren.aktif
	if _ag_yaz_t < 0.08 and (tr or durum != "bitti"): return
	if durum == "bitti" and not tr and _ag_yaz_t < 0.5: return
	_ag_yaz_t = 0.0
	var gk := []
	for T in [ev, dep]:
		var g = null
		for q in T:
			if q.mevki == "K": g = q
		gk.append_array([_y2(g.position.y) if g else 0.0, _y2(g.rotation.z) if g else 0.0])
	var p := {
		"t": Time.get_unix_time_from_system() * 1000.0,
		"sA": skor[0], "sB": skor[1], "dv": devre, "sa": _y2(sure), "dirA": yon_k,
		"H": HALF, "uz": _y2(uzatma), "uv": 1 if uzatma_verildi else 0, "nm": ag_ol.ad_paketi(), "rtt": roundi(ag_ol.rtt), "qA": ag_ol.qA, "so": ag_ol.paket(),   # so: ses, söz, anons, gol/değişiklik bandı, kart, bayrak, oyuncu hareketi
		"pen": {"a": PEN.a.map(func(x): return 1 if x else 0), "b": PEN.b.map(func(x): return 1 if x else 0), "s": PEN.get("sonuc")} if not PEN.is_empty() else null,
		"tt": [] if toplayici.aktif.is_empty() else [toplayici.aktif.b, toplayici.aktif.faz, _y2(toplayici.aktif.son.x), _y2(toplayici.aktif.son.z), _y2(toplayici.aktif.son.y), _y2(toplayici.aktif.u), _y2(toplayici._tv.x), _y2(toplayici._tv.y), _y2(toplayici._tv.z), _y2(toplayici._terk.position.x), _y2(toplayici._terk.position.z)],
		"bitti": durum == "bitti", "gol": durum == "gol", "tk": 1 if durum == "tekrar" and not TEK.get("bitiyor", false) else 0, "tg": -int(get_meta("gol_yiyen", -1)) if durum in ["tekrar", "gol"] else 0, "tu": snappedf((float(TEK.get("kf", 0.0)) - float(TEK.get("bas", 0.0))) / maxf(1.0, _kayit.size() - float(TEK.get("bas", 0.0))), 0.001) if durum == "tekrar" else 0.0,
		"top": {"x": _y2(top.position.x), "y": _y2(top.position.y), "z": _y2(top.position.z)},
		"a": _ag_diz(ev), "b": _ag_diz(dep),
		"k1": ev.find(kontrol), "k2": dep.find(kontrol2),
		"duran": {"tip": duran_tur, "takim": 0 if (duran_oyuncu and duran_oyuncu.takim == 1) else 1} if durum == "duran" else null,
		"h": _ag_diz([hakem] + yan_hakemler) if hakem else [],
		"gk": gk,
		"lb": [1 if _baski_kosulu(kontrol2) else 0, 1 if (kontrol2 and top.sahip == kontrol2) else 0, 1 if _kaleci_cik_kosulu(-1) else 0, 1 if (top.sahip != null and top.sahip.takim == -1) else 0, int(round(kontrol2.kond)) if kontrol2 else 100, 1 if kontrol2 and kontrol2.kond < 20.0 else 0],
		"vg": 1 if VAR.get("faz", "") == "gecis" else 0,
		"vb": {"b": hud.var_bant, "a": hud.var_alt, "c": "#" + hud.var_renk.to_html(false), "e": hud.var_kutu} if hud.var_bant != "" else 0,
		"hv": _hava_aktif(),
		"msj": hud.mesaj if hud.mesaj_sure > 0.0 else "",
	}
	if durum == "tekrar" and TEK.has("ofs"): var oT: Dictionary = TEK.ofs; p["of"] = [_y2(oT.sav_x), _y2(oT.atk_x), _y2(oT.atk_z), _y2(oT.sav_z), oT.d, 1 if TEK.dur > 0.0 else 0, _y2(TEK.dur), int(oT.takim)]
	if tr:   # tören: konuk aynı kamerayı ve kadro kartını görür
		var kb: Vector3 = -kamera.global_transform.basis.z; var kp: Vector3 = kamera.position
		p["tr"] = {"k": [_y2(kp.x), _y2(kp.y), _y2(kp.z), snappedf(kb.x, 0.001), snappedf(kb.y, 0.001), snappedf(kb.z, 0.001), _y2(kamera.fov)], "ka": toren.kart_takim, "ks": 1 if toren._kes else 0}
		if not toren.kupa.is_empty(): p["tr"]["kp"] = [toren.kupa.takim, 0 if toren.kupa.tur == "lig" else 1, (ev if toren.kupa.takim == 1 else dep).find(toren.kupa.kaptan)]   # konuk da podyumu ve kupayı görür
	if _var_yayin != null and _var_yayin.acik:   # konuk aynı üç bölmeli VAR yayınını görür
		var vk: Vector3 = -kamera.global_transform.basis.z; p["vy"] = {"k": [_y2(kamera.position.x), _y2(kamera.position.y), _y2(kamera.position.z), snappedf(vk.x, 0.001), snappedf(vk.y, 0.001), snappedf(vk.z, 0.001), _y2(kamera.fov)], "e": _var_yayin.etiket, "c": _var_cizgi.map(func(c): return _y2(c.position.x))}
	canli.yaz("sahaOdalar/%s/net/durum" % ag_kod, p)
	if durum == "bitti" and not _ag_bitti_goster:
		_ag_bitti_goster = true
		canli.guncelle("sahaOdalar/%s" % ag_kod, {"son": {"sA": skor[0], "sB": skor[1], "pen": PEN.get("sonuc"), "ts": p.t, "mvp": _mvp_paket()}})

func _baglam_on():   # maç önü: tören başında stadın / maçın özel kayıtları ve spiker-yorumcu diyaloğu
	if ag_rol == "konuk" or ant_tur != "" or demo or get_meta("mac_tur", "") == "serbest": return
	var n0 := mac_no; await get_tree().create_timer(2.6).timeout
	var B: Array = await Baglam.on(self); if n0 != mac_no: return
	ses.baglam_soyle(B, true, _stad_adi())
func _stad_adi() -> String:
	var t = veri.ham_takimlar.get(lig_fk.homeId, {}) if lig_fk != null else {}
	if t is Dictionary and t.get("stadium"): return String(t.stadium)
	return {"azatspor": "Azatspor Arena", "fehimspor": "Fehimspor Stadı", "mazlumsp": "Mazlumspor Stadı", "naimspor": "Naimspor Stadı", "notr": "Saha Stadyum"}.get(stadyum.tema, "") if stadyum else ""
func _baglam_son(fk):
	if demo or ant_tur != "" or get_meta("mac_tur", "") == "serbest": return
	var B: Array = await Baglam.son(self, fk); ses.baglam_soyle(B, false)
	_kupa_kontrol(B, fk)

# KUPA TÖRENİ (31 Ara): lig şampiyonluğu bu maçla kesinleştiyse ya da mini turnuva finali kazanıldıysa maç sonu töreninde kupa
func _kupa_kontrol(B: Array, fk):
	if not ("sonTurnuvaSampiyon" in B or "sonLigSampiyon" in B): return
	for q in 30:   # maç sonu töreni bağlamdan hemen sonra başlar
		if toren != null and toren.aktif and toren.tur == "son": break
		await get_tree().process_frame
	if toren == null or not toren.aktif or toren.tur != "son": return
	var takim := 0; var tk := ""
	if "sonTurnuvaSampiyon" in B:
		takim = signi(skor[0] - skor[1]); tk = "turnuva"
		if takim == 0 and PEN.get("sonuc") is Array: takim = 1 if PEN.sonuc[0] > PEN.sonuc[1] else -1
	elif "sonLigSampiyon" in B and fk is Dictionary:
		var lg: Dictionary = Baglam.sampiyon(self, fk); var ld = lg.get("lider")
		if ld != null: takim = 1 if (String(ld.id) == String(fk.homeId)) == bool(fk.benTarafHome) else -1; tk = "lig"
	if takim != 0: toren.kupa_baslat(takim, tk)
func _kupa_ses(takim: int, tk: String):
	ses.olay("gol", takim == 1); hud.goster("ŞAMPİYON · %s" % ("Lig kupası" if tk == "lig" else "Turnuva kupası"), 4.0)
func _mvp_paket():
	var m := mac_mvp(); return {"ad": m.ad, "p": m.p, "t": 0 if m.t == 1 else 1} if not m.is_empty() else null
# ── KONUK: girdi (odaNetGirdiYaz) ──
func _ag_konuk_girdi(dt: float):
	var eylem := false
	var n := _ag_n
	if hud.sut_basili and not _ag_sut_bas: _ag_sut_bas = true; n["sb"] = int(n.get("sb", 0)) + 1; eylem = true
	if hud.sut_birakti >= 0.0:
		hud.sut_birakti = -1.0; _ag_sut_bas = false; n["sr"] = int(n.get("sr", 0)) + 1; _ag_st = hud.sut_tur; hud.sut_tur = "normal"; eylem = true
	if hud.pas_bas and String(hud.etiket.get("pas", "")) == "Kaleci": hud.pas_bas = false; n["kal"] = int(n.get("kal", 0)) + 1; eylem = true
	if hud.gec_bas: hud.gec_bas = false; if _tek_kat != null and _tek_kat.visible and _tek_gec.visible: _tek_gec.visible = false; n["tgec"] = int(n.get("tgec", 0)) + 1; eylem = true
	for e in [["pas_bas", "pas"], ["uzun_bas", "uzun"], ["mud_bas", "mud"], ["kay_bas", "kay"], ["degistir_bas", "deg"]]:
		if hud.get(e[0]): hud.set(e[0], false); n[e[1]] = int(n.get(e[1], 0)) + 1; eylem = true
	_ag_girdi_t += dt
	if not eylem and _ag_girdi_t < 0.05: return
	_ag_girdi_yaz()
func _ag_girdi_yaz():
	var n := _ag_n
	_ag_girdi_t = 0.0
	var j: Vector2 = get_meta("ag_joy_test") if has_meta("ag_joy_test") else _cubuk(hud.joy)   # konuk kendi açısına göre çevirip yollar
	if j.length() < 0.1 and _dk_bak() != Vector3.ZERO: j = Vector2(_dk_bak().x, _dk_bak().z)
	canli.yaz("sahaOdalar/%s/net/girdi" % ag_kod, {"x": _y2(j.x), "y": _y2(j.y), "kos": 1 if hud.kos_basili else 0, "sut": 1 if hud.sut_basili else 0, "bk": 1 if hud.baski_basili else 0,
		"c": n.duplicate(), "st": _ag_st, "dg": _ag_dg, "e": _ag_son_t, "eh": roundi((_zaman() - _ag_son_al) * 1000.0), "q": ag_ol.qB, "ts": Time.get_unix_time_from_system() * 1000.0, "nh": [_y2(dh.H.p.x), _y2(dh.H.p.y), _y2(dh.H.p.z), 1 if dh.H.kale else 0, 1 if dh.H.get("hava", false) else 0] if not dh.H.is_empty() and dh.H.tip != "kaleci" else 0})

# ── KONUK: paket tamponu (saha.html _odaNetPaketAl: saat farkı kayan minimum, %90 gecikmeyi karşılayan tampon 110-380 ms) ──
func _ag_paket_al(h):
	if not (h is Dictionary) or not h.has("t") or float(h.t) == _ag_son_t: return
	if oncesi != null and oncesi.acik and not h.get("bitti", false): oncesi._girildi()
	_ag_son_t = float(h.t); _ag_son_al = _zaman(); ag_ol.geldi()
	if h.get("rtt") != null: ag_ol.rtt = float(h.rtt)
	if h.get("qA") != null: ag_ol.qA = clampi(int(h.qA), 0, 4)
	if h.get("nm") is Array: ag_ol.adlari_al(h.nm)
	var simdi: float = Time.get_unix_time_from_system() * 1000.0
	var ornek: float = simdi - float(h.t)
	if _ag_ofs == null or ornek < _ag_ofs: _ag_ofs = ornek
	else: _ag_ofs += min(4.0, (ornek - _ag_ofs) * 0.02)
	_ag_ekler.append(ornek - _ag_ofs)
	if _ag_ekler.size() > 50: _ag_ekler.pop_front()
	var so := _ag_ekler.duplicate(); so.sort()
	var p90: float = so[mini(so.size() - 1, int(so.size() * 0.9))]
	_ag_gecikme = lerp(_ag_gecikme, clamp(p90 + 70.0, 110.0, 380.0), 0.1)
	if _ag_tampon.size() and float(h.t) < float(_ag_tampon[-1].t): return
	_ag_tampon.append(h)
	while _ag_tampon.size() > 24: _ag_tampon.pop_front()

func _ag_ara(a: Array, b: Array, k: float, takim: Array, dt: float):
	for i in takim.size():
		var q = takim[i]
		if i * 3 + 2 >= a.size(): continue
		if float(a[i * 3]) < -900.0:
			q.visible = false; continue
		q.visible = true
		var bx: float = float(b[i * 3]) if i * 3 + 2 < b.size() and float(b[i * 3]) > -900.0 else float(a[i * 3])
		var bz: float = float(b[i * 3 + 1]) if i * 3 + 2 < b.size() and float(b[i * 3]) > -900.0 else float(a[i * 3 + 1])
		var yeni := Vector3(lerp(float(a[i * 3]), bx, k), q.position.y, lerp(float(a[i * 3 + 1]), bz, k))
		var hz: float = Vector2(yeni.x - q.position.x, yeni.z - q.position.z).length() / max(dt, 0.001)
		q.ag_poz(yeni, lerp_angle(float(a[i * 3 + 2]), float(b[i * 3 + 2]) if i * 3 + 2 < b.size() else float(a[i * 3 + 2]), k), hz, dt)

func _konuk_adim(dt: float):
	_ag_konuk_girdi(dt)
	if not HG.is_empty(): _hava_gecis_adim(dt)
	hud.skor = "%s  %d - %d  %s" % [ev_ad, skor[0], skor[1], dep_ad]; hud_tabela()
	hud.dakika = _saat_metni(); ag_ol.tazele()
	if _ag_tampon.is_empty() or _ag_ofs == null:
		_kamera(dt); return
	var hedef: float = Time.get_unix_time_from_system() * 1000.0 - _ag_ofs - _ag_gecikme
	var A: Dictionary = _ag_tampon[0]; var B: Dictionary = A
	for i in _ag_tampon.size():
		if float(_ag_tampon[i].t) <= hedef: A = _ag_tampon[i]; B = _ag_tampon[min(i + 1, _ag_tampon.size() - 1)]
	var k := 0.0
	if float(B.t) > float(A.t): k = clamp((hedef - float(A.t)) / (float(B.t) - float(A.t)), 0.0, 1.0)
	elif float(A.t) < hedef:   # paket gecikti: en çok 200 ms ileri tahmin yok, son konumda kal
		k = 0.0
	_ag_ara(A.get("a", []), B.get("a", []), k, ev, dt)
	_ag_ara(A.get("b", []), B.get("b", []), k, dep, dt)
	if hakem and A.get("h") is Array and (A.h as Array).size() >= 9:
		_ag_ara(A.h, B.get("h", A.h), k, [hakem] + yan_hakemler, dt)
	var ta: Dictionary = A.get("top", {}); var tb: Dictionary = B.get("top", ta)
	top.position = Vector3(lerp(float(ta.get("x", 0)), float(tb.get("x", 0)), k), lerp(float(ta.get("y", 0.11)), float(tb.get("y", 0.11)), k), lerp(float(ta.get("z", 0)), float(tb.get("z", 0)), k))
	top.hiz = Vector3.ZERO
	var S: Dictionary = B
	ag_ol.isle(S)
	var tt = S.get("tt", [])
	if tt is Array and tt.size() >= 11:
		if toplayici.aktif.is_empty() and _konuk_tt != 1: toplayici.basla(Vector3(float(tt[2]), 0, float(tt[3])), "", Vector3(float(tt[9]), 0, float(tt[10])), Vector3(float(tt[6]), float(tt[7]), float(tt[8])) / 0.6, int(tt[0]))
		if int(tt[1]) == 1: toplayici.at(float(tt[5]), float(tt[4])); _konuk_tt = 1
	else:
		_konuk_tt = 0
		if not toplayici.aktif.is_empty() and toplayici.aktif.faz == 0: toplayici.bitir()
	toplayici.adim(dt, null, false)
	var es: int = skor[0] + skor[1]; var yA := int(S.get("sA", 0)); var yB := int(S.get("sB", 0))
	var gol_oldu := yA + yB == es + 1
	if gol_oldu: _konuk_golcu = 1 if yA > skor[0] else -1
	if yA + yB == es + 1:   # konukta gol bandı ve tribün
		var gi := 0 if yA > skor[0] else 1; var bnt: bool = _zaman() - ag_ol.gb_t < 3.0; var ga := String(hud.gol_bant.get("ad", "")) if bnt else ""
		if not bnt: hud.gol_bant = {"kod": hud.kod[gi], "renk": hud.renk[gi], "yazi": hud.yazi[gi], "ad": "", "dk": mac_dakika(), "kk": false}; hud._gb_t = 0.0
		var gid := ""; for q in oyuncular: if q.ad == ga and ga != "": gid = q.havuz_id
		if stadyum: stadyum.coskula(1.0, 6.0); hizmet.gol_goster(hud.renk[gi], hud.yazi[gi], ga, gid, ev_tam if gi == 0 else dep_tam)
	skor = [int(S.get("sA", 0)), int(S.get("sB", 0))]
	if gol_oldu: _klip_ekle(_konuk_golcu, String(hud.gol_bant.get("ad", "")))
	sure = float(S.get("sa", 0.0)); devre = int(S.get("dv", 1)); uzatma = float(S.get("uz", 0.0)); uzatma_verildi = int(S.get("uv", 0)) == 1
	var k2: int = int(S.get("k2", -1))
	kontrol = dep[k2] if k2 >= 0 and k2 < dep.size() else null
	var lb = S.get("lb")
	if lb is Array and lb.size() >= 5:
		hud.etiket = {"sut": "Baskı" if int(lb[0]) == 1 and int(lb[1]) == 0 else "Şut", "pas": "Kaleci" if int(lb[2]) == 1 else "Pas", "mud": "Çalım" if int(lb[1]) == 1 else "Müdahale", "kay": "Ara pas" if int(lb[3]) == 1 else "Kay"}
		hud.kond = float(lb[4]); hud.savunma = int(lb[3]) == 0 and int(lb[1]) == 0; hud.rakip_topta = false
	if int(S.get("tg", 0)) != 0: _konuk_golcu = int(S.tg)
	var pn = S.get("pen"); if pn is Dictionary and not S.get("bitti", false): hud.pen_tablo = {"a": veri._dizi(pn.get("a", [])).map(func(x): return int(x) == 1), "b": veri._dizi(pn.get("b", [])).map(func(x): return int(x) == 1), "baslik": "PENALTILAR", "ev": ev_ad, "dep": dep_ad}
	var tk: bool = int(S.get("tk", 0)) == 1
	if not tk and not S.get("gol", false) and not (S.get("tr") is Dictionary) and int(S.get("vg", 0)) == 0 and not (S.get("vb") is Dictionary): _kayit_adim(dt, true)
	if tk != _konuk_tk:   # tekrara giriş/çıkış: odayı kuranla aynı geçiş; görüntü bantların altında değişir
		_konuk_tk = tk
		if tk: var o0 = S.get("of"); _konuk_ofs_tk = o0 is Array and o0.size() >= 8; _konuk_hak = -int(o0[7]) if _konuk_ofs_tk else _konuk_golcu
		var gt: Array = _boya_renk[_konuk_hak]
		if tk: hud.tekrar_gizle = true
		gecis().oynat(gt[0], gt[1], func():
			halka.visible = not tk; _tekrar_dugme(tk); hud.var_ekran = tk; hud.tekrar_gizle = tk; hud.ekran_etiket = "TEKRAR" if tk else "VAR · TEKRAR"
			TEK = {"kam": [kamera.position, top.position], "xs": sign(top.position.x) if absf(top.position.x) > 0.01 else 1.0, "zs": sign(top.position.z) if absf(top.position.z) > 0.01 else 1.0} if tk else {}
			if not tk: _kam_otur = true)
	var of = S.get("of")
	if tk and TEK.has("xs") and of is Array and of.size() >= 7:   # ofsayt tekrarı: aynı çizgiler ve açılar
		var oT := {"sav_x": float(of[0]), "atk_x": float(of[1]), "atk_z": float(of[2]), "sav_z": float(of[3]), "d": float(of[4])}
		if int(of[5]) == 1 and not TEK.has("ciz"): TEK["ciz"] = true; _ofs_cizgiler(oT); set_meta("konuk_ofs", true)
		TEK.kam = _ofs_kamera(oT, float(of[6]), dt)
	elif has_meta("konuk_ofs"): remove_meta("konuk_ofs"); _ofs_cizgi_sil()
	if tk and TEK.has("xs") and not (of is Array): TEK.kam = _tekrar_aci(float(S.get("tu", 0.0)), TEK.xs, TEK.zs, top.position)
	_konuk_hava(String(S.get("hv", "")))
	var vb = S.get("vb")
	hud.var_bant = String(vb.get("b", "")) if vb is Dictionary else ""; hud.var_alt = String(vb.get("a", "")) if vb is Dictionary else ""
	hud.var_kutu = String(vb.get("e", "VAR")) if vb is Dictionary else "VAR"
	if vb is Dictionary and String(vb.get("c", "")) != "": hud.var_renk = Color(String(vb.c))
	var msj := String(S.get("msj", ""))
	if msj != "" and msj != _ag_duran_imza: _ag_duran_imza = msj; hud.goster(msj, 1.4)
	if S.get("bitti", false) and not _ag_bitti_goster and not (has_meta("ag_test") and OS.get_cmdline_user_args().has("--bitis-yut")):
		_ag_bitti_goster = true
		if S.get("pen") is Dictionary and S.pen.get("s") != null: PEN = {"sonuc": S.pen.s, "faz": "bitti", "a": [], "b": []}
		durum = "bitti"; durum_sure = 4.0
		ses.mac_sonu(sign(skor[1] - skor[0]))
		_mac_sonu_paneli()
		_mac_sonu_kayit()
		if has_meta("ag_test"): print("AG konuk bitti skor %s" % [skor])
	_konuk_duran = S.duran if S.get("duran") is Dictionary else {}
	var vy = S.get("vy")
	var vg := int(S.get("vg", 0))
	if vg != _konuk_vg:   # VAR yayınına giriş / çıkış: geçiş konukta da oynar, bölmeler bantlar kapanınca değişir
		_konuk_vg = vg
		if vg == 1: gecis().oynat(Color("#6d3df0"), Color.WHITE, Callable())
	if (vy is Dictionary) != (_var_yayin != null and _var_yayin.acik) and _gecis != null and _gecis.ortulecek():
		if not (vy is Dictionary): return
	elif vy is Dictionary and vy.get("k") is Array and hakem != null:
		if _var_yayin == null or not _var_yayin.acik:
			_var_monitor_kur(); var_yayin().ac(String(vy.get("e", ""))); var cz: Array = vy.get("c", [])
			if cz.size() == 2: _var_cizgi = [_cizgi(float(cz[0]), Color("#3b82f6")), _cizgi(float(cz[1]), Color("#ef4444"))]
		var K: Array = vy.k; kamera.position = Vector3(K[0], K[1], K[2]); kamera.fov = float(K[6]); kamera.look_at(kamera.position + Vector3(K[3], K[4], K[5]))
		return
	elif _var_yayin != null and _var_yayin.acik:
		_var_yayin.kapat(); if _monitor: _monitor.visible = false
		for c in _var_cizgi: c.queue_free()
		_var_cizgi = []
	var trr = S.get("tr")
	if trr is Dictionary and trr.get("k") is Array: _toren().konuk(dt, trr); toren.kupa_konuk(trr.get("kp")); return
	elif toren != null and toren.konukta: toren.konuk_bitir(); toren.kupa_temizle()
	_kamera(dt)

var _konuk_tk := false
var _konuk_tt := 0
var _konuk_vg := 0
var _konuk_golcu := 1
var _konuk_hak := 1          # süren tekrarı geçebilecek takım
var _konuk_ofs_tk := false   # süren tekrar ofsayt tekrarı mı

# BAĞLANTI KOPMASI KORUMASI (saha.html odaBaglantiKontrol): iki taraf 2 sn'de bir net/canli/{rol} yazar; 6 sn ses gelmezse maç durur,
# 120 sn geri sayım; rakip dönerse sürer, dönmezse bağlı kalan taraf hükmen 3-0 kazanır.
var _bag := {}
func _bag_basla():
	_bag_durdur()
	var ben := "host" if ag_rol == "host" else "konuk"; var o := "konuk" if ben == "host" else "host"
	_bag = {"yol": "sahaOdalar/%s/net/canli/%s" % [ag_kod, ben], "yaz": 0.0, "son": _zaman() + 8.0, "koptu": 0.0, "kutu": null, "d": canli.dinle("sahaOdalar/%s/net/canli/%s" % [ag_kod, o])}
	_bag.d.degisti.connect(func(v): if v != null and not _bag.is_empty(): _bag.son = maxf(_bag.son, _zaman()))

func _bag_kapat():   # maç bitti: kopma penceresi ekranda kalmaz
	if _bag.get("kutu") != null: _bag.kutu.queue_free(); _bag.kutu = null
	if not _bag.is_empty(): _bag.koptu = 0.0
func _bag_durdur():
	if _bag.get("d") != null: _bag.d.durdur()
	if _bag.get("kutu") != null: _bag.kutu.queue_free()
	_bag = {}

# true: rakip bekleniyor, oyun durur
func _bag_adim(dt: float) -> bool:
	if _bag.is_empty(): return false
	if durum == "bitti": _bag_kapat(); return false
	var bs: float = _zaman() - float(_bag.get("tik", _zaman())); _bag["tik"] = _zaman()
	if bs > 1.5: _bag.son += bs   # bu cihazın kendi takılması rakibin sessizliği sayılmaz
	_bag.yaz -= dt
	if _bag.yaz <= 0.0: _bag.yaz = 2.0; canli.yaz(_bag.yol, {".sv": "timestamp"}, false)
	var sessiz: float = _zaman() - _bag.son
	if ag_rol == "konuk" and devre >= 2 and sure >= 2.0 * HALF + uzatma - 1.0 and PEN.is_empty() and _zaman() - _ag_son_al > 3.0: _konuk_bitir("sure-doldu"); return false
	if _bag.koptu == 0.0:
		if sessiz > 6.0:
			_bag.koptu = _zaman()
			if has_meta("ag_test"): print("AG rakip koptu")
			var T := preload("res://scripts/tema.gd"); var kt := CanvasLayer.new(); kt.layer = 7; add_child(kt); _bag.kutu = kt
			var pr := ColorRect.new(); pr.color = Color(0, 0, 0, 0.6); pr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); kt.add_child(pr)
			var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); kt.add_child(cc)
			var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(Color("#111a23"), 28, Color(1, 1, 1, 0.16), 34, 24, 0.4)); cc.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
			for x in [["Rakibin bağlantısı koptu", 26, T.Y9], ["Geri bağlanması bekleniyor", 18, T.Y5], ["Uygulamayı yeniden açarsa maç kaldığı yerden sürer.", 15, T.Y5], ["120", 58, T.Y9], ["Süre dolarsa maç hükmen senin lehine biter (3-0).", 16, T.Y5]]:
				var l := T.yazi(x[0], x[1], Color.WHITE, x[2]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
				if x[0] == "120": _bag["sayi"] = l; l.add_theme_color_override("font_color", Color("#f0c14b"))
		return false
	if sessiz < 2.5:
		_bag.koptu = 0.0; _bag.kutu.queue_free(); _bag.kutu = null; hud.goster("Rakip geri bağlandı", 1.6, true); return false
	var sinir := 8 if OS.get_cmdline_user_args().has("--hukmen-test") else 120
	var kalan := maxi(0, sinir - int(_zaman() - _bag.koptu)); _bag.sayi.text = str(kalan)
	if kalan <= 0: _hukmen_bitir(); return false
	return true

func _hukmen_bitir():
	var b: bool = ag_rol == "konuk"; var ben: int = skor[1] if b else skor[0]; var rak: int = skor[0] if b else skor[1]
	if ben - rak < 3: skor = [0, 3] if b else [3, 0]
	set_meta("hukmen", true); olaylar.append({"type": "forfeit", "min": mac_dakika(), "player": "", "player2": "", "team": "away" if b else "home"})
	if has_meta("ag_test"): print("AG hükmen %s" % [skor])
	_bag_durdur()
	if b:
		_ag_bitti_goster = true; durum = "bitti"; durum_sure = 4.0; ses.mac_sonu(1); _mac_sonu_paneli(); _mac_sonu_kayit()
		canli.yaz("sahaOdalar/%s/son" % ag_kod, {"ts": Time.get_unix_time_from_system() * 1000.0, "sA": skor[0], "sB": skor[1], "hk": 1}, false)
	else: uzatma_verildi = true; _mac_bitti()

# MAÇA GERİ DÖNÜŞ (saha.html odaGeriDonusKontrol): cihaz süren çevrimiçi maçı not eder; yöneten 3 sn'de bir maçın kurtarma kaydını odaya yazar.
# Uygulama kapanıp yeniden açılınca maç hâlâ sürüyorsa oyuncu kendiliğinden döner: izleyen yalnız bağlanır, yöneten maçı kaldığı andan sürdürür.
const AKTIF_ODA := "user://aktif_oda.json"
var _geri_don = null
var _kurtar_t := 0.0
func _aktif_oda_yaz():
	var f := FileAccess.open(AKTIF_ODA, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({"kod": ag_kod, "uid": veri.profil, "ts": Time.get_unix_time_from_system() * 1000.0, "kok": veri.ONEK == ""}))
func _aktif_oda_sil():
	if FileAccess.file_exists(AKTIF_ODA): DirAccess.remove_absolute(AKTIF_ODA)

func _kurtar_adim(dt: float):
	if ag_kod == "" or durum == "bitti": return
	_kurtar_t += dt
	if _kurtar_t < 3.0: return
	_kurtar_t = 0.0; _aktif_oda_yaz()
	if ag_rol != "host": return
	var is_ := {"a": istat[1], "b": istat[-1]}
	var k := {"ts": Time.get_unix_time_from_system() * 1000.0, "godot": 1, "durma": [durma[1], durma[2]], "olaylar": olaylar.slice(-160), "istat": is_, "mv": mv.sakla(), "oyist": oyuncular.map(func(o): return oyist.get(o, {})),
		"deg": {"hak": [deg_hak[1], deg_hak[-1]], "yedek": [yedekler[1], yedekler[-1]], "cikan": [cikanlar[1], cikanlar[-1]], "saha": oyuncular.map(func(o): return {"ad": o.ad, "no": o.forma_no, "id": o.havuz_id, "dis": o.dis, "sari": o.sari, "kond": roundi(o.kond), "guc": o.guc})}}
	canli.yaz("sahaOdalar/%s/kurtar" % ag_kod, {"ts": k.ts, "j": JSON.stringify(k)})

func _geri_don_kontrol():
	if not FileAccess.file_exists(AKTIF_ODA) or veri.profil == "": return
	var h = JSON.parse_string(FileAccess.get_file_as_string(AKTIF_ODA)); var simdi := Time.get_unix_time_from_system() * 1000.0
	if not (h is Dictionary) or String(h.get("uid", "")) != veri.profil or bool(h.get("kok", false)) != (veri.ONEK == "") or simdi - float(h.get("ts", 0)) > 3.0 * 3600000.0: _aktif_oda_sil(); return
	var v = await veri._oku("sahaOdalar/" + String(h.kod))
	if v == null and veri.durum != "hazir": return   # bağlantı yok: not kalsın
	if ag_rol != "" or oda_kod != "": return
	if not (v is Dictionary) or String(v.get("durum", "")) != "basladi" or not veri.profil in [String(v.get("sahip", "")), String(v.get("konuk", ""))]: _aktif_oda_sil(); return
	var ben: bool = (String(v.get("konuk", "")) if String(v.get("simHost", "sahip")) == "konuk" else String(v.get("sahip", ""))) == veri.profil
	if v.get("son") is Dictionary:
		var a := int(v.son.get("sA", 0)); var b := int(v.son.get("sB", 0)); _aktif_oda_sil()
		_bildir("Sen yokken maç bitti%s: %d - %d" % [" (hükmen)" if v.son.has("hk") else "", a if ben else b, b if ben else a]); return
	var net: Dictionary = v.get("net", {}) if v.get("net") is Dictionary else {}; var cn = net.get("canli", {}); var rt = cn.get("konuk" if ben else "host", 0) if cn is Dictionary else 0
	var rk: float = float(rt.get("ts", 0)) if rt is Dictionary else float(rt)
	if rk > 0.0 and simdi - rk > 150000.0: _aktif_oda_sil(); _bildir("Rakip de maçtan ayrılmış; maç kapandı"); return
	var kur = JSON.parse_string(String(v.kurtar.get("j", ""))) if v.get("kurtar") is Dictionary else null
	if ben and not (kur is Dictionary and kur.has("godot") and net.get("durum") is Dictionary): _aktif_oda_sil(); return
	_geri_don = {"d": net.get("durum", {}), "k": kur if kur is Dictionary else {}}
	_ag_kur(); oda_kod = String(h.kod); oda_sahibim = String(v.get("sahip", "")) == veri.profil; _bildir("Maça geri dönülüyor…")
	_oda_dinlemeye_basla()   # durum 'basladi' → ag_mac_baslat (geri dönüş)

func _geri_don_uygula():
	var G: Dictionary = _geri_don; _geri_don = null
	if G.k.get("olaylar") is Array: olaylar = G.k.olaylar
	if ag_rol != "host": hud.goster("MAÇA DÖNDÜN · maç kaldığı yerden sürüyor", 2.6); return
	var d: Dictionary = G.d; var k: Dictionary = G.k
	if float(d.get("H", 0)) > 0.0: sure_ayarla(float(d.H) / 30.0)
	if int(d.get("dirA", yon_k)) != yon_k: _yon_ayarla(int(d.dirA))
	for i in 2:
		var g: Dictionary = k.get("deg", {}); var tk: int = [1, -1][i]
		if k.get("durma") is Array: durma[i + 1] = float(k.durma[i])
		if k.get("istat") is Dictionary: istat[tk].merge(k.istat.get(["a", "b"][i], {}), true)
		if g.has("hak"): deg_hak[tk] = int(g.hak[i]); yedekler[tk] = g.yedek[i]; cikanlar[tk] = g.cikan[i]
	mv.yukle(k.get("mv", {})); var S: Array = k.get("deg", {}).get("saha", [])
	for i in mini(S.size(), oyuncular.size()):
		var o = oyuncular[i]; var s: Dictionary = S[i]; o.ad = String(s.ad); o.forma_no = String(s.no); o.havuz_id = String(s.id); o.sari = int(s.sari); o.kond = float(s.kond); o.guc = float(s.guc); o.dis = bool(s.dis); o.visible = not o.dis
		if k.get("oyist") is Array and i < k.oyist.size() and k.oyist[i] is Dictionary and not k.oyist[i].is_empty(): oyist[o] = k.oyist[i]
	skor = [int(d.get("sA", 0)), int(d.get("sB", 0))]; sure = float(d.get("sa", 0)); devre = int(d.get("dv", 1)); uzatma = float(d.get("uz", 0)); uzatma_verildi = int(d.get("uv", 0)) == 1
	_baslama_vurusu(-1 if randf() < 0.5 else 1)   # duraklayan oyun santra dizilişinden değil, son konumlardan sürer
	for T in [[ev, d.get("a", [])], [dep, d.get("b", [])]]:
		for i in 11: if i * 3 + 2 < T[1].size() and float(T[1][i * 3]) > -900.0 and not T[0][i].dis: T[0][i].position = Vector3(T[1][i * 3], 0, T[1][i * 3 + 1]); T[0][i].rotation.y = float(T[1][i * 3 + 2]); T[0][i].hiz = Vector3.ZERO
	var tp: Dictionary = d.get("top", {}); top.sahip = null; top.hiz = Vector3.ZERO; top.disarida = false; top.golde = false; top.position = Vector3(clampf(float(tp.get("x", 0)), -51.5, 51.5), Top.R, clampf(float(tp.get("z", 0)), -33.0, 33.0))
	durum = "oyun"; durum_sure = 0.0; duran_oyuncu = null; _atici = null; kontrol = _en_yakin(ev); kontrol2 = _en_yakin(dep)
	ozel_uygula()
	hud.goster("MAÇA DÖNDÜN · %d - %d · %d. dakika" % [skor[0], skor[1], mac_dakika()], 2.6)
	if has_meta("ag_test"): print("AG geri dondu skor=%s sure=%.1f devre=%d" % [skor, sure, devre])

func ag_birak():
	ag_ek.bitir(); ag_ol.bitir(); hud.ag_cubuk = []
	_aktif_oda_sil()
	_bag_durdur()
	if _ag_dinle: _ag_dinle.durdur(); _ag_dinle = null
	if ag_rol == "konuk" and ag_kod != "": canli.sil("sahaOdalar/%s/net/girdi" % ag_kod)
	ag_rol = ""; ag_kod = ""; kontrol2 = null
	remove_meta("ikinci_oto")

# ═════════ ARKADAŞ ODASI (saha.html odaOlustur / odayaGir / odaDinle / odaBaslat / odaCik) ═════════
# sahaOdalar/Saha-XXXX = {sahip, sahipAd, sahipTakim, sahipPuan, sureDk, hava, durum:'bekliyor', ts}; konuk girince konuk* alanları;
# sahip "Başlat" deyince {simHost, basTs, son:null, durum:'basladi'} → iki cihaz da maçı kurar. Sahip çıkarsa oda silinir.
signal oda_degisti(v)
var oda_kod := ""
var oda_sahibim := false
var _havuz_konuk := ""
var oda_veri = null
var _oda_dinle = null
# saha.html _cihazGucPuani: maçı güçlü cihaz yönetir (işlemci, bellek ve son maçın kare hızı)
func cihaz_puani() -> int:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--cihaz-puan="): return int(a.substr(13))
	var cek := OS.get_processor_count(); var gb: float = float(OS.get_memory_info().get("physical", 0)) / 1073741824.0; gb = gb if gb > 0.1 else 4.0
	var p := (0 if gb < 2.6 or cek <= 4 else (100 if gb < 5.2 else 200)) if OS.has_feature("mobile") else 200
	return int(p + mini(12, cek) * 3 + minf(8.0, gb) * 4.0 + minf(60.0, float(ayarlar.al("sonFps", 0))) * 2.0)

func _oda_kod_uret() -> String:
	return "Saha-%04d" % (randi() % 9000 + 1000)

func oda_olustur(kod := "") -> String:
	_ag_kur()
	for deneme in 6:
		var k: String = kod if kod != "" else _oda_kod_uret()
		var var_mi = await veri._oku("sahaOdalar/" + k)
		if var_mi != null and kod == "": continue
		var t: Dictionary = veri.benim_takim()
		var v := {"sahip": veri.profil, "sahipAd": veri.ad if veri.ad != "" else "Oyuncu", "sahipTakim": t.get("id", null), "sahipPuan": cihaz_puani(),
			"sureDk": veri.mod_suresi("arkadas"), "hava": String(arkadas.oda_ayar.hava), "dereceli": bool(arkadas.oda_ayar.dereceli), "durum": "bekliyor",
			"ts": Time.get_unix_time_from_system() * 1000.0}
		v["sahipKadro"] = _oda_kadro()
		if kod == "":   # aynı numarayı aynı anda iki kişi alamasın: kayıt yalnız boşsa yazılır
			var yk: Array = await veri._istek_ham("%s/%ssahaOdalar/%s.json?auth=%s" % [veri.DB, veri.ONEK, k, veri._id_token], PackedStringArray(["Content-Type: application/json", "if-match: null_etag"]), HTTPClient.METHOD_PUT, JSON.stringify(v))
			if yk[0] == 412: continue
			if yk[0] != 200: return ""
		elif not await veri._yaz("sahaOdalar/" + k, v): return ""
		oda_kod = k; oda_sahibim = true
		_oda_dinlemeye_basla()
		return k
	return ""

func oda_gir(kod: String) -> String:
	_ag_kur()
	kod = kod.strip_edges()
	if kod.length() == 4 and kod.is_valid_int(): kod = "Saha-" + kod
	if kod.to_lower().begins_with("saha-"): kod = "Saha-" + kod.substr(5)
	var v = await veri._oku("sahaOdalar/" + kod)
	if not (v is Dictionary): return "Bu numarada bir oda yok."
	if v.get("konuk") != null and String(v.konuk) != veri.profil: return "Oda dolu."
	if String(v.get("sahip", "")) == veri.profil: return "Bu senin odan."
	var t: Dictionary = veri.benim_takim()
	var g := {"konuk": veri.profil, "konukAd": veri.ad if veri.ad != "" else "Oyuncu", "konukTakim": t.get("id", null), "konukPuan": cihaz_puani(), "konukKadro": _oda_kadro()}
	if not await veri._yaz("sahaOdalar/" + kod, g, HTTPClient.METHOD_PATCH): return "Odaya girilemedi."
	oda_kod = kod; oda_sahibim = false
	_oda_dinlemeye_basla()
	return ""

# saha.html _odaMacDinle: maç sürerken odanın tamamı (net/*, kurtar) değil, yalnız küçük alanlar dinlenir; maç bitince yine bütün oda
const ODA_MAC_ALAN := ["durum", "son", "konuk", "rovansBasla"]
var _oda_mac_d := []
func _oda_mac_birak():
	for d in _oda_mac_d: d.durdur()
	_oda_mac_d = []
func _oda_mac_dinle():
	if oda_kod == "" or ag_rol == "" or not _oda_mac_d.is_empty() or not (oda_veri is Dictionary): return
	if _oda_dinle: _oda_dinle.durdur(); _oda_dinle = null
	var kod := oda_kod; var ilk_son = oda_veri.get("son")
	for a in ODA_MAC_ALAN:
		var d = canli.dinle("sahaOdalar/%s/%s" % [kod, a]); _oda_mac_d.append(d)
		d.degisti.connect(func(x):
			if oda_kod != kod or _oda_mac_d.is_empty() or not (oda_veri is Dictionary) or oda_veri.get(a) == x: return
			if a == "durum" and x == null: _oda_mac_birak(); _oda_isle(null); return   # oda silindi
			var v: Dictionary = oda_veri.duplicate(); v[a] = x
			if a == "son" and x is Dictionary and x != ilk_son and ag_rol == "konuk" and durum != "bitti": get_tree().create_timer(4.0).timeout.connect(func(): _konuk_bitir("oda-kaydi", x))   # bitiş paketi kaybolduysa
			_oda_isle(v))
# Konuk maç sonuna yedek yoldan geçer (saha.html odaKonukBitir): bitiş paketi gelmediyse oda kaydı ya da dolan süre
func _konuk_bitir(neden: String, s = null):
	if ag_rol != "konuk" or _ag_bitti_goster or durum == "bitti": return
	_ag_bitti_goster = true
	if s is Dictionary: skor = [int(s.get("sA", skor[0])), int(s.get("sB", skor[1]))]; if s.get("pen") is Array: PEN = {"sonuc": s.pen, "faz": "bitti", "a": [], "b": []}
	durum = "bitti"; durum_sure = 4.0; ses.mac_sonu(sign(skor[1] - skor[0])); _bag_kapat(); _mac_sonu_paneli(); _mac_sonu_kayit()
	if has_meta("ag_test"): print("AG konuk bitti (%s) skor %s" % [neden, skor])

func _oda_dinlemeye_basla():
	_oda_mac_birak()
	if _oda_dinle: _oda_dinle.durdur()
	_oda_dinle = canli.dinle("sahaOdalar/" + oda_kod)
	_oda_dinle.degisti.connect(_oda_isle)

func _oda_isle(v):
	var v2 = v.duplicate() if v is Dictionary else null
	if v2 is Dictionary: v2.erase("net")
	oda_veri = v2
	emit_signal("oda_degisti", oda_veri)
	if oda_veri == null:
		if ag_rol == "":
			if has_meta("lig_lobi"): _bildir("Rakip bekleme ekranından ayrıldı. Maça yeniden girebilirsin.")
			oda_cik(true)
		return
	if oda_sahibim and oda_veri.get("konuk") != null and String(oda_veri.konuk) != _havuz_konuk:   # rakibin oyuncu güçleri güncel olsun
		_havuz_konuk = String(oda_veri.konuk); (func(): var hv = await veri._oku("oyuncuHavuzu"); if hv is Dictionary and ag_rol == "": veri.havuz = hv).call()
	if String(oda_veri.get("durum", "")) == "basladi" and ag_rol == "" and not has_meta("oda_mac_suruyor"):
		set_meta("oda_mac_suruyor", true)
		ag_mac_baslat(oda_kod, oda_veri, oda_sahibim)
	if oda_veri is Dictionary: _rovans_izle()
	if has_meta("oto_baslat") and oda_sahibim and oda_veri.get("konuk") != null and String(oda_veri.get("durum", "")) == "bekliyor":
		remove_meta("oto_baslat"); oda_baslat()

# RÖVANŞ (saha.html rovansIste): iki taraf da isterse aynı odada, aynı ayarlarla yeni maç başlar
var _rov_bas := 0.0
var _rov_ben := false
func rovans_iste():
	if oda_kod == "": return
	_rov_ben = true; canli.yaz("sahaOdalar/%s/rovans/%s" % [oda_kod, "host" if oda_sahibim else "konuk"], {".sv": "timestamp"}, false); emit_signal("oda_degisti", oda_veri)
func rovans_durum() -> String:   # "": yok, "ben": rakip bekleniyor, "rakip": rakip istiyor
	var r = oda_veri.get("rovans") if oda_veri is Dictionary else null
	if r is Dictionary and float(r.get("konuk" if oda_sahibim else "host", 0)) > _rov_bas and not _rov_ben: return "rakip"
	return "ben" if _rov_ben else ""
func _rovans_izle():
	if not has_meta("oda_mac_suruyor") or durum != "bitti": return
	if float(oda_veri.get("rovansBasla", 0)) > _rov_bas:
		_rov_ben = false; var k: String = oda_kod; ag_birak(); _panel_kapat(); if toren != null and toren.aktif: toren.bitis = Callable(); toren.bitir()
		hud.gol_bant = {}; hud.deg_bant = []; if has_meta("ag_test"): print("AG rövanş başladı")
		ag_mac_baslat(k, oda_veri, oda_sahibim); hud.goster("Rövanş başladı", 2.0); return
	var r = oda_veri.get("rovans")
	if oda_sahibim and _rov_ben and r is Dictionary and float(r.get("konuk", 0)) > _rov_bas and not has_meta("rov_yaz"):
		set_meta("rov_yaz", true); await veri._yaz("sahaOdalar/" + oda_kod, {"net": null, "rovans": null, "son": null, "rovansBasla": {".sv": "timestamp"}}, HTTPClient.METHOD_PATCH); remove_meta("rov_yaz")

func oda_baslat():
	if oda_kod == "" or not oda_sahibim or not (oda_veri is Dictionary) or oda_veri.get("konuk") == null: return
	var sp: float = float(oda_veri.get("sahipPuan", 0)); var kp: float = float(oda_veri.get("konukPuan", 0))
	await veri._yaz("sahaOdalar/" + oda_kod, {"simHost": "konuk" if kp > sp + 40 else "sahip", "basTs": Time.get_unix_time_from_system() * 1000.0, "son": null, "durum": "basladi"}, HTTPClient.METHOD_PATCH)

func oda_cik(sessiz := false):
	var k := oda_kod
	if _oda_dinle: _oda_dinle.durdur(); _oda_dinle = null
	_oda_mac_birak()
	ag_birak()
	remove_meta("oda_mac_suruyor")
	if has_meta("lig_lobi"): remove_meta("lig_lobi")
	oda_kod = ""; oda_veri = null
	if k != "" and not sessiz:
		if oda_sahibim: veri._yaz("sahaOdalar/" + k, null, HTTPClient.METHOD_DELETE)
		else: veri._yaz("sahaOdalar/" + k, {"konuk": null, "konukAd": null, "net/girdi": null}, HTTPClient.METHOD_PATCH)
	oda_sahibim = false

func _ag_test_yaz():
	if ag_rol == "": return
	var gt: float = Time.get_unix_time_from_system()
	print("AGT %s t=%.2f top=(%.2f,%.2f,%.2f) ev5=(%.2f,%.2f) dep5=(%.2f,%.2f) skor=%s sure=%.1f durum=%s k2=%s gecikme=%.0f tampon=%d" % [ag_rol, gt, top.position.x, top.position.y, top.position.z,
		ev[5].position.x, ev[5].position.z, dep[5].position.x, dep[5].position.z, skor, sure, durum, (dep.find(kontrol2) if ag_rol == "host" else dep.find(kontrol)), _ag_gecikme, _ag_tampon.size()])
	if ag_rol == "konuk" and has_meta("ag_girdi_test"):   # konuk: sağa koş, ara ara pas
		set_meta("ag_joy_test", Vector2(1, 0)); hud.kos_basili = true
		hud.pas_bas = true; if randf() < 0.4: hud.uzun_bas = true
	if ag_rol == "konuk": print("OLAY konuk %s rtt=%.0f q=%d/%d etiket=%s ses=%d" % [get_meta("ag_olay_say", {}), ag_ol.rtt, ag_ol.qA, ag_ol.qB, hud.etiket.values(), ses.ses_gunluk.size()])
	else: print("OLAY host kuyruk=%d rtt=%.0f q=%d/%d vk=%s" % [ag_ol.n, ag_ol.rtt, ag_ol.qA, ag_ol.qB, not VK.is_empty()])
	if ag_rol == "host":
		print("AGT host uzak x=%s c=%s k2_hiz=%.2f" % [_uzak.get("x", "-"), _uzak.get("c", {}), kontrol2.hiz.length() if kontrol2 else -1.0])

# ═════════ LİG MAÇI (saha.html LİG LOBİSİ / sahaCanliYaz / sahaFiksturSonucuKaydet) ═════════
# Lig maçı iki gerçek kullanıcıyla, ayrı cihazlarda: her fikstür maçının sabit odası sahaOdalar/Lig-<maçId>. İlk giren odayı kurar ve geri sayımsız
# bekler; ikinci giren katılır, oda sahibi maçı kendiliğinden başlatır. Taraf: takımın sahibi kendi takımını oynar; sahipsiz takımı herhangi bir
# kullanıcı alabilir. Oda sahibi 5 sn'de bir lobiTs yazar; 20 sn sessiz kalan bekleme odası devralınır. Sonucu maçı YÖNETEN cihaz yazar.
var lig_fk = null                # {ligId, matchId, homeId, awayId, benTarafHome}
var _lobi_t := 0.0
var _canli_t := 0.0
var _canli_onb := {}

func lig_taraf(m: Dictionary) -> String:
	var ben := String(veri.kayit.get("takimId", ""))
	if ben != "" and String(m.get("homeId", "")) == ben: return "home"
	if ben != "" and String(m.get("awayId", "")) == ben: return "away"
	if not veri.takim_sahibi(String(m.get("homeId", ""))): return "home"
	if not veri.takim_sahibi(String(m.get("awayId", ""))): return "away"
	return ""

func lig_lobi_gir(mid: String) -> String:
	_ag_kur()
	var m = veri.fikstur.get(mid)
	if not (m is Dictionary): return "Maç bulunamadı"
	if not m.get("sahaOnayli", false): return "Bu maç henüz yönetici onayı bekliyor"
	var taraf := lig_taraf(m)
	if taraf == "": return "Bu maçın iki takımı da başka kullanıcılara ait"
	var kod := "Lig-" + mid.replace(".", "_").replace("#", "_").replace("$", "_").replace("[", "_").replace("]", "_").replace("/", "_")
	var cur = await veri._oku("sahaOdalar/" + kod)
	var simdi: float = Time.get_unix_time_from_system() * 1000.0
	var lig := {"ligId": veri.lig_id, "matchId": mid, "homeId": m.homeId, "awayId": m.awayId}
	var ad: String = veri.ad if veri.ad != "" else "Oyuncu"
	var bayat: bool = cur is Dictionary and String(cur.get("durum", "")) != "basladi" and simdi - float(cur.get("lobiTs", cur.get("ts", 0))) > 20000.0
	if not (cur is Dictionary) or bayat or not (cur.get("lig") is Dictionary) or String(cur.lig.get("matchId", "")) != mid:
		var tid: String = String(m.homeId if taraf == "home" else m.awayId)
		var v := {"sahip": veri.profil, "sahipAd": ad, "sahipTakim": tid, "sahipTaraf": taraf, "sahipPuan": cihaz_puani(), "sahipKadro": _oda_kadro() if tid == String(veri.kayit.get("takimId", "")) else null, "sureDk": veri.mod_suresi("lig"),
			"hava": String(ayarlar.al("hava", "gece")), "durum": "bekliyor", "ts": simdi, "lobiTs": simdi, "lig": lig}
		if not await veri._yaz("sahaOdalar/" + kod, v): return "Maç odasına girilemedi"
		oda_kod = kod; oda_sahibim = true
	elif String(cur.get("sahip", "")) == veri.profil:
		if String(cur.get("durum", "")) == "basladi": return "Bu maç şu an oynanıyor"
		oda_kod = kod; oda_sahibim = true
	else:
		if cur.get("konuk") != null and String(cur.konuk) != veri.profil: return "Bu maç başka iki kullanıcı arasında oynanıyor"
		if String(cur.get("durum", "")) == "basladi": return "Bu maç şu an oynanıyor"
		var t2: String = "away" if String(cur.get("sahipTaraf", "home")) == "home" else "home"
		var tid2: String = String(m.homeId if t2 == "home" else m.awayId)
		var sh2: String = veri.takim_sahibi(tid2)
		if sh2 != "" and sh2 != veri.profil: return "Bu maçta alabileceğin boş taraf yok"
		if not await veri._yaz("sahaOdalar/" + kod, {"konuk": veri.profil, "konukAd": ad, "konukTakim": tid2, "konukTaraf": t2, "konukPuan": cihaz_puani(), "konukKadro": _oda_kadro() if tid2 == String(veri.kayit.get("takimId", "")) else null}, HTTPClient.METHOD_PATCH):
			return "Maç odasına girilemedi"
		oda_kod = kod; oda_sahibim = false
	set_meta("lig_lobi", mid)
	if oda_sahibim: set_meta("oto_baslat", true)   # rakip gelince maç kendiliğinden başlar (geri sayım yok)
	_oda_dinlemeye_basla()
	return ""

# bekleme odası canlı tutulur (5 sn'de bir lobiTs)
func _lobi_adim(dt: float):
	if not has_meta("lig_lobi") or not oda_sahibim or ag_rol != "" or oda_kod == "": return
	_lobi_t += dt
	if _lobi_t >= 5.0:
		_lobi_t = 0.0; canli.yaz("sahaOdalar/%s/lobiTs" % oda_kod, Time.get_unix_time_from_system() * 1000.0)

# Lig maçı başladığında yöneten cihaz için fikstür bağlamı
func _lig_baglam(oda: Dictionary):
	lig_fk = null; lig_son = null
	if not (oda.get("lig") is Dictionary): return
	var L: Dictionary = oda.lig
	lig_fk = {"ligId": String(L.get("ligId", veri.lig_id)), "matchId": String(L.matchId), "homeId": String(L.homeId), "awayId": String(L.awayId),
		"benTarafHome": String(oda.get("sahipTakim", "")) == String(L.homeId)}
	lig_son = lig_fk
	_canli_onb = {}; _canli_sh = {}; _canli_mom = {}

func _ev_olay(olay_l: Array) -> Array:
	var r := []
	for e in olay_l:
		var x: Dictionary = e.duplicate()
		if not lig_fk.benTarafHome:
			if x.get("team") == "home": x.team = "away"
			elif x.get("team") == "away": x.team = "home"
		r.append(x)
	return r

func _istat_ev_dep() -> Dictionary:
	var t: float = istat[1].sahiplik + istat[-1].sahiplik
	var pa := 50 if t < 1.0 else int(round(istat[1].sahiplik / t * 100.0))
	var a: Dictionary = istat[1].duplicate(); a.sahiplik = pa
	var b: Dictionary = istat[-1].duplicate(); b.sahiplik = 100 - pa
	return {"home": a, "away": b} if lig_fk.benTarafHome else {"home": b, "away": a}

# CANLI YAZIM (sahaCanliYaz): Puan Tablosu'nun canlı görünümü; değişmeyen alanlar gönderilmez, istatistik en çok 2 sn'de bir
func _lig_canli_adim(dt: float):
	if lig_fk == null or ag_rol != "host" or durum == "bitti": return
	_canli_t += dt
	if _canli_t < 0.5: return
	_canli_t = 0.0
	var yol := "sahaVeri/leagues/%s/matches/%s" % [lig_fk.ligId, lig_fk.matchId]
	var hG: int = skor[0] if lig_fk.benTarafHome else skor[1]
	var aG: int = skor[1] if lig_fk.benTarafHome else skor[0]
	var simdi: float = Time.get_unix_time_from_system() * 1000.0
	var g := {"isLive": true, "sahaMode": true, "played": false, "sahaCanliTs": simdi, "sahaOynayan": veri.profil, "homeGoals": hG, "awayGoals": aG,
		"minute": clampi(mac_dakika(), 0, 120), "sahaUzatma": int(round(uzatma / HALF * 45.0)) if uzatma_verildi else 0}
	if int(_canli_onb.get("evN", -1)) != olaylar.size(): _canli_onb.evN = olaylar.size(); g["events"] = _ev_olay(olaylar)
	if simdi - float(_canli_onb.get("istT", 0)) > 2000.0: _canli_onb.istT = simdi; g["sahaStats"] = _istat_ev_dep()
	_lig_canli_ek(g, simdi)
	canli.guncelle(yol, g)

# SONUÇ (sahaFiksturSonucuKaydet): played, skor, olaylar, istatistik, kadro, bitiş zamanı
func _lig_sonuc_yaz():
	if lig_fk == null or ag_rol != "host": return
	var yol := "sahaVeri/leagues/%s/matches/%s" % [lig_fk.ligId, lig_fk.matchId]
	var hG: int = skor[0] if lig_fk.benTarafHome else skor[1]
	var aG: int = skor[1] if lig_fk.benTarafHome else skor[0]
	mv.bekleyenler(); var kadro: Dictionary = mv.kadro(lig_fk.benTarafHome); var olay_l := _ev_olay(olaylar)
	var g := {"isLive": false, "played": true, "sahaMode": true, "homeGoals": hG, "awayGoals": aG, "minute": 90, "events": olay_l,
		"sahaStats": _istat_ev_dep(), "sahaKadro": kadro, "sahaBitisTs": Time.get_unix_time_from_system() * 1000.0, "tabela": null}
	canli.sil("paylasilan/canliMaclar/" + lig_fk.matchId)
	var mo := mac_mvp(); var fk: Dictionary = lig_fk
	if not mo.is_empty(): g["sahaMvp"] = {"ad": mo.ad.left(60), "p": mo.p, "taraf": "home" if (mo.t == 1) == bool(lig_fk.benTarafHome) else "away"}
	var ok: bool = await veri._yaz(yol, g, HTTPClient.METHOD_PATCH)
	hud.goster("KAYDEDİLDİ · Sonuç Puan Tablosu'na işlendi" if ok else "KAYIT HATASI · Sonuç yazılamadı", 2.4)
	if has_meta("ag_test"): print("AG lig sonuc yazildi ok=%s %d-%d" % [ok, hG, aG])
	await mv.lig_yaz(fk, olay_l, hG, aG, mo)
	lig_fk = null

# ───────── MAÇ SONU KAYDI (saha.html bitir → sahaMacGecmisYaz + sahaMacKazanciOde + sahaUyumArtir) ─────────
# Her cihaz kendi tarafını yazar. Lig maçında kazanç yalnız takımın sahibine; arkadaş maçında iki oyuncuya; yapay zekâ maçında yönetici
# tutar girdiyse. Antrenman, serbest maç ve izleme kaydedilmez.
var _mac_bas_ms := 0.0
var _kayit_yapildi := false

func _mac_sonu_kayit():
	_aktif_oda_sil()
	if ag_rol != "" and oda_kod != "" and not _oda_mac_d.is_empty(): _oda_dinlemeye_basla()   # rövanş ve oda durumu için yine bütün oda
	if _kayit_yapildi or demo or ant_tur != "" or String(get_meta("mac_tur", "")) == "serbest" or String(get_meta("kur_ant", "")) != "": return
	_kayit_yapildi = true
	var ag := ag_rol != ""
	var benim_ev: bool = ag_rol == "host" if ag else true     # ev = maçı yöneten cihazın takımı (yerelde her zaman ben)
	var ben: int = skor[0] if benim_ev else skor[1]
	var rak: int = skor[1] if benim_ev else skor[0]
	var rakip: String = (dep_tam if dep_tam != "" else dep_ad) if benim_ev else (ev_tam if ev_tam != "" else ev_ad)
	var taraf := "home" if benim_ev else "away"
	var golcu := []
	for o in olaylar:
		if o.get("type") in ["goal", "pen_goal"] and o.get("team") == taraf and String(o.get("player", "")) != "": golcu.append(String(o.player))
	var sure_sn := int(round((veri.simdi_ms() - _mac_bas_ms) / 1000.0)) if _mac_bas_ms > 0.0 else 0
	var tur := "ai"; var an := ""; var ev_mi = null; var ode := true
	var L = ag_oda.get("lig") if ag and ag_oda is Dictionary else null
	if L is Dictionary:
		tur = "lig"; an = "lig_" + String(L.get("matchId", ""))
		var ben_tid := String(ag_oda.get("sahipTakim" if benim_ev else "konukTakim", ""))
		ev_mi = ben_tid == String(L.get("homeId", ""))
		ode = String(veri.kayit.get("takimId", "")) == ben_tid      # saha: _L.sahibi
	elif ag:
		tur = "arkadas"; an = "ark_%s_%d" % [ag_kod, int(_mac_bas_ms)]
	else:
		an = "ai_%d" % int(_mac_bas_ms if _mac_bas_ms > 0.0 else veri.simdi_ms())
	if has_meta("ag_test") or has_meta("kayit_test"): print("KAYIT tur=%s an=%s ben=%d rak=%d golcu=%s ode=%s" % [tur, an, ben, rak, golcu, ode])
	if tur == "arkadas" and ag_oda is Dictionary:
		var trk = oda_veri.get("turnuva") if oda_veri is Dictionary else null
		if trk is Dictionary and ag_rol == "host": arkadas.trn_sonuc(trk, String(ag_oda.get("sahip", "")), String(ag_oda.get("konuk", "")), ben, rak, PEN.get("sonuc") if PEN.get("sonuc") is Array else null)
		elif trk == null: arkadas.dereceli_mac_sonu("ark_%s_%d" % [ag_kod, int(ag_oda.get("rovansBasla", ag_oda.get("basTs", 0)))], ben, rak)
	var ok: bool = await veri.mac_gecmis_yaz(tur, an, ben, rak, rakip, golcu, ev_mi, sure_sn)
	if not ok: return
	if tur != "ai":
		var ids := KadroEsitle.ilk_dizi(KadroEsitle.uygun_kadro(veri.kayit.get("kadro", {}), veri.havuz)).filter(func(x): return x != "")
		await veri.uyum_artir(ids)
	if not ode: return
	var tutar: int = await veri.mac_kazanci_ode(tur, an, ben, rak)
	if tutar > 0:
		var ad: String = {"galibiyet": "Galibiyet", "beraberlik": "Beraberlik", "maglubiyet": "Mağlubiyet"}["galibiyet" if ben > rak else ("beraberlik" if ben == rak else "maglubiyet")]
		hud.goster("+%d SL · %s · %s" % [tutar, ad, {"lig": "lig maçı", "ai": "yapay zekâ maçı", "arkadas": "arkadaş maçı"}[tur]], 2.6)

# Puan Tablosu'nun mini sahası, baskımetre, topa sahip olma ve canlı izleme (saha.html sahaCanliYaz / _sahaTopKonumu / _sahaOyuncuKonumlari):
# konumlar ev sahibi bakışıyla -1..1 (x: ev sahibinin hücum yönü, z aynı işaretle aynalanır), sabit alanlar 15 sn'de bir tazelenir.
var _canli_sh := {}
var _canli_mom := {}
func _lig_canli_ek(g: Dictionary, simdi: float):
	var bh: bool = lig_fk.benTarafHome
	var dirA := 1.0 if yon_k >= 0 else -1.0
	var konum := func(p: Vector3, lim: float) -> Array:
		var x: float = p.x * dirA / SAHA_X * (1.0 if bh else -1.0)
		var z: float = p.z / SAHA_Z * dirA * (1.0 if bh else -1.0)
		return [snappedf(clampf(x, -lim, lim), 0.01), snappedf(clampf(z, -lim, lim), 0.01)]
	var t: Array = konum.call(top.position, 1.0)
	var son = top.son_dokunan
	var dok_a: bool = son != null and son.takim == 1
	var atak := "home" if dok_a == bh else "away"
	g["ballX"] = t[0]; g["ballZ"] = t[1]; g["ballAttack"] = atak; g["ballTs"] = {".sv": "timestamp"}
	var evT: Array = ev if bh else dep; var depT: Array = dep if bh else ev
	g["homePlayers"] = evT.map(func(o): return null if o.dis or not o.visible else konum.call(o.position, 1.0))
	g["awayPlayers"] = depT.map(func(o): return null if o.dis or not o.visible else konum.call(o.position, 1.0))
	g["izleYon"] = {"dirA": int(dirA), "benHome": bh, "devre": 2 if devre == 2 else 1}
	g["vurus"] = istat[1].sut + istat[-1].sut
	var dk := clampi(mac_dakika(), 0, 120)
	# topa sahip olma (dakika başına ms) ve baskımetre (−5..5)
	var gecen := minf(3000.0, simdi - float(_canli_onb.get("shT", simdi)))
	_canli_onb.shT = simdi
	if gecen > 0.0:
		var o: Dictionary = _canli_sh.get(str(dk), {"h": 0, "a": 0})
		o["h" if atak == "home" else "a"] = int(o["h" if atak == "home" else "a"]) + int(round(gecen)); _canli_sh[str(dk)] = o
		var yon := 1.0 if atak == "home" else -1.0
		_canli_mom[str(dk)] = clampf(float(_canli_mom.get(str(dk), 0.0)) + yon * maxf(0.0, yon * t[0]) * gecen / 1000.0 * 0.4, -5.0, 5.0)
		g["momentum/" + str(dk)] = snappedf(_canli_mom[str(dk)], 0.1)
	if simdi - float(_canli_onb.get("shY", 0)) > 2000.0: _canli_onb.shY = simdi; g["sahiplik"] = _canli_sh.duplicate(true)
	var hx := func(c: Color) -> String: return "#" + c.to_html(false)
	var sy := func(c: Color) -> int: return c.to_rgba32() >> 8   # izleyici forma rengini SAYI bekler (MATS.setHex)
	var rA: Array = _boya_renk[1]; var rB: Array = _boya_renk[-1]; var kE := sy.call(kaleci_rengi(1 if bh else -1)) as int; var kD := sy.call(kaleci_rengi(-1 if bh else 1)) as int
	var evR: Array = rA if bh else rB; var depR: Array = rB if bh else rA
	if simdi - float(_canli_onb.get("sabitT", 0)) > 15000.0:
		_canli_onb.sabitT = simdi
		g["homeJer"] = sy.call(evR[0]); g["awayJer"] = sy.call(depR[0])
		g["sahaHavaAn"] = _hava_aktif() if _hava_ilk == "" or _hava_ilk == _hava_aktif() else _hava_ilk + ">" + _hava_aktif(); g["sahaMode"] = true
		g["ekranOran"] = snappedf(get_viewport().get_visible_rect().size.x / maxf(1.0, get_viewport().get_visible_rect().size.y), 0.001)
	var faz := "bitti" if durum == "bitti" else ("devre" if durum == "devre" else "oyun")
	g["tabela"] = {"solKod": ev_ad, "sagKod": dep_ad, "solRenk": hx.call(rA[0]), "sagRenk": hx.call(rB[0]), "solSkor": skor[0], "sagSkor": skor[1],
		"devre": "%d. YARI" % devre, "sure": _saat_metni(), "uz": ("+%d" % int(round(uzatma / HALF * 45.0))) if uzatma_verildi and uzatma > 0.0 else "",
		"solTaraf": "home" if bh else "away", "insanTaraf": "home" if bh else "away", "saniye": snappedf(mac_saniye(), 0.1), "hiz": 2700.0 / maxf(1.0, HALF),
		"akiyor": durum == "oyun", "ts": simdi, "faz": faz, "kit": {"h": [sy.call(evR[0]), sy.call(evR[1]), kE], "a": [sy.call(depR[0]), sy.call(depR[1]), kD]}}
	var TB: Dictionary = g["tabela"]
	if not hud.gol_bant.is_empty():
		var gb: Dictionary = hud.gol_bant; if _canli_onb.get("gbI", null) != [gb.ad, gb.dk, skor.duplicate()]: _canli_onb["gbI"] = [gb.ad, gb.dk, skor.duplicate()]; _canli_onb["gbT"] = simdi
		TB["gb"] = {"ad": gb.ad, "kk": gb.kk, "kod": gb.kod, "renk": hx.call(gb.renk), "yazi": hx.call(gb.yazi), "dk": gb.dk, "ts": _canli_onb.get("gbT", simdi)}
	if not hud.deg_bant.is_empty(): var db: Dictionary = hud.deg_bant[0]; TB["dg"] = {"faz": db.faz, "ad": db.ad, "kod": db.kod, "renk": hx.call(db.renk), "yazi": hx.call(db.yazi), "sira": db.sira}
	if deg_hak[1] < _canli_onb.get("dh", [99, 99])[0] or deg_hak[-1] < _canli_onb.get("dh", [99, 99])[1]: _canli_onb["dg"] = _canli_onb.has("dh")
	if not _canli_onb.has("dh"): _canli_onb["dh"] = [deg_hak[1], deg_hak[-1]]
	if _canli_onb.get("dg", false):   # değişiklikten sonra sahadaki güncel adlar (kaleci önde)
		var kd := func(L: Array): return (L.filter(func(o): return o.mevki == "K") + L.filter(func(o): return o.mevki != "K")).map(func(o): return {"ad": o.ad, "no": o.forma_no})
		TB["kadro"] = {"home": kd.call(evT), "away": kd.call(depT)}
	if not _canli_ol.is_empty() and simdi - float(_canli_ol.ts) < 12000.0: TB["ol"] = {"k": _canli_ol.k, "s": "home" if (_canli_ol.t == 1) == bh else "away", "p": _canli_ol.p, "p2": _canli_ol.p2, "ts": _canli_ol.ts}
	if toren != null and toren.aktif:   # tünel, devre arası ve kapanış törenlerinin kamerası
		var kb: Vector3 = -kamera.global_transform.basis.z; var kp: Vector3 = kamera.global_position; var yv := func(q: Vector3): return [snappedf(q.x, 0.1), snappedf(q.y, 0.1), snappedf(q.z, 0.1)]
		TB["tk"] = {"c": yv.call(kp), "b": yv.call(kp + kb * 20.0), "f": roundi(kamera.fov), "ts": simdi}
		TB["faz"] = {"giris": "tunel", "ikinci": "tunel", "devre": "devre", "son": "bitti"}.get(String(toren.tur), faz)
	# paylaşılan canlı maç özeti (TV sekmesi): skor/dakika değişince ya da 5 sn'de bir
	var hG: int = int(g.homeGoals); var aG: int = int(g.awayGoals)
	var imza := "%s|%d|%d|%d" % [lig_fk.matchId, hG, aG, dk]
	if imza != String(_canli_onb.get("ortakI", "")) or simdi - float(_canli_onb.get("ortakT", 0)) > 5000.0:
		_canli_onb.ortakI = imza; _canli_onb.ortakT = simdi
		canli.yaz("paylasilan/canliMaclar/" + lig_fk.matchId, {"lig": lig_fk.ligId, "macId": lig_fk.matchId, "ev": veri.takim_adi(lig_fk.homeId), "dep": veri.takim_adi(lig_fk.awayId),
			"evG": hG, "depG": aG, "dk": dk, "basladi": true, "t": simdi})

# ═════════ MAÇ İÇİNDE DEĞİŞEN HAVA (saha.html havaDegisimKur / havaDegisimKontrol / havaGecisBaslat / havaGecisAdim) ═════════
# Ayarlar > "Hava değişimi" açıksa maçların ~%15'inde 25.–70. dakika arasında hava değişir. ~8 dk önce spiker tahmini söyler; geçiş ~35 sn'ye
# yayılır (gökyüzü, sis, gün ışığı, ortam adım adım; yağış birkaç damlayla başlayıp yoğunlaşır ya da azalarak diner). Kar örtüsü ~90 sn'de
# yavaşça beyazlar, hava açarsa ~70 sn'de erir. Top fiziği yağış belirginleşince (geçişin %40'ı) yeni havaya geçer. Konuk, yöneten cihazın
# paketindeki havadan aynı geçişi uygular. Antrenmanda yok.
const HAVA_GECIS := {"gunduz": ["yagmur", "sisli"], "aksam": ["gece", "yagmur"], "gece": ["yagmur", "kar"], "sisli": ["gunduz"], "yagmur": ["gunduz", "kar"], "kar": ["gunduz"]}
var HD := {}     # değişim planı {dk, yeni, tahmin, oldu}
var HG := {}     # süren geçiş

func _hava_deg_kur():
	HD = {}; HG = {}
	_hava_mac = ""; _hava_ilk = ""
	_hava_su = ""; _hava_uygula()
	_hava_ilk = _hava_aktif()
	var zorla: bool = OS.get_cmdline_user_args().has("--hava-degis")   # test: her maçta, 3. dakikada
	if not ayarlar.al("havaDegisim", true) or ant_tur != "" or String(get_meta("kur_ant", "")) != "" or (demo and not zorla): return
	if zorla: set_meta("hava_test", true)
	if not zorla and randf() > 0.15: return
	HD = {"dk": 3.0 if zorla else 25.0 + randf() * 45.0, "yeni": "", "tahmin": false, "oldu": false}
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--hava-yeni="): HD.yeni = x.substr(12)   # test
		if x.begins_with("--hava-dk="): HD.dk = float(x.substr(10))

func _hava_deg_adim(dt: float):
	if not HG.is_empty(): _hava_gecis_adim(dt)
	if HD.is_empty() or HD.oldu or durum == "bitti" or ag_rol == "konuk": return
	var dk := float(mac_dakika())
	if HD.yeni == "":
		var l: Array = HAVA_GECIS.get(_hava_aktif(), HAVA_GECIS.gunduz); HD.yeni = l[randi() % l.size()]
	if not HD.tahmin and dk >= maxf(minf(12.0, HD.dk - 1.0), HD.dk - 8.0):
		HD.tahmin = true; if ses: ses._spk_soyle("spiker", "havaspiker", false, 1, mac_dakika(), "hava")
	if dk < HD.dk: return
	HD.oldu = true
	_hava_gecis_baslat(_hava_aktif(), String(HD.yeni))
	if ses: ses._spk_soyle("spiker", "havaspiker", true, 1, mac_dakika(), "hava")

func _hava_gecis_baslat(eski: String, yeni: String, sure := 35.0):
	if eski == yeni or not HAVALAR.has(yeni) or cevre == null: return
	for t in ["yagmur", "kar"]:
		if t == eski or t == yeni: _yagis_kur(t, true)
	var hk := 0.1 if OS.get_cmdline_user_args().has("--hava-hizli") else 1.0   # test: geçişi 10 kat hızlı göster
	HG = {"E": HAVALAR[eski], "Y": HAVALAR[yeni], "eski": eski, "yeni": yeni, "t": 0.0, "sure": sure * hk,
		"kar": (90.0 if yeni == "kar" else (70.0 if eski == "kar" else 0.0)) * hk, "fizik": false, "yorum": false, "top": false}
	if has_meta("hava_test"): print("HAVA gecis %s>%s dk=%d" % [eski, yeni, mac_dakika()])

func _hava_gecis_adim(dt: float):
	var G := HG
	G.t += minf(dt, 0.1)
	var k: float = minf(1.0, G.t / G.sure); var s: float = k * k * (3.0 - 2.0 * k)
	var E: Dictionary = G.E; var Y: Dictionary = G.Y
	gorunum.hava(G.eski, G.yeni, s)
	# yağış yoğunluğu: yeni yağış birkaç damlayla başlar (k^1.6), eski azalarak diner
	for t in ["yagmur", "kar"]:
		if not _yagis.has(t): continue
		var f: float = pow(k, 1.6) if G.yeni == t else (1.0 - k if G.eski == t else 0.0)
		var p: CPUParticles3D = _yagis[t]
		p.visible = f > 0.002; p.emitting = p.visible
		var m: StandardMaterial3D = p.material_override
		m.albedo_color.a = (0.3 if t == "yagmur" else 0.95) * f
	# ıslak zemin yağmurla birlikte gelir / gider
	var isl: float = (smoothstep(0.35, 1.0, k) if G.yeni == "yagmur" else (1.0 - smoothstep(0.0, 0.7, k) if G.eski == "yagmur" else 0.0))
	cim_mat.set_shader_parameter("islak", isl)
	if G.kar > 0.0:
		var ko: float = minf(1.0, G.t / G.kar); var ks: float = ko * ko * (3.0 - 2.0 * ko)
		cim_mat.set_shader_parameter("kar", ks if G.yeni == "kar" else 1.0 - ks)
		if not G.top and ((G.yeni == "kar" and ko >= 0.55) or (G.eski == "kar" and ko >= 0.5)):
			G.top = true
			var tm: ShaderMaterial = top.mesh.material_override
			tm.set_shader_parameter("govde", Vector3(0.98, 0.45, 0.08) if G.yeni == "kar" else Vector3(0.95, 0.95, 0.95))
	if not G.fizik and k >= 0.4:
		G.fizik = true; _hava_mac = G.yeni; _top_fizik_uygula(); _hiz_katlari()
		if ses: ses.yagmur(G.yeni == "yagmur")
	if not G.yorum and k >= 1.0:
		G.yorum = true
		if ses and ayarlar.al("yorumcu", true): ses._spk_soyle("yorumcu", "havayorumcu", false, 1, mac_dakika(), "hava")
	if k >= 1.0 and (G.kar <= 0.0 or G.t >= G.kar):
		HG = {}; _hava_mac = G.yeni; _hava_su = ""
		for t in ["yagmur", "kar"]:
			if _yagis.has(t): (_yagis[t].material_override as StandardMaterial3D).albedo_color.a = 0.3 if t == "yagmur" else 0.95
		_hava_uygula()
		if has_meta("hava_test"): print("HAVA gecis bitti %s dk=%d" % [_hava_aktif(), mac_dakika()])

# konuk: yöneten cihazın havası değişince aynı kademeli geçiş
func _konuk_hava(hv: String):
	if hv == "" or not HAVALAR.has(hv) or hv == _hava_aktif() or not HG.is_empty(): return
	_hava_gecis_baslat(_hava_aktif(), hv)

# ═════════ KONTROL EĞİTİMİ (saha.html EGT / EGT_ADIM / egtAdimKur / egtAdim / egtKartCiz) ═════════
# Antrenman > Kontrol eğitimi (ilk girişte bir kez önerilir). Rakipsiz sahada adım adım: hareket, koşu, pas, çalım, şut, aşırtma, duran top.
# Yazılar kullanılan kontrole göre (dokunmatik / klavye / kol). Yalnız öğretilen tuş ve öncekiler görünür, yeni tuş nabızla vurgulanır;
# skorbord ve hakemler gizli. Hedef halkayla gösterilir; her adım "Atla" ile geçilir. Şutta atıcı seçilen noktada topun başında bekler.
const EGT_ADIM := [
	{"k": "hareket", "bas": "Hareket", "dok": "Sol alttaki yön çubuğunu sürükle; oyuncunu yeşil halkaya götür.", "kla": "{yukari} {sol} {asagi} {sag} ya da ok tuşlarıyla oyuncunu yeşil halkaya götür.", "kol": "Sol çubukla oyuncunu yeşil halkaya götür."},
	{"k": "kos", "bas": "Koşu", "dok": "Koş düğmesini basılı tutarak yeni halkaya koş. Halka bar bitse de koşu sürer (biraz yavaşlar).", "kla": "{kos} basılıyken yeni halkaya koş.", "kol": "RT basılıyken yeni halkaya koş."},
	{"k": "pas", "bas": "Pas", "dok": "Top ayağında. Pas düğmesine dokun; yön çubuğuyla pasın yönünü seçebilirsin.", "kla": "Top ayağında. {pas} ile pas ver; yön tuşuyla pasın yönünü seç.", "kol": "Top ayağında. A ile pas ver; sol çubukla yön seç."},
	{"k": "calim", "bas": "Çalım", "dok": "Top ayağındayken \"Müdahale\" düğmesi \"Çalım\" olur. Dokun: yön yoksa dönerek geçer, geri çekersen topuk, yana makas.", "kla": "Top ayağındayken {mudahale} ile çalım at: yön yoksa dönerek geçer, geri çekersen topuk, yana makas.", "kol": "Top ayağındayken X ile çalım at."},
	{"k": "sut", "bas": "Şut", "dok": "Atıcı topun başında bekliyor. Yeri ‹ › ile, atıcıyı ⇄ ile seç ya da topu sürüp istediğin yerden vur. Şut düğmesini basılı tutup bırak (uzun basmak = güç).", "kla": "Atıcı topun başında bekliyor. Yeri ‹ › ile, atıcıyı ⇄ ile seç. {sut} tuşunu basılı tutup bırak (uzun basmak = güç).", "kol": "Atıcı topun başında bekliyor. B'yi basılı tutup bırak (uzun basmak = güç)."},
	{"k": "asirtma", "bas": "Aşırtma ve plase", "dok": "Şut düğmesine bas, parmağını YUKARI kaydırıp bırak: top kalecinin üstünden aşar. (Yana kaydırmak plase şuttur.)", "kla": "{asirtma} ile aşırtma şut dene. ({plase} plase şuttur.)", "kol": "LB + B ile aşırtma şut dene."},
	{"k": "duran", "bas": "Duran top", "dok": "Korner sende. Oyuncu topun arkasında durur; yön çubuğuyla nişan al, Pas ya da Şut ile kullan.", "kla": "Korner sende. Yön tuşuyla nişan al, {pas} ya da {sut} ile kullan.", "kol": "Korner sende. Sol çubukla nişan al, A ya da B ile kullan."},
	{"k": "son", "bas": "Tebrikler!", "dok": "Temel kontrolleri öğrendin. Savunmada: Müdahale ile top kap, Kay ile kayarak müdahale, rakip kalene yaklaşınca Pas düğmesi \"Kaleci\" olur.", "kla": "Temel kontrolleri öğrendin. Savunmada müdahale ve kayarak müdahale; rakip kalene yaklaşınca pas tuşu kaleciyi çıkarır.", "kol": "Temel kontrolleri öğrendin. Savunmada X müdahale, Y kayarak müdahale."},
]
const EGT_TUS := {"hareket": ["stick"], "kos": ["kos"], "pas": ["pas"], "calim": ["mud"], "sut": ["sut"], "asirtma": ["sut"], "duran": ["pas", "sut"]}
const EGT_SUT_KONUM := [[11.0, 0.0, "Penaltı noktası"], [17.0, -7.0, "Ceza sahası sol"], [17.0, 7.0, "Ceza sahası sağ"], [21.0, 0.0, "Ceza yayı"],
	[12.0, -15.0, "Sol açı"], [12.0, 15.0, "Sağ açı"], [26.0, -10.0, "Uzaktan sol"], [30.0, 3.0, "30 metre"]]
var EGT := {}
var _egt_halka: MeshInstance3D
var _egt_kart: PanelContainer

func _egt_olay(k: String):
	if ant_tur == "egitim" and not EGT.is_empty(): EGT.olay[k] = true

func _egt_girdi() -> String:
	if Input.get_connected_joypads().size() > 0 and hud._joy_id == -1: return "kol"
	if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"): return "dok"
	return "kla"

func _egt_basla():
	ant_tur = "egitim"
	EGT = {"i": 0, "t": 0.0, "ok": false, "okT": 0.0, "olay": {}, "sutK": 3, "sutO": -1, "sutBekle": false, "kostu": false}
	for q in dep:
		if q.mevki != "K": _hrk_gizle(q)
	if hakem: for h in [hakem] + yan_hakemler: h.visible = false
	hud.skor_gizli = true
	durum = "oyun"
	_egt_adim_kur()

func _egt_kilit():   # kontrol dışındaki takım arkadaşları yerinde bekler (topu kovalamaz)
	for o in ev:
		if o == kontrol or o.dis: o.remove_meta("hrk_kilit")
		elif not o.has_meta("hrk_kilit"): o.set_meta("hrk_kilit", o.position)

func _egt_adim_kur():
	if EGT.i >= EGT_ADIM.size(): _egt_bitir(true); return
	var A: Dictionary = EGT_ADIM[EGT.i]
	EGT.t = 0.0; EGT.ok = false; EGT.olay = {}; EGT.sutBekle = false; EGT.kostu = false; EGT.hedef = null
	for o in ev: o.remove_meta("hrk_kilit")
	if durum != "oyun": durum = "oyun"
	var c = kontrol if kontrol != null and kontrol.mevki != "K" else ev[5]
	kontrol = c
	match A.k:
		"hareket":
			_hrk_goster(c, Vector3(-10, 0, 0), Vector3.RIGHT); _egt_top_uzak(); EGT.hedef = Vector3(2, 0, 9)
		"kos":
			_egt_top_uzak(); EGT.hedef = Vector3(clampf(c.position.x + 22.0, -40.0, 40.0), 0, -8)
		"pas", "calim":
			_hrk_goster(c, Vector3(-5, 0, 0), Vector3.RIGHT)
			top.sahip = null; top.position = Vector3(-4.4, Top.R, 0); top.hiz = Vector3.ZERO; top.son_dokunan = c; _son_d = c
		"sut", "asirtma": _egt_sut_kur()
		"duran":
			_duran_baslat("korner", 1, Vector3(SAHA_X - 0.6, 0, SAHA_Z - 0.6)); EGT.duran = true
	_egt_halka_koy(EGT.hedef)
	_egt_kilit()
	_egt_tuslar()
	_egt_kart_ciz()

func _egt_top_uzak():
	top.sahip = null; top.position = Vector3(-30, Top.R, 20); top.hiz = Vector3.ZERO

func _egt_sut_kur():
	var l := ev.filter(func(q): return q.mevki != "K" and not q.dis)
	if l.is_empty(): return
	if EGT.sutO < 0 or EGT.sutO >= l.size(): EGT.sutO = maxi(0, l.find(kontrol))
	var c = l[EGT.sutO % l.size()]
	var K: Array = EGT_SUT_KONUM[EGT.sutK % EGT_SUT_KONUM.size()]
	if EGT_ADIM[EGT.i].k == "asirtma" and K[0] < 16.0: K = EGT_SUT_KONUM[3]
	for o in ev: o.remove_meta("hrk_kilit")
	kontrol = c
	var bx: float = SAHA_X - K[0]; var bz: float = K[1]
	_hrk_top_basina(c, bx, bz, SAHA_X - bx, -bz)
	for q in dep:
		if q.mevki == "K": q.position = Vector3(SAHA_X - (9.0 if EGT_ADIM[EGT.i].k == "asirtma" else 1.2), 0, 0); q.hiz = Vector3.ZERO; q.dalis = 0.0
	EGT.sutBekle = true; EGT.sutAd = K[2]
	_egt_kilit()

func egt_sut_konum(y: int):
	EGT.sutK = (int(EGT.sutK) + y + EGT_SUT_KONUM.size()) % EGT_SUT_KONUM.size(); _egt_sut_kur(); _egt_kart_ciz()

func egt_sut_oyuncu():
	var n: int = ev.filter(func(q): return q.mevki != "K" and not q.dis).size()
	EGT.sutO = (int(EGT.sutO) + 1) % maxi(1, n); _egt_sut_kur(); _egt_kart_ciz()

func _egt_halka_koy(h):
	if _egt_halka == null:
		_egt_halka = MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 1.1; t.outer_radius = 1.55; t.rings = 40
		_egt_halka.mesh = t; _egt_halka.scale = Vector3(1, 0.04, 1)
		var m := StandardMaterial3D.new(); m.albedo_color = Color("#7ee08a"); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color.a = 0.85
		_egt_halka.material_override = m; _egt_halka.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_egt_halka)
	_egt_halka.visible = h != null
	if h != null: _egt_halka.position = Vector3(h.x, 0.03, h.z)

# yalnız öğretilen ve önceki tuşlar görünür; yeni tuş vurgulanır (son adımda hepsi)
func _egt_tuslar():
	var A: Dictionary = EGT_ADIM[EGT.i]
	if A.k == "son": hud.egt_gorunur = null; hud.egt_vurgu = []; return
	var g := []
	for i in EGT.i + 1:
		for t in EGT_TUS.get(EGT_ADIM[i].k, []): if not g.has(t): g.append(t)
	hud.egt_gorunur = g
	hud.egt_vurgu = [] if EGT.ok else EGT_TUS.get(A.k, [])

func _egt_metin(m: String) -> String:   # {pas} → klavyede o an atanmış tuş
	for k in hud.TUS_VARSAYILAN: m = m.replace("{" + k + "}", preload("res://scripts/menu_ek.gd").tus_adi(hud.tus(k)))
	return m
func _egt_kart_ciz():
	if _egt_kart == null:
		_egt_kart = PanelContainer.new()
		var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.04, 0.06, 0.09, 0.9); sb.set_corner_radius_all(14); sb.set_content_margin_all(14)
		sb.border_color = Color(0.61, 0.88, 0.36, 0.5); sb.set_border_width_all(1)
		_egt_kart.add_theme_stylebox_override("panel", sb)
		_egt_kart.anchor_left = 0.5; _egt_kart.anchor_right = 0.5; _egt_kart.offset_left = -290; _egt_kart.offset_right = 290; _egt_kart.offset_top = 12
		_egt_kart.grow_horizontal = Control.GROW_DIRECTION_BOTH
		hud.get_parent().add_child(_egt_kart)
	for c in _egt_kart.get_children(): c.queue_free()
	_egt_kart.visible = true
	var A: Dictionary = EGT_ADIM[EGT.i]
	var n := EGT_ADIM.size() - 1
	var son: bool = A.k == "son"
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); _egt_kart.add_child(v)
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 10); v.add_child(ust)
	var bl := Label.new(); bl.text = "KONTROL EĞİTİMİ"; bl.add_theme_font_size_override("font_size", 13); bl.add_theme_color_override("font_color", Color(0.61, 0.88, 0.36)); ust.add_child(bl)
	var pb := ProgressBar.new(); pb.max_value = n; pb.value = mini(EGT.i, n); pb.show_percentage = false; pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.custom_minimum_size = Vector2(0, 8); pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f1 := StyleBoxFlat.new(); f1.bg_color = Color(0.61, 0.88, 0.36); f1.set_corner_radius_all(4); pb.add_theme_stylebox_override("fill", f1)
	var b1 := StyleBoxFlat.new(); b1.bg_color = Color(1, 1, 1, 0.12); b1.set_corner_radius_all(4); pb.add_theme_stylebox_override("background", b1)
	ust.add_child(pb)
	var sl := Label.new(); sl.text = "%d/%d" % [n if son else EGT.i + 1, n]; sl.add_theme_font_size_override("font_size", 13); ust.add_child(sl)
	var bas := Label.new(); bas.text = ("✓ " if EGT.ok else "") + String(A.bas); bas.add_theme_font_size_override("font_size", 22)
	bas.add_theme_color_override("font_color", Color("#7ee08a") if EGT.ok else Color.WHITE); v.add_child(bas)
	var y := Label.new(); y.text = _egt_metin(String(A.get(_egt_girdi(), A.dok))); y.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	y.add_theme_font_size_override("font_size", 15); y.add_theme_color_override("font_color", Color(1, 1, 1, 0.82)); y.custom_minimum_size = Vector2(530, 0); v.add_child(y)
	var dug := func(m: String, f: Callable, ana := false) -> Button:
		var b := Button.new(); b.text = m; b.custom_minimum_size = Vector2(0, 40); b.focus_mode = Control.FOCUS_NONE
		var st := StyleBoxFlat.new(); st.bg_color = Color(0.61, 0.88, 0.36, 0.92) if ana else Color(1, 1, 1, 0.1); st.set_corner_radius_all(10); st.set_content_margin_all(8)
		for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, st)
		b.add_theme_color_override("font_color", Color("#06140b") if ana else Color.WHITE); b.add_theme_color_override("font_hover_color", Color("#06140b") if ana else Color.WHITE)
		b.pressed.connect(f); return b
	if (A.k == "sut" or A.k == "asirtma") and not EGT.ok:
		var sh := HBoxContainer.new(); sh.add_theme_constant_override("separation", 8); v.add_child(sh)
		sh.add_child(dug.call("‹", func(): egt_sut_konum(-1)))
		var ka := Label.new(); ka.text = String(EGT.get("sutAd", "Konum")); ka.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ka.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ka.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sh.add_child(ka)
		sh.add_child(dug.call("›", func(): egt_sut_konum(1)))
		sh.add_child(dug.call("⇄ " + (String(kontrol.ad).split(" ")[-1] if kontrol != null and String(kontrol.ad) != "" else "Oyuncu"), func(): egt_sut_oyuncu()))
	var dh := HBoxContainer.new(); dh.add_theme_constant_override("separation", 8); dh.alignment = BoxContainer.ALIGNMENT_END; v.add_child(dh)
	if son: dh.add_child(dug.call("✓ Bitir", func(): _egt_bitir(true), true))
	else:
		dh.add_child(dug.call("Atla ›", func(): EGT.i += 1; _egt_adim_kur()))
		dh.add_child(dug.call("Çık", func(): _egt_bitir(false)))

func _egt_adim(dt: float):
	if EGT.is_empty(): return
	if hakem: for h in [hakem] + yan_hakemler: h.visible = false
	var A: Dictionary = EGT_ADIM[EGT.i]
	if A.k == "son": return
	EGT.t += dt
	_egt_kilit()
	if EGT.sutBekle:
		if hud.joy.length() > 0.35 or EGT.olay.has("sut") or top.sahip != kontrol and top.hiz.length() > 0.5: EGT.sutBekle = false
		elif top.sahip == null and kontrol != null and top.position.distance_to(kontrol.position) < 1.0: kontrol.hiz = Vector3.ZERO
	if _egt_halka and _egt_halka.visible:
		var s2: float = 1.0 + sin(EGT.t * 4.0) * 0.08; _egt_halka.scale = Vector3(s2, 0.04, s2)
	if EGT.ok:
		if EGT.t > EGT.okT + 1.3: EGT.i += 1; _egt_adim_kur()
		return
	var c = kontrol
	var tamam := false
	match A.k:
		"hareket", "kos":
			if c != null and EGT.hedef != null:
				var d: float = Vector2(c.position.x - EGT.hedef.x, c.position.z - EGT.hedef.z).length()
				if A.k == "kos":
					if hud.kos_basili: EGT.kostu = true
					tamam = d < 2.2 and EGT.kostu
				else: tamam = d < 2.2
		"pas": tamam = EGT.olay.has("pas")
		"calim": tamam = EGT.olay.has("beceri")
		"sut": tamam = EGT.olay.has("sut")
		"asirtma": tamam = EGT.olay.has("asirtma") or EGT.olay.has("plase")
		"duran": tamam = durum != "duran" and EGT.t > 0.5
	if tamam:
		EGT.ok = true; EGT.okT = EGT.t; EGT.sutBekle = false; _egt_halka_koy(null)
		ses.duduk(true)
		_egt_tuslar(); _egt_kart_ciz()
		if has_meta("egt_test"): print("EGT adim tamam %s" % A.k)

func _egt_temizle():
	EGT = {}
	_egt_halka_koy(null)
	if _egt_kart: _egt_kart.visible = false
	hud.egt_gorunur = null; hud.egt_vurgu = []; hud.skor_gizli = false
	for o in ev: o.remove_meta("hrk_kilit")
	if hakem: for h in [hakem] + yan_hakemler: h.visible = true

func _egt_bitir(tamam: bool):
	ayarlar.yaz("egitimGoruldu", true)
	_egt_temizle()
	_mactan_cik()
	if menu: menu._ac("antrenman")
	if tamam: hud.goster("Kontrol eğitimi tamamlandı", 2.0)

# ═════════ HAVA TOPU, KAFA VE BLOK (saha.html topKontrol / _topBlok / sut 'kafa') ═════════
# Serbest topta en yakın saha oyuncusu: sert şut (14 m/sn+) ya da çok sert top (21 m/sn+) gövdeden seker (blok, 2,0 m'ye kadar; zıplayan
# baraj 2,6 m); baş hizasındaki top kafayla vurulur (kullanıcı: Şut basılı ya da az önce bırakılmış; yapay zekâ: kaleye yakınsa gole,
# kendi sahasında uzaklaştırma); değilse göğüsle indirilir. Dönüş: top bu karede işlendi.
var _sut_tampon := {}

func _hava_topu() -> bool:
	if durum != "oyun": return false
	var y: float = top.position.y
	var h3: float = top.hiz.length()
	var sutmu: bool = _son_sut_takim != 0
	var sert: bool = h3 > (14.0 if sutmu else 21.0)
	if y < 0.95 and not sert: return false
	var en = null; var ed := 1e9; var ep := 1e9
	var uzan: float = 1.45 - 0.6 * clampf((h3 - 12.0) / 12.0, 0.0, 1.0)
	for o in oyuncular:
		if o.dis or o.mevki == "K" or _iki_dokunus(o) or o.vurus_bekle > 0.0 or o.kayiyor > 0.0 or not o.visible or o.zip > 0.0 and y < 0.45: continue
		var rx: float = top.position.x - o.position.x; var rz: float = top.position.z - o.position.z
		var d := Vector2(rx, rz).length()
		if d < uzan:
			if d > 0.8 and rx * top.hiz.x + rz * top.hiz.z < 0.0: continue   # daha varmadı: oyuncuya gelmeden yön değişmez
			var puan: float = d
			if y > 1.2 and not sert:   # hava mücadelesi: yakınlık + zamanlama; ortanın hedefindeki oyuncu avantajlı, kullanıcının oyuncusu Şut'a bastıysa öne çıkar
				puan += randf() * 1.1 - (0.5 if _korner_rol.has(o) else 0.0) - (0.35 if o == kontrol and not demo and (hud.sut_basili or not _sut_tampon.is_empty()) else 0.0)
			if puan < ep: ep = puan; ed = d; en = o
	if en == null: return false
	if y > 1.2 and y < 2.5 and not (sert and sutmu) and _kafa_dene(en): return true
	if sert:
		if y > (2.6 if en.zip > 0.0 else 2.0): return false
		_top_blok(en); return true
	if y > 2.4 or ed > 1.25: return false
	# göğüsle indirme: hız kesilir, top oyuncunun önüne düşer
	var f: Vector3 = en.ileri()
	top.vur(Vector3(top.hiz.x * 0.22 + f.x * 1.6, minf(top.hiz.y * 0.2, -0.6), top.hiz.z * 0.22 + f.z * 1.6), Vector3.ZERO, en)
	en.vurus_bekle = 0.18; _son_sut_takim = 0; ses.vurus(0.15)
	if en.takim == 1 and not demo: kontrol = en
	return true

func _top_blok(o):
	var n := Vector2(top.position.x - o.position.x, top.position.z - o.position.z)
	var v := Vector2(top.hiz.x, top.hiz.z)
	n = n.normalized() if n.length() > 0.05 else -v.normalized()
	var vn := v.dot(n)
	if vn < 0.0: v -= 1.38 * vn * n
	v = v.rotated(randf_range(-0.35, 0.35)) * 0.62
	var rakip_sut: bool = _son_sut_takim == -o.takim
	if rakip_sut and _sutcu() != null: set_meta("blok", [_sutcu(), _zaman()]); hud.goster("Blok", 0.7)
	top.vur(Vector3(v.x, maxf(0.5, absf(top.hiz.y) * 0.4 + randf() * 2.2), v.y), Vector3.ZERO, o)
	o.vurus_bekle = 0.4; _son_sut_takim = 0; ses.vurus(0.3)
	if rakip_sut and top.position.y < 0.9 and o.kilit <= 0.0: o.tek("h_ayak_blok", 0.7)   # 30 Ara: alçak şutu ayakla keser
	_ist["blok"] = int(_ist.get("blok", 0)) + 1

func _kafa_dene(o) -> bool:
	var gx: float = hy(o.takim) * SAHA_X
	var u: float = absf(gx - o.position.x)
	var kend: float = absf(-gx - o.position.x)
	if o == kontrol and not demo and not has_meta("oto"):
		var g := -1.0
		if hud.sut_basili: g = 0.6; hud.sut_basili = false
		elif not _sut_tampon.is_empty() and _zaman() - float(_sut_tampon.t) < 0.9: g = float(_sut_tampon.g)
		_sut_tampon = {}
		if g < 0.0: return false
		var j := _kamera_dunya(hud.joy)
		if u < 32.0 and (j.length() < 0.25 or j.x * hy(o.takim) > -0.3): _kafa_vur(o, g, j)
		else: _kafa_uzaklastir(o, j if j.length() > 0.25 else Vector3(hy(o.takim), 0, 0))
		return true
	if u < 15.0 and absf(o.position.z) < 14.0: _kafa_vur(o, randf_range(0.4, 0.9), Vector3.ZERO); return true
	if kend < 24.0 and _en_yakin_rakip(o) < 5.0: _kafa_uzaklastir(o, Vector3(hy(o.takim), 0, signf(o.position.z) * 0.6)); return true
	return false

func _kafa_vur(o, g: float, j: Vector3):
	if OS.get_cmdline_user_args().has("--sut-yaz"): print("KAFA %.1f t=%d %s %s" % [sure, o.takim, o.no, o.position.snapped(Vector3.ONE * 0.1)])
	var gx: float = hy(o.takim) * SAHA_X
	var tz: float
	if absf(j.z) > 0.25: tz = signf(j.z) * (Top.KALE_YARI - 0.8)
	else: tz = (Top.KALE_YARI - 0.9) * (1.0 if randf() < 0.5 else -1.0)
	var m: float = Vector2(gx - o.position.x, o.position.z).length()
	tz += randf_range(-1.0, 1.0) * (maxf(0.08, 1.15 - o.nIsb) * (1.0 + m * 0.12))
	var ty: float = clampf(0.4 + randf() * 1.5 + randf_range(0.0, 1.0) * maxf(0.0, 1.1 - o.nIsb) * m * 0.12, 0.2, 4.0)
	top.vur(_hedef_hiz(top.position, Vector3(gx, ty, tz), (12.0 + g * 8.0) * (0.72 + 0.28 * o.nSut)), Vector3.ZERO, o)
	var alcak: bool = top.position.y < 1.05 and o.ap and o.ap.has_animation("h_dalis_kafa")   # 30 Ara: bel hizasındaki topa balıklama kafa
	o.zip = 0.0 if alcak else 0.5; o.tek("h_dalis_kafa" if alcak else "Kafa_1", 0.9 if alcak else 0.7); o.vurus_bekle = 0.4
	_ist["sut"] += 1; _ist["kafa"] = int(_ist.get("kafa", 0)) + 1
	istat[o.takim].sut += 1
	_son_sut_takim = o.takim; _sut_no += 1; set_meta("son_sutcu", o); set_meta("sut_k", [o.takim, o.position, Time.get_ticks_msec()])
	ses.vurus(0.45); _s("kafa", o); _ofs_hesapla(o.takim, o)
	if o.takim == 1: hud.goster("Kafa vuruşu", 0.7)

func _kafa_uzaklastir(o, yon: Vector3):
	var d := Vector3(yon.x, 0, yon.z).normalized().rotated(Vector3.UP, randf_range(-0.4, 0.4))
	top.vur(d * randf_range(9.0, 13.0) + Vector3.UP * randf_range(4.0, 6.0), Vector3.ZERO, o)
	o.zip = 0.5; o.tek("h_kafa_uzaklastirma" if o.ap and o.ap.has_animation("h_kafa_uzaklastirma") else "Kafa_1", 0.8); o.vurus_bekle = 0.4; _son_sut_takim = 0
	ses.vurus(0.35); _ofs_hesapla(o.takim, o)
	_ist["kafaU"] = int(_ist.get("kafaU", 0)) + 1

# ═════════ KORNER VARYASYONU VE BARAJ KONTROLÜ (saha.html dsPanel / kornerVarSec / kornerRolleri / barajKisiSec / barajZipla) ═════════
const KORNER_VAR := [["", "Otomatik"], ["kisa", "Kısa"], ["on", "Ön direk"], ["arka", "Arka direk"]]
var _korner_var := ""
var _korner_rol := {}      # oyuncu → koşacağı yer
var _baraj_atis := -9.0
var _baraj_zipladi := false
var _ds_panel: PanelContainer
var _ds_anahtar := ""
var _ds_say: Label

func korner_var_sec(v: String):
	if durum != "duran" or duran_tur != "korner" or duran_oyuncu == null: return
	_korner_var = v; _korner_rol = {}; _ds_anahtar = ""
	var o = duran_oyuncu; var d: float = hy(o.takim)
	var sz: float = signf(top.position.z) if top.position.z != 0.0 else 1.0
	var ad: Array = (ev if o.takim == 1 else dep).filter(func(q): return q.mevki != "K" and not q.dis and q != o)
	if v == "kisa":
		var h := Vector3(d * (SAHA_X - 5.5), 0, sz * (SAHA_Z - 6.0))
		ad.sort_custom(func(a, b): return a.position.distance_to(h) < b.position.distance_to(h))
		if not ad.is_empty(): _korner_rol[ad[0]] = h
		return
	var H: Array = [[SAHA_X - 3.4, sz * 2.3], [SAHA_X - 6.2, sz * 0.6], [SAHA_X - 10.5, -sz]] if v == "on" else [[SAHA_X - 4.2, -sz * 3.8], [SAHA_X - 7.2, -sz * 1.6], [SAHA_X - 11.0, sz * 0.8]]
	if v == "": H = [[SAHA_X - 5.0, sz * 2.0], [SAHA_X - 5.5, -sz * 3.0], [SAHA_X - 10.0, 0.0]]
	H = H + [[SAHA_X - 15.0, sz * 6.0], [SAHA_X - 19.0, -sz * 3.0]]   # ceza sahası çizgisinde ikinci top için iki kişi
	ad.sort_custom(func(a, b): return a.taban.x * d > b.taban.x * d)
	for i in mini(H.size(), ad.size()): _korner_rol[ad[i]] = Vector3(d * H[i][0], 0, H[i][1])

# her duran topta çağrılır: önceki seçim silinir; kornerde koşucular belirlenir (yapay zekâ varyasyonu kendisi seçer, kullanıcı panelden)
func _korner_kur(takim: int):
	_korner_var = ""; _korner_rol = {}; _sut_tampon = {}
	if duran_tur == "korner": korner_var_sec((func(z): return "kisa" if z < 0.2 else ("on" if z < 0.55 else ("arka" if z < 0.85 else ""))).call(randf()) if (takim == -1 or demo or has_meta("oto")) else "")

func _korner_vur(o, v: String):
	if _korner_rol.is_empty() or _korner_var != v:
		durum = "duran"; korner_var_sec(v); durum = "oyun"
	if _korner_rol.is_empty(): _pas(o, Vector3(0, 0, -signf(o.position.z))); return
	var al = _korner_rol.keys()[0]; var hd: Vector3 = _korner_rol[al]
	var p0 := Vector3(top.position.x, Top.R, top.position.z)
	var vv: Vector3
	if v == "kisa":
		var dd: Vector3 = al.position - p0; dd.y = 0
		vv = dd.normalized() * minf(oyn.yer_pas_hizi(dd.length(), oyn.pas_varis(dd.length())), 24.0) + Vector3.UP * 0.4
	else:
		var insan: bool = o == kontrol and not demo
		var sap: float = maxf(0.0, 1.12 - o.nPas) * 3.2 * (0.15 if insan else 1.0)
		hd += Vector3(randf_range(-0.5, 0.5) * sap, 1.9, randf_range(-0.7, 0.7) * sap)   # baş hizasında iner
		var u: float = Vector2(hd.x - p0.x, hd.z - p0.z).length()
		vv = _hedef_hiz(p0, hd, u / (0.8 + u * 0.026))
	if o == kontrol and not demo: kontrol = al
	if o.takim == 1: set_meta("pas_alici", [al, _zaman()])
	istat[o.takim].pas += 1; _ist["pas"] += 1; mv.ekle(o, "pas"); set_meta("son_pas_yer", [o, o.position])
	ses.vurus(0.5); _s("uzunPas" if v != "kisa" else "pas", o)
	set_meta("son_pasci", o); o.tek("Pas", 0.45, 1.3); o.vurus_bekle = 0.5
	_son_sut_takim = 0
	var fal := Vector3.ZERO if o == kontrol and not demo or v == "kisa" else Vector3(0, (signf(o.position.z) if o.position.z != 0.0 else 1.0) * hy(o.takim) * (0.5 if v == "on" else -0.4) * 1.0, 0)   # yapay zekâ kornerinde falso
	_sv = {"p": o, "al": al, "t": _zaman()}; top.sahip = null; top.vur(vv, fal, o)
	if o.takim == 1: hud.goster({"kisa": "Kısa korner", "on": "Ön direğe orta", "arka": "Arka direğe orta"}[v], 0.9)

# Topun X metre ilerideki yüksekliği (yerçekimi + hava direnci); yere değerse -1
func _ucus_y(vh: float, vy: float, X: float) -> float:
	var x := 0.0; var y: float = Top.R; var v := Vector2(vh, vy); var dt := 1.0 / 120.0
	for i in 500:
		v += (Vector2(0, -Top.G) - v * v.length() * Top.HAVA) * dt
		var n := Vector2(x, y) + v * dt
		if n.x >= X: return lerpf(y, n.y, (X - x) / maxf(1e-6, n.x - x))
		x = n.x; y = n.y
		if y < 0.0: return -1.0
	return -1.0

# Barajın üstünden Yw yükseklikte geçip kale çizgisine ~Yg yükseklikte inen vuruş (yatay hız, dikey hız)
func _baraj_ustu(W: float, Yw: float, D: float, Yg: float) -> Vector2:
	var best := Vector2(20, 8); var bh := 1e9
	for vh in range(14, 31):
		var lo := 0.0; var hi := 25.0
		for k in 14:
			var m := (lo + hi) / 2.0
			if _ucus_y(vh, m, W) < Yw: lo = m
			else: hi = m
		var yg := _ucus_y(vh, (lo + hi) / 2.0, D)
		var h: float = 99.0 if yg < 0.0 else absf(yg - Yg)
		if h < bh: bh = h; best = Vector2(vh, (lo + hi) / 2.0)
	return best

func _serbest_vur(o, yon: Vector3, tur: String, H := {}):
	var insan: bool = o == kontrol and not demo and not has_meta("oto")
	var gx: float = hy(o.takim) * SAHA_X
	var tz: float = (clampf(yon.z, -1.0, 1.0) * (Top.KALE_YARI - 0.5) if yon.length() > 0.2 else 0.0) if insan else randf_range(-0.8, 0.8) * Top.KALE_YARI
	if H.is_empty(): tz += randf_range(-1.0, 1.0) * maxf(0.05, 1.25 - o.nIsb) * (0.5 if insan else 1.4)
	else: tz = H.p.z
	var p0 := Vector3(top.position.x, Top.R, top.position.z)
	var d := Vector3(gx - p0.x, 0, tz - p0.z); var m := d.length(); d = d.normalized()
	var v: Vector3; var falso := Vector3.ZERO
	match tur:
		"alt": v = d * 25.0 + Vector3.UP * 0.25
		"hedef": v = H.v
		"yan":   # barajın yanından falsolu: nişan yana kaydırılır, falso kaleye döndürür
			var yn: float = 1.0 if randf() < 0.5 else -1.0
			v = _hedef_hiz(p0, Vector3(gx, 1.4, tz), 25.0).rotated(Vector3.UP, yn * 0.12); falso = Vector3(0, -yn * 0.7, 0)
		_:
			var U := _baraj_ustu(5.8, 2.5 + randf() * 0.3, m, 1.5 + randf() * 0.7)
			v = d * U.x + Vector3.UP * U.y
	_baraj_atis = _zaman()
	var b: Array = get_meta("baraj", [])
	if not b.is_empty() and (b[0][0].takim == -1 or demo or has_meta("oto")) and randf() < 0.5:   # bilgisayarın barajı da rastgele zıplar
		for q in b: q[0].zip = 0.62
	_ist["sut"] += 1; istat[o.takim].sut += 1
	_son_sut_takim = o.takim; _sut_no += 1; set_meta("son_sutcu", o); set_meta("sut_k", [o.takim, o.position, Time.get_ticks_msec()])
	ses.vurus(0.8); _s("sut", o); _ofs_hesapla(o.takim, o)
	o.tek("Sut_1", 0.6, 1.25); o.vurus_bekle = 0.4
	top.sahip = null; top.vur(v, falso, o)

func _baraj_kosul() -> bool:   # kullanıcının barajı kuruldu ya da rakibin vuruşu az önce yapıldı
	var b: Array = get_meta("baraj", [])
	if b.is_empty() or b[0][0].takim != 1: return false
	return (durum == "duran" and duran_tur == "serbest") or _zaman() - _baraj_atis < 1.1

func baraj_zipla():
	if _baraj_zipladi or not _baraj_kosul(): return
	_baraj_zipladi = true
	for q in get_meta("baraj", []): if not q[0].dis: q[0].zip = 0.62

func baraj_kisi_sec(n: int):
	ayarlar.yaz("barajKisi", n)
	if durum != "duran" or duran_tur != "serbest" or duran_oyuncu == null or duran_oyuncu.takim != -1: return
	var b := _baraj_kur(-1, Vector3(top.position.x, 0, top.position.z)); set_meta("baraj", b)
	for q in b: q[0].position = q[1]; q[0].hiz = Vector3.ZERO; q[0].rotation.y = atan2(top.position.x - q[1].x, top.position.z - q[1].z)
	_ds_anahtar = ""

func _duran_panel():
	var tur := ""
	if not demo and not has_meta("oto") and ag_rol != "konuk" and oyun_acik and not hud.var_ekran:
		if durum == "duran" and duran_tur == "korner" and duran_oyuncu != null and duran_oyuncu.takim == 1: tur = "korner"
		elif _baraj_kosul():
			tur = "baraj"
			if hud.sut_basili or hud.baski_basili: baraj_zipla()   # Şut tuşu da barajı zıplatır
	var antk: bool = tur == "korner" and ant_tur == "korner"
	var b: Array = get_meta("baraj", [])
	var an := "%s|%s|%s|%d|%s|%s" % [tur, _korner_var, (str(duran_oyuncu.no) + str(signf(top.position.z))) if antk else "", b.size(), _baraj_zipladi, durum == "duran"]
	if tur == "baraj" and durum == "duran" and _ds_say != null and is_instance_valid(_ds_say) and an == _ds_anahtar:
		_ds_say.text = str(ceili(durum_sure)) if durum_sure > 0.0 else "!"
	if an == _ds_anahtar: return
	_ds_anahtar = an
	if _ds_panel == null:
		_ds_panel = PanelContainer.new()
		var sb := SahaTema.kutu(Color(0.035, 0.055, 0.08, 0.90), 12, Color(1, 1, 1, 0.12), 8, 6); sb.content_margin_left = 16
		_ds_panel.add_theme_stylebox_override("panel", sb)
		_ds_panel.anchor_left = 0.5; _ds_panel.anchor_right = 0.5; _ds_panel.offset_top = 60; _ds_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		hud.get_parent().add_child(_ds_panel)
	for c in _ds_panel.get_children(): _ds_panel.remove_child(c); c.queue_free()
	_ds_say = null
	_ds_panel.visible = tur != ""; _ds_panel.offset_left = 0.0; _ds_panel.offset_right = 0.0; _ds_panel.offset_bottom = _ds_panel.offset_top   # hep ortada (reset_size her yenilemede sola kaydırıyordu)
	if tur == "": return
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); _ds_panel.add_child(h)
	var et := Label.new(); et.add_theme_font_override("font", SahaTema.B7); et.add_theme_font_size_override("font_size", 22); et.add_theme_color_override("font_color", Color(1, 1, 1, 0.75)); et.text = "Korner" if tur == "korner" else "Baraj"; h.add_child(et)
	var dug := func(m: String, f: Callable, secili := false, zip := false):
		var bt := Button.new(); bt.text = m; bt.focus_mode = Control.FOCUS_NONE; bt.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS; bt.custom_minimum_size = Vector2(48, 46)
		var st: StyleBox = SahaTema.kutu(Color("#f0b93a"), 10, Color(0, 0, 0, 0), 16, 6) if zip else (SahaTema.secim(16, 6, 10) if secili else SahaTema.kutu(SahaTema.S2, 10, SahaTema.BR, 16, 6))
		SahaTema.dugme_zemin(bt, st, Color("#16110a") if zip else (SahaTema.AC if secili else SahaTema.TX), 17, SahaTema.Y7); bt.pressed.connect(f); h.add_child(bt)
	if tur == "korner":
		for k in KORNER_VAR: dug.call(k[1], korner_var_sec.bind(k[0]), _korner_var == k[0])
		if antk:
			dug.call("Sağ köşe" if top.position.z * hy(1) > 0.0 else "Sol köşe", func(): ANT.kose = -ANT.kose; _ant_kur())
			dug.call(String(duran_oyuncu.ad).split(" ")[-1] if String(duran_oyuncu.ad) != "" else "Atıcı", _ant_korner_atici)
	else:
		if durum == "duran":
			for n in [3, 4, 5]: dug.call(str(n), baraj_kisi_sec.bind(n), b.size() == n)
		dug.call("Zıpladı" if _baraj_zipladi else "Zıpla", baraj_zipla, false, true)
		if durum == "duran": _ds_say = Label.new(); _ds_say.text = "3"; _ds_say.add_theme_font_size_override("font_size", 18); _ds_say.custom_minimum_size = Vector2(18, 0); h.add_child(_ds_say)

func _ant_korner_atici():
	var l := ev.filter(func(q): return q.mevki != "K" and not q.dis)
	if l.is_empty(): return
	set_meta("korner_atici", l[(l.find(duran_oyuncu) + 1) % l.size()]); _ant_kur()
