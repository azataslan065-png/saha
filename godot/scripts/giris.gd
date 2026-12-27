# Giriş ekranı (adım 5) — saha.html ile aynı akış:
# tam ekran giriş görseli · "Başlamak için dokun" · ana ekranda giriş düğmesi yok · isim/şifre ve hesap işlemleri
# sağ alttaki ☰ menüsünde · isim/şifre cihazda bir kez girilir, sonra dokunmak yeterli ·
# giriş doğrulanınca bakım varsa ve kişi izinli değilse bakım ekranı ("Tekrar dene", "← Giriş ekranına dön").
extends Control

signal girildi

const T = preload("res://scripts/tema.gd")
const LOGO := preload("res://assets/simge/simge192.png")
const IK_KISI := 0xe91f
const IK_KILIT := 0xe91a
const IK_GOZ := 0xe918

class Yuvarlak extends Control:   # yuvarlak profil fotoğrafı; yoksa adın baş harfi
	var boy := 50.0; var harf := ""; var doku: Texture2D
	func _init(b := 50.0): boy = b; custom_minimum_size = Vector2(b, b); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; size_flags_horizontal = SIZE_SHRINK_CENTER
	func _draw():
		var m := size / 2.0; var r := boy / 2.0
		draw_circle(m, r, Color(1, 1, 1, 0.16), true, -1.0, true)
		if doku != null:
			var n := 48; var p := PackedVector2Array(); var u := PackedVector2Array(); var g := doku.get_size(); var o := minf(g.x, g.y)
			for i in n: var a := TAU * i / n; var y := Vector2(cos(a), sin(a)); p.append(m + y * (r - 1.0)); u.append((g / 2.0 + y * o / 2.0) / g)
			draw_polygon(p, PackedColorArray([Color.WHITE]), u, doku)
		elif harf != "": var fs := int(boy * 0.44); var w := T.Y9.get_string_size(harf, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; draw_string(T.Y9, m + Vector2(-w / 2.0, fs * 0.36), harf, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		draw_arc(m, r - 1.2, 0, TAU, 64, Color(1, 1, 1, 0.92 if boy > 60 else 0.3), 3.0 if boy > 60 else 1.5, true)

const VURGU := Color("#9be15d")
const ZEMIN := Color("#0a1016")
const YUZEY := Color("#111a23")
const YUZEY2 := Color("#17222d")
const METIN := Color("#f2f6f4")

var veri
var arka: TextureRect
var ipucu: Label
var isim_l: Label
var harf: Yuvarlak
var kutu: VBoxContainer
var menu_btn: Button
var panel: PanelContainer
var ad_g: LineEdit
var sifre_g: LineEdit
var mesaj: Label
var perde: ColorRect
var _kay: ScrollContainer
var _ic: VBoxContainer
var _ayar: VBoxContainer
var _hatirla: CheckBox
var _gir: Button
var _google: Button
var _marka_av: Yuvarlak
var _marka_ad: Label
var _avatar: Texture2D
var _avatar_u := ""
var _oturum_acik := false
var _oturum_bakildi := false
var _denetliyor := false
var bakim_ek   # scripts/bakim.gd
var _mesgul := false
var _t := 0.0

func kur(v):
	veri = v
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var zemin := ColorRect.new(); zemin.color = ZEMIN; zemin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); zemin.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(zemin)   # (27 Ara) zemin dokunuşu yutuyordu: "ekrana dokununca giriş" hiç çalışmıyordu
	arka = TextureRect.new(); arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arka.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; arka.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arka.texture = load("res://assets/arayuz/giris.jpg"); arka.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arka); T.ark_bagla(arka); T.ark_sigdir(arka)
	# sağa doğru koyulaşan geçiş (saha.html #girisArkaplan::after)
	var gecis := TextureRect.new(); gecis.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); gecis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0])
	gr.colors = PackedColorArray([Color(0.02, 0.04, 0.03, 0.0), Color(0.02, 0.04, 0.03, 0.08), Color(0.02, 0.04, 0.03, 0.55), Color(0.02, 0.04, 0.03, 0.75)])
	var gt := GradientTexture2D.new(); gt.gradient = gr; gt.width = 256; gt.height = 4
	gecis.texture = gt; gecis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; gecis.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(gecis)
	# dokun-başla bloğu (alt orta, .sgk-ipucu)
	kutu = VBoxContainer.new(); kutu.alignment = BoxContainer.ALIGNMENT_END; kutu.anchor_left = 0.2; kutu.anchor_right = 0.8; kutu.anchor_top = 0.5; kutu.anchor_bottom = 1.0; kutu.offset_bottom = -36
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE; kutu.add_theme_constant_override("separation", 4); add_child(kutu)
	harf = Yuvarlak.new(73); kutu.add_child(harf)
	ipucu = _etiket("Başlamak için dokun", 21, METIN); ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kutu.add_child(ipucu)
	isim_l = _etiket("", 17, Color(METIN, 0.8)); isim_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kutu.add_child(isim_l)
	var srm := _etiket("Yüklü sürüm: " + String(ProjectSettings.get_setting("application/config/version", "—")), 14, Color(METIN, 0.55)); srm.anchor_top = 1; srm.anchor_bottom = 1; srm.offset_left = 20; srm.offset_top = -34; srm.offset_bottom = -14; add_child(srm)
	_panel_kur()
	# menü düğmesi (sağ alt, .sgk-menu)
	menu_btn = Button.new(); menu_btn.focus_mode = Control.FOCUS_NONE; menu_btn.anchor_left = 1; menu_btn.anchor_right = 1; menu_btn.anchor_top = 1; menu_btn.anchor_bottom = 1
	menu_btn.offset_left = -106; menu_btn.offset_right = -25; menu_btn.offset_top = -101; menu_btn.offset_bottom = -20
	var ms := T.kutu(Color(0.04, 0.055, 0.12, 0.45), 41, Color(1, 1, 1, 0.92), 0, 0); ms.set_border_width_all(3); T.dugme_zemin(menu_btn, ms, METIN, 20)
	menu_btn.draw.connect(func():
		var c := menu_btn.size / 2.0
		for i in 3: var y := c.y + (i - 1) * 10.0; menu_btn.draw_circle(Vector2(c.x - 16, y), 2.4, Color.WHITE, true, -1.0, true); menu_btn.draw_line(Vector2(c.x - 9, y), Vector2(c.x + 17, y), Color.WHITE, 3.2, true))
	menu_btn.pressed.connect(func(): _menu_kapat() if panel.visible else _menu_ac())
	add_child(menu_btn)
	veri.giris_ara.connect(func(m): _yaz(m))
	_ipucu_tazele(); _hatirlanan_foto()
	_gorsel_yukle()
	# ekran görüntüsü testleri
	if OS.get_cmdline_user_args().has("--giris-panel"): _menu_ac()

