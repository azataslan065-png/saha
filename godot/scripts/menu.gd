# Ana menü (adım 6) — saha.html kabuğu ile aynı düzen: alt sekmeler Lig · Arkadaş maçı · Takım · Antrenman · Ayarlar.
# Lig ve Arkadaş maçı şimdilik GİZLİ (saha.html SAHA_GIZLI_SAYFA ile aynı), kodda duruyor; gizliyken açılış sekmesi Takım.
extends Control

signal mac_baslat(tur: String)     # "serbest" | "rastgele"
signal cikis_istendi

const GIZLI := {"lig": true, "arkadas": true}
const VURGU := Color("#9be15d")
const VURGU2 := Color("#2fbf71")
const ZEMIN := Color("#0a1016")
const YUZEY := Color("#111a23")
const YUZEY2 := Color("#17222d")
const YUZEY3 := Color("#1f2d3a")
const METIN := Color("#f2f6f4")
const SOLUK := Color(0.95, 0.97, 0.96, 0.62)

var veri
var ayarlar
var sekme := "takim"
var takim_ad: Label
var alt_bilgi: Label
var para: Label
var icerik: MarginContainer
var sekme_dugme := {}

func kur(v, a):
	veri = v; ayarlar = a
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var perde := ColorRect.new(); perde.color = Color(ZEMIN, 0.9); perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(perde)
	var ana := VBoxContainer.new(); ana.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ana.add_theme_constant_override("separation", 0); add_child(ana)
	# üst çubuk
	var ust := PanelContainer.new(); ust.add_theme_stylebox_override("panel", _kutu(YUZEY, 0, Color(0, 0, 0, 0), 18, 10)); ana.add_child(ust)
	var uh := HBoxContainer.new(); uh.add_theme_constant_override("separation", 14); ust.add_child(uh)
	var serit := ColorRect.new(); serit.color = VURGU; serit.custom_minimum_size = Vector2(5, 40); uh.add_child(serit)
	var ad_k := VBoxContainer.new(); ad_k.add_theme_constant_override("separation", 0); ad_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL; uh.add_child(ad_k)
	takim_ad = _e("SAHA FUTBOL", 24, METIN); ad_k.add_child(takim_ad)
	alt_bilgi = _e("", 14, SOLUK); ad_k.add_child(alt_bilgi)
	var pk := PanelContainer.new(); pk.add_theme_stylebox_override("panel", _kutu(Color(VURGU, 0.14), 20, VURGU, 16, 6)); pk.size_flags_vertical = Control.SIZE_SHRINK_CENTER; uh.add_child(pk)
	para = _e("— SL", 18, VURGU); pk.add_child(para)
	# içerik
	icerik = MarginContainer.new(); icerik.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "top", "bottom"]: icerik.add_theme_constant_override("margin_" + k, 16)
	ana.add_child(icerik)
	# alt sekmeler
	var alt := PanelContainer.new(); alt.add_theme_stylebox_override("panel", _kutu(YUZEY, 0, Color(0, 0, 0, 0), 10, 8)); ana.add_child(alt)
	var ah := HBoxContainer.new(); ah.alignment = BoxContainer.ALIGNMENT_CENTER; ah.add_theme_constant_override("separation", 10); alt.add_child(ah)
	for s in [["lig", "Lig"], ["arkadas", "Arkadaş maçı"], ["takim", "Takım"], ["antrenman", "Antrenman"], ["ayarlar", "Ayarlar"]]:
		var b := Button.new(); b.text = s[1]; b.custom_minimum_size = Vector2(170, 46); b.toggle_mode = true
		b.visible = not GIZLI.get(s[0], false)
		b.pressed.connect(_ac.bind(s[0]))
		ah.add_child(b); sekme_dugme[s[0]] = b
	tazele()
	_ac(_ana_sekme())

func _ana_sekme() -> String:
	return "takim" if GIZLI.get("lig", false) else "lig"

func tazele():
	var t: Dictionary = veri.benim_takim()
	takim_ad.text = t.get("ad", "Takımın henüz yok") if not t.is_empty() else ("Merhaba " + String(veri.ad) if veri.ad != "" else "SAHA FUTBOL")
	alt_bilgi.text = "%s%s" % [String(veri.lig_adi), ("  ·  " + String(veri.ad)) if veri.ad != "" else ""]
	var sl = veri.kayit.get("para", null)
	para.text = ("%s SL" % _binlik(int(sl))) if sl != null else "— SL"
	if sekme != "": _ac(sekme)

