# Giriş ekranı (adım 5) — saha.html ile aynı akış:
# tam ekran giriş görseli · "Başlamak için dokun" · ana ekranda giriş düğmesi yok · isim/şifre ve hesap işlemleri
# sağ alttaki ☰ menüsünde · isim/şifre cihazda bir kez girilir, sonra dokunmak yeterli ·
# giriş doğrulanınca bakım varsa ve kişi izinli değilse bakım ekranı ("Tekrar dene", "← Giriş ekranına dön").
extends Control

signal girildi

const VURGU := Color("#9be15d")
const ZEMIN := Color("#0a1016")
const YUZEY := Color("#111a23")
const YUZEY2 := Color("#17222d")
const METIN := Color("#f2f6f4")

var veri
var arka: TextureRect
var ipucu: Label
var isim_l: Label
var harf: Label
var menu_btn: Button
var panel: PanelContainer
var ad_g: LineEdit
var sifre_g: LineEdit
var mesaj: Label
var cikis_btn: Button
var bakim: PanelContainer
var bakim_ad: Label
var _mesgul := false
var _t := 0.0

func kur(v):
	veri = v
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var zemin := ColorRect.new(); zemin.color = ZEMIN; zemin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(zemin)
	arka = TextureRect.new(); arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arka.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; arka.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arka.texture = load("res://assets/arayuz/giris.jpg"); arka.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(arka)
	# sağa doğru koyulaşan geçiş (saha.html #girisArkaplan::after)
	var gecis := TextureRect.new(); gecis.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); gecis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0])
	gr.colors = PackedColorArray([Color(0.02, 0.04, 0.03, 0.0), Color(0.02, 0.04, 0.03, 0.08), Color(0.02, 0.04, 0.03, 0.55), Color(0.02, 0.04, 0.03, 0.75)])
	var gt := GradientTexture2D.new(); gt.gradient = gr; gt.width = 256; gt.height = 4
	gecis.texture = gt; gecis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; gecis.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(gecis)
	# dokun-başla bloğu (sağ orta)
	var kutu := VBoxContainer.new(); kutu.alignment = BoxContainer.ALIGNMENT_CENTER
	kutu.anchor_left = 0.1; kutu.anchor_right = 0.48; kutu.anchor_top = 0.72; kutu.anchor_bottom = 0.97
	kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kutu)
	kutu.add_theme_constant_override("separation", 4)
	var av := PanelContainer.new(); av.custom_minimum_size = Vector2(52, 52); av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var avs := StyleBoxFlat.new(); avs.bg_color = Color(VURGU, 0.18); avs.border_color = VURGU; avs.set_border_width_all(2); avs.set_corner_radius_all(26)
	av.add_theme_stylebox_override("panel", avs); av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	harf = Label.new(); harf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; harf.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	harf.add_theme_font_size_override("font_size", 28); harf.add_theme_color_override("font_color", VURGU)
	av.add_child(harf); kutu.add_child(av)
	isim_l = _etiket("", 22, METIN); isim_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kutu.add_child(isim_l)
	ipucu = _etiket("Başlamak için dokun", 20, METIN); ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kutu.add_child(ipucu)
	# ☰ menüsü (sağ alt)
	menu_btn = Button.new(); menu_btn.text = "☰"; menu_btn.add_theme_font_size_override("font_size", 26)
	menu_btn.anchor_left = 1; menu_btn.anchor_right = 1; menu_btn.anchor_top = 1; menu_btn.anchor_bottom = 1
	menu_btn.offset_left = -78; menu_btn.offset_right = -18; menu_btn.offset_top = -74; menu_btn.offset_bottom = -18
	_dugme_stil(menu_btn, YUZEY, VURGU); menu_btn.pressed.connect(_menu_ac)
	add_child(menu_btn)
	_panel_kur()
	_bakim_kur()
	_ipucu_tazele()
	_gorsel_yukle()
	# ekran görüntüsü testleri
	if OS.get_cmdline_user_args().has("--giris-panel"): _menu_ac(); ad_g.text = "Azat Aslan"; sifre_g.text = "1234"
	if OS.get_cmdline_user_args().has("--bakim-goster"): bakim_ad.text = "Giriş: Azat Aslan"; bakim.visible = true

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

func _alan(ph: String, gizli := false) -> LineEdit:
	var e := LineEdit.new(); e.placeholder_text = ph; e.secret = gizli; e.custom_minimum_size = Vector2(0, 46)
	e.add_theme_font_size_override("font_size", 18)
	var s := StyleBoxFlat.new(); s.bg_color = YUZEY2; s.border_color = Color(1, 1, 1, 0.15); s.set_border_width_all(1); s.set_corner_radius_all(10)
	s.content_margin_left = 12; s.content_margin_right = 12
	e.add_theme_stylebox_override("normal", s)
	var f := s.duplicate(); f.border_color = VURGU; e.add_theme_stylebox_override("focus", f)
	return e