func _etiket(m: String, b: int, r: Color) -> Label:
	var l := Label.new(); l.text = m; l.add_theme_font_size_override("font_size", b); l.add_theme_color_override("font_color", r)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55)); l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _dugme_stil(b: Button, zemin: Color, kenar: Color, yazi := METIN):
	for d in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new(); s.bg_color = zemin.lightened(0.08 if d == "pressed" else 0.0)
		s.border_color = kenar; s.set_border_width_all(2 if d != "focus" else 3); s.set_corner_radius_all(12)
		s.content_margin_left = 14; s.content_margin_right = 14; s.content_margin_top = 8; s.content_margin_bottom = 8
		b.add_theme_stylebox_override(d, s)
	b.add_theme_color_override("font_color", yazi); b.add_theme_color_override("font_pressed_color", yazi); b.add_theme_color_override("font_hover_color", yazi)
	b.add_theme_font_size_override("font_size", 18)

func _kart(min_gen: float) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new(); s.bg_color = Color(YUZEY, 0.97); s.border_color = Color(VURGU, 0.5); s.set_border_width_all(1); s.set_corner_radius_all(16)
	s.content_margin_left = 22; s.content_margin_right = 22; s.content_margin_top = 18; s.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(min_gen, 0)
	# ortalamak için tam ekran CenterContainer (dokunuşları geçirir)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc); cc.add_child(p)
	return p