func _binlik(n: int) -> String:
	var s := str(abs(n)); var o := ""
	while s.length() > 3: o = "." + s.substr(s.length() - 3) + o; s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + o

func _ac(ad: String):
	if GIZLI.get(ad, false): ad = "takim"
	sekme = ad
	for k in sekme_dugme:
		var b: Button = sekme_dugme[k]; b.button_pressed = k == ad
		_dugme(b, Color(VURGU, 0.92) if k == ad else YUZEY2, VURGU if k == ad else Color(1, 1, 1, 0.12), Color("#06140b") if k == ad else METIN)
	for c in icerik.get_children(): c.queue_free()
	match ad:
		"takim": icerik.add_child(_takim())
		"antrenman": icerik.add_child(_antrenman())
		"ayarlar": icerik.add_child(_ayarlar())
		_: icerik.add_child(_e("Bu bölüm şu an kapalı.", 18, SOLUK))

# ── Takım (adım 7a: kadro düzenleme anında yazılır — saha.html kadroYer/dizilisSec/kaptanYap) ──
const DIZILIS_ADLARI := ["4-4-2", "4-3-3", "5-3-2", "4-2-3-1", "4-3-2-1"]
var _secili := ""          # seçili oyuncu id'si ya da "bos:<yer>"
var _mesgul := false
var _bilgi: Label

var _alt := "kadro"
func _takim() -> Control:
	var dis := VBoxContainer.new(); dis.add_theme_constant_override("separation", 10)
	var ah := HBoxContainer.new(); ah.add_theme_constant_override("separation", 8); dis.add_child(ah)
	for a in [["kadro", "Kadro"], ["forma", "Forma"], ["transfer", "Transferler"]]:
		var b := Button.new(); b.text = a[1]; var sec: bool = _alt == a[0]
		_dugme(b, Color(VURGU2, 0.35) if sec else YUZEY, VURGU if sec else Color(1, 1, 1, 0.08), METIN, 16)
		b.pressed.connect(func(): _alt = a[0]; _secili = ""; _ac("takim")); ah.add_child(b)
	var ic: Control
	match _alt:
		"forma": ic = _forma_editor()
		"transfer": ic = _e("Transfer piyasası bir sonraki adımda (7c) geliyor.", 17, SOLUK)
		_: ic = _kadro()
	ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dis.add_child(ic)
	return dis

