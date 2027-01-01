# Zorunlu güncelleme (globalConfig/minSurum), pil / bağlantı / veri tasarrufu uyarıları ve teşhis rozeti (diagnostics/flags)
extends CanvasLayer
const T = preload("res://scripts/tema.gd")
const YAPIM := "2027-01-02-A"   # saha.html APP_BUILD ile aynı biçim; yöneticinin yazdığı en düşük sürümle karşılaştırılır
const MAGAZA := "https://github.com/azataslan065-png/uygulama-merkezi/releases/download/apk/Uygulama-Merkezi.apk"
var ana
var _t := 0.0
var _min = null
var _ekran: Control
var _dedi := {}
var _yavas := 0
var _rozet: Button
var bayrak := {}
func _ready():
	layer = 95; process_mode = Node.PROCESS_MODE_ALWAYS; ana.veri.hazir.connect(func(_a, _b): _oku_hepsi(), CONNECT_ONE_SHOT)
func _oku_hepsi():
	if ana.veri.durum == "ornek": return
	ana._ag_kur(); var d = ana.canli.dinle("globalConfig/minSurum"); d.degisti.connect(func(v): _min = v if v is Dictionary else ({"build": v} if v is String else null); _guncelle_bak())
	var b = ana.canli.dinle("diagnostics/flags"); b.degisti.connect(func(v): bayrak = v if v is Dictionary else {}; _rozet_ciz())
static func karsilastir(a: String, b: String) -> int:   # -1: a eski · harfler A..Z, AA, AB…
	var r := RegEx.create_from_string("^(\\d{4}-\\d{2}-\\d{2})-([A-Z]+)$"); var x := r.search(a.strip_edges()); var y := r.search(b.strip_edges()); if x == null or y == null: return 0
	if x.get_string(1) != y.get_string(1): return -1 if x.get_string(1) < y.get_string(1) else 1
	var p := x.get_string(2); var q := y.get_string(2)
	if p.length() != q.length(): return -1 if p.length() < q.length() else 1
	return 0 if p == q else (-1 if p < q else 1)
var _serit: Button
func _guncelle_bak():
	var ger: bool = _min is Dictionary and karsilastir(YAPIM, String(_min.get("build", ""))) < 0
	if not ger and _ekran: _ekran.queue_free(); _ekran = null
	var giriste: bool = ana.giris_katman != null
	if _serit and (not ger or not giriste): _serit.queue_free(); _serit = null
	if ger and giriste:   # giriş ekranı: yalnız üst şerit; tam ekran pencere girişten sonra
		if _ekran: _ekran.queue_free(); _ekran = null
		if _serit == null:
			_serit = Button.new(); _serit.theme = T.yazi_temasi(); _serit.text = "Uygulamanın yeni bir sürümü mevcut · Güncelle" + (("\n" + String(_min.mesaj).replace("\n", " ").left(90)) if _min.get("mesaj") else ""); T.dugme_zemin(_serit, T.kutu(Color("#32d28c"), 18, Color("#5be3a6"), 22, 8), Color("#0b0b14"), 18, T.Y9); add_child(_serit)
			_serit.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _serit.offset_top = 10; _serit.grow_horizontal = Control.GROW_DIRECTION_BOTH; _serit.pressed.connect(magaza_ac)
		return
	if not ger or _ekran or ana.oyun_acik: return
	_ekran = Control.new(); _ekran.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ekran.theme = T.yazi_temasi(); add_child(_ekran)
	var z := ColorRect.new(); z.color = Color(0.03, 0.03, 0.07, 0.96); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ekran.add_child(z)
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ekran.add_child(c); var p := PanelContainer.new(); p.custom_minimum_size.x = 620; p.add_theme_stylebox_override("panel", T.kutu(Color("#15152a"), 28, Color("#3a3460"), 34, 26)); c.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 11); p.add_child(v); var y := func(m: String, b: int, r: String, f: Font, orta := true): var l := T.yazi(m, b, Color(r), f); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if orta else HORIZONTAL_ALIGNMENT_LEFT; v.add_child(l)
	y.call("Uygulamanın Yeni Bir Sürümü Mevcut", 27, "#ffffff", T.Y9); y.call("SAHA", 18, "#a9a6c9", T.Y6); y.call("Yenilikler", 20, "#b36bff", T.Y9, false)
	y.call(String(_min.get("mesaj", "")) if _min.get("mesaj") else "Oyunda iyileştirmeler ve düzeltmeler var.", 17, "#ecebf5", T.Y5, false); y.call("Uygulamayı kullanmaya devam etmek için güncelle.", 15, "#a9a6c9", T.Y5, false)
	var g := Button.new(); g.text = "Güncelle"; g.custom_minimum_size.y = 62; T.dugme_zemin(g, T.kutu(Color("#32d28c"), 24, Color("#5be3a6"), 20, 8), Color("#0b0b14"), 21, T.Y9); g.pressed.connect(magaza_ac); v.add_child(g); y.call("Yüklü: %s · Yeni: %s" % [YAPIM, _min.build], 13, "#6f6c90", T.Y5)