func _alan(ph: String, ik: int, gizli := false) -> LineEdit:   # .gs-alan: simge + kutu (+ göz)
	var k := PanelContainer.new(); var ks := T.kutu(Color(1, 1, 1, 0.055), 15, Color(1, 1, 1, 0.14), 15, 0); k.add_theme_stylebox_override("panel", ks)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); k.add_child(h)
	if ik > 0:
		var i := Label.new(); i.text = String.chr(ik); i.add_theme_font_override("font", T.IKON); i.add_theme_font_size_override("font_size", 19); i.add_theme_color_override("font_color", Color(METIN, 0.55)); h.add_child(i)
	var e := LineEdit.new(); e.placeholder_text = ph; e.secret = gizli; e.custom_minimum_size = Vector2(0, 50); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", 20); e.add_theme_color_override("font_color", METIN); e.add_theme_color_override("font_placeholder_color", Color(METIN, 0.35))
	for d in ["normal", "focus", "read_only"]: e.add_theme_stylebox_override(d, StyleBoxEmpty.new())
	e.focus_entered.connect(func(): ks.border_color = Color(0.39, 0.75, 0.47, 0.6)); e.focus_exited.connect(func(): ks.border_color = Color(1, 1, 1, 0.14))
	h.add_child(e)
	if gizli:   # yanlış yazılan şifreyi görmeden düzeltmek en sık giriş hatasıydı
		var g := Button.new(); g.text = String.chr(IK_GOZ); g.add_theme_font_override("font", T.IKON); g.add_theme_font_size_override("font_size", 20); g.focus_mode = Control.FOCUS_NONE; g.custom_minimum_size = Vector2(44, 0)
		for d in ["normal", "hover", "pressed", "focus"]: g.add_theme_stylebox_override(d, StyleBoxEmpty.new())
		g.add_theme_color_override("font_color", Color(METIN, 0.6)); h.add_child(g)
		g.pressed.connect(func(): e.secret = not e.secret; g.add_theme_color_override("font_color", Color(METIN, 0.6) if e.secret else VURGU))
	e.set_meta("kutu", k); return e

const GOOGLE_SVG := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48"><path fill="#FFC107" d="M43.6 20.5H42V20H24v8h11.3C33.7 32.7 29.2 36 24 36c-6.6 0-12-5.4-12-12s5.4-12 12-12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 12.9 4 4 12.9 4 24s8.9 20 20 20 20-8.9 20-20c0-1.3-.1-2.4-.4-3.5z"/><path fill="#FF3D00" d="M6.3 14.7l6.6 4.8C14.7 15.1 19 12 24 12c3.1 0 5.8 1.2 7.9 3.1l5.7-5.7C34 6.1 29.3 4 24 4 16.3 4 9.7 8.3 6.3 14.7z"/><path fill="#4CAF50" d="M24 44c5.2 0 9.9-2 13.4-5.2l-6.2-5.2C29.2 35.1 26.7 36 24 36c-5.2 0-9.6-3.3-11.3-8l-6.5 5C9.5 39.6 16.2 44 24 44z"/><path fill="#1976D2" d="M43.6 20.5H42V20H24v8h11.3c-.8 2.2-2.2 4.2-4.1 5.6l6.2 5.2C37 39.2 44 34 44 24c0-1.3-.1-2.4-.4-3.5z"/></svg>'

func _satir_dugme(m: String, tehlike := false) -> Button:   # .sha-d
	var b := Button.new(); b.text = m; b.focus_mode = Control.FOCUS_NONE
	T.dugme_zemin(b, T.kutu(Color(1, 1, 1, 0.07), 15, Color(1, 0.47, 0.47, 0.3) if tehlike else Color(1, 1, 1, 0.18), 14, 12), Color("#ff9f9f") if tehlike else METIN, 18, T.Y6); return b

