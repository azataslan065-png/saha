# Maç içi ekranlar (adım 8): duraklatma, oyuncu değişikliği, devre arası, maç sonu.
# saha.html karşılıkları: duraklat menüsü, degisimSec / oyuncuDegistir, devreMenusuAc, macSonuEkraniAc (istatTablo + macOzetiCiz).
extends Control

const T := preload("res://scripts/tema.gd")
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
var degisimde := false      # oyuncu değişikliği paneli açık (klavyede R kapatır)

func kur(a):
	ana = a
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _cerceve(baslik: String, genislik := 620.0) -> VBoxContainer:
	degisimde = false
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

# Orta kart (saha.html .panel .card): koyu perde + yuvarlak kart; dönen: içerik kutusu
func _kart(gen: float, z := Color("#111a23"), perde := Color(0.012, 0.03, 0.02, 0.8)) -> VBoxContainer:
	degisimde = false
	for c in get_children(): c.queue_free()
	var arka := ColorRect.new(); arka.color = perde; arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(arka)
	var m := CenterContainer.new(); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(m)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(z, 31, Color(0.75, 0.85, 0.95, 0.16), 24, 18, 0.45)); p.custom_minimum_size = Vector2(minf(gen, get_viewport_rect().size.x - 24), 0); m.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); p.add_child(v); return v

func _hap(m: String, on: bool, f: Callable, gen := 118) -> Button:
	var b := Button.new(); b.text = m; b.custom_minimum_size = Vector2(gen, 44); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	T.dugme_zemin(b, T.grad(22, 16, 6) if on else T.kutu(Color("#1f2d3a"), 22, Color(1, 1, 1, 0.14), 16, 6), T.ACTX if on else Color.WHITE, 18)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b

func _satir(et: String, alt: String, sag: Control) -> Control:
	var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.add_theme_stylebox_override("panel", T.kutu(Color("#19232d"), 7, Color(0.75, 0.85, 0.95, 0.16), 10, 8))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); p.add_child(h)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 0); h.add_child(v)
	v.add_child(T.yazi(et, 18, Color.WHITE, T.Y7))
	if alt != "": var a := T.yazi(alt, 15, Color(1, 1, 1, 0.55), T.Y5); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(a)
	h.add_child(sag); return p

func _btn(m: String, ana_: bool, f: Callable, ik := 0) -> Button:   # .btn / .btn.alt
	var b := Button.new(); b.text = "" if ik > 0 else m; b.custom_minimum_size = Vector2(0, 52); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	T.dugme_zemin(b, T.grad(20, 14, 8) if ana_ else T.kutu(Color("#19232d"), 20, Color(0.75, 0.85, 0.95, 0.18), 14, 8), T.ACTX if ana_ else Color.WHITE, 19)
	if ik > 0:
		var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 8); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
		var r := T.ACTX if ana_ else Color.WHITE; var il := T.ikon("top", 18, r); il.text = String.chr(ik); h.add_child(il); var tl := T.yazi(m, 19, r, T.Y8); tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(tl)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b

func _ses_kaydir() -> HBoxContainer:
	var h := HBoxContainer.new(); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.size_flags_stretch_ratio = 3.0; h.add_theme_constant_override("separation", 16)
	var ay = ana.ayarlar; var s0 := int(ay.al("sesSeviye", 70)); var sl := HSlider.new(); sl.max_value = 100; sl.step = 5; sl.value = s0; sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sl.custom_minimum_size = Vector2(300, 30)
	var iz := T.kutu(Color("#3a3a38"), 6, Color(1, 1, 1, 0.3), 0, 5); var dl := T.kutu(T.AC, 6, Color(0, 0, 0, 0), 0, 5); sl.add_theme_stylebox_override("slider", iz); sl.add_theme_stylebox_override("grabber_area", dl); sl.add_theme_stylebox_override("grabber_area_highlight", dl)
	var tt = preload("res://scripts/menu.gd")._topuz(); for k in ["grabber", "grabber_highlight"]: sl.add_theme_icon_override(k, tt)
	var l := T.yazi("%%%d" % s0, 18, T.AC, T.Y9); l.custom_minimum_size.x = 48; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(sl); h.add_child(l)
	sl.value_changed.connect(func(x): l.text = "%%%d" % int(x); ay.yaz("sesSeviye", int(x))); return h

