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

# ── Takım ──
func _takim() -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16)
	var kadro: Array = veri.benim_kadrom()
	var t: Dictionary = veri.benim_takim()
	var ilk := kadro.filter(func(p): return p.get("ilk11", false))
	var yed := kadro.filter(func(p): return not p.get("ilk11", false))
	h.add_child(_liste("İlk 11" + (("  ·  " + String(t.get("dizilis", ""))) if not t.is_empty() else ""), ilk, true))
	h.add_child(_liste("Yedekler", yed, false))
	if kadro.is_empty():
		var bos := _e("Kadro okunamadı. İnternet bağlantını ve hesabını kontrol et; takımını SAHA'da seçtiysen burada görünür.", 17, SOLUK)
		bos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for c in h.get_children(): c.queue_free()
		h.add_child(bos)
	return h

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