func _panel_kur():   # kökteki yatay kart: sağ kenarda, dikey ortalı, yarı saydam (330 css px × 1,4)
	perde = ColorRect.new(); perde.color = Color(0, 0, 0, 0.38); perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); perde.visible = false; add_child(perde)
	perde.gui_input.connect(func(e): if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed: _menu_kapat())
	panel = PanelContainer.new(); panel.visible = false; panel.add_theme_stylebox_override("panel", T.kutu(Color(0.027, 0.05, 0.04, 0.88), 25, Color(1, 1, 1, 0.14), 22, 16, 0.5)); panel.custom_minimum_size = Vector2(462, 0); add_child(panel)
	_kay = ScrollContainer.new(); _kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; panel.add_child(_kay)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _kay.add_child(v); _ic = v
	v.minimum_size_changed.connect(_yerlestir); get_viewport().size_changed.connect(_yerlestir)
	var bas := HBoxContainer.new(); v.add_child(bas); var bl := T.yazi("HESAP VE GİRİŞ", 16, Color(METIN, 0.75), T.Y7); bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bas.add_child(bl)
	var kx := Button.new(); kx.text = "✕"; T.dugme_zemin(kx, StyleBoxEmpty.new(), Color(METIN, 0.75), 24); kx.custom_minimum_size = Vector2(44, 34); kx.pressed.connect(_menu_kapat); bas.add_child(kx)
	var mk := HBoxContainer.new(); mk.add_theme_constant_override("separation", 14); v.add_child(mk)
	_marka_av = Yuvarlak.new(53); _marka_av.doku = LOGO; mk.add_child(_marka_av)
	_marka_ad = T.yazi("SAHA", 25, METIN, T.Y8); _marka_ad.size_flags_vertical = Control.SIZE_SHRINK_CENTER; _marka_ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _marka_ad.clip_text = true; mk.add_child(_marka_ad)
	ad_g = _alan("Puan Tablosu ismin", IK_KISI); ad_g.max_length = 30; v.add_child(ad_g.get_meta("kutu")); ad_g.text_changed.connect(func(_t): _onizle_t = 0.5)
	sifre_g = _alan("Şifren (yoksa boş bırak)", IK_KILIT, true); v.add_child(sifre_g.get_meta("kutu"))
	ad_g.text_submitted.connect(func(_t): sifre_g.grab_focus()); sifre_g.text_submitted.connect(func(_t): _giris_yap())
	_hatirla = CheckBox.new(); _hatirla.text = " Beni hatırla"; _hatirla.button_pressed = veri.hatirla_oku(); _hatirla.focus_mode = Control.FOCUS_NONE; _hatirla.add_theme_font_size_override("font_size", 18); _hatirla.add_theme_color_override("font_color", Color(METIN, 0.85))
	for d in ["normal", "hover", "pressed", "hover_pressed", "focus"]: _hatirla.add_theme_stylebox_override(d, StyleBoxEmpty.new())
	v.add_child(_hatirla); _hatirla.toggled.connect(func(a): veri.hatirla_yaz(a))
	_gir = Button.new(); _gir.text = "Giriş yap"; T.dugme_zemin(_gir, T.grad(15, 14, 13), T.ACTX, 20, T.Y8); _gir.pressed.connect(_giris_yap); v.add_child(_gir)
	_google = Button.new(); _google.custom_minimum_size = Vector2(0, 48); T.dugme_zemin(_google, T.kutu(Color(1, 1, 1, 0.94), 15, Color(0, 0, 0, 0), 14, 11), Color("#1f1f1f"), 19, T.Y6)
	var gc := CenterContainer.new(); gc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); gc.mouse_filter = Control.MOUSE_FILTER_IGNORE; _google.add_child(gc); var gh := HBoxContainer.new(); gh.mouse_filter = Control.MOUSE_FILTER_IGNORE; gh.add_theme_constant_override("separation", 12); gc.add_child(gh)
	var im := Image.new(); im.load_svg_from_string(GOOGLE_SVG, 1.0); var gi := TextureRect.new(); gi.texture = ImageTexture.create_from_image(im); gi.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; gi.custom_minimum_size = Vector2(24, 24); gi.mouse_filter = Control.MOUSE_FILTER_IGNORE; gh.add_child(gi); gh.add_child(T.yazi("Google ile giriş", 19, Color("#1f1f1f"), T.Y6))
	_google.pressed.connect(_google_gir); v.add_child(_google)
	mesaj = T.yazi("", 17, METIN); mesaj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; mesaj.visible = false; v.add_child(mesaj)
	_ayar = VBoxContainer.new(); _ayar.add_theme_constant_override("separation", 8); v.add_child(_ayar)