# ── DURAKLATMA (saha.html #p-ayar): Ses · Ses düzeyi · Radar · Grafikler · Kadro · Oyuncu değişikliği · Üst menüye dön · Devam et ──
func duraklat(): _panel("DURAKLATILDI", func(): ana._devam(), "Devam et", true)

# Maç öncesi / devre arasından açılan hızlı ayarlar
func ayarlar(don: Callable): _panel("MAÇ AYARLARI", don, "Tamam", false)

func _panel(baslik: String, don: Callable, don_ad: String, macta: bool):
	var v := _kart(602.0); var ay = ana.ayarlar; var yenile := func(): _panel(baslik, don, don_ad, macta)
	var h1 := T.yazi(baslik, 30, Color.WHITE, T.Y9); h1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(h1)
	var ciz := func(a: Control, b: Control = null):
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 17); v.add_child(h); h.add_child(a)
		if b == null: b = Control.new(); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(b); a.custom_minimum_size.x = 268; b.custom_minimum_size.x = 268
	var ses_a: bool = ay.al("ses", true); var rad: bool = ay.al("radar", true); var kl: String = ay.al("kalite", "orta")
	var kal := _satir("Grafikler", "Taraftar ve gölge ayrıntısı", _hap({"dusuk": "Düşük", "orta": "Orta", "yuksek": "Yüksek", "ultra": "Ultra"}[kl], kl != "dusuk", func(): ay.yaz("kalite", {"dusuk": "orta", "orta": "yuksek", "yuksek": "dusuk", "ultra": "yuksek"}[kl]); ana._ayar_uygula(); yenile.call()))
	var ses_s := _satir("Ses", "Düdük, vuruş, tribün, spiker", _hap("Açık" if ses_a else "Kapalı", ses_a, func(): ay.yaz("ses", not ses_a); yenile.call()))
	if macta: ciz.call(ses_s)
	else:
		var zr := [[0.9, "Kolay"], [1.0, "Normal"], [1.12, "Zor"]]; var zi := 1; for i in 3: if absf(float(ay.al("zor", 1.0)) - zr[i][0]) < 0.01: zi = i
		ciz.call(ses_s, _satir("Zorluk", "Rakibin hızı ve isabeti", _hap(zr[zi][1], true, func(): ay.yaz("zor", zr[(zi + 1) % 3][0]); yenile.call())))
	v.add_child(_satir("Ses düzeyi", "", _ses_kaydir()))
	ciz.call(_satir("Radar", "Alt ortadaki mini saha", _hap("Açık" if rad else "Kapalı", rad, func(): ay.yaz("radar", not rad); yenile.call())), kal)
	if macta:
		if ana.ant_tur == "": ciz.call(_btn("Kadro", false, func(): ana.mac_ici_kadro(), 0xe966), _btn("⇄ Oyuncu değişikliği", false, func(): degisim(duraklat)))
		if ana.hud.kol_no() >= 0: v.add_child(_btn("Kol tuşları", false, func(): ana.mac_ici_kadro(); ana.menu._ac("kol")))
		var cik := _btn("Üst menüye dön", false, func(): (ana._mactan_cik() if ana.ant_tur != "" or ana.get_meta("mac_tur", "") == "serbest" else _cik_sor()), 0xe91d)
		if ana.ant_tur != "": ciz.call(_btn("Antrenman modları", false, func(): ana._mactan_cik(); if ana.menu: ana.menu._ac("antrenman")), cik)
		else: ciz.call(cik)
	v.add_child(_btn(don_ad, true, don, 0xe938 if macta else 0))

func _cik_sor():
	var v := _cerceve("Maçtan çıkılsın mı?", 520)
	var l := _e("Maç yarıda kalır ve sonucu kaydedilmez.", 16, SOLUK); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
	var b1 := _buton("Vazgeç", false, func(): duraklat()); b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b1)
	var b2 := _buton("Maçtan çık", true, func(): ana._mactan_cik()); b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b2)