func magaza_ac():   # Uygulama Merkezi'nde bu uygulamanın sayfası; kurulu değilse mağazanın kendisi iner
	var pk := "com.azat.sahagodot"
	if OS.get_name() != "Android" or OS.shell_open("uygulamamerkezi://paket/" + pk) != OK: OS.shell_open(MAGAZA)
# Canlı tanı (saha.html SahaSensor): bozuk konum, donan saat, takılan duran top, sahadan çıkıp kalan top yöneticiye bildirilir
var _sz := {"sure": -1.0, "saat": 0, "duran": 0, "dis": 0}
func _sensor():
	if ana.ag_rol == "konuk" or ana.ant_tur != "" or ana.demo or get_tree().paused: _sz = {"sure": -1.0, "saat": 0, "duran": 0, "dis": 0}; return
	var p: Vector3 = ana.top.position; var oyunda: bool = ana.durum == "oyun"
	_sz.saat = _sz.saat + 3 if oyunda and is_equal_approx(_sz.sure, ana.sure) else 0; _sz.sure = ana.sure
	_sz.duran = _sz.duran + 3 if ana.durum == "duran" else 0; _sz.dis = _sz.dis + 3 if oyunda and (absf(p.x) > ana.SAHA_X + 6.0 or absf(p.z) > ana.SAHA_Z + 6.0) else 0
	for x in [["nan", not p.is_finite() or ana.oyuncular.any(func(o): return not o.position.is_finite()), "Bozuk konum (NaN)"], ["saat", _sz.saat >= 12, "Maç saati ilerlemiyor"], ["duran", _sz.duran >= 45, "Duran top takıldı"], ["dis", _sz.dis >= 9, "Top saha dışında kaldı"]]:
		if x[1] and not _dedi.has("sz_" + x[0]): _dedi["sz_" + x[0]] = 1; ana.hizmet.kayit("saha_oyun", "uyari", x[2], {"durum": ana.durum, "sure": int(ana.sure), "top": str(p)})

func _process(dt):
	_t += dt; if _t < 3.0: return
	_t = 0.0; if ana.veri == null: return
	_cihaz_karti()
	_guncelle_bak(); if not ana.oyun_acik: return
	var online: bool = ana.ag_rol != ""; var f := Engine.get_frames_per_second(); _yavas = _yavas + 3 if f > 0 and f < 20 and not get_tree().paused else 0
	if _yavas >= 10 and not _dedi.has("kasma"): _dedi["kasma"] = 1; ana.hizmet.kayit("saha_grafik", "kasma", "Kasma: %d fps" % f, {"fps": f, "kalite": ana.ayarlar.al("kalite", "orta"), "gpu": RenderingServer.get_video_adapter_name(), "anlami": "Oyun 10 sn boyunca saniyede 20 karenin altında kaldı."})
	if not _ag_var():
		if not _dedi.has("yok"): _dedi["yok"] = 1; ana._bildir("İnternet bağlantısı yok")
	else: _dedi.erase("yok")
	_sensor()
	if online and not _dedi.has("tasarruf") and _tasarruf(): _dedi["tasarruf"] = 1; ana._bildir("Veri tasarrufu açık: online maçta gecikme olabilir.")
	if online and ana.ag_ol.rtt > 350.0 and not _dedi.has("rtt"): _dedi["rtt"] = 1; ana.hizmet.kayit("saha_ag", "ag", "Online gecikme %d ms" % roundi(ana.ag_ol.rtt), {"rtt": "%dms" % roundi(ana.ag_ol.rtt), "anlami": "İki cihaz arasındaki gidiş-dönüş süresi yüksek.", "oneri": "Daha güçlü bağlantıdaki cihazın odayı kurması gecikmeyi azaltır."}); ana._bildir("Bağlantı zayıf: online maçta gecikme var. Wi-Fi ya da 4G önerilir.")
	if not _dedi.has("pil"):
		var p := pil()
		if p[0] >= 0 and p[0] < 15 and not p[1]: _dedi["pil"] = 1; ana._bildir("Pil %%%d: telefon tasarruf modunda oyunu yavaşlatabilir." % p[0]); ana.hizmet.kayit("saha_oyun", "bilgi", "Düşük pil %%%d" % p[0], {"anlami": "Pil tasarrufu kare hızını düşürebilir."})