func _kadro() -> Control:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	var duzen: bool = veri.kendi_kadro_var()
	# diziliş
	var dh := HBoxContainer.new(); dh.add_theme_constant_override("separation", 8); v.add_child(dh)
	var dl := _e("Diziliş", 17, SOLUK); dl.custom_minimum_size = Vector2(80, 0); dh.add_child(dl)
	var mevcut: String = veri.dizilis() if duzen else String(veri.benim_takim().get("dizilis", "4-4-2"))
	for d in DIZILIS_ADLARI:
		var b := Button.new(); b.text = d; b.disabled = not duzen
		_dugme(b, Color(VURGU, 0.9) if d == mevcut else YUZEY2, VURGU if d == mevcut else Color(1, 1, 1, 0.12), Color("#06140b") if d == mevcut else METIN, 16)
		b.pressed.connect(_dizilis_sec.bind(d)); dh.add_child(b)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h)
	if duzen:
		var ham: Dictionary = veri.kadro_ham()
		var yerler: Array = load("res://main.gd").dizilis_yerleri(mevcut)
		var ilk := []
		for i in 11:
			var bi: Dictionary = veri._oyuncu_bilgi(ham.ilk11[i])
			ilk.append({"id": ham.ilk11[i], "b": bi, "yer": yerler[i][0], "i": i})
		var yed: Array = ham.yedek.map(func(id): return {"id": id, "b": veri._oyuncu_bilgi(id), "yer": "", "i": -1})
		h.add_child(_kadro_liste("İlk 11", ilk, true))
		h.add_child(_kadro_liste("Yedekler (%d/7)" % yed.size(), yed, false))
	else:
		var kadro: Array = veri.benim_kadrom()
		h.add_child(_liste("İlk 11", kadro.filter(func(p): return p.get("ilk11", false)), true))
		h.add_child(_liste("Yedekler", kadro.filter(func(p): return not p.get("ilk11", false)), false))
		if kadro.is_empty():
			for c in h.get_children(): c.queue_free()
			var bos := _e("Kadro okunamadı. İnternet bağlantını ve hesabını kontrol et; takımını SAHA'da seçtiysen burada görünür.", 17, SOLUK)
			bos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(bos)
	# eylem çubuğu
	var eh := HBoxContainer.new(); eh.add_theme_constant_override("separation", 10); v.add_child(eh)
	_bilgi = _e(_ipucu_metni() if duzen else "Kadronu düzenlemek için hesabınla giriş yap.", 15, SOLUK)
	_bilgi.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _bilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; eh.add_child(_bilgi)
	if duzen and _secili != "" and not _secili.begins_with("bos:"):
		var ham2: Dictionary = veri.kadro_ham()
		var ilkte: bool = ham2.ilk11.has(_secili)
		var bi2: Dictionary = veri._oyuncu_bilgi(_secili)
		var b1 := Button.new(); b1.text = "Yedeğe al" if ilkte else "İlk 11'e al"; _dugme(b1, YUZEY2, VURGU, METIN, 16)
		b1.pressed.connect(_yer_degis.bind(_secili, "yedek" if ilkte else "ilk11")); eh.add_child(b1)
		var b2 := Button.new(); b2.text = "Bandı çıkar" if bi2.get("kaptan", false) else "Kaptan yap"; _dugme(b2, YUZEY2, Color("#e4b23c"), METIN, 16)
		b2.pressed.connect(_kaptan.bind(_secili)); eh.add_child(b2)
	return v

func _ipucu_metni() -> String:
	if _secili == "": return "Bir oyuncuya dokun; sonra diğer listeden bir oyuncuya ya da boş yere dokunarak yer değiştir."
	if _secili.begins_with("bos:"): return "Boş yer seçildi: yedeklerden bir oyuncuya dokun."
	return String(veri._oyuncu_bilgi(_secili).get("ad", "")) + " seçildi: yer değiştireceği oyuncuya dokun."

func _kadro_liste(baslik: String, liste: Array, ilk: bool) -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 14, Color(1, 1, 1, 0.06), 12, 10))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.size_flags_stretch_ratio = 1.5 if ilk else 1.0
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); p.add_child(v)
	v.add_child(_e(baslik, 17, VURGU))
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(kay)
	var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 3); kay.add_child(l)
	for x in liste:
		var bi: Dictionary = x.b
		var anahtar: String = x.id if bi.size() > 0 else "bos:%d" % x.i
		var sec := _secili == anahtar
		var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(0, 34)
		b.text = ("%-4s  %s%s" % [x.yer, ("%s  " % bi.no) if bi.get("no", "") != "" else "", bi.get("ad", "— boş —")]) if ilk else ("%s%s" % [("%s  " % bi.no) if bi.get("no", "") != "" else "", bi.get("ad", "")])
		if bi.get("kaptan", false): b.text += "  (K)"
		if bi.size() > 0: b.text += "   · %s · %d" % [bi.mevki, bi.guc]
		_dugme(b, Color(VURGU, 0.22) if sec else (YUZEY2 if bi.size() > 0 else Color(YUZEY2, 0.4)), VURGU if sec else Color(1, 1, 1, 0.06), METIN if bi.size() > 0 else SOLUK, 15)
		b.pressed.connect(_dokun.bind(anahtar, ilk, x.i))
		l.add_child(b)
	return p

