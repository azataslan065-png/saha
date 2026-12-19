# Maç içi ekranlar (adım 8): duraklatma, oyuncu değişikliği, devre arası, maç sonu.
# saha.html karşılıkları: duraklat menüsü, degisimSec / oyuncuDegistir, devreMenusuAc, macSonuEkraniAc (istatTablo + macOzetiCiz).
extends Control

const VURGU := Color("#9be15d")
const ZEMIN := Color(0.02, 0.04, 0.06, 0.78)
const YUZEY := Color("#111a23")
const YUZEY2 := Color("#17222d")
const YUZEY3 := Color("#1f2d3a")
const METIN := Color("#f2f6f4")
const SOLUK := Color(0.95, 0.97, 0.96, 0.62)
const SARI := Color("#f0c14b")
const KIRMIZI := Color("#d8443a")

var ana
var _govde: VBoxContainer
var _sec_saha = null
var _sec_yedek := -1
var _geri: Callable

func kur(a):
	ana = a
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _cerceve(baslik: String, genislik := 620.0) -> VBoxContainer:
	for c in get_children(): c.queue_free()
	var arka := ColorRect.new(); arka.color = ZEMIN; arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(arka)
	var m := CenterContainer.new(); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(m)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 18, Color(1, 1, 1, 0.12), 24, 18))
	p.custom_minimum_size = Vector2(min(genislik, get_viewport_rect().size.x - 40), 0)
	m.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	v.add_child(_e(baslik, 24, VURGU))
	return v

func _skor_satiri() -> Control:
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 18)
	h.add_child(_e(ana.ev_ad, 22, METIN))
	h.add_child(_e("%d - %d" % [ana.skor[0], ana.skor[1]], 30, METIN))
	h.add_child(_e(ana.dep_ad, 22, METIN))
	if ana.PEN.has("sonuc"):   # beraberlikte penaltılar
		var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(h)
		var pl := _e("Penaltılar %d - %d" % [ana.PEN.sonuc[0], ana.PEN.sonuc[1]], 16, SOLUK); pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(pl)
		return v
	return h

# ── DURAKLATMA ──
func duraklat():
	var v := _cerceve("Maç duraklatıldı", 520)
	v.add_child(_skor_satiri())
	if ana.ant_tur == "":
		v.add_child(_e("%s · %d. yarı" % [ana._saat_metni(), ana.devre], 15, SOLUK))
	v.add_child(_buton("Devam et", true, func(): ana._devam()))
	if ana.ant_tur == "": v.add_child(_buton("Oyuncu değişikliği (%d hak)" % ana.deg_hak[1], false, func(): degisim(duraklat)))
	if ana.ant_tur != "": v.add_child(_buton("Antrenmanı bitir", false, func(): ana._mactan_cik()))
	else: v.add_child(_buton("Maçtan çık", false, func(): _cik_sor()))

func _cik_sor():
	var v := _cerceve("Maçtan çıkılsın mı?", 520)
	var l := _e("Maç yarıda kalır ve sonucu kaydedilmez.", 16, SOLUK); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
	var b1 := _buton("Vazgeç", false, func(): duraklat()); b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b1)
	var b2 := _buton("Maçtan çık", true, func(): ana._mactan_cik()); b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b2)

# ── OYUNCU DEĞİŞİKLİĞİ ──
func degisim(geri: Callable):
	_geri = geri; _sec_saha = null; _sec_yedek = -1
	_degisim_ciz("")