var _kart_t := -1e9
func _cihaz_karti():   # diagnostics/devices/<kimlik>: yönetici panelindeki cihaz bilgisi (5 dk'da bir)
	if ana.veri.durum != "hazir" or ana.veri.profil == "" or Time.get_ticks_msec() - _kart_t < 300000.0: return
	_kart_t = Time.get_ticks_msec(); var p := pil(); var m := OS.get_memory_info(); var e := DisplayServer.screen_get_size(); var md := OS.get_model_name()
	ana.veri._yaz("diagnostics/devices/" + ana.hizmet.cihaz_id(), {"marka": md.get_slice(" ", 0), "model": md, "platform": OS.get_name(), "platformSurum": OS.get_version(), "tarayici": "Godot " + Engine.get_version_info().string, "giris": "Uygulama (Godot)", "ram": roundi(float(m.get("physical", 0)) / 1073741824.0), "cekirdek": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_name(), "ekran": "%dx%d" % [e.x, e.y], "ag": "bağlı" if _ag_var() else "çevrimdışı", "pil": ("%d%%%s" % [p[0], " şarjda" if p[1] else ""]) if p[0] >= 0 else null, "sonGorulme": int(ana.veri.simdi_ms())}, HTTPClient.METHOD_PATCH)
func _ag_var() -> bool:
	for a in IP.get_local_addresses(): if not (a.begins_with("127.") or a.begins_with("0:0:0:0:0:0:0:1") or a == "::1" or a.to_lower().begins_with("fe80")): return true
	return false
func _hizmet(ad: String):
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"): return null
	var a = Engine.get_singleton("AndroidRuntime").getActivity(); return a.getSystemService(ad) if a else null
func pil() -> Array: var b = _hizmet("batterymanager"); return [int(b.getIntProperty(4)), bool(b.isCharging())] if b else [-1, false]
func _tasarruf() -> bool: var c = _hizmet("connectivity"); return c != null and int(c.getRestrictBackgroundStatus()) == 3
# ── TEŞHİS ROZETİ: yönetici bir SAHA modülünü açtıysa görünür; sürüklenir, yeri saklanır ──
func _acik() -> bool:
	for k in bayrak: if String(k).begins_with("saha_") and k != "saha_izle" and bayrak[k] is bool and bayrak[k]: return true
	return false
func _rozet_ciz():
	if not _acik() and _rozet: _rozet.visible = false
	if not _acik(): return
	if _rozet == null:
		_rozet = Button.new(); _rozet.text = "Teşhis"; _rozet.custom_minimum_size = Vector2(84, 46); T.dugme_zemin(_rozet, T.kutu(Color("#15803d", 0.9), 23, Color(1, 1, 1, 0.35), 12, 6), Color.WHITE, 15, T.Y8); add_child(_rozet)
		var e := get_viewport().get_visible_rect().size; var y = ana.ayarlar.al("teshisYer", [0.01, 0.42]); _rozet.position = Vector2(y[0], y[1]) * e; var s := {"b": null, "k": false}
		_rozet.gui_input.connect(func(o):
			if o is InputEventMouseButton:
				if o.pressed: s.b = o.global_position - _rozet.position; s.k = false
				else:
					if s.k: ana.ayarlar.yaz("teshisYer", [_rozet.position.x / e.x, _rozet.position.y / e.y])
					else: ana._bildir("Teşhis kaydı açık. Kayıtlar yöneticiye otomatik gönderiliyor. Düğmeyi sürükleyerek taşıyabilirsin.")
					s.b = null
			elif o is InputEventMouseMotion and s.b != null:
				var p: Vector2 = o.global_position - s.b
				if s.k or p.distance_to(_rozet.position) > 8: s.k = true; _rozet.position = p.clamp(Vector2(4, 4), e - _rozet.size - Vector2(4, 4)))
	_rozet.visible = true