func _dokun(anahtar: String, ilk: bool, yer: int):
	if _mesgul: return
	if _secili == "" or _secili == anahtar: _secili = "" if _secili == anahtar else anahtar; _ac("takim"); return
	var ham: Dictionary = veri.kadro_ham()
	var a_ilk: bool = _secili.begins_with("bos:") or ham.ilk11.has(_secili)
	if a_ilk == ilk: _secili = anahtar; _ac("takim"); return   # aynı listeden: yalnız seçimi değiştir
	# farklı listeler: yer değiştir (ilk11'deki yer sabit kalır, yedekteki oyuncu oraya girer)
	var ilk_anahtar := _secili if a_ilk else anahtar
	var yed_id := anahtar if a_ilk else _secili
	var i: int = int(ilk_anahtar.substr(4)) if ilk_anahtar.begins_with("bos:") else ham.ilk11.find(ilk_anahtar)
	var ilk11: Array = ham.ilk11.duplicate(); var yedek: Array = ham.yedek.duplicate()
	var cikan: String = ilk11[i]
	ilk11[i] = yed_id
	var yi := yedek.find(yed_id)
	if cikan != "": yedek[yi] = cikan
	else: yedek.remove_at(yi)
	_secili = ""
	await _kadro_kaydet(ilk11, yedek)

func _yer_degis(id: String, hedef: String):
	var ham: Dictionary = veri.kadro_ham()
	var ilk11: Array = ham.ilk11.map(func(x): return "" if x == id else x)
	var yedek: Array = ham.yedek.filter(func(x): return x != id)
	if hedef == "ilk11":
		var bos := ilk11.find("")
		if bos < 0: _bilgi.text = "İlk 11 dolu — önce birini yedeğe al."; return
		ilk11[bos] = id
	else:
		if yedek.size() >= 7: _bilgi.text = "Yedek kulübesi dolu (7 kişi)."; return
		yedek.append(id)
	_secili = ""
	await _kadro_kaydet(ilk11, yedek)

func _kadro_kaydet(ilk11: Array, yedek: Array):
	_mesgul = true; _bilgi.text = "Kaydediliyor…"
	var ok: bool = await veri.kadro_yaz(ilk11, yedek)
	_mesgul = false
	_ac("takim")
	if not ok: _bilgi.text = "Kadro kaydedilemedi (bağlantı ya da izin sorunu)."

func _dizilis_sec(d: String):
	if _mesgul: return
	_mesgul = true
	var ok: bool = await veri.dizilis_yaz(d)
	_mesgul = false; _ac("takim")
	if not ok: _bilgi.text = "Diziliş kaydedilemedi."

func _kaptan(id: String):
	if _mesgul: return
	_mesgul = true
	var ok: bool = await veri.kaptan_yaz(id)
	_mesgul = false; _ac("takim")
	if not ok: _bilgi.text = "Kaptan kaydedilemedi."

func _liste(baslik: String, liste: Array, genis: bool) -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 14, Color(1, 1, 1, 0.06), 14, 12))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.size_flags_stretch_ratio = 1.6 if genis else 1.0
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4); p.add_child(v)
	v.add_child(_e(baslik, 18, VURGU))
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(kay)
	var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 3); kay.add_child(l)
	for o in liste:
		var s := HBoxContainer.new(); s.add_theme_constant_override("separation", 10)
		var no := _e(String(o.get("no", "")), 16, VURGU); no.custom_minimum_size = Vector2(30, 0); s.add_child(no)
		var ad := _e(String(o.get("ad", "")) + ("  (K)" if o.get("kaptan", false) else ""), 16, METIN); ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ad.clip_text = true; s.add_child(ad)
		s.add_child(_e(String(o.get("mevki", "")), 14, SOLUK))
		if o.has("guc"): var g := _e(str(o.guc), 15, VURGU2); g.custom_minimum_size = Vector2(34, 0); g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; s.add_child(g)
		l.add_child(s)
	return p

# ── Forma (adım 7b): saha.html forma editörü — iç saha/deplasman, ana + ikinci renk, şort, 6 desen; sahaFormalar/<takım> ──
const FORMA_DESEN := [["duz", "Düz"], ["dikey", "Dikey çizgili"], ["yatay", "Yatay çizgili"], ["yarim", "Yarım"], ["bant", "Göğüs bandı"], ["capraz", "Çapraz şerit"]]
const FORMA_HAZIR := ["#d8443a", "#b3161b", "#f2c230", "#f08c1e", "#2f9e6b", "#0f5c3a", "#3d7fd4", "#123a7a", "#6b3fa0", "#111318", "#f4f4f2", "#8a1538", "#41c7e0", "#9aa3ad"]
var _forma := {}
var _palet: Control

