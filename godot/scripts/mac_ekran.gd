# Maç içi ekranlar (adım 8): duraklatma, oyuncu değişikliği, devre arası, maç sonu.
# saha.html karşılıkları: duraklat menüsü, degisimSec / oyuncuDegistir, devreMenusuAc, macSonuEkraniAc (istatTablo + macOzetiCiz).
extends Control

const T := preload("res://scripts/tema.gd")
const VURGU := Color("#9be15d")
const ZEMIN := Color(0.02, 0.04, 0.06, 0.78)
const YUZEY := T.S
const YUZEY2 := T.S2
const YUZEY3 := T.S3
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
	mouse_filter = Control.MOUSE_FILTER_STOP; theme = T.yazi_temasi()

# v1.1.0 ORTAK MAÇ PENCERESİ: koyu perde, solda başlık, sağda skor ve süre; altında gövde. Duraklat, devre, değişiklik, ayarlar ve maç sonu aynı kalıptan.
const PERDE := Color(0.02, 0.035, 0.05, 0.80)
func _cerceve(baslik: String, genislik := 620.0, skorlu := false) -> VBoxContainer:
	degisimde = false
	for c in get_children(): c.queue_free()
	var arka := ColorRect.new(); arka.color = PERDE; arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(arka)
	var m := CenterContainer.new(); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(m)
	var p := PanelContainer.new(); var z := T.kutu(T.S, 14, T.BR, 24, 20, 0.5); z.shadow_size = 28; p.add_theme_stylebox_override("panel", z)
	p.custom_minimum_size = Vector2(min(genislik, get_viewport_rect().size.x - 40), 0)
	m.add_child(p); p.modulate.a = 0.0; p.create_tween().tween_property(p, "modulate:a", 1.0, 0.12)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	var b := T.yazi(baslik, 34, METIN, T.B7); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	if skorlu: h.add_child(_skor_bandi())
	return v
func _skor_bandi(boy := 30) -> Control:   # [AZA] 1 - 0 [FEH]  63:12
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for i in 3:
		if i == 1: h.add_child(T.yazi("%d - %d" % [ana.skor[0], ana.skor[1]], boy + 6, METIN, T.B8)); continue
		var t := 1 if i == 0 else -1; var r: Color = ana._boya_renk[t][0]; var k := PanelContainer.new(); k.size_flags_vertical = Control.SIZE_SHRINK_CENTER; k.add_theme_stylebox_override("panel", T.kutu(r, 7, Color(0, 0, 0, 0), 10, 2))
		k.add_child(T.yazi(ana.kisa_kod((ana.ev_tam if ana.ev_tam != "" else ana.ev_ad) if t == 1 else (ana.dep_tam if ana.dep_tam != "" else ana.dep_ad)), boy - 6, Color.WHITE if r.get_luminance() < 0.55 else Color("#10161c"), T.B7)); h.add_child(k)
	if ana.hud and String(ana.hud.dakika) != "": h.add_child(T.yazi(String(ana.hud.dakika), boy - 6, SOLUK, T.B6))
	return h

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

func _hap(m: String, _on: bool, f: Callable, gen := 118) -> Button:   # değer düğmesi: dokundukça sıradaki seçenek
	var b: Button
	if m in ["Açık", "Kapalı"]: b = T.Anahtar.new(m == "Açık"); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b
	b = Button.new(); b.text = m + "  ›"; b.custom_minimum_size = Vector2(gen, 46); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	T.dugme_zemin(b, T.kutu(T.S3, 12, T.BR, 14, 6), METIN, 17, T.Y7)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b

func _satir(et: String, alt: String, sag: Control) -> Control:
	var p := PanelContainer.new(); p.custom_minimum_size.y = 68; p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.add_theme_stylebox_override("panel", T.kutu(T.S2, 12, Color(0, 0, 0, 0), 16, 8))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); p.add_child(h)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 0); h.add_child(v)
	v.add_child(T.yazi(et, 18, METIN, T.Y7))
	if alt != "": var a := T.yazi(alt, 14, SOLUK, T.Y5); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(a)
	h.add_child(sag); return p