func _yerlestir():
	if panel == null: return
	var g := size if size.y > 0.0 else get_viewport_rect().size
	var y: float = minf(_ic.get_combined_minimum_size().y, g.y - 66.0); _kay.custom_minimum_size = Vector2(418, y)
	panel.size = Vector2(462, y + 32); panel.position = Vector2(g.x - 462.0 - 129.0, (g.y - y - 32.0) / 2.0)

func _yaz(m: String, hata := false):   # girisMesaj
	mesaj.text = m; mesaj.visible = m != ""; mesaj.add_theme_color_override("font_color", Color("#ff8a80") if hata else Color("#5fd6a0"))
	if m != "" and not panel.visible: _menu_ac()

# Hesap ayarları (ortak.js SahaGirisKabuk.ayarCiz)
func _ayar_ciz():
	for c in _ayar.get_children(): c.queue_free()
	var ad: String = veri.hatirlanan_ad()
	var cz := ColorRect.new(); cz.color = Color(1, 1, 1, 0.12); cz.custom_minimum_size = Vector2(0, 1); _ayar.add_child(cz)
	if ad != "":
		var oturum: bool = _oturum_acik
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); _ayar.add_child(h)
		var av := Yuvarlak.new(48); av.harf = T.buyuk(ad.substr(0, 1)); av.doku = _avatar; h.add_child(av)
		var vv := VBoxContainer.new(); vv.add_theme_constant_override("separation", 1); vv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(vv); vv.add_child(T.yazi(ad, 20, METIN, T.Y7))
		var nt := T.yazi("Bu cihazda kayıtlı · ekrana dokunman yeterli" if oturum else "Bu cihazda bir kez şifre ya da Google ile gir", 15, Color(METIN, 0.7)); nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; vv.add_child(nt)
		if oturum:
			if veri.google_bagli: _ayar.add_child(T.yazi("✓ Google hesabı bağlı", 18, Color("#7be0a6"), T.Y7))
			else:
				var gb := _satir_dugme("Google hesabını bağla"); _ayar.add_child(gb); gb.pressed.connect(func(): _google_bagla(gb))
			if String(veri.profil_kaydi.get("authEposta", "")) != "":
				var sb := _satir_dugme("Şifreyi değiştir"); _ayar.add_child(sb)
				var kut := VBoxContainer.new(); kut.visible = false; kut.add_theme_constant_override("separation", 8); _ayar.add_child(kut)
				var es := _alan("Mevcut şifre", 0, true); var ye := _alan("Yeni şifre (en az 4 karakter)", 0, true); kut.add_child(es.get_meta("kutu")); kut.add_child(ye.get_meta("kutu"))
				var kd := _satir_dugme("Kaydet"); kut.add_child(kd); sb.pressed.connect(func(): kut.visible = not kut.visible; if kut.visible: es.grab_focus())
				kd.pressed.connect(func():
					if es.text == "": _yaz("Mevcut şifreni gir.", true); return
					if ye.text.strip_edges().length() < 4: _yaz("Yeni şifre en az 4 karakter olmalı.", true); return
					kd.disabled = true; _yaz("Kaydediliyor…"); var r: Array = await veri.sifre_degistir(es.text, ye.text.strip_edges())
					if is_instance_valid(kd): kd.disabled = false; _yaz(r[1], not r[0]); if r[0]: kut.visible = false; es.text = ""; ye.text = "")
		var un := _satir_dugme("Bu cihazda hesabı unut", true); _ayar.add_child(un); un.pressed.connect(func(): veri.cikis(); _oturum_acik = false; _avatar = null; ad_g.text = ""; sifre_g.text = ""; _marka_ciz(); _ipucu_tazele(); _ayar_ciz(); _yaz("Bu cihazdaki hesap unutuldu."))
	var su := T.yazi("Sürüm " + String(ProjectSettings.get_setting("application/config/version", "?")), 15, Color(METIN, 0.55)); su.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _ayar.add_child(su)
	_yerlestir.call_deferred()