# ── OYUNCU DEĞİŞİKLİĞİ ──
func degisim(geri: Callable):
	_geri = geri; _sec_saha = null; _sec_yedek = -1; _kay = [0, 0]
	_degisim_ciz("")

var _kay := [0, 0]   # listelerin kaydırma yeri: seçim yapınca liste en üste dönmesin
var _kay_k := [null, null]
func _degisim_ciz(mesaj: String):
	for i in 2: if is_instance_valid(_kay_k[i]) and (_sec_saha != null or _sec_yedek >= 0): _kay[i] = _kay_k[i].scroll_vertical
	var bekleyen: Array = ana.deg_kuyruk.filter(func(k): return k.p.takim == ana.benim_no())
	var tk: int = ana.benim_no(); var kalan: int = ana.deg_hak[tk] - bekleyen.size()
	var v := _cerceve("Oyuncu değişikliği · kalan hak %d" % kalan, 860)
	if bekleyen.size() > 0:
		v.add_child(_e("Sırada (ilk ölü topta): " + ", ".join(bekleyen.map(func(k): return "%s ↔ %s" % [k.p.ad, k.yedek.get("ad", "")])), 14, SARI))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h)
	var sol := VBoxContainer.new(); sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sol)
	sol.add_child(_e("ÇIKACAK (sahada)", 13, SOLUK))
	var sk := ScrollContainer.new(); sk.custom_minimum_size = Vector2(0, min(330.0, get_viewport_rect().size.y - 260)); sk.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sol.add_child(sk)
	var sl := VBoxContainer.new(); sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sk.add_child(sl)
	for o in (ana.ev if tk == 1 else ana.dep):
		if o.dis or bekleyen.any(func(k): return k.p == o): continue
		var b := _buton("%s  %s%s%s" % [o.forma_no, o.ad if o.ad != "" else "Oyuncu", "  · " + String(veri_mevki(o)) if veri_mevki(o) != "" else "", "  ▮" if o.sari > 0 else ""], o == _sec_saha, func(): _sec_saha = o; _degisim_ciz(""), 15)
		sl.add_child(b)
	var sag := VBoxContainer.new(); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sag)
	sag.add_child(_e("GİRECEK (kulübe)", 13, SOLUK))
	var sk2 := ScrollContainer.new(); sk2.custom_minimum_size = sk.custom_minimum_size; sk2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sag.add_child(sk2)
	var sr := VBoxContainer.new(); sr.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sk2.add_child(sr)
	var y: Array = ana.yedekler[tk]
	if y.is_empty(): sr.add_child(_e("Kulübede oyuncu yok", 14, SOLUK))
	for i in y.size():
		var p: Dictionary = y[i]
		var ii := i
		sr.add_child(_buton("%s  %s  · %s" % [p.get("no", ""), p.get("ad", ""), p.get("mevki", "")], i == _sec_yedek, func(): _sec_yedek = ii; _degisim_ciz(""), 15))
	if mesaj != "": v.add_child(_e(mesaj, 15, KIRMIZI))
	_kay_k = [sk, sk2]; var ky := _kay.duplicate()
	(func(): await get_tree().process_frame; for i in 2: if is_instance_valid([sk, sk2][i]): [sk, sk2][i].scroll_vertical = ky[i]).call()
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10); v.add_child(alt)
	degisimde = true
	var b1 := _buton("← Geri", false, func(): _geri.call()); b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; alt.add_child(b1)
	var b2 := _buton("Değiştir", true, func(): _degistir()); b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.disabled = _sec_saha == null or _sec_yedek < 0 or kalan <= 0
	alt.add_child(b2)

func veri_mevki(o) -> String: var h = ana.veri.havuz.get(o.havuz_id) if String(o.havuz_id) != "" else null; return String(h.get("mevki", "")) if h is Dictionary else ""
func _degistir():
	if ana.ag_rol == "konuk": ana.konuk_degisim(_sec_saha, ana.yedekler[-1][_sec_yedek]); _geri.call(); return
	var h: String = ana.degisim_iste(_sec_saha, _sec_yedek)
	_sec_saha = null; _sec_yedek = -1
	_degisim_ciz(h)