func _btn(m: String, ana_: bool, f: Callable, ik := "", alt := "", boy := 60) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, boy); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	T.dugme_zemin(b, T.grad(14, 14, 8) if ana_ else T.kutu(T.S2, 12, T.BR, 14, 8), T.ACTX if ana_ else METIN, 19)
	var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 20; h.offset_right = -16; h.add_theme_constant_override("separation", 14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
	var r := T.ACTX if ana_ else METIN
	if ik != "": h.add_child(T.ikon_svg(ik, 28, r if ana_ else Color(METIN, 0.7)))
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", -1); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(v)
	var tl := T.yazi(m, 24 if ana_ else 19, r, T.B7 if ana_ else T.Y7); v.add_child(tl)
	if ik == "": tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.offset_left = 12; h.offset_right = -12
	if alt != "": v.add_child(T.yazi(alt, 14, Color(r, 0.65), T.Y5))
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b

func _ses_kaydir() -> HBoxContainer:
	var h := HBoxContainer.new(); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.size_flags_stretch_ratio = 3.0; h.add_theme_constant_override("separation", 16)
	var ay = ana.ayarlar; var s0 := int(ay.al("sesSeviye", 70)); var sl := HSlider.new(); sl.max_value = 100; sl.step = 5; sl.value = s0; sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sl.custom_minimum_size = Vector2(190, 46)
	var iz := T.kutu(Color("#35465a"), 3, Color(0, 0, 0, 0), 0, 3); var dl := T.kutu(T.AC, 3, Color(0, 0, 0, 0), 0, 3); sl.add_theme_stylebox_override("slider", iz); sl.add_theme_stylebox_override("grabber_area", dl); sl.add_theme_stylebox_override("grabber_area_highlight", dl)
	var tt = preload("res://scripts/menu.gd")._topuz(); for k in ["grabber", "grabber_highlight"]: sl.add_theme_icon_override(k, tt)
	var l := T.yazi("%%%d" % s0, 21, METIN, T.B7); l.custom_minimum_size.x = 48; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(sl); h.add_child(l)
	sl.value_changed.connect(func(x): l.text = "%%%d" % int(x); ay.yaz("sesSeviye", int(x))); return h

# ── DURAKLATMA (saha.html #p-ayar): Ses · Ses düzeyi · Radar · Grafikler · Kadro · Oyuncu değişikliği · Üst menüye dön · Devam et ──
func duraklat(): _panel("Duraklatıldı", func(): ana._devam(), "Devam et", true)

# Maç öncesi / devre arasından açılan hızlı ayarlar
func ayarlar(don: Callable): _panel("Maç ayarları", don, "Tamam", false)

func _panel(baslik: String, don: Callable, don_ad: String, macta: bool):
	var v := _cerceve(baslik, 900 if macta else 560, macta and ana.ant_tur == ""); var ay = ana.ayarlar; var yenile := func(): _panel(baslik, don, don_ad, macta)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); v.add_child(h)
	var sol := VBoxContainer.new(); sol.add_theme_constant_override("separation", 8); sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sol.size_flags_stretch_ratio = 1.25; h.add_child(sol)
	var ses_a: bool = ay.al("ses", true); var rad: bool = ay.al("radar", true); var kl: String = ay.al("kalite", "orta")
	sol.add_child(_satir("Ses", "Düdük, vuruş, tribün, spiker", _hap("Açık" if ses_a else "Kapalı", ses_a, func(): ay.yaz("ses", not ses_a); yenile.call())))
	sol.add_child(_satir("Ses düzeyi", "", _ses_kaydir()))
	if not macta:
		var zr := [[0.9, "Kolay"], [1.0, "Normal"], [1.12, "Zor"]]; var zi := 1; for i in 3: if absf(float(ay.al("zor", 1.0)) - zr[i][0]) < 0.01: zi = i
		sol.add_child(_satir("Zorluk", "Rakibin hızı ve isabeti", _hap(zr[zi][1], true, func(): ay.yaz("zor", zr[(zi + 1) % 3][0]); yenile.call())))
	sol.add_child(_satir("Radar", "Alt ortadaki mini saha", _hap("Açık" if rad else "Kapalı", rad, func(): ay.yaz("radar", not rad); yenile.call())))
	sol.add_child(_satir("Grafik", "Taraftar ve gölge ayrıntısı", _hap({"dusuk": "Düşük", "orta": "Orta", "yuksek": "Yüksek", "ultra": "Ultra"}[kl], kl != "dusuk", func(): ay.yaz("kalite", {"dusuk": "orta", "orta": "yuksek", "yuksek": "dusuk", "ultra": "yuksek"}[kl]); ana._ayar_uygula(); yenile.call())))
	if not macta: v.add_child(_btn(don_ad, true, don)); return
	var sag := VBoxContainer.new(); sag.add_theme_constant_override("separation", 8); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sag)
	sag.add_child(_btn(don_ad, true, don, "devam", "", 84))
	if ana.ant_tur == "":
		var tk: int = ana.benim_no(); var kal: int = maxi(0, ana.deg_hak[tk] - ana.deg_kuyruk.filter(func(k): return k.p.takim == tk).size())
		sag.add_child(_btn("Oyuncu değişikliği", false, func(): degisim(duraklat), "degis", "Kalan hak: %d" % kal)); sag.add_child(_btn("Kadro", false, func(): ana.mac_ici_kadro(), "takim"))
	else: sag.add_child(_btn("Antrenman modları", false, func(): ana._mactan_cik(); if ana.menu: ana.menu._ac("antrenman"), "antrenman"))
	if ana.hud.kol_no() >= 0: sag.add_child(_btn("Kol tuşları", false, func(): ana.mac_ici_kadro(); ana.menu._ac("kol")))
	sag.add_child(_btn("Üst menüye dön", false, func(): (ana._mactan_cik() if ana.ant_tur != "" or ana.get_meta("mac_tur", "") == "serbest" else _cik_sor()), "ev"))

