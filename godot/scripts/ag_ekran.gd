# ÇEVRİMİÇİ MAÇ EKRANLARI (saha.html odaHizli* ve odaDuraklat*): hazır mesajlar, karşılıklı duraklatma
extends CanvasLayer
const T = preload("res://scripts/tema.gd")
const MESAJ := [["İyi oyun!", 0xe9a5], ["Güzel gol!", 0xe9a2], ["Şansa bak", 0xe9db], ["Hadi bakalım!", 0xe999], ["Ooo!", 0xe9dc], ["Tebrikler", 0xe95e], ["Bir dahakine", 0xe9e2], ["", 0xe9a3], ["", 0xe9db], ["", 0xe998]]
var ana
var kod := ""
var ben := ""
var d := {}          # net/duraklat: {host, konuk}
var _dn := []
var _son := 0
var _bas := 0.0
var _btn: Button
var _menu: PanelContainer
var _kutu: Control
var _kok: Control
func _ready(): layer = 5; process_mode = Node.PROCESS_MODE_ALWAYS; _kok = Control.new(); _kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _kok.mouse_filter = Control.MOUSE_FILTER_IGNORE; _kok.theme = T.yazi_temasi(); add_child(_kok)
func basla(k: String, rol: String):
	bitir(); kod = k; ben = rol; d = {}; _bas = ana.veri.simdi_ms(); var o := "konuk" if ben == "host" else "host"
	ana.canli.sil("sahaOdalar/%s/net/duraklat" % kod)
	var a = ana.canli.dinle("sahaOdalar/%s/net/hizli/%s" % [kod, o]); a.degisti.connect(func(v): if v is Dictionary and float(v.get("ts", 0)) > _bas and v.get("m") != null and int(v.m) in range(MESAJ.size()): _bas = float(v.ts); balon(int(v.m), false)); _dn.append(a)
	var b = ana.canli.dinle("sahaOdalar/%s/net/duraklat" % kod); b.degisti.connect(func(v): d = v if v is Dictionary else {}; _uygula()); _dn.append(b); _ciz()
func bitir():
	for x in _dn: x.durdur()
	_dn = []; kod = ""; d = {}
	for c in _kok.get_children(): c.queue_free()
	_btn = null; _menu = null; _kutu = null
	if ana.hud: ana.hud.set_process_input(true)
func _k() -> float: return ana.hud._olc()
func _ciz():
	var k := _k(); _btn = Button.new(); _btn.focus_mode = Control.FOCUS_NONE; T.dugme_zemin(_btn, T.kutu(Color(0.04, 0.055, 0.07, 0.75), int(8 * k), Color(1, 1, 1, 0.2), 0, 0), Color.WHITE, 16); _btn.set_anchors_preset(Control.PRESET_TOP_RIGHT); _btn.offset_left = -48 * k; _btn.offset_right = -12 * k; _btn.offset_top = 94 * k; _btn.offset_bottom = 128 * k; _kok.add_child(_btn)
	var i := T.ikon("top", int(17 * k), Color.WHITE); i.text = String.chr(0xe97c); i.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); i.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; i.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; i.mouse_filter = Control.MOUSE_FILTER_IGNORE; _btn.add_child(i); _btn.pressed.connect(menu)
func menu():
	if is_instance_valid(_menu): _menu.queue_free(); _menu = null; ana.hud.set_process_input(true); return
	var k := _k(); ana.hud.set_process_input(false); _menu = PanelContainer.new(); _menu.add_theme_stylebox_override("panel", T.kutu(Color(0.04, 0.055, 0.07, 0.94), int(14 * k), Color(1, 1, 1, 0.18), int(8 * k), int(8 * k), 0.4)); _menu.set_anchors_preset(Control.PRESET_TOP_RIGHT); _menu.offset_left = -312 * k; _menu.offset_right = -12 * k; _menu.offset_top = 134 * k; _kok.add_child(_menu)
	var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", int(5 * k)); f.add_theme_constant_override("v_separation", int(5 * k)); _menu.add_child(f)
	for x in MESAJ.size():
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.custom_minimum_size = Vector2(0, 32 * k); T.dugme_zemin(b, T.kutu(Color(1, 1, 1, 0.06), int(16 * k), Color(1, 1, 1, 0.15), int(10 * k), 0), Color.WHITE, 14); var h := _satir(x, int(12.5 * k)); h.set_anchors_and_offsets_preset(Control.PRESET_CENTER); b.add_child(h); f.add_child(b)
		(func(): if is_instance_valid(b): b.custom_minimum_size.x = h.get_combined_minimum_size().x + 22 * k; h.set_anchors_and_offsets_preset(Control.PRESET_CENTER)).call_deferred()
		b.pressed.connect(gonder.bind(x))
func _satir(x: int, b: int) -> HBoxContainer:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 5); h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if MESAJ[x][0] != "": h.add_child(T.yazi(MESAJ[x][0], b, Color.WHITE, T.Y8))
	var i := T.ikon("top", b + 3, Color.WHITE); i.text = String.chr(MESAJ[x][1]); h.add_child(i); return h
func gonder(x: int):
	if is_instance_valid(_menu): menu()
	if Time.get_ticks_msec() - _son < 1500 or kod == "": return
	_son = Time.get_ticks_msec(); ana.canli.yaz("sahaOdalar/%s/net/hizli/%s" % [kod, ben], {"m": x, "ts": int(ana.veri.simdi_ms())}, false); balon(x, true)