# ── DEVRE ARASI (saha.html devreMenusuAc) ──
func devre():
	var v := _kart(728.0, Color("#121b18"), Color(0.016, 0.04, 0.027, 0.95)); v.add_theme_constant_override("separation", 15)
	var bv := VBoxContainer.new(); bv.add_theme_constant_override("separation", 0); v.add_child(bv)
	var u := T.yazi("D E V R E   A R A S I", 17, Color(1, 1, 1, 0.7), T.Y8); u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bv.add_child(u)
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 12); bv.add_child(h)
	h.add_child(T.yazi(ana.kisa_kod(ana.ev_tam if ana.ev_tam != "" else ana.ev_ad), 42, _okunur(ana._boya_renk[1][0]), T.Y9)); h.add_child(T.yazi("%d - %d" % [ana.skor[0], ana.skor[1]], 42, Color.WHITE, T.Y9)); h.add_child(T.yazi(ana.kisa_kod(ana.dep_tam if ana.dep_tam != "" else ana.dep_ad), 42, _okunur(ana._boya_renk[-1][0]), T.Y9))
	var bek: int = ana.deg_kuyruk.filter(func(k): return k.p.takim == 1).size()
	v.add_child(_genis("⇄", 0, "Oyuncu değişikliği", "Kalan hak: %d" % maxi(0, ana.deg_hak[1] - bek) + (" (%d değişiklik sırada)" % bek if bek > 0 else ""), func(): degisim(devre), false))
	v.add_child(_genis("", 0xe90e, "Maç ayarları", "Zorluk, ses, radar, görüntü", func(): ayarlar(devre), false))
	v.add_child(_genis("", 0xe938, "İkinci yarıya başla", "", func(): ana._ikinci_yari(), true))

static func _okunur(r: Color) -> Color: return r.lightened(0.35) if r.get_luminance() < 0.08 else r

func _genis(im: String, ik: int, m: String, alt: String, f: Callable, ana_: bool) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 80 if alt == "" else 98); T.dugme_zemin(b, T.kutu(Color("#2fae7a") if ana_ else Color(1, 1, 1, 0.06), 20, Color(0, 0, 0, 0) if ana_ else Color(1, 1, 1, 0.16), 22, 10), Color.WHITE, 18)
	var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 24; h.add_theme_constant_override("separation", 18); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
	var r := Color("#06140d") if ana_ else Color.WHITE
	var il: Label = T.yazi(im, 32, r, T.Y9) if ik == 0 else T.ikon("top", 30, r)
	if ik > 0: il.text = String.chr(ik)
	il.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(il)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 1); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(v)
	v.add_child(T.yazi(m, 23, r, T.Y8))
	if alt != "": v.add_child(T.yazi(alt, 18, Color(r, 0.7), T.Y6))
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b