func _panel_kur():
	panel = _kart(380); panel.visible = false
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); panel.add_child(v)
	var bas := _etiket("Hesap", 22, VURGU); v.add_child(bas)
	v.add_child(_etiket("Puan Tablosu / SAHA hesabınla gir. İsim ve şifre bu cihazda bir kez sorulur.", 14, Color(METIN, 0.75)))
	(v.get_child(1) as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ad_g = _alan("İsim"); v.add_child(ad_g)
	sifre_g = _alan("Şifre", true); v.add_child(sifre_g)
	sifre_g.text_submitted.connect(func(_t): _giris_yap())
	var gir := Button.new(); gir.text = "Giriş yap"; _dugme_stil(gir, Color(VURGU, 0.9), VURGU, Color("#06140b")); gir.pressed.connect(_giris_yap); v.add_child(gir)
	mesaj = _etiket("", 15, METIN); mesaj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(mesaj)
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10); v.add_child(alt)
	cikis_btn = Button.new(); cikis_btn.text = "Çıkış yap"; _dugme_stil(cikis_btn, YUZEY2, Color(1, 1, 1, 0.25)); cikis_btn.pressed.connect(_cikis); alt.add_child(cikis_btn)
	var kapat := Button.new(); kapat.text = "Kapat"; _dugme_stil(kapat, YUZEY2, Color(1, 1, 1, 0.25)); kapat.pressed.connect(func(): panel.visible = false); alt.add_child(kapat)

func _bakim_kur():
	bakim = _kart(420); bakim.visible = false
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); bakim.add_child(v)
	v.add_child(_etiket("Bakım Çalışması", 24, VURGU))
	var a := _etiket("SAHA şu an bakımda. Çalışma bitince tekrar girebilirsin.", 16, METIN); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(a)
	bakim_ad = _etiket("", 15, Color(METIN, 0.7)); v.add_child(bakim_ad)
	var tekrar := Button.new(); tekrar.text = "Tekrar dene"; _dugme_stil(tekrar, Color(VURGU, 0.9), VURGU, Color("#06140b")); tekrar.pressed.connect(_dokun); v.add_child(tekrar)
	var don := Button.new(); don.text = "← Giriş ekranına dön"; _dugme_stil(don, YUZEY2, Color(1, 1, 1, 0.25)); don.pressed.connect(func(): bakim.visible = false; _ipucu_tazele()); v.add_child(don)

func _ipucu_tazele():
	var ad: String = veri.hatirlanan_ad()
	isim_l.text = ad
	harf.text = ad.substr(0, 1).to_upper() if ad != "" else ""
	harf.get_parent().visible = ad != ""
	ipucu.text = "Başlamak için dokun"
	cikis_btn.visible = ad != ""

func _gorsel_yukle():
	var o: Texture2D = veri.gorsel_onbellek("girisArkaplan")
	if o != null: arka.texture = o
	var t = await veri.gorsel_guncelle("girisArkaplan")
	if t is Texture2D: arka.texture = t
	elif t is String: arka.texture = load("res://assets/arayuz/giris.jpg")

func _process(dt):
	_t += dt
	ipucu.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * sin(_t * 3.0))

func _gui_input(e):
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		if not panel.visible and not bakim.visible: _dokun()

func _menu_ac():
	panel.visible = not panel.visible
	mesaj.text = ""
	if panel.visible: ad_g.text = veri.hatirlanan_ad(); sifre_g.text = ""

func _dokun():
	if _mesgul: return
	if veri.hatirlanan_ad() == "": _menu_ac(); return   # kayıtlı hesap yok: menü açılır (saha.html gsDokun)
	_mesgul = true; ipucu.text = "Giriş yapılıyor…"
	var ok: bool = await veri.kayitli_giris()
	_mesgul = false
	if not ok:
		ipucu.text = "Bağlantı sorunu, tekrar dokun"
		if veri.durum != "baglaniyor": _menu_ac(); mesaj.text = "Oturum süresi dolmuş olabilir; şifreni bir kez daha gir."
		return
	await _bakim_ve_gir()

func _giris_yap():
	if _mesgul: return
	_mesgul = true; mesaj.text = "Giriş yapılıyor…"
	var r: Dictionary = await veri.giris(ad_g.text, sifre_g.text)
	_mesgul = false
	match r.durum:
		"ok": panel.visible = false; _ipucu_tazele(); await _bakim_ve_gir()
		"hatali": mesaj.text = "İsim ya da şifre hatalı."
		"yok": mesaj.text = "Bu isimle bir hesap yok. Önce Puan Tablosu'ndan kayıt ol."
		"tasinmamis": mesaj.text = "Bu hesap henüz yeni giriş sistemine taşınmamış. SAHA'ya (web) bir kez gir, sonra burada dene."
		_: mesaj.text = "Bağlantı sorunu, tekrar dene."

func _bakim_ve_gir():
	ipucu.text = "Bakım durumu denetleniyor…"
	var b: Dictionary = await veri.bakim_durumu()
	if b.bakim and not b.izinli:
		bakim_ad.text = "Giriş: " + String(veri.ad)
		bakim.visible = true; _ipucu_tazele()
		return
	emit_signal("girildi")

func _cikis():
	veri.cikis(); _ipucu_tazele(); mesaj.text = "Çıkış yapıldı."