func _oturum_denetle():   # cihazdaki kayıtlı oturum hâlâ geçerli mi (ayarlar bölümü buna göre çizilir)
	if veri.hatirlanan_ad() == "" or _oturum_bakildi: return
	_oturum_bakildi = true; _denetliyor = true; var r: Dictionary = await veri.kayitli_giris(); _denetliyor = false
	if not is_inside_tree(): return
	if r.durum == "ag": _oturum_bakildi = false; return
	_oturum_acik = r.durum == "ok"; await _avatar_yukle(); _ayar_ciz()

func _hatirlanan_foto():   # açılışta hatırlanan hesabın fotoğrafı (gsIpucuTazele)
	var ad: String = veri.hatirlanan_ad(); if ad == "": return
	while veri.durum in ["bekliyor", "baglaniyor"]: await get_tree().process_frame
	if not is_inside_tree() or _avatar != null: return
	var p: Dictionary = await veri.profil_onizle(ad)
	if p.is_empty() or String(p.avatar) == "" or not is_inside_tree(): return
	var t = await veri.gorsel_indir(p.avatar)
	if t != null and is_inside_tree() and _avatar == null and veri.hatirlanan_ad() == ad: _avatar = t; _ipucu_tazele()

func _avatar_yukle():
	var u := String(veri.profil_kaydi.get("avatar", "")) if veri.profil_kaydi.get("avatar") != null else ""
	if u == "" or _avatar_u == u: return
	_avatar_u = u; var t = await veri.gorsel_indir(u)
	if t != null and is_inside_tree(): _avatar = t; _ipucu_tazele(); _marka_ciz()

# Yazılan ada ait profil fotoğrafı: kullanıcı şifresini yazmadan doğru hesaba baktığını görür
var _onizle_t := 0.0
var _onizle_no := 0
func _onizle():
	_onizle_no += 1; var no := _onizle_no; var ad := ad_g.text.strip_edges(); _marka_ciz()
	if ad.length() < 2: return
	var p: Dictionary = await veri.profil_onizle(ad)
	if no != _onizle_no or not is_inside_tree() or p.is_empty(): return
	_marka_ad.text = String(p.ad); _marka_av.harf = T.buyuk(String(p.ad).substr(0, 1)); _marka_av.doku = null
	if String(p.avatar) != "": var t = await veri.gorsel_indir(p.avatar); if no == _onizle_no and is_inside_tree() and t != null: _marka_av.doku = t
	_marka_av.queue_redraw()

func _marka_ciz(): _marka_ad.text = "SAHA"; _marka_av.harf = ""; _marka_av.doku = LOGO; _marka_av.queue_redraw()

func _google_gir():
	if _mesgul: return
	_mesgul = true; _google.disabled = true
	while _denetliyor: await get_tree().process_frame
	_yaz("Tarayıcıda Google açılıyor… seçimden sonra buraya dön.")
	var r: Dictionary = await veri.google_giris(_hatirla.button_pressed)
	_mesgul = false; if not is_inside_tree(): return
	_google.disabled = false
	match r.durum:
		"ok": _yaz(""); _menu_kapat(); await _bakim_ve_gir()
		"bagli-degil": _yaz("Google hesabın henüz bağlı değil. Bir kez ismini ve şifreni yazıp \"Giriş yap\"a bas; Google hesabın bağlanacak, sonra yalnızca Google ile girersin."); ad_g.grab_focus()
		"iptal": _yaz("")
		_: _yaz(veri.google_mesaj(r), true)