# ── MAÇ SONU (saha.html macSonuEkraniAc): arkada tören sürer; skor, golcüler, maçın oyuncusu, istatistik çubukları ──
var _pay: Button
func mac_sonu():
	if ana.toren != null: ana.toren._gec.visible = false   # sevinç panelin arkasında sürer; "Geç" panelin üstüne binmesin
	ana.hud.visible = false
	degisimde = false
	for c in get_children(): c.queue_free()
	var arka := ColorRect.new(); arka.color = Color(0.016, 0.03, 0.024, 0.32); arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(arka)
	var kok := VBoxContainer.new(); kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); kok.offset_top = 16; kok.offset_bottom = -12; kok.alignment = BoxContainer.ALIGNMENT_CENTER; kok.add_theme_constant_override("separation", 11); add_child(kok)
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(560, 0); p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; p.add_theme_stylebox_override("panel", T.kutu(Color(0.035, 0.063, 0.047, 0.8), 25, Color(1, 1, 1, 0.1), 22, 14)); kok.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 7); p.add_child(v)
	var u := T.yazi("M A Ç   S O N U", 15, Color(1, 1, 1, 0.65), T.Y8); u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(u)
	var ters: bool = ana.lig_son != null and not ana.lig_son.benTarafHome   # ev sahibi solda
	var evt := -1 if ters else 1; var ad := {1: ana.ev_tam if ana.ev_tam != "" else ana.ev_ad, -1: ana.dep_tam if ana.dep_tam != "" else ana.dep_ad}; var sk := {1: ana.skor[0], -1: ana.skor[1]}
	var sh := HBoxContainer.new(); sh.add_theme_constant_override("separation", 14); v.add_child(sh)
	for i in 3:
		if i == 1: var sl := T.yazi("%d - %d" % [sk[evt], sk[-evt]], 45, Color.WHITE, T.Y9); sh.add_child(sl); continue
		var t: int = evt if i == 0 else -evt; var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tv.add_theme_constant_override("separation", 7); sh.add_child(tv)
		var cz := ColorRect.new(); cz.color = _okunur(ana._boya_renk[t][0]); cz.custom_minimum_size = Vector2(0, 4); tv.add_child(cz)
		var tl := T.yazi(ad[t], 20, Color.WHITE, T.Y8); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tl.clip_text = true; tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; tv.add_child(tl)
	if ana.PEN.has("sonuc"):
		var pl := T.yazi("Penaltılar %d - %d · %s kazandı" % [ana.PEN.sonuc[0 if evt == 1 else 1], ana.PEN.sonuc[1 if evt == 1 else 0], ad[1 if ana.PEN.sonuc[0] > ana.PEN.sonuc[1] else -1]], 18, Color("#f2c230"), T.Y7); pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(pl)
	if ana.has_meta("hukmen"): var hl := T.yazi("Hükmen · rakibin bağlantısı koptu", 18, Color("#f2c230"), T.Y7); hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(hl)
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; kay.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; v.add_child(kay)
	var ic := VBoxContainer.new(); ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ic.add_theme_constant_override("separation", 6); kay.add_child(ic)
	var gh := HBoxContainer.new(); ic.add_child(gh)
	for i in 2:
		var t: int = evt if i == 0 else -evt; var tr := "home" if t == 1 else "away"
		var L: Array = ana.olaylar.filter(func(e): return (e.type in ["goal", "pen_goal"] and e.team == tr) or (e.type == "og" and e.team != tr))
		var gl := T.yazi("\n".join(L.map(func(e): return "%d' %s%s" % [e.min, _soy(String(e.player)), (" (k.k.)" if e.type == "og" else (" (p)" if e.type == "pen_goal" else "")) + (" · asist " + _soy(String(e.player2)) if e.type == "goal" and String(e.get("player2", "")) != "" else "")])), 16, Color(1, 1, 1, 0.85), T.Y6); gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == 1: gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		gh.add_child(gl)
	var K: Array = ana.olaylar.filter(func(e): return e.type in ["yellow", "red", "yellow2red"])
	if not K.is_empty():   # kartlar (macOzetiCiz)
		var kh := HBoxContainer.new(); ic.add_child(kh)
		for i in 2:
			var kv := VBoxContainer.new(); kv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kv.add_theme_constant_override("separation", 1); kh.add_child(kv)
			for e in K:
				if (e.team == "home") != ((evt if i == 0 else -evt) == 1): continue
				var kr := HBoxContainer.new(); kr.add_theme_constant_override("separation", 7); kr.alignment = BoxContainer.ALIGNMENT_BEGIN if i == 0 else BoxContainer.ALIGNMENT_END; var kp := Panel.new(); kp.custom_minimum_size = Vector2(9, 13); kp.size_flags_vertical = Control.SIZE_SHRINK_CENTER; kp.add_theme_stylebox_override("panel", T.kutu(SARI if e.type == "yellow" else KIRMIZI, 2, Color(0, 0, 0, 0), 0, 0))
				var kl := T.yazi("%d' %s" % [e.min, _soy(String(e.player))], 15, Color(1, 1, 1, 0.75), T.Y6); kr.add_child(kp); kr.add_child(kl); if i == 1: kr.move_child(kl, 0)
				kv.add_child(kr)
	var mv: Dictionary = ana.mac_mvp()
	if mv.is_empty() and ana.ag_rol == "konuk":
		var bk := func(_v): if is_instance_valid(v) and not ana.mac_mvp().is_empty(): mac_sonu.call_deferred()
		ana.oda_degisti.connect(bk); v.tree_exited.connect(func(): if ana.oda_degisti.is_connected(bk): ana.oda_degisti.disconnect(bk))
	if not mv.is_empty():
		var mh := HBoxContainer.new(); mh.alignment = BoxContainer.ALIGNMENT_CENTER; mh.add_theme_constant_override("separation", 6); ic.add_child(mh)
		var yl := T.ikon("top", 16, Color("#f0c14b")); yl.text = String.chr(0xe996); mh.add_child(yl); mh.add_child(T.yazi("Maçın oyuncusu:", 17, Color(1, 1, 1, 0.9), T.Y6)); mh.add_child(T.yazi(mv.ad, 17, Color.WHITE, T.Y9)); mh.add_child(T.yazi("· %.1f" % mv.p, 17, Color(1, 1, 1, 0.9), T.Y6))
	var A: Dictionary = ana.istat[evt]; var B: Dictionary = ana.istat[-evt]; var top_: float = float(A.get("sahiplik", 0.0)) + float(B.get("sahiplik", 0.0)); var pa := 50 if top_ < 1.0 else int(round(A.sahiplik / top_ * 100.0))
	for x in [["Topa sahip olma", pa, 100 - pa, true], ["Şut", "sut"], ["İsabetli şut", "isabet"], ["Korner", "korner"], ["Faul", "faul"], ["Ofsayt", "ofsayt"], ["Sarı kart", "sari"], ["Kırmızı kart", "kirmizi"]]:
		var a_: int = x[1] if x.size() == 4 else int(A.get(x[1], 0)); var b_: int = x[2] if x.size() == 4 else int(B.get(x[1], 0)); var yz := "%" if x.size() == 4 else ""
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 11); ic.add_child(h)
		for i in 3:
			if i == 1:
				var o := VBoxContainer.new(); o.size_flags_horizontal = Control.SIZE_EXPAND_FILL; o.add_theme_constant_override("separation", 3); h.add_child(o)
				var al := T.yazi(x[0], 15, Color(1, 1, 1, 0.75), T.Y5); al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; o.add_child(al)
				var cb := HBoxContainer.new(); cb.add_theme_constant_override("separation", 3); o.add_child(cb)
				for y in [[a_, Color("#5fd39a")], [b_, Color("#6fa7e8")]]:
					var c := Panel.new(); c.custom_minimum_size = Vector2(0, 7); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_stretch_ratio = maxf(0.02, 1.0 if a_ + b_ == 0 else float(y[0]) / (a_ + b_)); c.add_theme_stylebox_override("panel", T.kutu(y[1], 4, Color(0, 0, 0, 0), 0, 0)); cb.add_child(c)
			else:
				var dl := T.yazi(str(a_ if i == 0 else b_) + yz, 18, Color.WHITE, T.Y8); dl.custom_minimum_size.x = 48; dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; dl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(dl)
	var pays: bool = ana.sonuc_paylasilir()
	var boy := func(): if is_instance_valid(kay): kay.custom_minimum_size.y = minf(ic.get_combined_minimum_size().y, get_viewport_rect().size.y - (306.0 if pays else 252.0))
	ic.minimum_size_changed.connect(boy); boy.call_deferred()
	if pays:
		_pay = _alt("Sohbette paylaş", 0xe97c, true); kok.add_child(_pay)
		_pay.pressed.connect(func():
			_pay.disabled = true; _pay.text = "Gönderiliyor…"; var ok: bool = await ana.sonuc_paylas()
			if is_instance_valid(_pay): _pay.text = "✓ Sohbette paylaşıldı" if ok else "Paylaşılamadı · yeniden dene"; _pay.disabled = ok)
	if ana.ag_rol != "" and ana.oda_kod != "" and not ana.has_meta("hukmen") and ana.lig_son == null and not (ana.ag_oda is Dictionary and ana.ag_oda.get("lig") != null):   # #msRovans
		var rv := _alt("Rövanş", 0, true); kok.add_child(rv)
		var rt := func(_v): if is_instance_valid(rv): var d: String = ana.rovans_durum(); rv.text = {"": "Rövanş", "ben": "Rakip bekleniyor…", "rakip": "Rakip rövanş istiyor · Kabul et"}[d]; rv.disabled = d == "ben"
		ana.oda_degisti.connect(rt); rv.tree_exited.connect(func(): if ana.oda_degisti.is_connected(rt): ana.oda_degisti.disconnect(rt)); rv.pressed.connect(func(): ana.rovans_iste()); rt.call(null)
	var gr := _alt("Sonucu görsel olarak kaydet", 0xe97b, false); kok.add_child(gr)
	gr.pressed.connect(func():
		var yol: String = await ana.sonuc_gorsel(); if is_instance_valid(gr): gr.text = "✓ Kaydedildi: " + yol if yol != "" else "Kaydedilemedi"
		if yol != "": Paylas.dosya(ana.son_dosya, "image/png", _paylas_metni()))
	if not ana.klipler.is_empty() and preload("res://scripts/medya.gd").kayit_var():   # golleri video olarak kaydet (#msKlipler)
		var ks := HFlowContainer.new(); ks.alignment = FlowContainer.ALIGNMENT_CENTER; ks.add_theme_constant_override("h_separation", 8); ks.add_theme_constant_override("v_separation", 8); ks.custom_minimum_size.x = 560; ic.add_child(ks)
		for an in ana.klipler:
			var et: String = "%d' %s · %s" % [an.dk, an.ad if an.ad != "" else "Gol", ana.ev_tam if an.gi == 0 else ana.dep_tam]; var kb := _alt("Golü kaydet · " + et, 0, false); kb.add_theme_font_size_override("font_size", 15); kb.custom_minimum_size.y = 40; ks.add_child(kb)
			kb.pressed.connect(func():
				if ana.klip().suruyor: return
				if kb.has_meta("yol"): Paylas.dosya(kb.get_meta("yol"), "video/mp4", _paylas_metni()); return   # kaydedilen klip: yeniden paylaş
				kb.disabled = true; kb.text = et + " · %0"
				var dad: String = await ana.klip().kaydet(an, func(o): if is_instance_valid(kb): kb.text = et + " · %%%d" % int(o * 100))
				if is_instance_valid(kb): kb.disabled = false; kb.text = "✓ Galeride · Paylaş · " + et if dad != "" else "Kaydedilemedi · yeniden dene"
				if dad != "":
					if is_instance_valid(kb): kb.set_meta("yol", ana.son_dosya)
					Paylas.dosya(ana.son_dosya, "video/mp4", _paylas_metni()))
	var dn := _alt("Ana sayfaya dön", 0, false); dn.modulate.a = 0.8; kok.add_child(dn); dn.pressed.connect(func(): ana._mactan_cik())