func _forma_editor() -> Control:
	if _forma.is_empty(): _forma = veri.forma_taslak()
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	if _forma.is_empty():
		v.add_child(_e("Forma tasarlamak için önce takımının atanması gerekiyor.", 17, SOLUK)); return v
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h)
	for yan in [["ic", "İç saha"], ["dep", "Deplasman"]]: h.add_child(_forma_kart(yan[0], yan[1]))
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10); v.add_child(alt)
	_bilgi = _e("Renge dokun, paletten seç. Kaydedince maçta, tribünde ve Puan Tablosu'nda bu forma kullanılır.", 14, SOLUK)
	_bilgi.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _bilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; alt.add_child(_bilgi)
	if _forma.get("kayitli", false):
		var sif := Button.new(); sif.text = "Lig renklerine dön"; _dugme(sif, YUZEY2, Color(1, 1, 1, 0.25), METIN, 16); sif.pressed.connect(_forma_sifirla); alt.add_child(sif)
	var kay := Button.new(); kay.text = "Kaydet"; _dugme(kay, Color(VURGU, 0.92), VURGU, Color("#06140b"), 16); kay.pressed.connect(_forma_kaydet); alt.add_child(kay)
	return v

func _forma_kart(yan: String, baslik: String) -> Control:
	var f: Dictionary = _forma[yan]
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 14, Color(1, 1, 1, 0.06), 12, 10)); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); p.add_child(h)
	var on := FormaCiz.new(); on.f = f; on.custom_minimum_size = Vector2(120, 150); h.add_child(on)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	v.add_child(_e(baslik, 17, VURGU))
	for alan in [["a", "Ana renk"], ["b", "İkinci renk"], ["sort", "Şort"]]:
		var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 8); v.add_child(r)
		var l := _e(alan[1], 15, METIN); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l)
		var sw := Button.new(); sw.custom_minimum_size = Vector2(58, 30)
		_dugme(sw, Color.html(f[alan[0]]), Color(1, 1, 1, 0.5), METIN, 12)
		sw.pressed.connect(_palet_ac.bind(yan, alan[0], baslik + " · " + alan[1])); r.add_child(sw)
	var ak := HFlowContainer.new(); ak.add_theme_constant_override("h_separation", 6); ak.add_theme_constant_override("v_separation", 6); v.add_child(ak)
	for d in FORMA_DESEN:
		var b := Button.new(); b.text = d[1]; var sec: bool = f.desen == d[0]
		_dugme(b, Color(VURGU, 0.9) if sec else YUZEY2, VURGU if sec else Color(1, 1, 1, 0.1), Color("#06140b") if sec else METIN, 13)
		b.pressed.connect(func(): _forma[yan]["desen"] = d[0]; _ac("takim")); ak.add_child(b)
	return p

func _palet_ac(yan: String, alan: String, baslik: String):
	if _palet: _palet.queue_free()
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(cc); _palet = cc
	var perde := ColorRect.new(); perde.color = Color(0, 0, 0, 0.55); perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cc.add_child(perde)
	perde.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: cc.queue_free(); _palet = null)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 16, Color(VURGU, 0.5), 18, 14)); cc.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	v.add_child(_e(baslik, 18, VURGU))
	var g := GridContainer.new(); g.columns = 7; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	for hx in FORMA_HAZIR:
		var b := Button.new(); b.custom_minimum_size = Vector2(46, 40); _dugme(b, Color.html(hx), Color(1, 1, 1, 0.35) if hx != _forma[yan][alan] else VURGU, METIN, 12)
		b.pressed.connect(_renk_sec.bind(yan, alan, hx)); g.add_child(b)
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10); v.add_child(alt)
	alt.add_child(_e("Serbest seç", 15, METIN))
	var serbest := ColorPickerButton.new(); serbest.color = Color.html(_forma[yan][alan]); serbest.edit_alpha = false
	serbest.custom_minimum_size = Vector2(90, 40); serbest.popup_closed.connect(func(): _renk_sec(yan, alan, "#" + serbest.color.to_html(false)))
	alt.add_child(serbest)
	var vaz := Button.new(); vaz.text = "Vazgeç"; _dugme(vaz, YUZEY2, Color(1, 1, 1, 0.25), METIN, 15); vaz.pressed.connect(func(): cc.queue_free(); _palet = null); alt.add_child(vaz)