func balon(x: int, benim: bool):
	if ana.has_meta("ag_test"): print("AG mesaj %s %s" % ["giden" if benim else "gelen", MESAJ[x][0]])
	var k := _k(); var ad := "ben" if benim else "o"; var E := _kok.get_children().filter(func(c): return c.has_meta("balon") and c.get_meta("balon") == ad)
	if E.size() > 2: E[0].queue_free(); E = E.slice(1)
	var p := PanelContainer.new(); p.set_meta("balon", ad); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_theme_stylebox_override("panel", T.kutu(Color(0.184, 0.47, 0.314, 0.92) if benim else Color(0.08, 0.11, 0.14, 0.92), int(16 * k), Color(1, 1, 1, 0.2), int(13 * k), int(7 * k), 0.4))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v); v.add_child(T.yazi("SEN" if benim else "RAKİP", int(9.5 * k), Color(1, 1, 1, 0.6), T.Y8)); v.add_child(_satir(x, int(14 * k))); p.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if benim else Control.PRESET_BOTTOM_LEFT)
	p.offset_bottom = -(120 + 58 * E.size()) * k; p.offset_top = p.offset_bottom; p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if benim: p.offset_right = -14 * k; p.offset_left = p.offset_right; p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	else: p.offset_left = 14 * k; p.offset_right = p.offset_left
	_kok.add_child(p); p.modulate.a = 0.0; var t := p.create_tween(); t.tween_property(p, "modulate:a", 1.0, 0.25); t.tween_interval(2.3); t.tween_property(p, "modulate:a", 0.0, 0.35); t.tween_callback(p.queue_free)
# ── DURAKLATMA: her taraf kendi kaydını yazar; ikisinden biri duraklattıysa maç durur ──
func _rakip() -> Dictionary: var x = d.get("konuk" if ben == "host" else "host"); return x if x is Dictionary and x.get("aktif", false) else {}
func durakli() -> bool: return kod != "" and (not _rakip().is_empty() or (d.get(ben) is Dictionary and d[ben].get("aktif", false)))
func arka_kaydi() -> Array:   # uygulama arkaya giderken: durum yerelde işaretlenir, sunucuya ayrı iş parçacığı yazar
	if kod == "": return []
	d[ben] = _kayit(true); return [["sahaOdalar/%s/net/duraklat/%s" % [kod, ben], d[ben], HTTPClient.METHOD_PUT]]
func _kayit(aktif: bool) -> Dictionary: return {"aktif": aktif, "ad": String(ana.veri.kayit.get("ad", ana.veri.ad if ana.veri.ad != "" else "Rakip")), "sebep": "ayar" if aktif else "", "t": int(ana.veri.simdi_ms())}
func yaz(aktif: bool):
	if kod == "": return
	d[ben] = _kayit(aktif)
	ana.canli.yaz("sahaOdalar/%s/net/duraklat/%s" % [kod, ben], d[ben], false); _uygula()
func _uygula():
	if ana.has_meta("ag_test"): print("AG duraklı=%s rakip=%s" % [durakli(), not _rakip().is_empty()])
	ana.hud.set_process_input(not durakli()); ana.hud.joy = Vector2.ZERO; ana.hud.kos_basili = false; ana.hud.sut_basili = false
	var kendi: bool = ana.mac_katman != null and ana.mac_katman.visible or (ana.menu_katman and ana.menu_katman.visible)
	if is_instance_valid(_kutu): _kutu.queue_free(); _kutu = null
	var r := _rakip(); if r.is_empty() or kendi or ana.durum == "bitti": return
	_kutu = Control.new(); _kutu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _kok.add_child(_kutu); var z := ColorRect.new(); z.color = Color(0, 0, 0, 0.6); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _kutu.add_child(z)
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _kutu.add_child(c); var p := PanelContainer.new(); p.custom_minimum_size.x = 560; p.add_theme_stylebox_override("panel", T.kutu(Color("#101a17"), 28, T.BR, 28, 22, 0.5)); c.add_child(p); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); p.add_child(v)
	var i := T.ikon("top", 34, T.AC); i.text = String.chr(0xe93a); i.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(i)
	for x in [["%s maçı duraklattı" % String(r.get("ad", "Rakip")), 25, T.Y9, Color.WHITE], ["Ayarlarını yapıyor. Sen de bu sırada kadronu düzenleyebilir, oyuncu değişikliği yapabilirsin.", 17, T.Y5, Color(1, 1, 1, 0.75)]]:
		var l := T.yazi(x[0], x[1], x[3], x[2]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	for x in [["⇄  Oyuncu değişikliği", true, func(): ana._ekran().degisim(ana._panel_kapat)], ["Kadro / Diziliş", false, func(): ana.mac_ici_kadro()]]:
		var b := Button.new(); b.text = x[0]; b.custom_minimum_size.y = 56; T.dugme_zemin(b, T.grad(18, 20, 8) if x[1] else T.kutu(T.S3, 18, T.BR, 20, 8), T.ACTX if x[1] else T.TX, 18, T.Y8); b.pressed.connect(func(): get_tree().call_group("ses", "tus"); x[2].call(); _uygula()); v.add_child(b)
	var s := T.yazi("Rakip devam ettiğinde maç kendiliğinden sürer.", 14, Color(1, 1, 1, 0.5), T.Y5); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(s)