func _cik_sor():
	var v := _cerceve("Maçtan çıkılsın mı?", 520)
	var l := _e("Maç yarıda kalır ve sonucu kaydedilmez.", 16, SOLUK); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
	var b1 := _btn("Maça dön", false, func(): duraklat()); b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b1)
	var b2 := _btn("Maçtan çık", false, func(): ana._mactan_cik()); T.dugme_zemin(b2, T.kutu(Color("#4a1f22"), 12, Color(KIRMIZI, 0.6), 14, 8), METIN, 19); b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b2)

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
	var v := _cerceve("Oyuncu değişikliği", 940); var hk := T.yazi("Kalan hak %d" % kalan, 24, VURGU if kalan > 0 else KIRMIZI, T.B7); hk.size_flags_vertical = Control.SIZE_SHRINK_CENTER; v.get_child(0).add_child(hk)
	if bekleyen.size() > 0:
		v.add_child(_e("Sırada (ilk ölü topta): " + ", ".join(bekleyen.map(func(k): return "%s ↔ %s" % [k.p.ad, k.yedek.get("ad", "")])), 14, SARI))
	# Yedek yalnız aynı oyun alanındaki oyuncunun yerine girer (saha.html _degUyumlu): uymayanlar soluk ve kapalı
	var yd: Array = ana.yedekler[tk]; var secy = yd[_sec_yedek] if _sec_yedek >= 0 and _sec_yedek < yd.size() else null
	var ip := "Çıkacak oyuncuya ya da girecek yedeğe dokun. Yalnız aynı oyun alanındaki oyuncular eşleşir."
	if kalan <= 0: ip = "Değişiklik hakkın kalmadı."
	elif _sec_saha != null and secy != null: ip = "%s çıkıyor, %s giriyor." % [_sec_saha.ad, secy.get("ad", "")]
	elif _sec_saha != null and not yd.any(func(q): return ana.deg_uyumlu(_sec_saha, q)): ip = "Yedeklerde %s oyuncusu yok." % ana.ALAN_AD[ana.deg_alan(_sec_saha)]
	elif _sec_saha != null: ip = "%s (%s) yerine girecek yedeği seç." % [_sec_saha.ad, ana.ALAN_AD[ana.deg_alan(_sec_saha)]]
	elif secy != null: ip = "%s için oyundan çıkacak oyuncuyu seç." % secy.get("ad", "")
	v.add_child(_e(ip, 16, SOLUK))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h)
	var sol := VBoxContainer.new(); sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sol)
	sol.add_child(T.yazi("Çıkacak oyuncu", 20, SOLUK, T.B6))
	var sk := ScrollContainer.new(); sk.custom_minimum_size = Vector2(0, min(330.0, get_viewport_rect().size.y - 300)); sk.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sol.add_child(sk)
	var sl := VBoxContainer.new(); sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sk.add_child(sl)
	for o in (ana.ev if tk == 1 else ana.dep):
		if o.dis or bekleyen.any(func(k): return k.p == o): continue
		var b := _oyuncu_sat(String(o.forma_no), o.ad if o.ad != "" else "Oyuncu", String(veri_mevki(o)), int(o.kond), o.sari > 0, o == _sec_saha, KIRMIZI, func(): _sec_saha = null if _sec_saha == o else o; _degisim_ciz(""))
		if o != _sec_saha and (kalan <= 0 or (secy != null and not ana.deg_uyumlu(o, secy))): _kapat(b)
		sl.add_child(b)
	var sag := VBoxContainer.new(); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sag)
	sag.add_child(T.yazi("Girecek oyuncu", 20, SOLUK, T.B6))
	var sk2 := ScrollContainer.new(); sk2.custom_minimum_size = sk.custom_minimum_size; sk2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sag.add_child(sk2)
	var sr := VBoxContainer.new(); sr.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sk2.add_child(sr)
	var y: Array = ana.yedekler[tk]
	if y.is_empty(): sr.add_child(_e("Kulübede oyuncu yok", 14, SOLUK))
	for i in y.size():
		var p: Dictionary = y[i]
		var ii := i
		var yb := _oyuncu_sat(str(p.get("no", "")), String(p.get("ad", "")), String(p.get("mevki", "")), 100, false, i == _sec_yedek, VURGU, func(): _sec_yedek = -1 if _sec_yedek == ii else ii; _degisim_ciz(""))
		if i != _sec_yedek and (kalan <= 0 or (_sec_saha != null and not ana.deg_uyumlu(_sec_saha, p))): _kapat(yb)
		sr.add_child(yb)
	var ck: Array = ana.cikanlar[tk]
	if ck.size() > 0: var cl := _e("Oyundan çıkanlar (geri giremez): " + ", ".join(ck.map(func(q): return String(q.ad))), 14, SOLUK); cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sag.add_child(cl)
	if mesaj != "": v.add_child(_e(mesaj, 15, KIRMIZI))
	_kay_k = [sk, sk2]; var ky := _kay.duplicate()
	(func(): await get_tree().process_frame; for i in 2: if is_instance_valid([sk, sk2][i]): [sk, sk2][i].scroll_vertical = ky[i]).call()
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10); v.add_child(alt)
	degisimde = true
	var b1 := _btn("Geri", false, func(): _geri.call()); b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; alt.add_child(b1)
	var b2 := _btn("Değiştir", true, func(): _degistir()); b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.disabled = _sec_saha == null or secy == null or kalan <= 0 or not ana.deg_uyumlu(_sec_saha, secy)
	b2.size_flags_stretch_ratio = 2.0; if b2.disabled: T.dugme_zemin(b2, T.kutu(T.S2, 12, Color(0, 0, 0, 0), 14, 8), METIN, 19); for x in b2.find_children("*", "Label", true, false): x.add_theme_color_override("font_color", Color(METIN, 0.35))
	alt.add_child(b2)