func _google_bagla(b: Button):
	b.disabled = true; _yaz("Tarayıcıda Google açılıyor…"); var r: Dictionary = await veri.google_bagla()
	if not is_inside_tree(): return
	if is_instance_valid(b): b.disabled = false
	if r.durum == "ok": _yaz("Google hesabın bağlandı."); _ayar_ciz()
	elif r.durum == "iptal": _yaz("")
	else: _yaz(veri.google_mesaj(r), true)

func _ipucu_tazele():
	var ad: String = veri.hatirlanan_ad()
	isim_l.text = ad; isim_l.visible = ad != ""
	harf.harf = T.buyuk(ad.substr(0, 1)); harf.doku = _avatar; harf.visible = ad != ""; harf.queue_redraw()
	ipucu.text = "Başlamak için dokun"

func _gorsel_yukle():
	var o: Texture2D = veri.gorsel_onbellek("girisArkaplan")
	if o != null: arka.texture = o; T.ark_sigdir(arka)
	var t = await veri.gorsel_guncelle("girisArkaplan")
	if t is Texture2D: arka.texture = t; T.ark_sigdir(arka)
	elif t is String: arka.texture = load("res://assets/arayuz/giris.jpg"); T.ark_sigdir(arka)

func _process(dt):
	_t += dt
	kutu.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * cos(_t * TAU / 2.4))
	if _onizle_t > 0.0: _onizle_t -= dt; if _onizle_t <= 0.0: _onizle()

func _gui_input(e):
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		if not panel.visible: _dokun()

func _menu_ac():
	panel.visible = true; perde.visible = true; kutu.visible = false; ad_g.text = veri.hatirlanan_ad(); sifre_g.text = ""; _onizle(); _ayar_ciz(); _oturum_denetle()
func _menu_kapat():
	panel.visible = false; perde.visible = false; kutu.visible = true; ad_g.release_focus(); sifre_g.release_focus(); mesaj.visible = false; _ipucu_tazele()
	if _mesgul and _google.disabled: veri.google_vazgec()

func _dokun():
	if _mesgul: return
	_mesgul = true
	while _denetliyor: await get_tree().process_frame
	_mesgul = false
	if veri.hatirlanan_ad() == "": _menu_ac(); return   # kayıtlı hesap yok: menü açılır (saha.html gsDokun)
	_mesgul = true; ipucu.text = "Giriş yapılıyor…"
	var r: Dictionary = await veri.kayitli_giris()
	_mesgul = false; _ipucu_tazele()
	match r.durum:
		"ok": _oturum_acik = true; _avatar_yukle(); await _bakim_ve_gir()
		"ag": _yaz("Bağlantı sorunu - tekrar dokun.", true)
		"yok": _yaz("Bu isimde bir Puan Tablosu hesabı bulunamadı.", true)
		"yenile": _yaz("Önce Puan Tablosu'nda yeni şifreni belirle.", true)
		_: _oturum_bakildi = true; _yaz("Bu cihazda bir kez şifreni ya da Google hesabını gir; sonra dokunman yeterli."); sifre_g.grab_focus()

func _giris_yap():
	if _mesgul: return
	_mesgul = true; _gir.disabled = true; _yaz("Giriş yapılıyor...")
	while _denetliyor: await get_tree().process_frame
	var r: Dictionary = await veri.giris(ad_g.text, sifre_g.text, _hatirla.button_pressed)
	_mesgul = false; if not is_inside_tree(): return
	_gir.disabled = false
	if r.durum == "ok": _oturum_acik = true; _yaz(""); _menu_kapat(); await _bakim_ve_gir()
	else: _yaz(r.mesaj, true)

func _bakim_ve_gir():
	ipucu.text = "Bakım durumu denetleniyor…"
	if bakim_ek != null and not await bakim_ek.giris_denetle():   # bakım ekranından "Giriş ekranına dön"
		if is_inside_tree(): _oturum_acik = false; _oturum_bakildi = false; _ipucu_tazele()
		return
	if is_inside_tree(): emit_signal("girildi")