func _degisim_ciz(mesaj: String):
	var bekleyen: Array = ana.deg_kuyruk.filter(func(k): return k.p.takim == 1)
	var kalan: int = ana.deg_hak[1] - bekleyen.size()
	var v := _cerceve("Oyuncu değişikliği · kalan hak %d" % kalan, 860)
	if bekleyen.size() > 0:
		v.add_child(_e("Sırada (ilk ölü topta): " + ", ".join(bekleyen.map(func(k): return "%s ↔ %s" % [k.p.ad, k.yedek.get("ad", "")])), 14, SARI))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h)
	var sol := VBoxContainer.new(); sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sol)
	sol.add_child(_e("ÇIKACAK (sahada)", 13, SOLUK))
	var sk := ScrollContainer.new(); sk.custom_minimum_size = Vector2(0, min(330.0, get_viewport_rect().size.y - 260)); sk.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sol.add_child(sk)
	var sl := VBoxContainer.new(); sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sk.add_child(sl)
	for o in ana.ev:
		if o.dis or bekleyen.any(func(k): return k.p == o): continue
		var b := _buton("%s  %s%s" % [o.forma_no, o.ad if o.ad != "" else "Oyuncu", "  ▮" if o.sari > 0 else ""], o == _sec_saha, func(): _sec_saha = o; _degisim_ciz(""), 15)
		sl.add_child(b)
	var sag := VBoxContainer.new(); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sag)
	sag.add_child(_e("GİRECEK (kulübe)", 13, SOLUK))
	var sk2 := ScrollContainer.new(); sk2.custom_minimum_size = sk.custom_minimum_size; sk2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sag.add_child(sk2)
	var sr := VBoxContainer.new(); sr.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sk2.add_child(sr)
	var y: Array = ana.yedekler[1]
	if y.is_empty(): sr.add_child(_e("Kulübede oyuncu yok", 14, SOLUK))
	for i in y.size():
		var p: Dictionary = y[i]
		var ii := i
		sr.add_child(_buton("%s  %s  · %s" % [p.get("no", ""), p.get("ad", ""), p.get("mevki", "")], i == _sec_yedek, func(): _sec_yedek = ii; _degisim_ciz(""), 15))
	if mesaj != "": v.add_child(_e(mesaj, 15, KIRMIZI))
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10); v.add_child(alt)
	var b1 := _buton("← Geri", false, func(): _geri.call()); b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; alt.add_child(b1)
	var b2 := _buton("Değiştir", true, func(): _degistir()); b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.disabled = _sec_saha == null or _sec_yedek < 0 or kalan <= 0
	alt.add_child(b2)

func _degistir():
	var h: String = ana.degisim_iste(_sec_saha, _sec_yedek)
	_sec_saha = null; _sec_yedek = -1
	_degisim_ciz(h)

# ── DEVRE ARASI ──
func devre():
	var v := _cerceve("DEVRE ARASI", 620)
	v.add_child(_skor_satiri())
	v.add_child(_e("Taraflar değişti — hücum yönün artık %s" % ("sağa" if ana.yon_k > 0 else "sola"), 15, SOLUK))
	v.add_child(_istat_tablo(["sahiplik", "sut", "isabet", "korner", "faul"]))
	v.add_child(_buton("Oyuncu değişikliği (%d hak)" % ana.deg_hak[1], false, func(): degisim(devre)))
	v.add_child(_buton("İkinci yarıya başla", true, func(): ana._ikinci_yari()))

# ── MAÇ SONU ──
func mac_sonu():
	var v := _cerceve("MAÇ SONU", 720)
	v.add_child(_skor_satiri())
	var sk := ScrollContainer.new(); sk.custom_minimum_size = Vector2(0, min(380.0, get_viewport_rect().size.y - 230)); sk.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sk)
	var ic := VBoxContainer.new(); ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ic.add_theme_constant_override("separation", 6); sk.add_child(ic)
	var goller: Array = ana.olaylar.filter(func(e): return e.type in ["goal", "pen_goal", "og"])
	var kartlar: Array = ana.olaylar.filter(func(e): return e.type in ["yellow", "red", "yellow2red"])
	if goller.size() > 0:
		ic.add_child(_e("GOLLER", 12, SOLUK))
		for e in goller:
			var kod: String = ana.ev_ad if (e.team == "home") != (e.type == "og") else ana.dep_ad
			ic.add_child(_olay_satir(e, "⚽", kod, " (k.k.)" if e.type == "og" else (" (p)" if e.type == "pen_goal" else ""), Color.WHITE))
	if kartlar.size() > 0:
		ic.add_child(_e("KARTLAR", 12, SOLUK))
		for e in kartlar:
			ic.add_child(_olay_satir(e, "▮", ana.ev_ad if e.team == "home" else ana.dep_ad, "", SARI if e.type == "yellow" else KIRMIZI))
	if goller.is_empty() and kartlar.is_empty(): ic.add_child(_e("Golsüz ve kartsız bir maç.", 14, SOLUK))
	ic.add_child(_istat_tablo(["sahiplik", "sut", "isabet", "korner", "faul", "ofsayt", "sari", "kirmizi"]))
	v.add_child(_buton("Menüye dön", true, func(): ana._mactan_cik()))