func _kapat(b: Button): b.disabled = true; b.modulate.a = 0.34
func _oyuncu_sat(no: String, ad: String, mevki: String, kond: int, sari: bool, sec: bool, renk: Color, f: Callable) -> Button:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 52); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.mouse_filter = Control.MOUSE_FILTER_PASS
	T.dugme_zemin(b, T.kutu(Color(renk, 0.16) if sec else T.S2, 10, Color(renk, 0.85) if sec else Color(0, 0, 0, 0), 12, 4), METIN, 16)
	var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 14; h.offset_right = -14; h.add_theme_constant_override("separation", 12); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
	var n := T.yazi(no, 26, METIN, T.B7); n.custom_minimum_size.x = 34; h.add_child(n)
	var a := T.yazi(ad, 17, METIN, T.Y7); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; a.clip_text = true; a.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; h.add_child(a)
	if sari: var k := Panel.new(); k.custom_minimum_size = Vector2(11, 16); k.size_flags_vertical = Control.SIZE_SHRINK_CENTER; k.mouse_filter = Control.MOUSE_FILTER_IGNORE; k.add_theme_stylebox_override("panel", T.kutu(SARI, 2, Color(0, 0, 0, 0), 0, 0)); h.add_child(k)
	if kond < 100: h.add_child(T.yazi("%%%d" % kond, 18, Color("#5fd39a") if kond > 75 else (SARI if kond > 55 else KIRMIZI), T.B6))
	var mv := T.yazi(KadroEs.rakamsiz(mevki), 18, T.GRUP[KadroEs.mevki_grup(mevki)].lightened(0.25) if mevki != "" else SOLUK, T.B6); mv.custom_minimum_size.x = 38; mv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(mv)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b