func _renk_sec(yan: String, alan: String, hx: String):
	_forma[yan][alan] = hx.to_lower()
	if _palet: _palet.queue_free(); _palet = null
	_ac("takim")

func _forma_kaydet():
	if _mesgul: return
	_mesgul = true; _bilgi.text = "Kaydediliyor…"
	var ic: Dictionary = _forma.ic.duplicate(); var dep: Dictionary = _forma.dep.duplicate()
	var ok: bool = await veri.forma_yaz(ic, dep)
	_mesgul = false
	if ok: _forma = {}
	_ac("takim")
	_bilgi.text = "Forma kaydedildi." if ok else "Forma kaydedilemedi (bağlantı ya da izin sorunu)."

func _forma_sifirla():
	if _mesgul: return
	_mesgul = true
	var ok: bool = await veri.forma_sil()
	_mesgul = false; _forma = {}
	_ac("takim")
	_bilgi.text = "Lig renklerine dönüldü." if ok else "Sıfırlanamadı."

# Forma önizlemesi: forma + şort, seçilen desen ikinci renkle
class FormaCiz extends Control:
	var f := {}
	const GOVDE := [Vector2(30, 10), Vector2(42, 6), Vector2(50, 12), Vector2(58, 6), Vector2(70, 10), Vector2(92, 28), Vector2(80, 42), Vector2(72, 36), Vector2(72, 92), Vector2(28, 92), Vector2(28, 36), Vector2(20, 42), Vector2(8, 28)]
	const SORT := [Vector2(29, 94), Vector2(71, 94), Vector2(74, 120), Vector2(53, 120), Vector2(50, 108), Vector2(47, 120), Vector2(26, 120)]
	func _desen_parcalari(d: String) -> Array:
		var p := []
		match d:
			"dikey": for x in range(0, 100, 12): p.append(PackedVector2Array([Vector2(x + 3, 0), Vector2(x + 9, 0), Vector2(x + 9, 100), Vector2(x + 3, 100)]))
			"yatay": for y in range(8, 100, 14): p.append(PackedVector2Array([Vector2(0, y), Vector2(100, y), Vector2(100, y + 7), Vector2(0, y + 7)]))
			"yarim": p.append(PackedVector2Array([Vector2(50, 0), Vector2(100, 0), Vector2(100, 100), Vector2(50, 100)]))
			"bant": p.append(PackedVector2Array([Vector2(0, 38), Vector2(100, 38), Vector2(100, 49), Vector2(0, 49)]))
			"capraz": p.append(PackedVector2Array([Vector2(22, 84), Vector2(36, 92), Vector2(80, 30), Vector2(66, 22)]))
		return p
	func _draw():
		if f.is_empty(): return
		var o: float = min(size.x / 100.0, size.y / 122.0)
		var kay := Vector2((size.x - 100 * o) / 2.0, (size.y - 122 * o) / 2.0)
		var tr := func(arr):
			var c := PackedVector2Array()
			for v in arr: c.append(kay + v * o)
			return c
		var govde := PackedVector2Array(GOVDE)
		draw_colored_polygon(tr.call(SORT), Color.html(f.sort))
		draw_colored_polygon(tr.call(govde), Color.html(f.a))
		for parca in _desen_parcalari(f.desen):
			for kesit in Geometry2D.intersect_polygons(parca, govde): draw_colored_polygon(tr.call(kesit), Color.html(f.b))
		var cizgi: PackedVector2Array = tr.call(govde); cizgi.append(cizgi[0])
		draw_polyline(cizgi, Color(0, 0, 0, 0.45), 1.5, true)

# ── Antrenman (saha.html ile aynı sıra; çalışmayanlar sonraki adımlarda açılır) ──
func _antrenman() -> Control:
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	var maclar := HBoxContainer.new(); maclar.add_theme_constant_override("separation", 12); v.add_child(maclar)
	maclar.add_child(_kart("Rastgele maç", "Ligden rastgele bir rakiple maç", true, func(): emit_signal("mac_baslat", "rastgele")))
	maclar.add_child(_kart("Serbest maç", "Kendi 11'inle, antrenman takımına karşı", true, func(): emit_signal("mac_baslat", "serbest")))
	v.add_child(_kart("Kontrol eğitimi", "Adım adım hareket, koşu, pas, çalım, şut, aşırtma, duran top", false, Callable()))
	for grup in [["Beceri", ["Şut isabeti", "Kafa vuruşu", "Savunma", "Pas isabeti", "Top sürme slalomu", "Kapı avı", "Hızlı top sürme", "Topu koru"]],
				 ["Duran toplar", ["Şut", "Serbest vuruş", "Korner", "Penaltı vuruşu", "Penaltı kurtarma"]]]:
		v.add_child(_e(grup[0], 18, VURGU))
		var ak := HFlowContainer.new(); ak.add_theme_constant_override("h_separation", 10); ak.add_theme_constant_override("v_separation", 10); v.add_child(ak)
		for m in grup[1]: ak.add_child(_kart(m, "yakında", false, Callable(), 210))
	return kay