func _olay_satir(e: Dictionary, ikon: String, kod: String, not_: String, renk: Color) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
	var dk := "%d'" % e.min + ("+%d" % e.ek if int(e.get("ek", 0)) > 0 else "")
	var l1 := _e(dk, 14, SOLUK); l1.custom_minimum_size = Vector2(52, 0); h.add_child(l1)
	h.add_child(_e(ikon, 14, renk))
	var l2 := _e(kod, 14, SOLUK); l2.custom_minimum_size = Vector2(70, 0); h.add_child(l2)
	h.add_child(_e(String(e.player if e.player != "" else "—") + not_, 14, METIN))
	if e.get("player2", "") != "" and e.type in ["goal"]: h.add_child(_e(String(e.player2), 13, SOLUK))
	return h

const ISTAT_AD := {"sahiplik": "TOPLA OYNAMA", "sut": "ŞUT", "isabet": "İSABETLİ ŞUT", "korner": "KORNER", "faul": "FAUL", "ofsayt": "OFSAYT", "sari": "SARI KART", "kirmizi": "KIRMIZI KART"}
func _istat_tablo(alanlar: Array) -> Control:
	var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 18); g.add_theme_constant_override("v_separation", 4)
	var a: Dictionary = ana.istat[1]; var b: Dictionary = ana.istat[-1]
	var t: float = a.sahiplik + b.sahiplik
	for k in alanlar:
		var va: String; var vb: String
		if k == "sahiplik":
			var pa := 50 if t < 1.0 else int(round(a.sahiplik / t * 100.0))
			va = "%d%%" % pa; vb = "%d%%" % (100 - pa)
		else: va = str(a[k]); vb = str(b[k])
		var l1 := _e(va, 16, METIN); l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l2 := _e(ISTAT_AD[k], 13, SOLUK); l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l2.custom_minimum_size = Vector2(150, 0)
		var l3 := _e(vb, 16, METIN); l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(l1); g.add_child(l2); g.add_child(l3)
	return g

# ── yardımcılar ──
func _e(m: String, b: int, r: Color) -> Label:
	var l := Label.new(); l.text = m; l.add_theme_font_size_override("font_size", b); l.add_theme_color_override("font_color", r); return l

func _kutu(z: Color, yc: int, kenar: Color, yat: int, dik: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = z; s.set_corner_radius_all(yc); s.border_color = kenar; s.set_border_width_all(1 if kenar.a > 0 else 0)
	s.content_margin_left = yat; s.content_margin_right = yat; s.content_margin_top = dik; s.content_margin_bottom = dik
	return s

func _buton(m: String, birincil: bool, f: Callable, boyut := 18) -> Button:
	var b := Button.new(); b.text = m; b.alignment = HORIZONTAL_ALIGNMENT_CENTER if boyut >= 18 else HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 48 if boyut >= 18 else 40)
	var z := VURGU if birincil else YUZEY2
	for d in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(d, _kutu(z.lightened(0.06) if d in ["pressed", "hover_pressed"] else z, 12, Color(1, 1, 1, 0.1), 14, 6))
	b.add_theme_stylebox_override("disabled", _kutu(YUZEY3, 12, Color(1, 1, 1, 0.05), 14, 6))
	var y := Color("#06140b") if birincil else METIN
	for k in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, y)
	b.add_theme_color_override("font_disabled_color", SOLUK)
	b.add_theme_font_size_override("font_size", boyut)
	b.pressed.connect(f)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"))
	return b