const KadroEs := preload("res://scripts/kadro_esitle.gd")
func veri_mevki(o) -> String: var h = ana.veri.havuz.get(o.havuz_id) if String(o.havuz_id) != "" else null; return String(h.get("mevki", "")) if h is Dictionary else ""
func _degistir():
	if ana.ag_rol == "konuk": ana.konuk_degisim(_sec_saha, ana.yedekler[-1][_sec_yedek]); _geri.call(); return
	var h: String = ana.degisim_iste(_sec_saha, _sec_yedek)
	_sec_saha = null; _sec_yedek = -1
	_degisim_ciz(h)

# ── DEVRE ARASI (saha.html devreMenusuAc) ──
func devre():
	var v := _cerceve("Devre arası", 940, true); var bek: int = ana.deg_kuyruk.filter(func(k): return k.p.takim == 1).size()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); v.add_child(h)
	var sol := VBoxContainer.new(); sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sol.size_flags_stretch_ratio = 1.2; sol.add_theme_constant_override("separation", 7); h.add_child(sol); _istatistik(sol, 1)
	var sag := VBoxContainer.new(); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sag.add_theme_constant_override("separation", 8); h.add_child(sag)
	sag.add_child(_btn("İkinci yarıya başla", true, func(): ana._ikinci_yari(), "devam", "", 84))
	sag.add_child(_btn("Oyuncu değişikliği", false, func(): degisim(devre), "degis", "Kalan hak: %d" % maxi(0, ana.deg_hak[1] - bek) + (" · %d sırada" % bek if bek > 0 else "")))
	sag.add_child(_btn("Maç ayarları", false, func(): ayarlar(devre), "ayarlar", "Zorluk, ses, radar, grafik"))