func _kart(baslik: String, alt: String, acik: bool, f: Callable, gen := 0.0) -> Control:
	var b := Button.new(); b.custom_minimum_size = Vector2(gen, 74); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if gen == 0.0 else Control.SIZE_SHRINK_BEGIN
	b.text = baslik + "\n" + alt; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.disabled = not acik
	_dugme(b, Color(VURGU2, 0.22) if acik else YUZEY2, VURGU if acik else Color(1, 1, 1, 0.08), METIN if acik else SOLUK, 16)
	if acik: b.pressed.connect(f)
	return b

# ── Ayarlar (temel; tam liste 11. adımda) ──
func _ayarlar() -> Control:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12)
	v.add_child(_anahtar("FPS göstergesi", "fps", true))
	v.add_child(_anahtar("Radar", "radar", false))
	var gk := HBoxContainer.new(); gk.add_theme_constant_override("separation", 10); v.add_child(gk)
	var gl := _e("Grafik kalitesi", 17, METIN); gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gk.add_child(gl)
	for q in [["dusuk", "Düşük"], ["orta", "Orta"], ["yuksek", "Yüksek"]]:
		var b := Button.new(); b.text = q[1]; var sec: bool = ayarlar.al("kalite", "orta") == q[0]
		_dugme(b, Color(VURGU, 0.9) if sec else YUZEY2, VURGU if sec else Color(1, 1, 1, 0.12), Color("#06140b") if sec else METIN)
		b.pressed.connect(func(): ayarlar.yaz("kalite", q[0]); _ac("ayarlar")); gk.add_child(b)
	var hes := HBoxContainer.new(); v.add_child(hes)
	var hl := _e("Hesap: " + (String(veri.ad) if veri.ad != "" else "—"), 17, METIN); hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hes.add_child(hl)
	var c := Button.new(); c.text = "Çıkış yap"; _dugme(c, YUZEY2, Color(1, 1, 1, 0.25), METIN); c.pressed.connect(func(): emit_signal("cikis_istendi")); hes.add_child(c)
	return v

func _anahtar(etiket: String, anahtar: String, varsayilan: bool) -> Control:
	var c := CheckButton.new(); c.text = etiket; c.button_pressed = ayarlar.al(anahtar, varsayilan)
	c.add_theme_font_size_override("font_size", 17); c.add_theme_color_override("font_color", METIN); c.add_theme_color_override("font_pressed_color", METIN)
	c.toggled.connect(func(d): ayarlar.yaz(anahtar, d))
	return c

# ── yardımcılar ──
func _e(m: String, b: int, r: Color) -> Label:
	var l := Label.new(); l.text = m; l.add_theme_font_size_override("font_size", b); l.add_theme_color_override("font_color", r); return l

func _kutu(z: Color, yc: int, kenar: Color, yat: int, dik: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = z; s.set_corner_radius_all(yc); s.border_color = kenar; s.set_border_width_all(1 if kenar.a > 0 else 0)
	s.content_margin_left = yat; s.content_margin_right = yat; s.content_margin_top = dik; s.content_margin_bottom = dik
	return s

func _dugme(b: Button, z: Color, kenar: Color, yazi: Color, boyut := 17):
	for d in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var s := _kutu(z.lightened(0.06) if d in ["pressed", "hover_pressed"] else z, 12, kenar, 14, 8); s.set_border_width_all(2 if kenar.a > 0.3 else 1)
		b.add_theme_stylebox_override(d, s)
	for k in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, yazi)
	b.add_theme_font_size_override("font_size", boyut)