const Paylas := preload("res://scripts/paylas.gd")
func _paylas_metni() -> String: return "SAHA · %s %d - %d %s" % [ana.ev_tam if ana.ev_tam != "" else ana.ev_ad, ana.skor[0], ana.skor[1], ana.dep_tam if ana.dep_tam != "" else ana.dep_ad]
func _soy(a: String) -> String:
	var p := a.strip_edges().split(" ", false); return p[p.size() - 1] if p.size() > 0 else "Gol"

func _alt(m: String, ik: int, yesil: bool) -> Button:
	var b := Button.new(); b.text = m
	if ik > 0:
		b.text = "     " + m; var il := T.ikon("top", 18, T.ACTX if yesil else Color.WHITE); il.text = String.chr(ik); il.position = Vector2(24, 13); b.add_child(il)
	b.custom_minimum_size = Vector2(0, 46); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	T.dugme_zemin(b, T.grad(23, 26, 8, Color("#6fdc7f"), Color("#2fae7a")) if yesil else T.kutu(Color(1, 1, 1, 0.08), 23, Color(1, 1, 1, 0.25), 26, 8), T.ACTX if yesil else Color.WHITE, 18)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus")); return b

# ── yardımcılar ──
func _e(m: String, b: int, r: Color) -> Label:
	return T.yazi(m, b, r, T.Y8 if b >= 20 else T.Y6)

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
	b.add_theme_font_size_override("font_size", boyut); b.add_theme_font_override("font", T.Y7)
	b.pressed.connect(f)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"))
	return b