# İstatistik satırları: solda ev sahibi, sağda deplasman; öndeki takımın çubuğu forma renginde
func _istatistik(ic: VBoxContainer, evt: int):
	var A: Dictionary = ana.istat[evt]; var B: Dictionary = ana.istat[-evt]; var top_: float = float(A.get("sahiplik", 0.0)) + float(B.get("sahiplik", 0.0)); var pa := 50 if top_ < 1.0 else int(round(A.sahiplik / top_ * 100.0))
	for x in [["Topa sahip olma", pa, 100 - pa, true], ["Şut", "sut"], ["İsabetli şut", "isabet"], ["Korner", "korner"], ["Faul", "faul"], ["Ofsayt", "ofsayt"], ["Sarı kart", "sari"], ["Kırmızı kart", "kirmizi"]]:
		var a_: int = x[1] if x.size() == 4 else int(A.get(x[1], 0)); var b_: int = x[2] if x.size() == 4 else int(B.get(x[1], 0)); var yz := "%" if x.size() == 4 else ""
		var o := VBoxContainer.new(); o.add_theme_constant_override("separation", 1); ic.add_child(o)
		var h := HBoxContainer.new(); o.add_child(h)
		for i in 3:
			var l := T.yazi(x[0], 15, SOLUK, T.Y5) if i == 1 else T.yazi(yz + str(a_ if i == 0 else b_), 22, METIN if (a_ >= b_ if i == 0 else b_ >= a_) else SOLUK, T.B7)
			if i == 1: l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			else: l.custom_minimum_size.x = 48; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			h.add_child(l)
		var cb := HBoxContainer.new(); cb.add_theme_constant_override("separation", 4); o.add_child(cb); var tp := maxi(1, a_ + b_)
		for i in 2:
			var d: int = a_ if i == 0 else b_; var iz := HBoxContainer.new(); iz.add_theme_constant_override("separation", 0); iz.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cb.add_child(iz)
			for dolu in ([false, true] if i == 0 else [true, false]):
				if dolu and d == 0: continue
				var c := Panel.new(); c.custom_minimum_size = Vector2(0, 4); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var u := float(d) / tp; c.size_flags_stretch_ratio = maxf(0.0001, u if dolu else 1.0 - u); c.add_theme_stylebox_override("panel", T.kutu(_okunur(ana._boya_renk[evt if i == 0 else -evt][0]) if dolu else Color(1, 1, 1, 0.09), 2, Color(0, 0, 0, 0), 0, 0)); iz.add_child(c)

static func _okunur(r: Color) -> Color: return r.lightened(0.38) if r.get_luminance() < 0.10 else (r.lightened(0.18) if r.get_luminance() < 0.2 else r)

# ── MAÇ SONU (saha.html macSonuEkraniAc): arkada tören sürer; skor, golcüler, maçın oyuncusu, istatistik çubukları ──
var _pay: Button
func mac_sonu():
	if ana.toren != null: ana.toren._gec.visible = false   # sevinç panelin arkasında sürer; "Geç" panelin üstüne binmesin
	ana.hud.visible = false
	degisimde = false
	for c in get_children(): c.queue_free()
	var arka := ColorRect.new(); arka.color = Color(0.016, 0.03, 0.045, 0.45); arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(arka)
	var kk := VBoxContainer.new(); kk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); kk.offset_top = 14; kk.offset_bottom = -14; kk.alignment = BoxContainer.ALIGNMENT_CENTER; add_child(kk)
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(940, 0); p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; var pz := T.kutu(Color(T.S, 0.95), 14, T.BR, 24, 18, 0.5); pz.shadow_size = 28; p.add_theme_stylebox_override("panel", pz); kk.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	var kok := HFlowContainer.new(); kok.alignment = FlowContainer.ALIGNMENT_CENTER; kok.add_theme_constant_override("h_separation", 10); kok.add_theme_constant_override("v_separation", 8)
	var u := T.yazi("Maç sonu", 20, SOLUK, T.B6); u.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(u)
	var ters: bool = ana.lig_son != null and not ana.lig_son.benTarafHome   # ev sahibi solda
	var evt := -1 if ters else 1; var ad := {1: ana.ev_tam if ana.ev_tam != "" else ana.ev_ad, -1: ana.dep_tam if ana.dep_tam != "" else ana.dep_ad}; var sk := {1: ana.skor[0], -1: ana.skor[1]}
	var sh := HBoxContainer.new(); sh.add_theme_constant_override("separation", 14); v.add_child(sh)
	for i in 3:
		if i == 1: var sl := T.yazi("%d - %d" % [sk[evt], sk[-evt]], 64, Color.WHITE, T.B8); sh.add_child(sl); continue
		var t: int = evt if i == 0 else -evt; var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tv.add_theme_constant_override("separation", 8); tv.alignment = BoxContainer.ALIGNMENT_CENTER; sh.add_child(tv)
		var cz := ColorRect.new(); cz.color = _okunur(ana._boya_renk[t][0]); cz.custom_minimum_size = Vector2(0, 4); tv.add_child(cz)
		var tl := T.yazi(ad[t], 30, Color.WHITE, T.B7); tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tl.clip_text = true; tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; tv.add_child(tl)
	if ana.PEN.has("sonuc"):
		var pl := T.yazi("Penaltılar %d - %d · %s kazandı" % [ana.PEN.sonuc[0 if evt == 1 else 1], ana.PEN.sonuc[1 if evt == 1 else 0], ad[1 if ana.PEN.sonuc[0] > ana.PEN.sonuc[1] else -1]], 18, Color("#f2c230"), T.Y7); pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(pl)
	if ana.has_meta("hukmen"): var hl := T.yazi("Hükmen · rakibin bağlantısı koptu", 18, Color("#f2c230"), T.Y7); hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(hl)
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; kay.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; v.add_child(kay)
	var iki := HBoxContainer.new(); iki.size_flags_horizontal = Control.SIZE_EXPAND_FILL; iki.add_theme_constant_override("separation", 30); kay.add_child(iki)
	var st := VBoxContainer.new(); st.size_flags_horizontal = Control.SIZE_EXPAND_FILL; st.add_theme_constant_override("separation", 4); iki.add_child(st); _istatistik(st, evt)
	var ic := VBoxContainer.new(); ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ic.add_theme_constant_override("separation", 10); iki.add_child(ic)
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
		var mp := PanelContainer.new(); mp.add_theme_stylebox_override("panel", T.kutu(Color("#f0c14b", 0.10), 12, Color("#f0c14b", 0.35), 16, 8)); ic.add_child(mp); ic.move_child(mp, 0)
		var mh := HBoxContainer.new(); mh.add_theme_constant_override("separation", 12); mp.add_child(mh)
		var yl := T.ikon("top", 24, Color("#f0c14b")); yl.text = String.chr(0xe996); mh.add_child(yl); var mk := VBoxContainer.new(); mk.add_theme_constant_override("separation", -3); mk.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mh.add_child(mk)
		mk.add_child(T.yazi("Maçın oyuncusu", 14, SOLUK, T.Y5)); mk.add_child(T.yazi(mv.ad, 20, Color.WHITE, T.Y8)); mh.add_child(T.yazi("%.1f" % mv.p, 34, Color("#f0c14b"), T.B7))
	var pays: bool = ana.sonuc_paylasilir()
	var boy := func(): if is_instance_valid(kay): kay.custom_minimum_size.y = minf(iki.get_combined_minimum_size().y, get_viewport_rect().size.y - 262.0)
	v.add_child(kok); iki.minimum_size_changed.connect(boy); boy.call_deferred()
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
		var ks := HFlowContainer.new(); ks.alignment = FlowContainer.ALIGNMENT_CENTER; ks.add_theme_constant_override("h_separation", 8); ks.add_theme_constant_override("v_separation", 8); ks.alignment = FlowContainer.ALIGNMENT_BEGIN; ic.add_child(ks)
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
	var dn := _alt("Ana sayfaya dön", 0, not pays); kok.add_child(dn); dn.pressed.connect(func(): ana._mactan_cik())

const Paylas := preload("res://scripts/paylas.gd")
func _paylas_metni() -> String: return "SAHA · %s %d - %d %s" % [ana.ev_tam if ana.ev_tam != "" else ana.ev_ad, ana.skor[0], ana.skor[1], ana.dep_tam if ana.dep_tam != "" else ana.dep_ad]
func _soy(a: String) -> String:
	var p := a.strip_edges().split(" ", false); return p[p.size() - 1] if p.size() > 0 else "Gol"

func _alt(m: String, ik: int, yesil: bool) -> Button:
	var b := Button.new(); b.text = m
	if ik > 0:
		b.icon = T.svg("gorsel" if ik == 0xe97b else "arkadas", 22); b.add_theme_constant_override("icon_max_width", 22); b.add_theme_constant_override("h_separation", 10)
	b.custom_minimum_size = Vector2(0, 52); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	T.dugme_zemin(b, T.grad(14, 26, 8) if yesil else T.kutu(T.S2, 12, T.BR, 22, 8), T.ACTX if yesil else METIN, 17, T.Y7)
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
