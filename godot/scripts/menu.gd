# Ana menü (adım 6, görünüm 13b) — saha.html kabuğu (#shellUst): solda logo + profil, ortada simgeli sekmeler, sağda SL ve çıkış; altında maç hazır şeridi.
# Lig ve Arkadaş maçı şimdilik GİZLİ (saha.html SAHA_GIZLI_SAYFA ile aynı), kodda duruyor; gizliyken açılış sekmesi Takım.
extends Control
const KadroEsitleM = preload("res://scripts/kadro_esitle.gd")
const Nitelik = preload("res://scripts/nitelik.gd")

signal mac_baslat(tur: String)     # "serbest" | "rastgele"
signal cikis_istendi
signal kapat_istendi   # üst çubuktaki güç düğmesi: uygulama gerçekten kapanır (hesaptan çıkış Ayarlar > Hesap'ta)

const GIZLI := {"lig": true, "arkadas": true}
const T := preload("res://scripts/tema.gd")
const VURGU := Color("#9be15d")
const VURGU2 := Color("#2fbf71")
const ZEMIN := Color("#0a1016")
const YUZEY := Color("#111a23")
const YUZEY2 := Color("#17222d")
const YUZEY3 := Color("#1f2d3a")
const METIN := Color("#f2f6f4")
const SOLUK := Color(0.886, 0.925, 0.91, 0.66)

var veri
var ayarlar
var sekme := "takim"
var takim_ad: Label
var alt_bilgi: Label
var para: Label
var icerik: MarginContainer
var sekme_dugme := {}

var _profil_k: HBoxContainer
var _serit: PanelContainer
var ek   # menu_ek.gd (kökteki ek pencereler)
var _durum_k: VBoxContainer
var _baslik: Label          # sayfa adı (sol üst)
var _bas_orta: HBoxContainer # sayfanın alt sekmeleri başlık satırında durur, kaydırınca kaybolmaz
const BASLIK := {"takim": "Takım", "antrenman": "Antrenman", "rastgele": "Maç kur", "ayarlar": "Ayarlar", "talimat": "Oyuncu talimatları", "geribildirim": "Geri bildirim", "kol": "Konsol kolu", "arkadas": "Arkadaş maçı", "lig": "Lig"}
# Telefonun sol kenarındaki kamera deliği menünün üstüne gelmesin (tuval birimi)
func _centik() -> float:
	if not OS.has_feature("mobile"): return 0.0
	var g := DisplayServer.get_display_safe_area(); var p := DisplayServer.screen_get_size(); return clampf(g.position.x * 1280.0 / maxf(1.0, p.x), 0.0, 60.0)
func kur(v, a):
	veri = v; ayarlar = a; ek = preload("res://scripts/menu_ek.gd").new(self)
	theme = T.yazi_temasi()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var perde := ColorRect.new(); perde.color = ZEMIN; perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(perde)
	# yöneticinin uygulama içi arka planı (saha.html #oyunArkaplan + koyu geçiş)
	_ark = TextureRect.new(); _ark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _ark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; _ark.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ark.visible = false; add_child(_ark)
	var ag := Gradient.new(); ag.offsets = PackedFloat32Array([0.0, 0.38, 1.0]); ag.colors = PackedColorArray([Color(ZEMIN, 0.80), Color(ZEMIN, 0.84), Color(ZEMIN, 0.94)]); var agt := GradientTexture2D.new(); agt.gradient = ag; agt.fill_to = Vector2(0, 1); agt.width = 8; agt.height = 128
	var agr := TextureRect.new(); agr.texture = agt; agr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; agr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); agr.mouse_filter = Control.MOUSE_FILTER_IGNORE; _ark.add_child(agr); _ark_perde = agr
	var isik := TextureRect.new(); var gt := GradientTexture2D.new(); var g := Gradient.new()   # üstte hafif yeşil stadyum ışığı
	g.colors = PackedColorArray([Color(VURGU2, 0.16), Color(VURGU2, 0.0)]); gt.gradient = g; gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.0); gt.fill_to = Vector2(0.5, 1.0); gt.width = 256; gt.height = 128
	isik.texture = gt; isik.stretch_mode = TextureRect.STRETCH_SCALE; isik.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; isik.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); isik.offset_bottom = 330; isik.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(isik)
	# v1.1.0 KABUK: solda sabit menü (simge + ad, yeri hiç değişmez), sağda başlık satırı ve sayfa
	var dis := HBoxContainer.new(); dis.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); dis.add_theme_constant_override("separation", 0); add_child(dis)
	var ray := PanelContainer.new(); var us := T.kutu(Color("#0d151e"), 0, Color(0, 0, 0, 0), 0, 0); us.border_color = T.BR; us.border_width_right = 1; us.content_margin_left = 8 + _centik(); us.content_margin_right = 8; us.content_margin_top = 12; us.content_margin_bottom = 10; ray.add_theme_stylebox_override("panel", us)
	ray.custom_minimum_size = Vector2(112 + _centik(), 0); dis.add_child(ray)
	var ah := VBoxContainer.new(); ah.add_theme_constant_override("separation", 6); ray.add_child(ah)
	var logo := TextureRect.new(); logo.texture = preload("res://assets/yazi/saha-logo.png"); logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(52, 52)
	var lk := PanelContainer.new(); lk.clip_children = CanvasItem.CLIP_CHILDREN_ONLY; lk.add_theme_stylebox_override("panel", T.kutu(Color.WHITE, 13, Color(0, 0, 0, 0), 0, 0)); lk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; lk.add_child(logo); ah.add_child(lk)
	_gorsel_uygula(logo)
	takim_ad = T.yazi("SAHA", 21, METIN, T.B8); takim_ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ah.add_child(takim_ad)
	for x in [["lig", "Lig"], ["arkadas", "Arkadaş"], ["takim", "Takım"], ["mac", "Maç"], ["antrenman", "Antrenman"], ["ayarlar", "Ayarlar"]]:
		var b := Button.new(); b.flat = true; b.custom_minimum_size = Vector2(0, 76); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.tooltip_text = x[1]
		b.visible = not GIZLI.get(x[0], false) or OS.get_cmdline_user_args().has("--gizli-ac")
		b.pressed.connect(func(): get_tree().call_group("ses", "tus"); _ac("rastgele" if x[0] == "mac" else x[0]))
		ah.add_child(b); sekme_dugme[x[0]] = b; b.set_meta("ad", x[1])
	var esn := Control.new(); esn.size_flags_vertical = Control.SIZE_EXPAND_FILL; esn.mouse_filter = Control.MOUSE_FILTER_IGNORE; ah.add_child(esn)
	var ck := Button.new(); ck.custom_minimum_size = Vector2(0, 52); ck.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ck.tooltip_text = "Çıkış"; T.dugme_zemin(ck, T.kutu(Color(1, 1, 1, 0.0), 12, Color(0, 0, 0, 0), 8, 8), METIN, 16)
	var ci := T.ikon_svg("cikis", 24, Color(METIN, 0.6)); ci.set_anchors_and_offsets_preset(Control.PRESET_CENTER); ci.offset_left = -12; ci.offset_right = 12; ci.offset_top = -12; ci.offset_bottom = 12; ck.add_child(ci)
	ck.pressed.connect(func(): if await _onay("Çıkış", [], "SAHA kapatılsın mı?", "Kapat", true): emit_signal("kapat_istendi")); ah.add_child(ck)
	var ana := VBoxContainer.new(); ana.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ana.add_theme_constant_override("separation", 0); dis.add_child(ana)
	var ust := MarginContainer.new(); ust.custom_minimum_size = Vector2(0, 76); for k in [["left", 24], ["right", 24], ["top", 12], ["bottom", 8]]: ust.add_theme_constant_override("margin_" + k[0], k[1])
	ana.add_child(ust)
	var ub := HBoxContainer.new(); ub.add_theme_constant_override("separation", 22); ust.add_child(ub)
	_baslik = T.yazi("", 38, METIN, T.B7); _baslik.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ub.add_child(_baslik)
	_bas_orta = HBoxContainer.new(); _bas_orta.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _bas_orta.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ub.add_child(_bas_orta)
	_profil_k = HBoxContainer.new(); _profil_k.add_theme_constant_override("separation", 9); ub.add_child(_profil_k)
	alt_bilgi = T.yazi("", 17, Color(METIN, 0.85), T.Y6)
	var pk := PanelContainer.new(); pk.add_theme_stylebox_override("panel", T.kutu(Color(T.PARA, 0.1), 12, Color(T.PARA, 0.3), 16, 9)); pk.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ub.add_child(pk)
	para = T.yazi("— SL", 20, T.PARA, T.B7); pk.add_child(para); pk.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; para.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pk.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: get_tree().call_group("ses", "tus"); ek.para_ac())
	# maç hazır şeridi (saha.html macHazirKontrol)
	_durum_k = VBoxContainer.new(); _durum_k.add_theme_constant_override("separation", 0); ana.add_child(_durum_k)
	_serit = PanelContainer.new(); _serit.visible = false; ana.add_child(_serit)
	# içerik
	icerik = MarginContainer.new(); icerik.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in [["left", 24], ["right", 24], ["top", 0], ["bottom", 0]]: icerik.add_theme_constant_override("margin_" + k[0], k[1])
	ana.add_child(icerik)
	tazele()
	_ac(_ana_sekme())

# "X maçın oynanmaya hazır · N. Hafta" şeridi; kapatılınca o maç için bir daha çıkmaz
func _serit_tazele():
	if _serit == null: return
	for c in _serit.get_children(): c.queue_free()
	_serit.visible = false
	var ben := String(veri.kayit.get("takimId", ""))
	if ben == "" or String(veri.kayit.get("durum", "")) != "onayli": return   # onay bekleyen hesaba maç şeridi çıkmaz
	var gor = ayarlar.al("hazirGor", {}); if not (gor is Dictionary): gor = {}
	var aday := []
	for id in veri.fikstur:
		var m = veri.fikstur[id]
		if not (m is Dictionary) or m.get("played", false) or (String(m.get("homeId", "")) != ben and String(m.get("awayId", "")) != ben): continue
		var canli_: bool = m.get("isLive", false)
		if not canli_ and not m.get("sahaOnayli", false): continue
		var an := "%s:%s" % [id, "canli" if canli_ else "hazir"]
		if not gor.has(an): aday.append([0 if canli_ else 1, int(m.get("week", 0)), id, an, canli_])
	if aday.is_empty(): return
	aday.sort()
	var x: Array = aday[0]; var mm: Dictionary = veri.fikstur[x[2]]; var kr: bool = x[4]
	var r := Color(0.847, 0.267, 0.227) if kr else Color(0.184, 0.682, 0.478)
	var z := T.grad(0, 21, 13, Color(ZEMIN).lerp(r, 0.45 if kr else 0.38), Color(ZEMIN).lerp(r, 0.13), 0.0); _serit.add_theme_stylebox_override("panel", z)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); _serit.add_child(h)
	h.add_child(T.ikon("canli" if kr else "top", 24, METIN))
	var rakip: String = veri.takim_adi(String(mm.awayId if String(mm.homeId) == ben else mm.homeId))
	h.add_child(T.yazi(rakip, 17, METIN, T.Y7))
	var y := T.yazi("maçın " + ("canlıya alındı" if kr else "oynanmaya hazır") + ((" · %d. Hafta" % int(mm.week)) if mm.get("week") else ""), 17, METIN, T.Y5); y.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(y)
	var kapat := func():
		var g2 = ayarlar.al("hazirGor", {}); g2 = g2.duplicate() if g2 is Dictionary else {}; g2[x[3]] = 1; ayarlar.yaz("hazirGor", g2); _serit_tazele()
	var o := Button.new(); o.text = "Oyna"; T.dugme_zemin(o, T.kutu(Color.WHITE, 12, Color(0, 0, 0, 0), 20, 10), Color("#0a1a10"), 17, T.Y9)
	o.pressed.connect(func():
		var g3 = ayarlar.al("hazirGor", {}); g3 = g3.duplicate() if g3 is Dictionary else {}; g3[x[3]] = 1; ayarlar.yaz("hazirGor", g3)
		o.disabled = true
		if _main:
			var hata: String = await _main.lig_lobi_gir(x[2])
			if hata != "": _bildir(hata); o.disabled = false
			else: _bildir("Rakip bekleniyor… Rakip maça girince maç başlar.")); h.add_child(o)
	var kx := Button.new(); kx.text = "✕"; T.dugme_zemin(kx, StyleBoxEmpty.new(), Color(METIN, 0.7), 19); kx.custom_minimum_size = Vector2(44, 0); kx.pressed.connect(kapat); h.add_child(kx)
	_serit.visible = true

func _bildir(m: String):
	if _main and _main.has_method("_bildir"): _main._bildir(m)

func _ana_sekme() -> String:
	return "takim" if GIZLI.get("lig", false) else "lig"

# Kart sürüklenirken parmak ekranın üst / alt kenarına gelince sayfa kayar (yedekten kaleciye, sahadan kadro dışına taşınabilsin)
# Sürükleme boyunca sayfa sabittir: kaydırma alanı da parmağı izlediği için hedef kart altından kayıyor, oyuncu başka yere düşüyordu.
var _parmak_y := 0.0
var _kilit := -1.0
func _sayfa_kay() -> ScrollContainer:
	for c in icerik.get_children(): if c is ScrollContainer and not c.is_queued_for_deletion(): return c
	return null
func _input(e): if e is InputEventMouse or e is InputEventScreenDrag or e is InputEventScreenTouch: _parmak_y = e.position.y
var _kenar_sn := 0.0
var _kenar_izin := false   # kart zaten kenardaysa sayfa kendiliğinden kaymaz; parmak önce içeri girmeli
func kart_basildi(): var c := _sayfa_kay(); _kilit = c.scroll_vertical if c else 0.0; _kenar_izin = false; _kenar_sn = 0.0
func _process(dt):
	_sayaclar(dt)
	if _tz_bekle: _tz_iz = 0; if tazele_sessiz(): _tz_bekle = false
	if not is_visible_in_tree() or not get_viewport().gui_is_dragging():
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): _kilit = -1.0
		return
	var b := get_viewport_rect().size.y; var h := 0.0; var c := _sayfa_kay(); if c == null: return
	if _kilit < 0.0: _kilit = c.scroll_vertical
	if _parmak_y < 100.0: h = -clampf((100.0 - _parmak_y) / 40.0, 0.2, 1.0)
	elif _parmak_y > b - 50.0: h = clampf((_parmak_y - b + 50.0) / 40.0, 0.2, 1.0)
	if h == 0.0: _kenar_izin = true; _kenar_sn = 0.0
	else: _kenar_sn += dt
	if not _kenar_izin or _kenar_sn < 0.3: h = 0.0
	_kilit = clampf(_kilit + h * 620.0 * dt, 0.0, maxf(0.0, c.get_child(0).size.y - c.size.y)); c.scroll_vertical = int(_kilit)
# Arka plandaki 15 sn'lik yenileme: yalnız veri değiştiyse ve parmak ekranda değilken (sürükleme ya da kaydırma yarıda kesilmesin)
var _tz_iz := 0
func tazele_sessiz() -> bool:
	if get_viewport().gui_is_dragging() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or _mesgul or has_meta("onay_acik"): return false
	var od := get_viewport().gui_get_focus_owner(); if od is LineEdit or od is TextEdit: return false   # yazı yazılırken sayfa yenilenmez (klavye kapanıyordu)
	var iz := [veri.kayit, veri.havuz, veri.durum].hash()
	if iz == _tz_iz: return false
	_tz_iz = iz; tazele(); return true
var _tz_bekle := false
func tazele_arka(): _tz_bekle = true   # arka plan olayları: sayfa, parmak ve klavye boşalınca yenilenir
func tazele():
	for c in _profil_k.get_children(): _profil_k.remove_child(c); if c != alt_bilgi: c.queue_free()
	var ad: String = String(veri.ad)
	if ad != "":
		_profil_k.add_child(_profil_avatar(ad)); alt_bilgi.text = ad; _profil_k.add_child(alt_bilgi)
	var sl = veri.kayit.get("para", null)
	para.text = (_binlik(int(sl)) + " SL") if sl != null else "— SL"
	_serit_tazele(); ek.serit(_durum_k); ek.bildirimler()
	if sekme != "": _ac(sekme)

var _foto := {}   # adres → doku (null: indiriliyor ya da yok)
func _profil_avatar(ad: String) -> Control:
	var u = veri.profil_kaydi.get("avatar"); if not (u is String): u = ""
	if u != "":
		if not _foto.has(u):
			_foto[u] = null; _foto_al(u)
		elif _foto[u] != null:
			var fp := PanelContainer.new(); fp.custom_minimum_size = Vector2(39, 39); fp.size_flags_vertical = Control.SIZE_SHRINK_CENTER; fp.clip_children = CanvasItem.CLIP_CHILDREN_ONLY; fp.add_theme_stylebox_override("panel", T.kutu(Color.WHITE, 20, Color(0, 0, 0, 0), 0, 0))
			var tr := TextureRect.new(); tr.texture = _foto[u]; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; fp.add_child(tr); return fp
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(39, 39); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", T.kutu(Color("#2c6e33"), 20, Color(1, 1, 1, 0.25), 0, 0))
	var l := T.yazi(T.buyuk(ad.substr(0, 1)), 16, Color.WHITE, T.Y9); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; p.add_child(l)
	return p

func _foto_al(u: String):
	_foto[u] = await veri.gorsel_indir(u)
	if _foto[u] != null and is_inside_tree() and alt_bilgi.get_parent() == _profil_k:
		var y := _profil_avatar(String(veri.ad)); _profil_k.get_child(0).queue_free(); _profil_k.add_child(y); _profil_k.move_child(y, 0)

func _binlik(n: int) -> String:
	var s := str(abs(n)); var o := ""
	while s.length() > 3: o = "." + s.substr(s.length() - 3) + o; s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + o

func _ac(ad: String):
	if GIZLI.get(ad, false) and not OS.get_cmdline_user_args().has("--gizli-ac"): ad = "takim"   # (--gizli-ac yalnız test)
	sekme = ad
	for k in sekme_dugme: _sekme_ciz(sekme_dugme[k], k, k == ad or (k == "mac" and ad == "rastgele") or (k == "ayarlar" and ad in ["talimat", "geribildirim", "kol"]))
	if is_instance_valid(_ayar_kay): _ayar_y = _ayar_kay.scroll_vertical
	for c in icerik.get_children(): c.queue_free()
	for c in _bas_orta.get_children(): _bas_orta.remove_child(c); c.queue_free()
	_baslik.text = BASLIK.get(ad, "SAHA")
	match ad:
		"takim": icerik.add_child(_takim())
		"antrenman": icerik.add_child(_antrenman())
		"rastgele": icerik.add_child(_rastgele_kur())
		"ayarlar": icerik.add_child(_ayarlar())
		"talimat": icerik.add_child(_talimat_sayfa())
		"geribildirim": icerik.add_child(_gb_sayfa())
		"kol": icerik.add_child(_kol_sayfa())
		"arkadas": icerik.add_child(_arkadas_sayfa())
		"lig": icerik.add_child(_lig_sayfa())
		_: icerik.add_child(_e("Bu bölüm şu an kapalı.", 18, SOLUK))

func _sekme_ciz(b: Button, k: String, on: bool):
	for c in b.get_children(): b.remove_child(c); c.queue_free()
	for d in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(d, StyleBoxEmpty.new())
	var z := Panel.new(); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); z.mouse_filter = Control.MOUSE_FILTER_IGNORE; z.add_theme_stylebox_override("panel", T.kutu(Color(VURGU, 0.13) if on else Color(1, 1, 1, 0.0), 12, Color(0, 0, 0, 0), 0, 0)); b.add_child(z)
	if on: var cz := Panel.new(); cz.mouse_filter = Control.MOUSE_FILTER_IGNORE; cz.add_theme_stylebox_override("panel", T.kutu(VURGU, 2, Color(0, 0, 0, 0), 0, 0)); cz.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE); cz.offset_left = -8; cz.offset_right = -4; cz.offset_top = 12; cz.offset_bottom = -12; b.add_child(cz)
	var h := VBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 3); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
	var r := VURGU if on else Color(METIN, 0.72); var ik := T.ikon_svg(k, 30, r); ik.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; h.add_child(ik)
	var l := T.yazi(String(b.get_meta("ad")), 15, r, T.Y7 if on else T.Y6); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(l)

# ── Takım (adım 7a: kadro düzenleme anında yazılır — saha.html kadroYer/dizilisSec/kaptanYap) ──
const DIZILIS_ADLARI := ["4-4-2", "4-3-3", "5-3-2", "4-2-3-1", "4-3-2-1"]
var _secili := ""          # seçili oyuncu id'si ya da "bos:<yer>"
var _mesgul := false
var _bilgi: Label

var _alt := "kadro"
func _takim() -> Control:
	var kay := _kaydir(); var dis: VBoxContainer = kay.get_child(0)
	_bas_orta.add_child(_alt_sekme([["kadro", "Kadro"], ["transfer", "Transferler"], ["forma", "Forma"]], _alt, func(k): _alt = k; _secili = ""; _kay_y["takim"] = 0; _ac("takim"), 124))
	match _alt:
		"forma": dis.add_child(_forma_editor())
		"transfer": dis.add_child(_transfer())
		_: dis.add_child(_kadro())
	return kay

# Dikey kaydırmalı sayfa gövdesi; yeniden çizimde kaldığı yer korunur
var _kay_y := {}
var _ark: TextureRect
var _ark_perde: TextureRect
# Yöneticinin görseli koyu perdeyle, oyunun kendi menü teması (assets/arayuz/menu.jpg) hafif perdeyle gösterilir
func _ark_koy(t: Texture2D):
	_ark.texture = t if t != null else load("res://assets/arayuz/menu.jpg"); _ark.visible = true; _ark_perde.modulate.a = 1.0; T.ark_sigdir(_ark)
	if not _ark.has_meta("sig"): _ark.set_meta("sig", true); T.ark_bagla(_ark)
func _gorsel_uygula(logo: TextureRect):
	_ark_koy(veri.gorsel_onbellek("oyunArkaplan"))
	logo.texture = preload("res://assets/yazi/saha-logo.png")   # logo her zaman SAHA'nın orijinal kapak görseli (kullanıcı kararı, 27 Ara)
	var a2 = await veri.gorsel_guncelle("oyunArkaplan")
	if a2 is Texture2D: _ark_koy(a2)
	elif a2 is String: _ark_koy(null)

func _kaydir() -> ScrollContainer:
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; kay.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 14); kay.add_child(v)
	var k := sekme; var y: int = int(_kay_y.get(k, 0))
	_kay_kur.call_deferred(kay, k, y); return kay
# Yerleşim bitmeden verilen yer 0'a kırpılıyordu (şablon kaydedince sayfa başa atlıyordu): içerik ölçülünce yeniden verilir, ancak sonra kayda alınır
func _kay_kur(kay: ScrollContainer, k: String, y: int):
	for i in 6:
		if not is_instance_valid(kay) or kay.is_queued_for_deletion() or not kay.is_inside_tree(): return
		kay.scroll_vertical = y
		if i > 0 and kay.scroll_vertical >= y: break
		await get_tree().process_frame
	if not is_instance_valid(kay) or kay.is_queued_for_deletion(): return
	kay.get_v_scroll_bar().value_changed.connect(func(d): if is_instance_valid(kay) and not kay.is_queued_for_deletion(): _kay_y[k] = int(d))

# Bölmeli seçici (.sh-alt)
func _alt_sekme(l: Array, secili: String, f: Callable, gen := 0) -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(Color("#0d151e"), 14, T.BR, 4, 4))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 4); p.add_child(h)
	for x in l:
		var b := Button.new(); b.text = x[1]; b.custom_minimum_size = Vector2(gen, 48); var on: bool = x[0] == secili
		T.dugme_zemin(b, T.secim(16, 6, 11) if on else T.kutu(Color(1, 1, 1, 0.0), 11, Color(0, 0, 0, 0), 16, 6), VURGU if on else Color(METIN, 0.75), 17, T.Y7)
		if x.size() > 2: b.add_theme_font_override("font", T.Y8); b.icon = null
		b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call(x[0])); h.add_child(b)
	return p

func _cip(m: String, on: bool, f: Callable, gen := 0) -> Button:   # .dz-cip / .tr-cip
	var b := Button.new(); b.text = m; b.custom_minimum_size = Vector2(gen, 48)
	T.dugme_zemin(b, T.secim(16, 8) if on else T.kutu(T.S2, 12, T.BR, 16, 8), VURGU if on else METIN, 16, T.Y7)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b

func _panel(z := T.S2, yc := 25.0, yat := 24.0, dik := 22.0) -> Array:   # [panel, dikey kutu]
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(z, yc, T.BR, yat, dik))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	return [p, v]

func _kadro() -> Control:
	var duzen: bool = veri.kendi_kadro_var()
	var mevcut: String = veri.dizilis() if duzen else String(veri.benim_takim().get("dizilis", "4-4-2"))
	if not duzen:
		var PV := _panel(); var v: VBoxContainer = PV[1]
		v.add_child(T.yazi("Kadronu düzenlemek için hesabınla giriş yap.", 16, SOLUK, T.Y5))
		var kadro: Array = veri.benim_kadrom()
		if kadro.is_empty():
			var bos := T.yazi("Kadro okunamadı. İnternet bağlantını ve hesabını kontrol et; takımını SAHA'da seçtiysen burada görünür.", 17, SOLUK); bos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(bos); return PV[0]
		var hh := HBoxContainer.new(); hh.add_theme_constant_override("separation", 16); hh.custom_minimum_size = Vector2(0, 380); v.add_child(hh)
		hh.add_child(_liste("İlk 11", kadro.filter(func(p): return p.get("ilk11", false)), true)); hh.add_child(_liste("Yedekler", kadro.filter(func(p): return not p.get("ilk11", false)), false))
		return PV[0]
	# v1.1.0: saha, yedekler ve duran top atıcıları tek ekranda, kaydırmadan; şablonlar ve bütün oyuncular aşağıda
	var ham: Dictionary = veri.kadro_ham(); var H: Dictionary = veri.havuz
	var dolu: Array = ham.ilk11.filter(func(x): return x != "")
	var ort := 0.0
	for id in dolu: ort += float(H[id].get("guc", 0)) + Nitelik.gelisim_bonus(H[id], veri.gelisim_ayar)
	var dis2 := VBoxContainer.new(); dis2.add_theme_constant_override("separation", 20)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 24); dis2.add_child(h)
	# saha: hücum yukarı, 11 yer dizilişe göre
	var SB := Vector2(430, 504); var KB := Vector2(74, 88)
	var sh := KdSaha.new(); sh.custom_minimum_size = SB; sh.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; h.add_child(sh)
	var yerler: Array = DZ_KOOR.get(mevcut, DZ_KOOR["4-4-2"]); var slot: Array = KadroEsitleM.SAHA_SLOT.get(mevcut, KadroEsitleM.SAHA_SLOT["4-4-2"])
	for i in 11:
		var ust := 90.0; var sol := 50.0
		if i > 0: ust = 70.5 - ((yerler[i - 1][0] + 35.0) / 31.0) * 59.0; sol = 50.0 + yerler[i - 1][1] / 30.0 * 46.0
		var k := _kd_kart(ham.ilk11[i], "saha:%d" % i, slot[i], KB); sh.add_child(k)
		k.position = Vector2(clampf(sol / 100.0 * SB.x - KB.x / 2, 5.0, SB.x - KB.x - 5), clampf(ust / 100.0 * SB.y - KB.y / 2, 6.0, SB.y - KB.y - 6))
	_kd_ayir(sh.get_children())
	var yan := VBoxContainer.new(); yan.size_flags_horizontal = Control.SIZE_EXPAND_FILL; yan.add_theme_constant_override("separation", 10); h.add_child(yan)
	var dz := HBoxContainer.new(); dz.add_theme_constant_override("separation", 6); yan.add_child(dz)
	for d in KadroEsitleM.TABLO_DIZILIS: var c := _cip(d, d == mevcut, _dizilis_sec.bind(d)); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.add_theme_font_override("font", T.B7); c.add_theme_font_size_override("font_size", 20); dz.add_child(c)
	var bas := HBoxContainer.new(); bas.add_theme_constant_override("separation", 0); yan.add_child(bas)
	for x in [[str(int(round(ort / maxi(1, dolu.size())))), "Ort. güç"], ["%%%d" % int(round(_uyum_ort(dolu) * 100)), "Uyum"], ["%d/11" % dolu.size(), "İlk 11"]]:
		var iv := VBoxContainer.new(); iv.add_theme_constant_override("separation", -6); iv.custom_minimum_size = Vector2(92, 0); bas.add_child(iv)
		iv.add_child(T.yazi(x[0], 32, METIN, T.B7)); iv.add_child(T.yazi(x[1], 15, SOLUK, T.Y6))
	var bosluk := Control.new(); bosluk.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bas.add_child(bosluk)
	var oto := Button.new(); oto.text = "Otomatik dizilim"; oto.icon = T.svg("karistir", 20); oto.expand_icon = false; oto.add_theme_constant_override("icon_max_width", 20); oto.add_theme_constant_override("h_separation", 9)
	for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]: oto.add_theme_color_override(k, T.ACTX)
	oto.custom_minimum_size = Vector2(0, 52); oto.size_flags_vertical = Control.SIZE_SHRINK_CENTER; T.dugme_zemin(oto, T.grad(14, 20, 10), T.ACTX, 17); oto.pressed.connect(_otomatik_dizilim); bas.add_child(oto)
	yan.add_child(_yan_bas("Yedekler", "%d/7" % ham.yedek.size()))
	var g1 := GridContainer.new(); g1.columns = 7; g1.add_theme_constant_override("h_separation", 8); g1.add_theme_constant_override("v_separation", 8); yan.add_child(g1)
	for j in 7: g1.add_child(_kd_kart(ham.yedek[j] if j < ham.yedek.size() else "", ("yedek:" + ham.yedek[j]) if j < ham.yedek.size() else "yedekbos", "", Vector2(88, 100)))
	yan.add_child(_yan_bas("Duran top atıcıları", ""))
	var g3 := GridContainer.new(); g3.columns = 2; g3.add_theme_constant_override("h_separation", 8); g3.add_theme_constant_override("v_separation", 8); yan.add_child(g3)
	for t in veri.DURAN_TIP: g3.add_child(_duran_kutu(t[0], t[1]))
	_bilgi = T.yazi("Yer değiştirmek için oyuncuyu sürükle ya da iki oyuncuya sırayla dokun.", 15, SOLUK, T.Y5); yan.add_child(_bilgi)
	if ham.dis.size() > 0:
		var dk := VBoxContainer.new(); dk.add_theme_constant_override("separation", 10); dis2.add_child(dk); dk.add_child(_yan_bas("Kadro dışı", str(ham.dis.size())))
		var g2 := HFlowContainer.new(); g2.add_theme_constant_override("h_separation", 8); g2.add_theme_constant_override("v_separation", 8); dk.add_child(g2)
		for id in ham.dis: g2.add_child(_kd_kart(id, "dis:" + id, "", Vector2(88, 100)))
	dis2.add_child(_sablonlar()); dis2.add_child(_tum_oyuncular(ham))
	var alt := Control.new(); alt.custom_minimum_size = Vector2(0, 14); dis2.add_child(alt)
	return dis2

const DZ_KOOR := {
	"4-4-2": [[-34, -22], [-34, -8], [-34, 8], [-34, 22], [-16, -25], [-16, -9], [-16, 9], [-16, 25], [-5, -10], [-5, 10]],
	"4-3-3": [[-34, -22], [-34, -8], [-34, 8], [-34, 22], [-17, -15], [-17, 0], [-17, 15], [-4, -19], [-4, 0], [-4, 19]],
	"5-3-2": [[-35, -26], [-35, -13], [-37, 0], [-35, 13], [-35, 26], [-18, -16], [-18, 0], [-18, 16], [-6, -9], [-6, 9]],
	"4-2-3-1": [[-34, -22], [-34, -8], [-34, 8], [-34, 22], [-22, -8], [-22, 8], [-12, -20], [-12, 0], [-12, 20], [-3, 0]],
	"4-3-2-1": [[-34, -22], [-34, -8], [-34, 8], [-34, 22], [-21, -15], [-21, 0], [-21, 15], [-12, -9], [-12, 9], [-3, 0]],
}
const OY_RENK := {"K": "#f59e0b", "STP": "#3b82f6", "DOS": "#22c55e", "OOS": "#22c55e", "MOS": "#22c55e", "SĞO": "#22c55e", "SLO": "#22c55e", "GÖ": "#22c55e", "SF": "#ef4444", "GF": "#ef4444", "SLA": "#ef4444", "SĞA": "#ef4444"}

func _uyum_ort(ids: Array) -> float:   # saha.html takimUyumOrt
	var u = veri.kayit.get("uyum", {}); if ids.is_empty() or not (u is Dictionary): return 0.0
	var t := 0.0
	for id in ids: t += minf(1.0, float(u.get(id, 0)) / 10.0)
	return t / ids.size()

func _yan_bas(m: String, rozet: String) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 9); h.add_child(T.yazi(m, 16, Color(METIN, 0.85), T.Y8))
	if rozet != "":
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(Color(1, 1, 1, 0.1), 12, Color(0, 0, 0, 0), 9, 0)); p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; p.add_child(T.yazi(rozet, 14, METIN, T.Y8)); h.add_child(p)
	return h

func _soyad(ad: String) -> String:
	var p := ad.strip_edges().split(" ", false); return p[-1] if p.size() > 0 else "?"

func _avatar(o: Dictionary, boy: float) -> Control:
	var a := T.Avatar.new(T.buyuk(String(o.get("ad", "?")).strip_edges().substr(0, 1)), Color(OY_RENK.get(String(o.get("mevki", "")), "#7c3aed")), boy); a.yuvarlak = true
	_foto_koy(o, a); return a
func _foto_koy(o: Dictionary, c):   # oyuncunun fotoğrafı (oyuncuHavuzu/*/foto) indirilince karta konur
	var u := String(o.get("foto", "")) if o.get("foto") != null else ""
	if u == "" or _main == null: return
	var t: Texture2D = await _main.hizmet.gorsel_al(u)
	if t != null and is_instance_valid(c): c.foto = t; c.queue_redraw()
func _logo(tid: String, boy: float) -> Control:   # _tkLogo: takım logosu, yoksa kısa kod
	var r := Color("#3f8a45"); for t in veri.takimlar: if t.id == tid: r = t.ic
	var a := T.Avatar.new(_main._kisa(veri.takim_adi(tid)).left(3) if _main else veri.takim_adi(tid).left(3).to_upper(), r, boy)
	(func(): var t: Texture2D = await _main.hizmet.logo_al(tid) if _main else null; if t != null and is_instance_valid(a): a.foto = t; a.queue_redraw()).call()
	return a

# Oyuncu kartı (.kd-kart): dokun-dokun ya da sürükle-bırak ile yer değişir
func _kd_kart(id: String, anahtar: String, slot: String, boy: Vector2) -> KdKart:
	var k := KdKart.new(); k.menu = self; k.anahtar = anahtar; k.custom_minimum_size = boy; k.size = boy; k.secili = _secili == anahtar; k.kucuk = boy.x < 80; k.slot = KadroEsitleM.rakamsiz(slot)
	var o = veri.havuz.get(id) if id != "" else null
	if o is Dictionary:
		var kendi: String = KadroEsitleM.rakamsiz(String(o.get("mevki", ""))); var fb: Array = Nitelik.form_bilgi(id, o)
		k.dolu = true; k.kod = kendi if kendi != "" else k.slot; k.renk = T.GRUP[KadroEsitleM.mevki_grup(k.kod)]
		k.uyum = Nitelik.uyum(String(o.get("mevki", "")), slot) if slot != "" else 1.0
		k.guc = str(Nitelik.kart_guc(id, o, veri.gelisim_ayar, slot)); k.ok = String(fb[1]); k.ok_renk = Color(String(fb[3])); k.ad = _soyad(String(o.get("ad", "")))
		var bi: Dictionary = veri._oyuncu_bilgi(id); k.no = String(bi.get("no", "")); k.kaptan = bi.get("kaptan", false)
		k.harf = T.buyuk(String(o.get("ad", "?")).strip_edges().substr(0, 1)); k.halka = Color(OY_RENK.get(String(o.get("mevki", "")), "#7c3aed"))
		k.kond = int(veri.guncel_kond(o)); k.ceza = KadroEsitleM.ceza_bilgi(o); k.ilan = not veri.satis_ilani(o).is_empty(); _foto_koy(o, k)
	return k

class KdSaha extends Control:   # taktik tahtası: gerçek saha oranlı çizgiler, koyu çim
	func _draw():
		var r := Rect2(Vector2.ZERO, size); var ks := StyleBoxFlat.new(); ks.bg_color = Color("#1d5a33"); ks.set_corner_radius_all(14); draw_style_box(ks, r)
		for i in 7:
			if i % 2 == 0: draw_rect(Rect2(0, 10 + i * (size.y - 20) / 7.0, size.x, (size.y - 20) / 7.0), Color(1, 1, 1, 0.028))
		var c := Color(1, 1, 1, 0.26); var g := 2.0; var m := 12.0; var w := size.x - 2 * m; var t := size.y - m; var o := Vector2(size.x / 2, m)
		draw_rect(Rect2(m, m, w, t - m), c, false, g); draw_arc(o, w * 0.135, 0, PI, 40, c, g, true); draw_circle(o, 3.5, c, true, -1.0, true)
		var ch := w * 0.24; draw_rect(Rect2(size.x / 2 - w * 0.296, t - ch, w * 0.592, ch), c, false, g); draw_rect(Rect2(size.x / 2 - w * 0.135, t - w * 0.081, w * 0.27, w * 0.081), c, false, g)
		draw_arc(Vector2(size.x / 2, t - w * 0.162), w * 0.135, PI + 0.64, TAU - 0.64, 24, c, g, true)
		for x in [m, size.x - m]: draw_arc(Vector2(x, t), 9, -PI / 2 if x == m else PI, 0.0 if x == m else 1.5 * PI, 10, c, g, true)

class KdKart extends Control:
	var menu; var anahtar := ""; var dolu := false; var secili := false; var kucuk := false; var slot := ""; var kod := ""; var renk := Color.GRAY; var guc := ""; var ok := ""; var ok_renk := Color.WHITE
	var ad := ""; var no := ""; var kaptan := false; var uyum := 1.0; var harf := ""; var halka := Color.WHITE; var kond := 100; var ceza := {}; var ilan := false; var hedef := false; var foto: Texture2D
	func _init(): mouse_filter = Control.MOUSE_FILTER_PASS
	func _gui_input(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: set_meta("bas", e.global_position); menu.kart_basildi()
			elif has_meta("bas") and e.global_position.distance_to(get_meta("bas")) < 12.0 and not get_viewport().gui_is_dragging(): remove_meta("bas"); accept_event(); menu._dokun_kart(anahtar)
	func _get_drag_data(_p):
		if not dolu: return null
		var g := duplicate(0) as Control; var ky: KdKart = KdKart.new()
		for k in ["dolu", "kucuk", "slot", "kod", "renk", "guc", "ok", "ok_renk", "ad", "no", "kaptan", "uyum", "harf", "halka", "kond", "ceza", "ilan", "foto"]: ky.set(k, get(k))
		if g: g.free()
		ky.size = size; ky.position = -size / 2.0; ky.modulate.a = 0.92; ky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sar := Control.new(); sar.add_child(ky); set_drag_preview(sar); return {"kd": anahtar}
	func _can_drop_data(_p, d) -> bool:
		var u: bool = d is Dictionary and d.has("kd") and d.kd != anahtar
		if u != hedef: hedef = u; queue_redraw()
		return u
	func _drop_data(_p, d): menu._takas(d.kd, anahtar)
	func _notification(n):
		if (n == NOTIFICATION_MOUSE_EXIT or n == NOTIFICATION_DRAG_END) and hedef: hedef = false; queue_redraw()
	func _yz(f: Font, m: String, x: float, y: float, b: int, r: Color): draw_string(f, Vector2(x, y), m, HORIZONTAL_ALIGNMENT_LEFT, -1, b, r)
	func _draw():
		var r := Rect2(Vector2.ZERO, size); var yc := 13.0 if kucuk else 14.0
		if secili or hedef:
			var g := StyleBoxFlat.new(); g.draw_center = false; g.set_corner_radius_all(int(yc) + 4); g.border_color = T.AC if secili else T.AC2; g.set_border_width_all(4); g.shadow_color = Color(T.AC, 0.35); g.shadow_size = 10; draw_style_box(g, r.grow(4))
		if not dolu:
			var bz := T.Grad.new(); bz.c1 = Color(0, 0, 0, 0.28); bz.c2 = Color(0, 0, 0, 0.28); bz.yc = yc; bz.kenar = Color(1, 1, 1, 0.38); bz.kesik = true; draw_style_box(bz, r)
			if slot != "": var sg := T.Y9.get_string_size(slot, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x; _yz(T.Y9, slot, (size.x - sg) / 2, size.y * 0.35, 13, Color(1, 1, 1, 0.75))
			var ag := T.Y5.get_string_size("+", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x; _yz(T.Y5, "+", (size.x - ag) / 2, size.y / 2 + (18 if slot != "" else 8), 24, Color(1, 1, 1, 0.6)); return
		# kart: sol üstte büyük güç + yön oku, altında mevki; sağda yüz; altta ad şeridi. Renk yalnız mevki çizgisinde.
		var z := StyleBoxFlat.new(); z.bg_color = Color("#101922"); z.set_corner_radius_all(10); z.border_color = Color(1, 1, 1, 0.14); z.set_border_width_all(1); z.shadow_color = Color(0, 0, 0, 0.35); z.shadow_size = 4; z.shadow_offset = Vector2(0, 2); draw_style_box(z, r)
		var ms := StyleBoxFlat.new(); ms.bg_color = renk; ms.corner_radius_top_left = 10; ms.corner_radius_top_right = 10; draw_style_box(ms, Rect2(0, 0, size.x, 4))
		var uy: bool = uyum < 1.0 and slot != ""; var alt := 24.0; var f2 := 25 if kucuk else 28
		_yz(T.B7, guc, 7, 8 + f2 * 0.78, f2, Color("#ffb35c") if uyum < 1.0 else Color.WHITE)
		_yz(T.B7, kod, 8, 8 + f2 * 0.78 + 17, 16, renk.lightened(0.25)); _yz(T.Y9, ok, size.x - 20, size.y - 28, 13, ok_renk)
		var R := size.x * (0.225 if kucuk else 0.235); var m := Vector2(size.x - R - 7, 13 + R + (2 if kucuk else 5))
		draw_circle(m, R, Color("#22303d"), true, -1.0, true); draw_arc(m, R, 0, TAU, 36, Color(1, 1, 1, 0.18), 1.5, true)
		if foto != null: T.Avatar.foto_daire(self, m, R - 1.0, foto)
		else: var hf := int(R * 1.15); var hg := T.B7.get_string_size(harf, HORIZONTAL_ALIGNMENT_LEFT, -1, hf).x; _yz(T.B7, harf, m.x - hg / 2, m.y + hf * 0.35, hf, Color(1, 1, 1, 0.85))
		var ay: float = size.y - alt; var as_ := StyleBoxFlat.new(); as_.bg_color = Color(1, 1, 1, 0.07); as_.corner_radius_bottom_left = 9; as_.corner_radius_bottom_right = 9; draw_style_box(as_, Rect2(1, ay, size.x - 2, alt - 1))
		var af := 15; var ek_ := af * 0.85 + 2.0 if ilan else 0.0
		while af > 10 and T.Y7.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, af).x + ek_ > size.x - 8: af -= 1
		var adg := T.Y7.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, af).x; var ax := maxf(4.0, (size.x - adg - ek_) / 2); draw_string(T.Y7, Vector2(ax, ay + 17), ad, HORIZONTAL_ALIGNMENT_LEFT, size.x - 6, af, Color.WHITE)
		if ilan: _yz(T.IKON, String.chr(0xe956), ax + adg + 2, ay + 17, 12, Color("#f5c26b"))   # satışta simgesi
		if uy: _yz(T.B6, "yer " + slot, 8, ay - 4, 13, Color("#ffc27a"))
		elif no != "": _yz(T.B6, "#" + no, 8, ay - 4, 13, Color(1, 1, 1, 0.5))
		if kond < 95: draw_rect(Rect2(6, size.y - 4, size.x - 12, 3), Color(1, 1, 1, 0.12)); draw_rect(Rect2(6, size.y - 4, (size.x - 12) * kond / 100.0, 3), Color("#2fae7a") if kond > 75 else (Color("#e4b23c") if kond > 62 else Color("#d8443a")))
		if kaptan:
			var kc := Vector2(m.x - R * 0.85, m.y + R * 0.8); draw_circle(kc, 9, Color("#f2c230"), true, -1.0, true); var kw := T.Y9.get_string_size("K", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x; _yz(T.Y9, "K", kc.x - kw / 2, kc.y + 4, 11, Color("#1b2340"))
		if not ceza.is_empty():
			var cr: Color = {"sakat": Color("#f0a13a"), "sari": Color("#f0c14b")}.get(String(ceza.get("tur", "")), Color("#e0524a")); draw_circle(Vector2(size.x - 13, m.y), 10, cr, true, -1.0, true); 
			var tr := String(ceza.get("tur", "")); var cs := str(int(ceza.get("mac", 1))); var ig := T.IKON.get_string_size(String.chr(0xe9c6), HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x; var sg2 := T.Y9.get_string_size(cs, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x; var bx := size.x - 13 - (ig + 1 + sg2) / 2.0
			_yz(T.IKON, String.chr(0xe9c6 if tr == "sakat" else (0xe961 if tr == "sari" else 0xe962)), bx, m.y + 4, 9, Color("#10140f")); _yz(T.Y9, cs, bx + ig + 1, m.y + 4, 11, Color("#10140f"))

func _duran_kutu(tip: String, ad: String) -> Control:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 60); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; T.dugme_zemin(b, T.kutu(T.S2, 12, T.BR, 12, 6), METIN, 15)
	var L: Array = veri.duran_adaylar(tip); var sec_id := String(veri.duran_top().get(tip, "")); var sec = null; var on = null
	for x in L:
		if x.id == sec_id: sec = x
		if on == null and x.ilk: on = x
	var g = sec if sec != null else on
	var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 12; h.offset_right = -12; h.add_theme_constant_override("separation", 11); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
	var il := T.ikon("d_" + tip, 24, Color(METIN, 0.6)); il.custom_minimum_size.x = 30; il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; h.add_child(il)
	var iv := VBoxContainer.new(); iv.add_theme_constant_override("separation", -3); iv.alignment = BoxContainer.ALIGNMENT_CENTER; iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; iv.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(iv)
	iv.add_child(T.yazi(ad, 14, SOLUK, T.Y6)); iv.add_child(T.yazi(_soyad(String(g.o.get("ad", ""))) if g != null else "—", 18, METIN, T.Y7))
	var sv := VBoxContainer.new(); sv.add_theme_constant_override("separation", -5); sv.alignment = BoxContainer.ALIGNMENT_CENTER; sv.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(sv)
	var s1 := T.yazi(str(int(g.u)) if g != null else "", 24, METIN, T.B7); s1.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; sv.add_child(s1)
	var s2 := T.yazi("otomatik" if sec == null else ("seçili" if sec.ilk else "yedekte"), 13, SOLUK if sec == null else VURGU, T.Y6); s2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; sv.add_child(s2)
	b.pressed.connect(_duran_secici.bind(tip, ad)); return b

func _duran_secici(tip: String, ad: String):
	var P := _pencere(ad + " atıcısı", 620); var v: VBoxContainer = P[1]
	var a := T.yazi("Uygunluk = oyuncunun gücü × bu vuruşa mevki uygunluğu. Seçtiğin oyuncu sahada değilse otomatik seçim kullanılır.", 15, SOLUK, T.Y5); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(a)
	var sec := String(veri.duran_top().get(tip, "")); var L: Array = veri.duran_adaylar(tip)
	var kaynak := [{"id": "", "o": {}, "u": 0, "ilk": true}] + L
	var onde := ""; var H0: Dictionary = veri.havuz
	for x in L: if x.ilk and onde == "" and KadroEsitleM.ceza_bilgi(x.o).is_empty(): onde = x.id
	for x in kaynak:
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 58); T.dugme_zemin(b, T.kutu(Color(VURGU, 0.14) if x.id == sec else Color(1, 1, 1, 0.05), 14, Color(VURGU, 0.6) if x.id == sec else T.BR, 12, 6), METIN, 16)
		var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 12; h.offset_right = -14; h.add_theme_constant_override("separation", 12); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
		if x.id != "": h.add_child(_avatar(x.o, 40))
		var iv := VBoxContainer.new(); iv.alignment = BoxContainer.ALIGNMENT_CENTER; iv.add_theme_constant_override("separation", -2); iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; iv.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(iv)
		iv.add_child(T.yazi(String(x.o.get("ad", "")) if x.id != "" else "Otomatik", 17, METIN, T.Y8))
		iv.add_child(T.yazi("%s · güç %d%s" % [KadroEsitleM.rakamsiz(String(x.o.get("mevki", ""))), int(x.o.get("guc", 0)), ("" if x.ilk else " · yedekte") + ("" if KadroEsitleM.ceza_bilgi(x.o).is_empty() else (" · sakat" if String(KadroEsitleM.ceza_bilgi(x.o).get("tur", "")) == "sakat" else " · cezalı"))] if x.id != "" else "Sahadaki en uygun oyuncu kullanır" + (" (şu an %s)" % _soyad(String(H0[onde].get("ad", ""))) if onde != "" and H0.get(onde) is Dictionary else ""), 14, SOLUK, T.Y5))
		if x.id != "" and x.id == onde: h.add_child(T.yazi("Önerilen", 14, VURGU, T.Y8))
		if x.id != "": h.add_child(T.yazi(str(x.u), 19, Color("#ffd84a"), T.Y9))
		b.pressed.connect(func():
			P[2].call(); var ok: bool = await veri.duran_top_yaz(tip, x.id); _ac("takim"); _bildir((ad + ": " + (String(x.o.get("ad", "")) if x.id != "" else "otomatik")) if ok else "Kaydedilemedi"))
		v.add_child(b)

# Ortak pencere (.sp-kart): [panel, gövde, kapat]
func _pencere(baslik: String, gen := 560, ikon := "") -> Array:
	var kok := Control.new(); kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(kok)
	var perde := ColorRect.new(); perde.color = Color(0, 0, 0, 0.62); perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); kok.add_child(perde)
	var kapat := func(): if is_instance_valid(kok): kok.queue_free()
	perde.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: kapat.call())
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cc.mouse_filter = Control.MOUSE_FILTER_IGNORE; kok.add_child(cc)
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(gen, 0); var z := T.kutu(T.S, 14, T.BR, 0, 0, 0.5); z.shadow_size = 28; p.modulate.a = 0.0; p.create_tween().tween_property(p, "modulate:a", 1.0, 0.12); p.add_theme_stylebox_override("panel", z); cc.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); p.add_child(v)
	var bp := PanelContainer.new(); var bz := T.kutu(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 24, 10); bz.border_color = T.BR; bz.border_width_bottom = 1; bp.add_theme_stylebox_override("panel", bz); v.add_child(bp)
	var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 14); bp.add_child(bh)
	if ikon != "":
		bh.add_child(T.ikon(ikon, 26, VURGU))
	var bl := T.yazi(baslik, 30, METIN, T.B7); bl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bh.add_child(bl)
	var kx := Button.new(); kx.text = "✕"; kx.custom_minimum_size = Vector2(48, 48); T.dugme_zemin(kx, T.kutu(Color(1, 1, 1, 0.06), 12, Color(0, 0, 0, 0), 0, 0), METIN, 18); kx.pressed.connect(kapat); bh.add_child(kx)
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; kay.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER; v.add_child(kay)
	var mg := MarginContainer.new(); mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL; for k in ["left", "right"]: mg.add_theme_constant_override("margin_" + k, 24)
	for k in ["top", "bottom"]: mg.add_theme_constant_override("margin_" + k, 18)
	kay.add_child(mg)
	var gv := VBoxContainer.new(); gv.add_theme_constant_override("separation", 9); mg.add_child(gv)
	var boy := func(): if is_instance_valid(kay): kay.custom_minimum_size.y = minf(mg.get_combined_minimum_size().y, get_viewport_rect().size.y * (0.64 if gen == 1040 else 0.80))
	mg.minimum_size_changed.connect(boy); boy.call_deferred()
	return [p, gv, kapat]

func _sablonlar() -> Control:   # saha.html _sablonHtml: 3 yuva
	var S = veri.kayit.get("kadroSablon", {})
	var PV := _baslikli("KADRO ŞABLONLARI", "sablon"); var g := HBoxContainer.new(); g.add_theme_constant_override("separation", 10); PV[1].add_child(g)
	for n in [1, 2, 3]:
		var x = null
		if S is Dictionary: x = S.get(str(n))
		elif S is Array and S.size() > n: x = S[n]   # Firebase 1-2-3 anahtarlarını dizi olarak döndürebilir
		var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var z := T.Grad.new(); z.c1 = Color(1, 1, 1, 0.02 if x == null else 0.06); z.c2 = z.c1; z.yc = 15; z.kenar = Color(1, 1, 1, 0.18); z.kesik = x == null
		z.content_margin_left = 13; z.content_margin_right = 13; z.content_margin_top = 11; z.content_margin_bottom = 13; p.add_theme_stylebox_override("panel", z); g.add_child(p)
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 1); p.add_child(v)
		v.add_child(T.yazi(String(x.get("ad", "Şablon %d" % n)) if x is Dictionary else "Boş yuva %d" % n, 17, METIN, T.Y7))
		v.add_child(T.yazi("%s · %d/11" % [x.get("dizilis", ""), KadroEsitleM.dizi(x.get("ilk11")).filter(func(q): return q != null and String(q) != "").size()] if x is Dictionary else "Kadronu kaydet", 18, Color(METIN, 0.6), T.Y5))
		var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 8); v.add_child(bh)
		if x is Dictionary: var yk := _dug("Yükle", func(): _sablon_yukle(x)); yk.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bh.add_child(yk)
		var kb := _dug("Üzerine yaz" if x is Dictionary else "Kaydet", func(): _sablon_kaydet(n, x), true); kb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bh.add_child(kb)
	return PV[0]

func _sablon_kaydet(n: int, eski):
	var ad: String = String(eski.get("ad", "Şablon %d" % n)) if eski is Dictionary else "Şablon %d" % n
	if eski is Dictionary and not await _onay("Şablonu güncelle", [], "\"%s\" şablonunun üzerine şimdiki kadro yazılsın mı?" % ad, "Yaz"): return
	var ok: bool = await veri.sablon_yaz(n, ad); _ac("takim"); _bildir(ad + " kaydedildi" if ok else "Kaydedilemedi")

func _sablon_yukle(x: Dictionary):
	var benim := func(id): return id != null and String(id) != "" and veri.havuz.get(String(id)) is Dictionary and String(veri.havuz[String(id)].get("sahip", "")) == veri.profil
	var gor := {}; var eksik := 0; var ilk := []; var yed := []
	for id in KadroEsitleM.dizi(x.get("ilk11")).slice(0, 11):
		if id == null or String(id) == "": ilk.append("")
		elif not benim.call(id) or gor.has(id): eksik += 1; ilk.append("")
		else: gor[id] = 1; ilk.append(String(id))
	while ilk.size() < 11: ilk.append("")
	for id in KadroEsitleM.dizi(x.get("yedek")):
		if id == null or String(id) == "": continue
		if not benim.call(id) or gor.has(id): eksik += 1
		elif yed.size() < 7: gor[id] = 1; yed.append(String(id))
	var cz := ilk.filter(func(i): return i != "" and not KadroEsitleM.ceza_bilgi(veri.havuz[i]).is_empty()).map(func(i): return String(veri.havuz[i].get("ad", "")))
	if cz.size() > 0 and not await _onay("Cezalı oyuncu", [], "Şablondaki " + ", ".join(cz) + " cezalı ya da sakat. Maçta uygun yedekle değişir. Yine de yüklensin mi?", "Yükle"): return
	if KadroEsitleM.SAHA_SLOT.has(String(x.get("dizilis", ""))): ayarlar.yaz("diz", String(x.dizilis)); await veri.dizilis_yaz(String(x.dizilis))
	await _kadro_kaydet(ilk, yed)
	_bildir(String(x.get("ad", "Şablon")) + " yüklendi" + (" · %d oyuncu artık sende değil" % eksik if eksik > 0 else ""))

var _tum_acik := false
# Kart çakışması çözücü (saha.html kdYerlesimDuzelt): değen iki kart, aralarında 4 px kalana kadar en kısa yönde itilir
func _kd_ayir(K: Array):
	for tur in 60:
		var kalan := 0
		for i in K.size():
			for j in range(i + 1, K.size()):
				var a: Control = K[i]; var b: Control = K[j]; var d := b.position - a.position; var ox := 70.0 - absf(d.x); var oy := 90.0 - absf(d.y)
				if ox <= 0.01 or oy <= 0.01: continue
				kalan += 1
				if ox < oy: var s := (signf(d.x) if d.x != 0.0 else (1.0 if i % 2 else -1.0)) * ox / 2.0; a.position.x -= s; b.position.x += s
				else: var s2 := (signf(d.y) if d.y != 0.0 else 1.0) * oy / 2.0; a.position.y -= s2; b.position.y += s2
				for c in [a, b]: c.position = c.position.clamp(Vector2(2, 2), Vector2(344, 436))
		if kalan == 0: return

func _tum_oyuncular(ham: Dictionary) -> Control:
	var H: Dictionary = veri.havuz; var L: Array = H.keys().filter(func(id): return H[id] is Dictionary and String(H[id].get("sahip", "")) == veri.profil)
	var PV := _baslikli("TÜM OYUNCULAR (%d) · İLK 11: %d/11 · YEDEK: %d/7" % [L.size(), ham.ilk11.filter(func(x): return x != "").size(), ham.yedek.size()], "")
	PV[0].mouse_filter = Control.MOUSE_FILTER_PASS
	PV[0].gui_input.connect(func(e):   # yalnız başlık açıp kapatır (saha.html <summary>); listedeki dokunuşlar ve kaydırma sayılmaz
		if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT): return
		if e.pressed: PV[0].set_meta("bas", e.global_position); return
		if e.position.y < 64.0 and PV[0].has_meta("bas") and e.global_position.distance_to(PV[0].get_meta("bas")) < 12.0: _tum_acik = not _tum_acik; _ac("takim"))
	if not _tum_acik: return PV[0]
	L.sort_custom(func(a, b): return float(H[a].get("guc", 0)) > float(H[b].get("guc", 0)))
	for id in L:
		var ilkte: bool = ham.ilk11.has(id); var yed: bool = ham.yedek.has(id); var o: Dictionary = H[id]
		var sn: Array = ["dis", "Çıkar"] if ilkte else (["ilk11", "İlk 11'e al"] if yed else ["yedek", "Yedeğe al"])
		var yzc := func():
			var il: Dictionary = veri.satis_ilani(o)
			return "%s · güç %d%s%s" % [o.get("mevki", ""), int(o.get("guc", 0)) + Nitelik.gelisim_bonus(o, veri.gelisim_ayar), " · başlangıç" if o.get("baslangic", false) else "", (" · satışta " + _sure_bicim(il.kalan)) if not il.is_empty() else ""]
		PV[1].add_child(_satir(String(o.get("ad", "")), yzc.call(), "İlk 11" if ilkte else ("Yedek" if yed else "Kadro dışı"), sn[1], _yer_degis.bind(id, sn[0]), true, VURGU2 if ilkte else (Color("#f5c26b") if yed else SOLUK), o, true, [], {"id": id, "sayac": yzc}))
	return PV[0]

# Dokun-dokun (saha.html kdDokun): ilk dokunuş seçer, ikincisi takas eder, aynı karta ikinci dokunuş detayı açar
func _dokun_kart(an: String):
	if _mesgul: return
	get_tree().call_group("ses", "tus")
	if _secili == "": _secili = an; _ac("takim"); return
	if _secili == an:
		_secili = ""; _ac("takim")
		var id := _kd_oku(an); if id != "": _oyuncu_detay(id)
		return
	var a := _secili; _secili = ""; _takas(a, an)

func _dokun(anahtar: String, _tur: String, _yer: int): _dokun_kart(("yedek:" if veri.kadro_ham().yedek.has(anahtar) else "dis:") + anahtar)

func _kd_oku(an: String) -> String:
	if an.begins_with("saha:"): return String(veri.kadro_ham().ilk11[int(an.substr(5))])
	return an.get_slice(":", 1) if an.contains(":") else ""

# saha.html kdTakas
func _takas(a: String, b: String):
	if _mesgul or a == b: return
	var ham: Dictionary = veri.kadro_ham(); var ilk: Array = ham.ilk11.duplicate(); var yed: Array = ham.yedek.duplicate()
	var ia := _kd_oku(a); var ib := _kd_oku(b)
	if ia == "" and ib == "": _ac("takim"); return
	var sa := a.begins_with("saha:"); var sb := b.begins_with("saha:")
	if (sa and not sb and ia != "" and ib == "" and b != "yedekbos") or (sb and not sa and ib != "" and ia == "" and a != "yedekbos"): _bildir("Oyuncuyu bir oyuncunun ya da boş bir yerin üstüne bırak"); return
	if ((a == "yedekbos" and sb) or (b == "yedekbos" and sa)) and yed.size() >= 7: _bildir("Yedek kulübesi dolu (7 kişi)"); return
	for x in [[a, ia, ib], [b, ib, ia]]:
		if x[0].begins_with("saha:"): ilk[int(x[0].substr(5))] = x[2]
		elif x[0].begins_with("yedek:"):
			var j := yed.find(x[1])
			if j >= 0:
				if x[2] != "": yed[j] = x[2]
				else: yed.remove_at(j)
		elif x[0] == "yedekbos" and x[2] != "" and yed.size() < 7: yed.append(x[2])
	var gor := {}; var i2 := []
	for q in ilk:   # (27 Ara) tek satırlık lambda her yeri boş döndürüyordu: her yer değişiminde ilk 11 siliniyordu
		var t := String(q) if q != null else ""
		if gor.has(t): t = ""
		if t != "": gor[t] = 1
		i2.append(t)
	var y2 := []
	for q in yed: if q != null and String(q) != "" and not gor.has(q): gor[q] = 1; y2.append(q)
	_secili = ""
	await _kadro_kaydet(i2, y2)

func _otomatik_dizilim():   # saha.html kdOtomatikDizilim: her (yer, oyuncu) çifti güç × uyum sırasıyla yerleştirilir
	if _mesgul: return
	var H: Dictionary = veri.havuz; var slot: Array = KadroEsitleM.SAHA_SLOT[veri.dizilis()]
	var ids: Array = H.keys().filter(func(id): return H[id] is Dictionary and String(H[id].get("sahip", "")) == veri.profil)
	if ids.is_empty(): return
	ids.sort_custom(func(a, b): return float(H[a].get("guc", 0)) > float(H[b].get("guc", 0)))
	var mv := func(id): return KadroEsitleM.rakamsiz(String(H[id].get("mevki", "")))
	var ct := []; var ilk := []; ilk.resize(11); ilk.fill(""); var kul := {}
	for k in 11:
		for id in ids:
			if not KadroEsitleM.uygun(H, id) or (k == 0) != (mv.call(id) == "KL"): continue
			ct.append([k, id, float(H[id].get("guc", 0)) * Nitelik.uyum(String(H[id].get("mevki", "")), slot[k])])
	ct.sort_custom(func(x, y): return x[2] > y[2])
	for c in ct: if ilk[c[0]] == "" and not kul.has(c[1]): ilk[c[0]] = c[1]; kul[c[1]] = 1
	for k in 11:
		if ilk[k] != "": continue
		for id in ids: if not kul.has(id) and KadroEsitleM.uygun(H, id): ilk[k] = id; kul[id] = 1; break
	var kalan := ids.filter(func(id): return not kul.has(id)); var yed := []
	for id in kalan: if mv.call(id) == "KL": yed.append(id); break
	for id in kalan: if yed.size() < 7 and not yed.has(id): yed.append(id)
	_secili = ""; await _kadro_kaydet(ilk, yed); _bildir("Oyuncular güçlerine göre yerleştirildi")

# Oyuncu detayı (saha.html oyuncuDetayAc'ın kadro kısmı): bilgiler + kaptanlık + yer
func _oyuncu_detay(id: String):
	var o: Dictionary = veri.havuz[id]; var bi: Dictionary = veri._oyuncu_bilgi(id); var ham: Dictionary = veri.kadro_ham()
	var P := _pencere(String(o.get("ad", "")), 520); var v: VBoxContainer = P[1]
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); v.add_child(h); h.add_child(_avatar(o, 112))
	var g := VBoxContainer.new(); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_theme_constant_override("separation", 5); h.add_child(g)
	var fb: Array = Nitelik.form_bilgi(id, o); var mac := int(o.get("macSayisi", 0)); var benim: bool = String(o.get("sahip", "")) == veri.profil; var gb: int = Nitelik.gelisim_bonus(o, veri.gelisim_ayar)
	var deger: int = veri.satis_degeri(o) if benim else int(o.get("fiyat", 0)); var al := int(o.get("alisFiyat", 0)); var S := []
	S.append(["Mevki", String(o.get("mevki", "—")) + (" · başlangıç kadrosu" if o.get("baslangic", false) else ""), METIN]); S.append(["Güç", "%d%s" % [int(o.get("guc", 0)) + gb, (" (+%d gelişim)" % gb) if gb > 0 else ""], METIN]); S.append(["Değer", _binlik(deger) + " SL", Color("#7ee0a0")])
	if benim and al > 0: S.append(["Alış fiyatı", _binlik(al) + " SL", METIN]); S.append(["Kâr / zarar", ("+" if deger > al else ("-" if deger < al else "")) + _binlik(absi(deger - al)) + " SL", Color("#7ee0a0") if deger > al else (Color("#f0a8a2") if deger < al else METIN)])
	S.append(["Form", String(fb[4]), METIN]); S.append(["Kondisyon", "%%%d" % int(veri.guncel_kond(o)), METIN]); S.append(["Oynadığı maç", "%d maç" % mac if mac > 0 else "hiç oynamadı", METIN]); S.append(["Ortalama puan", ("%.1f / 10" % (float(o.get("puanToplam", 0)) / mac)) if mac > 0 else "—", METIN])
	var gx: Dictionary = veri.gelisim_ayar
	if benim and int(gx.get("max", 10)) > 0: S.append(["Gelişim", ("+%d güç · en üst seviye" % gb) if gb >= int(gx.get("max", 10)) else "+%d güç · %d/%d XP" % [gb, int(Nitelik.gelisim_xp(o)) % int(gx.get("xpGuc", 100)), int(gx.get("xpGuc", 100))], METIN])
	S.append(["Hız · Şut · Pas", "%s · %s · %s" % [ek.ond(o.get("hiz", 0)), ek.ond(o.get("sut", 0)), ek.ond(o.get("pas", 0))], METIN])
	for x in S:
		var r := HBoxContainer.new(); g.add_child(r); var a := T.yazi(x[0], 16, SOLUK, T.Y5); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(a); r.add_child(T.yazi(x[1], 16, x[2], T.Y7))
	if veri.artirma_aktif(o):
		var ak := VBoxContainer.new(); ak.add_theme_constant_override("separation", 7)
		var kl := func(): return "Açık artırma · kalan " + String(veri.artirma_kalan(o))
		var al2 := T.yazi(kl.call(), 16, Color("#f2c230"), T.Y9); al2.add_to_group("sayac"); al2.set_meta("yz", kl); ak.add_child(al2); ek.teklif_listesi(ak, o)
		if not benim: ak.add_child(_dug("Teklif ver", func():
			if float(veri.kayit.get("para", 0)) < veri.artirma_min(o): _bildir("Bakiyen yetersiz"); return
			P[2].call(); _teklif_sor(id)))
		v.add_child(ek.kutu(ak, Color(0.95, 0.76, 0.19, 0.06), Color(0.95, 0.76, 0.19, 0.4), 18, 14, 12))
	var iln: Dictionary = veri.satis_ilani(o)
	if not iln.is_empty():
		var sy := func(): return "Satışta · %s içinde satılacak" % _sure_bicim(veri.satis_ilani(o).get("kalan", 0.0))
		var sl := T.yazi(sy.call(), 16, Color("#f5c26b"), T.Y8); sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sl.add_to_group("sayac"); sl.set_meta("yz", sy); v.add_child(ek.kutu(sl, Color(0.96, 0.62, 0.04, 0.14), Color(0.96, 0.62, 0.04, 0.4), 15, 12, 10))
	var dn := T.yazi("Değer performansa göre hesaplanır; elle belirlenemez.", 14, SOLUK, T.Y5); dn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(dn)
	if not benim: return
	v.add_child(ek.no_satiri(id))
	var bh := HBoxContainer.new(); bh.add_theme_constant_override("separation", 9); v.add_child(bh)
	var kp := _dug("Bandı çıkar" if bi.get("kaptan", false) else "Kaptan yap", func(): P[2].call(); _kaptan(id)); kp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bh.add_child(kp)
	for hd in ([["yedek", "Yedeğe al"]] if ham.ilk11.has(id) else ([["ilk11", "İlk 11'e al"], ["dis", "Kadro dışı"]] if ham.yedek.has(id) else [["ilk11", "İlk 11'e al"], ["yedek", "Yedeğe al"]])):
		var b := _dug(hd[1], func(): P[2].call(); _yer_degis(id, hd[0]), true); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bh.add_child(b)

func _dug(m: String, f: Callable, ikincil := false, tehlike := false) -> Button:   # .sh-dug
	var b := Button.new(); b.text = m; b.custom_minimum_size = Vector2(0, 56)
	T.dugme_zemin(b, T.kutu(T.S3, 18, Color(0.678, 0.839, 0.769, 0.28), 20, 8) if ikincil else (T.kutu(Color("#c93a32"), 14, Color(0, 0, 0, 0), 20, 8) if tehlike else T.grad(18, 20, 8)), METIN if ikincil else (Color.WHITE if tehlike else T.ACTX), 16)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b

func _baslikli(m: String, ikon: String) -> Array:   # .sh-kart + .sh-kart-bas
	var PV := _panel(T.S, 28, 24, 20); PV[1].add_child(_kart_bas(m, ikon)); return PV

func _yer_degis(id: String, hedef: String):
	var ham: Dictionary = veri.kadro_ham()
	var ilk11: Array = ham.ilk11.map(func(x): return "" if x == id else x)
	var yedek: Array = ham.yedek.filter(func(x): return x != id)
	if hedef == "ilk11":
		var bos := ilk11.find("")
		if bos < 0: _bildir("İlk 11 dolu — önce birini yedeğe al."); return
		ilk11[bos] = id
	elif hedef == "yedek":
		if yedek.size() >= 7: _bildir("Yedek kulübesi dolu (7 kişi)."); return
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
var _forma := {}

func _forma_editor() -> Control:
	if _forma.is_empty(): _forma = veri.forma_taslak()
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14)
	if _forma.is_empty():
		v.add_child(_e("Forma tasarlamak için önce takımının atanması gerekiyor.", 17, SOLUK)); return v
	_bilgi = T.yazi("Tasarımın maçta oyuncularında, tribünde ve Puan Tablosu'nda görünür. Rakibin forması benzerse deplasman forman kullanılır.", 16, SOLUK, T.Y5); _bilgi.clip_text = true; _bilgi.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(_bilgi)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h)
	for yan in [["ic", "İÇ SAHA FORMASI"], ["dep", "DEPLASMAN FORMASI"]]: h.add_child(_forma_kart(yan[0], yan[1]))
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 12); v.add_child(alt)
	var kay := _dug("Kaydet", _forma_kaydet); kay.size_flags_horizontal = Control.SIZE_EXPAND_FILL; alt.add_child(kay)
	if _forma.get("kayitli", false): alt.add_child(_dug("Lig renklerine dön", _forma_sifirla, true))
	alt.add_child(_dug("Vazgeç", func(): _forma = {}; _ac("takim"), true))
	var bs := Control.new(); bs.custom_minimum_size = Vector2(0, 12); v.add_child(bs)
	return v

func _forma_kart(yan: String, baslik: String) -> Control:
	var f: Dictionary = _forma[yan]
	var PV := _baslikli(baslik, ""); PV[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 17); PV[1].add_child(h)
	var op := PanelContainer.new(); op.add_theme_stylebox_override("panel", T.kutu(Color(1, 1, 1, 0.05), 20, Color(0, 0, 0, 0), 14, 14)); op.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; h.add_child(op)
	var on := FormaCiz.new(); on.f = f; on.custom_minimum_size = Vector2(135, 140); op.add_child(on)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 11); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	for alan in [["a", "Ana renk"], ["b", "İkinci renk"], ["sort", "Şort rengi"]]:
		if alan[0] == "b" and f.desen == "duz": continue
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 67); T.dugme_zemin(b, T.kutu(Color(1, 1, 1, 0.05), 17, T.BR, 14, 6), METIN, 16); v.add_child(b)
		var bh := HBoxContainer.new(); bh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); bh.offset_left = 14; bh.offset_right = -16; bh.add_theme_constant_override("separation", 14); bh.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(bh)
		var rk := Panel.new(); rk.custom_minimum_size = Vector2(43, 43); rk.size_flags_vertical = Control.SIZE_SHRINK_CENTER; rk.mouse_filter = Control.MOUSE_FILTER_IGNORE; rk.add_theme_stylebox_override("panel", T.kutu(Color.html(f[alan[0]]), 13, Color(1, 1, 1, 0.3), 0, 0)); bh.add_child(rk)
		var iv := VBoxContainer.new(); iv.alignment = BoxContainer.ALIGNMENT_CENTER; iv.add_theme_constant_override("separation", -2); iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; iv.mouse_filter = Control.MOUSE_FILTER_IGNORE; bh.add_child(iv)
		iv.add_child(T.yazi(alan[1], 17, Color(METIN, 0.7), T.Y7)); iv.add_child(T.yazi(String(f[alan[0]]).to_upper(), 16, METIN, T.Y7))
		bh.add_child(T.ikon_svg("kalem", 17, Color(METIN, 0.7)))
		b.pressed.connect(_palet_ac.bind(yan, alan[0], ("İç saha" if yan == "ic" else "Deplasman") + " · " + alan[1]))
	PV[1].add_child(_dug("Galeriden renk al", func(): ek.galeriden(yan), true))
	var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 9); g.add_theme_constant_override("v_separation", 9); PV[1].add_child(g)
	for d in FORMA_DESEN:
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 82); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var sec: bool = f.desen == d[0]
		T.dugme_zemin(b, T.kutu(Color(VURGU2, 0.16) if sec else Color(1, 1, 1, 0.045), 14, Color(VURGU2, 0.8) if sec else T.BR, 6, 6), METIN, 16)
		var iv := VBoxContainer.new(); iv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); iv.offset_top = 8; iv.offset_bottom = -4; iv.add_theme_constant_override("separation", 0); iv.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(iv)
		var kf := FormaCiz.new(); kf.f = {"a": f.a, "b": f.b, "sort": f.sort, "desen": d[0]}; kf.custom_minimum_size = Vector2(0, 40); kf.mouse_filter = Control.MOUSE_FILTER_IGNORE; iv.add_child(kf)
		var l := T.yazi(d[1], 17, Color(METIN, 0.8), T.Y5); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; iv.add_child(l)
		b.pressed.connect(func(): get_tree().call_group("ses", "tus"); _forma[yan]["desen"] = d[0]; _ac("takim")); g.add_child(b)
	return PV[0]

func _palet_ac(yan: String, alan: String, baslik: String): ek.renk_ara(baslik, String(_forma[yan][alan]), func(h: String): _renk_sec(yan, alan, h))

func _renk_sec(yan: String, alan: String, hx: String):
	_forma[yan][alan] = hx.to_lower()
	_ac("takim")

func _forma_kaydet():
	if _mesgul: return
	_mesgul = true; _bilgi.text = "Kaydediliyor…"
	var ic: Dictionary = _forma.ic.duplicate(); var dep: Dictionary = _forma.dep.duplicate()
	var ok: bool = await veri.forma_yaz(ic, dep)
	_mesgul = false
	if ok: _forma = {}
	_ac("takim")
	if ok: _bildir("Forma kaydedildi")
	else: _bilgi.text = "" if ok else "Forma kaydedilemedi (bağlantı ya da izin sorunu)."

func _forma_sifirla():
	if _mesgul or not await _onay("Lig renklerine dön", [], "Kendi tasarımın silinecek, yöneticinin lig renklerine dönülecek.", "Dön"): return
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

# ── Transferler (adım 7c-1) — saha.html _transferHtml: Satın al · Oyuncularını sat · Piyasa ──
var _tr_alt := "al"
var _trs := {"g": "", "yeter": false, "ara": "", "sira": "guc"}
var _trs_oku := false
var _trs_no := 0
func _trs_degis(k: String, t, l: VBoxContainer):   # yazarken süzülür; klavye kapanmasın diye yalnız liste yenilenir
	_trs[k] = t; ayarlar.yaz("trSuzgec", _trs.duplicate()); _trs_no += 1; var n := _trs_no
	await get_tree().create_timer(0.3).timeout
	if n == _trs_no and is_instance_valid(l):
		for c in l.get_children(): c.queue_free()
		_tr_al_liste(l)
var _piyasa := []
var _piyasa_ts := 0.0

func _transfer() -> Control:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14)
	var ah := HBoxContainer.new(); v.add_child(ah); ah.add_child(_alt_sekme([["al", "Satın al"], ["sat", "Oyuncularını sat"], ["piyasa", "Piyasa"]], _tr_alt, func(k): _tr_alt = k; _kay_y["takim"] = 0; _ac("takim"), 110))
	_bilgi = T.yazi("", 15, SOLUK)
	if not veri.kendi_kadro_var():
		v.add_child(_e("Transfer için hesabınla giriş yapmalısın.", 16, SOLUK)); return v
	var l := VBoxContainer.new(); l.add_theme_constant_override("separation", 14); v.add_child(l)
	match _tr_alt:
		"al": _tr_al(l, v)
		"sat": _tr_sat(l)
		_: _tr_piyasa(l)
	if _bilgi.get_parent() == null: v.add_child(_bilgi)
	return v

# .sh-satir: avatar + ad/alt + fiyat rozeti + düğme
func _satir(metin: String, alt: String, rozet: String, dugme: String, f: Callable, aktif := true, rozet_renk := METIN, o = null, ikincil := false, yan := [], ekst := {}) -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(T.S2, 14, Color(0, 0, 0, 0), 16, 10))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); p.add_child(h)
	if o is Dictionary: h.add_child(_avatar(o, 47))
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 0); v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v)
	var ars: bool = metin.contains("⚖"); var uh := HBoxContainer.new(); uh.add_theme_constant_override("separation", 6); v.add_child(uh)
	var a := T.yazi(metin.get_slice("   ⚖", 0), 18, METIN, T.Y7); uh.add_child(a)
	if ekst.has("yer"):   # sahaKadroRozet: oyuncu ilk 11'de mi, yedekte mi, kadro dışı mı
		var kd: Array = _kadro_yeri(ekst.yer); var kr := PanelContainer.new(); kr.mouse_filter = MOUSE_FILTER_IGNORE; kr.add_theme_stylebox_override("panel", T.kutu(Color(kd[1], 0.15), 9, Color(kd[1], 0.4), 9, 1)); kr.add_child(T.yazi(kd[0], 14, kd[1], T.Y8)); uh.add_child(kr)
	if ekst.has("id"):   # satıra dokununca oyuncu bilgisi (kaydırma sayılmaz)
		p.mouse_filter = MOUSE_FILTER_PASS
		p.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
				if e.pressed:   # satırdaki düğmeye basılınca oyuncu bilgisi de açılmasın (iki pencere üst üste geliyordu)
					p.remove_meta("bas") if p.has_meta("bas") else null
					if not p.find_children("*", "Button", true, false).any(func(d): return d.get_global_rect().grow(4).has_point(e.global_position)): p.set_meta("bas", e.global_position)
				elif p.has_meta("bas") and e.global_position.distance_to(p.get_meta("bas")) < 12.0: p.remove_meta("bas"); get_tree().call_group("ses", "tus"); _oyuncu_detay(ekst.id))
	if ars:
		var ap := PanelContainer.new(); ap.add_theme_stylebox_override("panel", T.kutu(Color("#ffd84a", 0.16), 7, Color(0, 0, 0, 0), 9, 1)); var ai := HBoxContainer.new(); ai.add_theme_constant_override("separation", 5); ap.add_child(ai); ai.add_child(T.ikon("terazi", 15, Color("#f2c230"))); ai.add_child(T.yazi("Açık artırma", 16, Color("#f2c230"), T.Y8)); uh.add_child(ap)
	for i in alt.split("\n").size():
		var s1: String = alt.split("\n")[i]
		if s1 == "": continue
		var al := T.yazi(s1, 15, Color("#f5c26b") if i > 0 else SOLUK, T.Y5 if i == 0 else T.Y7); al.clip_text = true; al.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; v.add_child(al)
		if i == 0 and ekst.has("sayac"): al.add_to_group("sayac"); al.set_meta("yz", ekst.sayac)
	if rozet != "": var rp := T.yazi(rozet, 24, rozet_renk, T.B7); rp.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(rp)
	if yan.size() == 3:   # yan düğme (Karşılaştır)
		var y := _dug("", yan[2], true); y.tooltip_text = yan[1]; y.custom_minimum_size = Vector2(56, 56); y.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var yi := T.ikon(yan[0], 22, METIN); yi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); yi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; yi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; yi.mouse_filter = Control.MOUSE_FILTER_IGNORE; y.add_child(yi); h.add_child(y)
	if dugme != "":
		var b := _dug(dugme, f if aktif else func(): pass, ikincil or not aktif); b.disabled = not aktif; b.custom_minimum_size = Vector2(62, 56); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if not aktif: b.modulate.a = 0.55
		h.add_child(b)
	return p

func _kadro_yeri(id: String) -> Array:   # sahaKadroDurumu: [ad, renk, satılınca ne olur]
	var h: Dictionary = veri.kadro_ham()
	if h.ilk11.has(id): return ["İlk 11", Color("#34b36b"), "Satış tamamlanınca ilk 11'deki yeri boş kalır."]
	if h.yedek.has(id): return ["Yedek", Color("#3d8ee8"), "Satış tamamlanınca yedek kulübesinden çıkar."]
	return ["Kadro dışı", Color("#8a96a3"), ""]
var _sayac_t := 0.0
func _sayaclar(dt: float):   # satış ve açık artırma geri sayımları saniyede bir akar
	_sayac_t += dt
	if _sayac_t < 1.0 or not is_visible_in_tree(): return
	_sayac_t = 0.0
	for l in get_tree().get_nodes_in_group("sayac"): if is_instance_valid(l) and l.has_meta("yz"): l.text = l.get_meta("yz").call()

func _girdi(ipucu: String, deger: String, gen: float, f: Callable, sayi := false) -> LineEdit:   # .sh-girdi
	var g := LineEdit.new(); g.placeholder_text = ipucu; g.text = deger; g.custom_minimum_size = Vector2(gen, 50); g.clear_button_enabled = false
	for k in ["normal", "focus", "read_only"]: g.add_theme_stylebox_override(k, T.kutu(T.S2, 12, VURGU if k == "focus" else T.BR, 15, 8))
	g.add_theme_font_override("font", T.Y5); g.add_theme_font_size_override("font_size", 18); g.add_theme_color_override("font_color", METIN); g.add_theme_color_override("font_placeholder_color", Color(METIN, 0.5))
	if sayi: g.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	g.text_submitted.connect(f); g.focus_exited.connect(func(): if g.text != deger: f.call(g.text)); return g

func _kart_bas(m: String, ikon := "") -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
	if ikon != "": var il := T.ikon(ikon, 20, SOLUK); h.add_child(il)
	h.add_child(T.yazi(m.substr(0, 1) + m.substr(1).replace("İ", "i").replace("I", "ı").to_lower() if m == T.buyuk(m) else m, 24, METIN, T.B7)); return h

func _tr_al(l: VBoxContainer, dis: VBoxContainer):
	# süzgeç (saha.html _trSuzgecHtml): cihazda saklanır
	if not _trs_oku: _trs_oku = true; var ks = ayarlar.al("trSuzgec", {}); if ks is Dictionary: _trs.merge(ks, true)
	else: ayarlar.yaz("trSuzgec", _trs.duplicate())
	var sz: HBoxContainer = dis.get_child(0); sz.add_theme_constant_override("separation", 6); var szb := Control.new(); szb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sz.add_child(szb)
	for g in [["", "Tümü"], ["0", "KL"], ["1", "DEF"], ["2", "OS"], ["3", "FV"]]: sz.add_child(_cip(g[1], _trs.g == g[0], func(): _trs.g = g[0]; _ac("takim")))
	sz.add_child(_cip("Param yeter", _trs.yeter, func(): _trs.yeter = not _trs.yeter; _ac("takim")))
	sz.get_child(0).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s2 := HBoxContainer.new(); s2.add_theme_constant_override("separation", 9); dis.add_child(s2); dis.move_child(s2, 1)
	var ara := _girdi("Oyuncu ara", _trs.ara, 160, func(_t): pass); ara.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s2.add_child(ara); ara.text_changed.connect(func(t): _trs_degis("ara", t, l))
	for x in [["Güç min", "min"], ["Fiyat max", "max"]]: var gi := _girdi(x[0], str(_trs.get(x[1], "")), 228, func(_t): pass, true); s2.add_child(gi); gi.text_changed.connect(func(t): _trs_degis(x[1], t, l))
	var sr := OptionButton.new(); sr.custom_minimum_size = Vector2(240, 50); T.dugme_zemin(sr, T.kutu(T.S2, 12, T.BR, 16, 8), METIN, 17, T.Y6)
	for x in [["guc", "Güce göre"], ["ucuz", "Ucuzdan pahalıya"], ["pahali", "Pahalıdan ucuza"], ["ad", "Ada göre"]]: sr.add_item(x[1]); sr.set_item_metadata(sr.item_count - 1, x[0])
	for i in sr.item_count: if sr.get_item_metadata(i) == _trs.sira: sr.select(i)
	sr.get_popup().add_theme_font_size_override("font_size", 18); sr.item_selected.connect(func(i): _trs.sira = sr.get_item_metadata(i); _ac("takim")); s2.add_child(sr)
	_tr_al_liste(l)

# Türkçe alfabe sırası: her harf alfabedeki yerine göre anahtara çevrilir
func _tr_sira(ad: String) -> String:
	var o := ""
	for c in veri.tr_kucuk(ad.strip_edges()): var i := "abcçdefgğhıijklmnoöpqrsştuüvwxyz".find(c); o += c if i < 0 else String.chr(0x4000 + i)
	return o
func _tr_al_liste(l: VBoxContainer):
	var para := float(veri.kayit.get("para", 0))
	var ids: Array = veri.havuz.keys().filter(func(id): var o = veri.havuz[id]; return o is Dictionary and (o.get("sahip") == null or String(o.sahip) == "") and o.get("satista", false))
	var q: String = veri.tr_kucuk(_trs.ara.strip_edges())
	var liste: Array = ids.filter(func(id):
		var o: Dictionary = veri.havuz[id]
		if _trs.g != "" and str(KadroEsitleM.mevki_grup(o.get("mevki", ""))) != _trs.g: return false
		if q != "" and not veri.tr_kucuk(String(o.get("ad", ""))).contains(q): return false
		if _trs.yeter and float(o.get("fiyat", 0)) > para: return false
		if float(_trs.get("min", "0")) > 0 and float(o.get("guc", 0)) < float(_trs["min"]): return false
		if float(_trs.get("max", "0")) > 0 and float(o.get("fiyat", 0)) > float(_trs["max"]): return false
		return true)
	var H: Dictionary = veri.havuz
	match _trs.sira:
		"ucuz": liste.sort_custom(func(a, b): return float(H[a].get("fiyat", 0)) < float(H[b].get("fiyat", 0)))
		"pahali": liste.sort_custom(func(a, b): return float(H[a].get("fiyat", 0)) > float(H[b].get("fiyat", 0)))
		"ad": liste.sort_custom(func(a, b): return _tr_sira(String(H[a].get("ad", ""))) < _tr_sira(String(H[b].get("ad", ""))))
		_: liste.sort_custom(func(a, b): return float(H[a].get("guc", 0)) > float(H[b].get("guc", 0)))
	var KP := _baslikli("Satıştaki oyuncular · %d/%d" % [liste.size(), ids.size()], ""); l.add_child(KP[0]); l = KP[1]
	if ids.is_empty(): l.add_child(_e("Şu an satışta oyuncu yok. Havuzda okunan kayıt: %d · sahipli: %d" % [veri.havuz.size(), veri.havuz.values().filter(func(x): return x is Dictionary and x.get("sahip") != null and String(x.sahip) != "").size()], 15, SOLUK)); return
	if liste.is_empty(): l.add_child(_e("Süzgece uyan oyuncu yok.", 15, SOLUK)); return
	for id in liste:
		var o: Dictionary = H[id]
		if veri.artirma_aktif(o):   # saha.html _artirmaSatirHtml
			var t = o.artirma.get("teklif"); var benim: bool = t is Dictionary and String(t.get("u", "")) == veri.profil
			var mn: float = veri.artirma_min(o); var yeter_a: bool = para >= mn and veri.simdi_ms() < float(o.artirma.bitis)
			var ust_t := ("En yüksek: %s · %s SL%s" % [String(t.get("ad", "")).substr(0, 22), _binlik(int(t.get("tutar", 0))), " (sen)" if benim else ""]) if t is Dictionary else ("Başlangıç: %s SL · henüz teklif yok" % _binlik(int(o.artirma.get("bas", 0))))
			ust_t += ek.diger_teklif(o)
			var kl := func(): return "%s · güç %d · kalan %s" % [o.get("mevki", ""), int(o.get("guc", 0)), veri.artirma_kalan(o)]
			l.add_child(_satir(String(o.get("ad", "")) + "   ⚖ Açık artırma", kl.call() + "\n" + ust_t, "",
				"Önde" if benim else ("Teklif %s" % _binlik(int(mn)) if yeter_a else "Yetersiz"), _teklif_sor.bind(id), yeter_a and not benim, METIN, o, false, [], {"id": id, "sayac": kl})); continue
		var fiyat := float(o.get("fiyat", 0))
		var yeter := para >= fiyat
		l.add_child(_satir(String(o.get("ad", "")), "%s · güç %d%s" % [o.get("mevki", ""), int(o.get("guc", 0)), (" · %d maç" % int(o.macSayisi)) if float(o.get("macSayisi", 0)) > 0 else ""],
			"%s SL" % _binlik(int(fiyat)), "Al" if yeter else "Yetersiz", _al_sor.bind(id), yeter, METIN, o, false, ["terazi", "Karşılaştır", ek.karsilastir.bind(id)], {"id": id}))

func _al_sor(id: String):
	if not veri.askida().is_empty(): _bildir(veri.aski_metni()); return
	var o: Dictionary = veri.havuz[id]
	var fiyat := float(o.get("fiyat", 0)); var para := float(veri.kayit.get("para", 0))
	var kayip: int = veri.katilim_kaybi(fiyat, o.get("guc"))
	var ok: bool = await _onay("Sözleşme · " + String(o.get("ad", "")), [["Mevki · güç", "%s · %d" % [o.get("mevki", ""), int(o.get("guc", 0))]], ["Bonservis bedeli", "%s SL" % _binlik(int(fiyat))],
		["Takıma katılınca değeri", "%s SL (-%d)" % [_binlik(int(max(0.0, fiyat - kayip))), int(min(kayip, fiyat))]], ["Bakiyen (imzadan sonra)", "%s SL" % _binlik(int(para - fiyat))],
		["Oynadığı maç", ("%d maç" % int(o.macSayisi)) if float(o.get("macSayisi", 0)) > 0 else "henüz yok"]],
		"Değeri, takımında oynadıkça performansına göre yükselir ya da düşer. Bu oyuncuyla sözleşme imzalansın mı?", "Evet", false, _al_kart(o))
	if ok: await _islem(func():
		var r: Dictionary = await veri.satin_al(id)
		if not r.ok and _main: _main.hizmet.kayit("saha_oyun", "uyari", "satinAlma: " + String(r.mesaj).left(80), {"oyuncu": id, "fiyat": fiyat})
		return r)
func _al_kart(o: Dictionary) -> Control:   # sözleşme penceresinde oyuncunun görseli
	var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 14); h.add_child(_avatar(o, 72))
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 0); h.add_child(v); v.add_child(T.yazi(String(o.get("ad", "")), 21, METIN, T.Y9)); v.add_child(T.yazi("%s · güç %d" % [o.get("mevki", ""), int(o.get("guc", 0))], 15, SOLUK, T.Y6)); return h

func _tr_sat(l: VBoxContainer):
	var H: Dictionary = veri.havuz; var P: String = veri.profil
	var benim: Array = H.keys().filter(func(id): return H[id] is Dictionary and String(H[id].get("sahip", "")) == P and not H[id].get("baslangic", false))
	var bas: Array = H.keys().filter(func(id): return H[id] is Dictionary and String(H[id].get("sahip", "")) == P and H[id].get("baslangic", false))
	if benim.is_empty() and bas.is_empty(): l.add_child(_e("Kadronda oyuncu yok.", 15, SOLUK)); return
	var satista: Array = benim.filter(func(id): return not veri.satis_ilani(H[id]).is_empty())
	var bosta: Array = benim.filter(func(id): return veri.satis_ilani(H[id]).is_empty())
	if satista.size() > 0:
		var K1 := _baslikli("Satışta", ""); l.add_child(K1[0])
		for id in satista:
			var o1: Dictionary = H[id]; var il: Dictionary = veri.satis_ilani(o1)
			var yz1 := func():
				var i2: Dictionary = veri.satis_ilani(o1)
				return "%s içinde satılacak · %s SL" % [_sure_bicim(i2.get("kalan", 0.0)), _binlik(int(il.fiyat))]
			K1[1].add_child(_satir(String(o1.get("ad", "")), yz1.call(), "", "İptal", _iptal.bind(id), true, METIN, o1, true, [], {"id": id, "yer": id, "sayac": yz1}))
	if (bosta.size() > 0 or bas.size() > 0) and veri.satis_kilitli():
		var k := _e("Oyuncu satışı kapalı: kadronda %d oyuncu var; maça çıkmak için en az %d oyuncu (11 ilk + 7 yedek) gerekir. Yeni oyuncu al%s; satış yeniden açılır." % [veri.kalan_oyuncu(), veri.KADRO_EN_AZ, " ya da satıştaki bir oyuncunun ilanını iptal et" if satista.size() > 0 else ""], 14, Color("#f5c26b"))
		k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_child(k)
	var kilit: bool = veri.satis_kilitli()
	if bosta.size() > 0:
		var K2 := _baslikli("Satılabilir oyuncular", ""); l.add_child(K2[0])
		bosta.sort_custom(func(a, b): return veri.satis_degeri(H[a]) > veri.satis_degeri(H[b]))
		for id in bosta:
			var o: Dictionary = H[id]; var f: int = veri.satis_degeri(o); var mac := int(o.get("macSayisi", 0))
			var fark := f - int(o.get("alisFiyat", 0))
			K2[1].add_child(_satir(String(o.get("ad", "")), "%s · güç %d · alış %s SL · %s" % [o.get("mevki", ""), int(o.get("guc", 0)) + Nitelik.gelisim_bonus(o, veri.gelisim_ayar), _binlik(int(o.get("alisFiyat", 0))), ("%d maç, ortalama %.1f" % [mac, float(o.get("puanToplam", 0)) / mac]) if mac > 0 else "hiç maç oynamadı"],
				"%s SL" % _binlik(f), "Satışa çıkar", _sat_sor.bind(id), not kilit, Color("#a8e0b4") if fark > 0 else (Color("#f0a8a2") if fark < 0 else METIN), o, false, [], {"id": id, "yer": id}))
		K2[1].add_child(_e("Fiyatı sen belirlemezsin: değer, oyuncunun maç performansından hesaplanır.", 13, SOLUK))
	if bas.size() > 0:
		var K3 := _baslikli("Başlangıç kadrosu", ""); l.add_child(K3[0])
		bas.sort_custom(func(a, b): return float(H[a].get("guc", 0)) > float(H[b].get("guc", 0)))
		for id in bas:
			K3[1].add_child(_satir(String(H[id].get("ad", "")), "%s · güç %d" % [H[id].get("mevki", ""), int(H[id].get("guc", 0)) + Nitelik.gelisim_bonus(H[id], veri.gelisim_ayar)], "0 SL", "Çıkar", _sat_sor.bind(id), not kilit, METIN, H[id], true, [], {"id": id, "yer": id}))
		K3[1].add_child(_e("Başlangıç oyuncuları SL kazandırmaz; çıkarma işlemi anında yapılır, geri sayım yoktur.", 13, SOLUK))

# saha.html artirmaTeklif penceresi
func _teklif_sor(id: String):
	if not veri.askida().is_empty(): _bildir(veri.aski_metni()); return
	var o: Dictionary = veri.havuz[id]
	var mn: float = veri.artirma_min(o); var para := float(veri.kayit.get("para", 0))
	var ek := VBoxContainer.new(); ek.add_theme_constant_override("separation", 4)
	self.ek.teklif_listesi(ek, o)
	var sp := SpinBox.new(); sp.min_value = mn; sp.max_value = max(mn, para); sp.step = max(1.0, float(o.artirma.get("adim", 1))); sp.value = mn; sp.suffix = "SL"
	var sh := HBoxContainer.new(); sh.add_theme_constant_override("separation", 10); ek.add_child(sh); var sy := T.yazi("", 30, T.PARA, T.B7); sy.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var yz := func(_x = 0): sy.text = _binlik(int(sp.value)) + " SL"
	sp.value_changed.connect(yz); yz.call()
	var ek_ := _dug("−", func(): sp.value -= sp.step, true); ek_.custom_minimum_size = Vector2(72, 52); var ar := _dug("+", func(): sp.value += sp.step, true); ar.custom_minimum_size = Vector2(72, 52); sh.add_child(ek_); sh.add_child(sy); sh.add_child(ar)
	var ok: bool = await _onay("Açık artırma · " + String(o.get("ad", "")), [["En az teklif", "%s SL" % _binlik(int(mn))], ["Kalan süre", veri.artirma_kalan(o)], ["Bakiyen", "%s SL" % _binlik(int(para))]],
		"Süre bitince en yüksek teklifi veren oyuncuyu alır; bedel o an bakiyesinden düşer.", "Teklif ver", false, ek)
	var tutar: float = sp.value; sp.free()
	if ok: await _islem(veri.artirma_teklif.bind(id, tutar))

func _sure_bicim(ms: float) -> String:
	var sn := int(max(0.0, ms) / 1000.0)
	return "%d:%02d:%02d" % [sn / 3600, (sn % 3600) / 60, sn % 60]

func _sat_sor(id: String):
	if not veri.askida().is_empty(): _bildir(veri.aski_metni()); return
	var o: Dictionary = veri.havuz[id]
	if o.get("baslangic", false):
		var ilk: bool = veri.kadro_ham().ilk11.has(id)
		if await _onay("Kadrodan çıkar · " + String(o.get("ad", "")), [["Değer", "0 SL (başlangıç kadrosu)"]],
			"Başlangıç kadrosundan geldiği için SL kazandırmaz. İşlem anında yapılır, geri alınamaz." + (" Oyuncu ilk 11'inde: yeri boş kalır." if ilk else ""), "Çıkar", true):
			await _islem(veri.baslangic_cikar.bind(id))
		return
	var f: int = veri.satis_degeri(o)
	if await _onay("Satışa çıkar · " + String(o.get("ad", "")), [["Kadrodaki yeri", _kadro_yeri(id)[0]], ["Satış değeri", "%s SL" % _binlik(f)], ["Alış fiyatı", "%s SL" % _binlik(int(o.get("alisFiyat", 0)))],
		["Oynadığı maç", ("%d maç" % int(o.macSayisi)) if float(o.get("macSayisi", 0)) > 0 else "hiç oynamadı"]], "1 saat içinde satılır; o süre içinde iptal edebilirsin.%s Bu oyuncu satışa çıkarılsın mı?" % (("\n%s: %s\n" % [_kadro_yeri(id)[0], _kadro_yeri(id)[2]]) if _kadro_yeri(id)[2] != "" else ""), "Satışa çıkar"):
		await _islem(veri.satisa_cikar.bind(id))

func _iptal(id: String): await _islem(veri.satis_iptal.bind(id))

func _islem(s: Callable) -> void:   # işlev bağlanarak verilir: çağrılmış hâli verilince Godot sonucu beklemeden keser, liste yenilenmezdi
	_mesgul = true
	if _bilgi: _bilgi.text = "İşleniyor…"
	var r: Dictionary = await s.call()
	_mesgul = false
	tazele()
	if _bilgi: _bilgi.text = r.mesaj
	_bildir(String(r.mesaj))   # sonuç listenin altında kalıp görünmüyordu

func _tr_piyasa(l: VBoxContainer):
	if Time.get_unix_time_from_system() - _piyasa_ts > 20.0:
		_piyasa_ts = Time.get_unix_time_from_system()
		_piyasa_yukle()
	var L: Array = _piyasa; var hafta: float = veri.simdi_ms() - 7 * 864e5
	var pahali = L.filter(func(x): return x.get("tur") == "alis" and float(x.ts) > hafta)
	pahali.sort_custom(func(a, b): return float(a.get("tutar", 0)) > float(b.get("tutar", 0)))
	var karli = L.filter(func(x): return x.get("tur") == "satis" and float(x.ts) > hafta and float(x.get("alis", 0)) > 0)
	karli.sort_custom(func(a, b): return float(a.tutar) - float(a.alis) > float(b.tutar) - float(b.alis))
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 10); l.add_child(ust)
	for k in [["Haftanın en pahalı transferi", pahali, false], ["Haftanın en kârlı satışı", karli, true]]:
		var x = k[1][0] if k[1].size() > 0 else null
		var c := _satir(k[0], ("%s · %s SL · %s" % [x.get("oyuncu", ""), _binlik(int(x.tutar)) if not k[2] else "+" + _binlik(int(float(x.tutar) - float(x.alis))), x.get("kim", "")]) if x != null else "Bu hafta henüz yok", "", "", Callable())
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(c)
	var H: Dictionary = veri.havuz
	var deger := []
	for id in H:
		var o = H[id]
		if o is Dictionary and String(o.get("sahip", "")) != "" and float(o.get("alisFiyat", 0)) > 0:
			var d: int = veri.satis_degeri(o) - int(o.alisFiyat)
			if d > 0: deger.append([o, d, id])
	deger.sort_custom(func(a, b): return a[1] > b[1])
	if deger.size() > 0:
		var K4 := _baslikli("En çok değer kazananlar", ""); l.add_child(K4[0])
		for x in deger.slice(0, 5): K4[1].add_child(_satir(String(x[0].get("ad", "")), "%s · alış %s SL" % [x[0].get("mevki", ""), _binlik(int(x[0].alisFiyat))], "+%s SL" % _binlik(x[1]), "", Callable(), true, Color("#a8e0b4"), x[0], false, [], {"id": x[2]}))
	var K5 := _baslikli("Son hareketler", ""); l.add_child(K5[0]); l = K5[1]
	if L.is_empty(): l.add_child(_e("Henüz transfer hareketi yok." if _piyasa_ts > 0 else "Yükleniyor…", 15, SOLUK))
	for x in L.slice(0, 30):
		var al: bool = x.get("tur") == "alis"
		l.add_child(_satir("%s %s: %s" % [x.get("kim", ""), "aldı" if al else "sattı", x.get("oyuncu", "")], "%s%s · %s" % [x.get("mevki", ""), (" · güç %d" % int(x.guc)) if float(x.get("guc", 0)) > 0 else "", _once(float(x.ts))], "%s SL" % _binlik(int(x.get("tutar", 0))), "", Callable(), true, Color("#a8e0b4") if al else Color("#f0a8a2")))

func _piyasa_yukle():
	_piyasa = await veri.piyasa_oku()
	if sekme == "takim" and _alt == "transfer" and _tr_alt == "piyasa": _ac("takim")

func _once(ts: float) -> String:
	var d: float = max(0.0, veri.simdi_ms() - ts) / 1000.0
	if d < 60: return "az önce"
	if d < 3600: return "%d dk önce" % int(d / 60)
	if d < 86400: return "%d sa önce" % int(d / 3600)
	return "%d gün önce" % int(d / 86400)

# Onay penceresi (saha.html sahaSoru): başlık, bilgi satırları, soru, evet/hayır → bool
signal _onay_sonuc(v: bool)
func _onay(baslik: String, satirlar: Array, soru: String, evet: String, tehlikeli := false, ek: Control = null) -> bool:
	var kok := Control.new(); kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(kok)
	var perde := ColorRect.new(); perde.color = Color(0, 0, 0, 0.62); perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); kok.add_child(perde)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); kok.add_child(cc)
	var p := PanelContainer.new(); var z := T.kutu(T.S, 25, T.BR, 28, 24, 0.5); z.shadow_size = 28; p.add_theme_stylebox_override("panel", z); p.custom_minimum_size = Vector2(520, 0); cc.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 11); p.add_child(v)
	v.add_child(T.yazi(baslik, 30, METIN, T.B7))
	for s2 in satirlar:
		var h := HBoxContainer.new(); v.add_child(h)
		var a := T.yazi(s2[0], 17, SOLUK, T.Y5); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); h.add_child(T.yazi(s2[1], 17, METIN, T.Y8))
	if ek != null: v.add_child(ek)
	var q := T.yazi(soru, 17, Color(METIN, 0.85), T.Y5); q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; q.custom_minimum_size = Vector2(460, 0); v.add_child(q)
	var dh := HBoxContainer.new(); dh.add_theme_constant_override("separation", 12); v.add_child(dh)
	var hy := _dug("Vazgeç", func(): emit_signal("_onay_sonuc", false), true); hy.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hy.visible = evet != "Tamam"; dh.add_child(hy)
	var ev := _dug(evet, func(): emit_signal("_onay_sonuc", true), false, tehlikeli); ev.size_flags_horizontal = Control.SIZE_EXPAND_FILL; dh.add_child(ev)
	set_meta("onay_acik", kok)
	var r: bool = await _onay_sonuc
	kok.queue_free(); remove_meta("onay_acik")
	return r

# ── Antrenman (saha.html ile aynı sıra; çalışmayanlar sonraki adımlarda açılır) ──
func _antrenman() -> Control:
	var kay := _kaydir(); var v: VBoxContainer = kay.get_child(0); v.add_theme_constant_override("separation", 14)
	v.add_child(_ant_kart("egitim", "Kontrol eğitimi", "Adım adım oynayarak öğren: hareket, koşu, pas, çalım, şut, aşırtma, duran top", func(): emit_signal("mac_baslat", "ant:egitim"), true))
	var A := {"sut": ["Şut", "Kaleciyle karşı karşıya, ceza sahası çevresinden"], "serbest": ["Serbest vuruş", "Baraj kurulu, farklı mesafelerden"],
		"korner": ["Korner", "Köşe vuruşu ve ceza sahasında toplanma"], "penalti": ["Penaltı vuruşu", "Noktadan, kaleciye karşı"], "kurtaris": ["Penaltı kurtarma", "Kaleyi sen korursun"],
		"hedefSut": ["Şut isabeti", "Kalede beliren hedefi vur; 10 şutluk seride puan topla"], "kafa": ["Kafa vuruşu", "Kanattan gelen ortaya zamanında kafa vur; 10 ortada gol say"],
		"savunma": ["Savunma", "Topla gelen rakibi ceza sahasına girmeden durdur"], "pasAlis": ["Pas isabeti", "Parlayan takım arkadaşına doğru pas; isabet ve süre puanı"],
		"slalom": ["Top sürme slalomu", "Kapılardan topla geç; en iyi süren kaydedilir"], "kapiAvi": ["Kapı avı", "Sırayla beliren 8 kapıdan topla geç; süre yarışı"],
		"hizSurus": ["Hızlı top sürme", "Koridordan çıkmadan topla 45 m depar; süre yarışı"], "topKoruma": ["Topu koru", "Karedeki rakibe topu 20 saniye kaptırma"],
		"serbestMac": ["Serbest maç", "Yalnızca kendi 11 oyuncun; pas ve şut çalışması"], "rastgeleMac": ["Rastgele maç", "Ligden rastgele bir takım antrenman amaçlı karşına çıkar"]}
	for grup in [["Beceri", ["sut", "hedefSut", "kafa", "pasAlis", "savunma"]], ["Top sürme", ["slalom", "kapiAvi", "hizSurus", "topKoruma"]], ["Duran toplar", ["serbest", "korner", "penalti", "kurtaris"]], ["Maç", ["serbestMac", "rastgeleMac"]]]:
		v.add_child(T.yazi(grup[0], 24, METIN, T.B7))
		var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 14); v.add_child(g)
		for m in grup[1]: g.add_child(_ant_kart(m, A[m][0], A[m][1], func(): (_ac("rastgele") if m == "rastgeleMac" else emit_signal("mac_baslat", {"serbestMac": "serbest"}.get(m, "ant:" + m)))))
		for i in (3 - grup[1].size() % 3) % 3: var bs := Control.new(); bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(bs)
	var alt := Control.new(); alt.custom_minimum_size = Vector2(0, 14); v.add_child(alt)
	return kay

# RASTGELE MAÇ KURULUMU (saha.html rastgeleKurEkrani): Rakip · Stat · Hava
var _rm := {"rakip": "", "stat": "notr", "hava": ""}
func _rastgele_kur() -> Control:
	var Stad := preload("res://scripts/stadyum.gd")
	if _rm.hava == "": _rm.hava = String(ayarlar.al("hava", "gunduz"))
	var kay := _kaydir(); var v: VBoxContainer = kay.get_child(0); v.add_theme_constant_override("separation", 14)
	var ben: String = veri.benim_takim().get("id", ""); var tk: Array = veri.takimlar.filter(func(t): return t.id != ben); tk.sort_custom(func(a, b): return String(a.ad).naturalnocasecmp_to(String(b.ad)) < 0)
	var bolum := func(ad: String, k: String, L: Array):
		var c := _ayar_kart(ad, v); var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 9); f.add_theme_constant_override("v_separation", 9); c.add_child(f)
		for x in L: f.add_child(_cip(x[1], String(_rm[k]) == String(x[0]), func(): _rm[k] = x[0]; _ac("rastgele")))
		if k == "hava" and _rm.hava == "kar": c.add_child(T.yazi("Karlı havada top turuncu, deseni siyah olur.", 16, SOLUK, T.Y5))
	bolum.call("Rakip", "rakip", [["", "Rastgele"]] + tk.map(func(t): return [t.id, t.ad]))
	bolum.call("Stat", "stat", Stad.TEMALAR.keys().map(func(t): return [t, Stad.TEMALAR[t]]))
	bolum.call("Hava", "hava", [["gunduz", "Gündüz"], ["aksam", "Akşam"], ["gece", "Gece"], ["sisli", "Sisli"], ["yagmur", "Yağmurlu"], ["kar", "Karlı"]])
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 11); v.add_child(h)
	var b := Button.new(); b.text = "Maça başla"; b.icon = T.svg("devam", 22); b.add_theme_constant_override("icon_max_width", 22); b.add_theme_constant_override("h_separation", 10); for k in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]: b.add_theme_color_override(k, T.ACTX)
	b.custom_minimum_size = Vector2(0, 58); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; T.dugme_zemin(b, T.grad(22, 18, 9), T.ACTX, 20); h.add_child(b)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); emit_signal("mac_baslat", "rm:" + JSON.stringify(_rm)))
	var alt := Control.new(); alt.custom_minimum_size = Vector2(0, 14); v.add_child(alt)
	return kay

func _ant_kart(ik: String, baslik: String, alt: String, f: Callable, genis := false) -> Control:   # .sh-bul
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 84 if genis else 96); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	T.dugme_zemin(b, T.kutu(Color("#24371f") if genis else T.S2, 14, Color(VURGU, 0.45) if genis else Color(1, 1, 1, 0.05), 1, 0), METIN, 16); b.add_theme_stylebox_override("pressed", T.kutu(T.S3, 14, Color(VURGU, 0.5), 1, 0))
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call())
	var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 18; h.offset_right = -14; h.add_theme_constant_override("separation", 16); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
	h.add_child(T.ikon_svg(ik, 38, VURGU))
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 1); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(v)
	v.add_child(T.yazi(baslik, 20, METIN, T.Y8))
	var a := T.yazi(alt, 16, Color(METIN, 0.72), T.Y5); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; a.add_theme_constant_override("line_spacing", -1); v.add_child(a)
	return b

# ── Ayarlar (temel; tam liste 11. adımda) ──
# AYARLAR (saha.html sayAyarCiz): Ses · Maç · Dokunmatik kontroller · Görüntü · Hesap. Yalnız Godot sürümünde etkisi olan ayarlar;
# hava, VAR, gol tekrarı, beraberlikte penaltı ve oyuncu talimatları o özellikler gelince eklenir.
const ZORLUK := [[0.9, "Kolay"], [1.0, "Normal"], [1.12, "Zor"]]
const PEN_SECENEK := [["kapali", "Kapalı"], ["arkadas", "Arkadaş maçında"], ["rastgele", "Rastgele / hızlı maçta"], ["hepsi", "İkisinde de"]]
const KAMERA_MODLAR := [["yayin", "Yayın"], ["yakin", "Yakın"], ["arkadan", "Arkadan"], ["kus", "Kuşbakışı"]]
const AGIRLIK := [[-6, "Savunma"], [0, "Dengeli"], [7, "Hücum"]]
const BASKI := [[0, "Düşük"], [7, "Orta"], [13, "Yüksek"]]
const YARDIM := [["tam", "Tam"], ["yari", "Yarı"], ["manuel", "Manuel"]]
const YARDIM_ACIK := {"tam": "Pas ve şut hedefe yönlendirilir", "yari": "Pas yardımlı, şut senin yönünde", "manuel": "Pas da şut da tamamen senin yönünde"}
const SIKLIK := [["az", "Az"], ["normal", "Normal"], ["cok", "Çok"]]
const YAZI_OLCEK := [[0.9, "Küçük"], [1.0, "Normal"], [1.15, "Büyük"], [1.3, "Çok büyük"]]

var _ayar_kay: ScrollContainer
var _ayar_bolum := "ses"
func _ayar_sec(k: String):
	_ayar_bolum = k; _ayar_y = 0
	if is_instance_valid(_ayar_kay): _ayar_kay.scroll_vertical = 0
	_ac("ayarlar")
# Ayar bölümü: yalnız seçili bölüm görünür, satırlar iki sütuna dizilir
func _ayar_bol(anahtar: String, ust: Control) -> Control:
	var g := GridContainer.new(); g.columns = 2; g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_theme_constant_override("h_separation", 12); g.add_theme_constant_override("v_separation", 10); g.visible = anahtar == _ayar_bolum; ust.add_child(g)
	g.child_entered_tree.connect(func(c): if c is Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.custom_minimum_size.x = 300); return g
var _ayar_y := 0
func _ayarlar() -> Control:
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; kay.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_ayar_kay = kay
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kay.add_child(v)
	kay.scroll_vertical = _ayar_y
	(func(): if is_instance_valid(kay): kay.scroll_vertical = _ayar_y).call_deferred()
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 12); v.add_child(ust)
	for x in [["kitap", "Nasıl oynanır?", func(): rehber_ac()], ["egitim", "Kontrol eğitimi", func(): emit_signal("mac_baslat", "ant:egitim")]]:
		var ub := _dug("", x[2], true); ub.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(ub)
		var uh := HBoxContainer.new(); uh.alignment = BoxContainer.ALIGNMENT_CENTER; uh.add_theme_constant_override("separation", 6); uh.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); uh.mouse_filter = Control.MOUSE_FILTER_IGNORE; ub.add_child(uh)
		uh.add_child(T.ikon(x[0], 16, METIN)); uh.add_child(T.yazi(x[1], 17, METIN, T.Y8))
	_bas_orta.add_child(_alt_sekme([["ses", "Ses"], ["mac", "Maç"], ["kontrol", "Kontroller"], ["goruntu", "Görüntü"], ["hesap", "Hesap"]], _ayar_bolum, _ayar_sec, 0))
	ust.visible = _ayar_bolum == "kontrol"
	var ses_k := _ayar_bol("ses", v)
	ses_k.add_child(_ac_kapa("Ses", "Bütün sesler", "ses", true))
	ses_k.add_child(_kayan("Genel düzey", "Bütün seslerin ana düzeyi", "sesSeviye", 0, 100, 5, 70))
	ses_k.add_child(_kayan("Oyun efektleri", "Düdük, vuruş, tribün, tezahürat", "sesEfekt", 0, 100, 5, 100))
	ses_k.add_child(_ac_kapa("Spiker ve yorumcu", "Maçı sesli anlatır ve yorumlar", "spiker", true))
	if _main and _main.ses:
		var sd: Array = _main.ses.kayit_durum(); var hz: bool = sd[1] > 0 and sd[0] >= sd[1]; var sb := _hap("%%%d" % int(_main.ses.indirme * 100) if _main.ses.indirme >= 0.0 else ("Hazır" if hz else ("Yeniden dene" if _main.ses.indirme_hata else "İndir")), hz, func(): if not hz and sd[1] > 0: _main.ses.kayit_indir(); _ac("ayarlar"))
		ses_k.add_child(_ayar_satir("Spiker sesi", ("%d / %d kayıt cihazda" % sd) if sd[1] > 0 else "Kayıtlar internet bağlantısıyla gelir", sb))
		if _main.ses.indirme >= 0.0: _indirme_izle(sb)
	ses_k.add_child(_dongu("Anlatım sıklığı", "Ne kadar sık konuşsunlar", "spkSiklik", SIKLIK, "normal"))
	ses_k.add_child(_dongu("Konuşma hızı", "Spiker ve yorumcunun konuşma temposu", "spkHiz", [["yavas", "Yavaş"], ["normal", "Normal"], ["hizli", "Hızlı"]], "normal"))
	ses_k.add_child(_ac_kapa("Yorumcu", "Spiker konuşur, yorumcu ayrıca açılıp kapanır", "yorumcu", true))
	ses_k.add_child(_kayan("Spiker sesi", "Spiker ve yorumcunun düzeyi", "sesSpiker", 0, 100, 5, 100))
	ses_k.add_child(_kayan("Menü tuş sesi", "Menülerde düğmeye dokunma sesi", "sesTus", 0, 100, 5, 100))
	ses_k.add_child(_ac_kapa("Arka plan müziği", "Menülerde çalar, maçta susar", "muzik", true))
	ses_k.add_child(_kayan("Müzik sesi", "Arka plan müziğinin düzeyi", "sesMuzik", 0, 100, 5, 100))
	var mac_k := _ayar_bol("mac", v)
	mac_k.add_child(_dongu("Zorluk", "Rakip hızı ve isabeti", "zor", ZORLUK, 1.0))
	mac_k.add_child(_dongu("Kamera", "Maçta sağ üstteki kamera düğmesi ya da V tuşu", "kamera", KAMERA_MODLAR, "yayin"))
	var yd: String = ayarlar.al("yardim", "yari")
	mac_k.add_child(_dongu("Kontrol yardımı", YARDIM_ACIK.get(yd, ""), "yardim", YARDIM, "yari"))
	mac_k.add_child(_dongu("Rakip dizilişi", "Yapay zekâ rakibin", "dizB", [["", "Takımın kendi"], ["4-4-2", "4-4-2"], ["5-3-2", "5-3-2"], ["4-3-3", "4-3-3"], ["4-2-3-1", "4-2-3-1"], ["4-3-2-1", "4-3-2-1"]], ""))
	mac_k.add_child(_dongu("Takım ağırlığı", "Takımın saha üzerindeki yeri", "agirlik", AGIRLIK, 0))
	mac_k.add_child(_dongu("Başlangıç baskısı", "Maçta sağ üstteki düğmeyle değişir", "baski", BASKI, 7))
	var fad := func(k: String) -> String: return {"ev": "İç saha", "dep": "Deplasman"}.get(String(ayarlar.al(k, "")), "Otomatik")
	mac_k.add_child(_ayar_satir("Forma renkleri", "Yalnızca senin ekranında: kendi ve rakip forman", _hap("%s / %s" % [fad.call("formaBen"), fad.call("formaRakip")], true, func(): ek.forma_sec())))
	var dk := ""
	if ayarlar.al("dinamikZor", false) and _main and _main.has_method("dinamik_kat"):
		var k: float = _main.dinamik_kat()
		dk = " · şu an " + ("+%%%d güçlü" % int(round((k - 1.0) * 100)) if k > 1.0 else ("-%%%d zayıf" % int(round((1.0 - k) * 100)) if k < 1.0 else "nötr"))
	mac_k.add_child(_ac_kapa("Dinamik zorluk", "Rakip son 5 sonucuna göre ayarlanır" + dk, "dinamikZor", false))
	mac_k.add_child(_dongu("Hava", "Görüntü ve oynanış: yağmurda top kayar, karda yavaşlar, siste uzun pas zorlaşır", "hava", [["gunduz", "Gündüz"], ["aksam", "Akşam üstü"], ["gece", "Gece"], ["sisli", "Sisli"], ["yagmur", "Yağmurlu"], ["kar", "Karlı"]], "gece"))
	mac_k.add_child(_ac_kapa("Hava değişimi", "Bazı maçlarda hava maç içinde yavaş yavaş değişir; spiker önceden haber verir", "havaDegisim", true))
	mac_k.add_child(_ac_kapa("VAR", "Gol, penaltı ve kırmızı kartta video kontrolü (tek kişilik maç)", "var", true))
	var tl = ayarlar.al("talimat", {})
	var tn: int = tl.size() if tl is Dictionary else 0
	var tb := Button.new(); tb.text = ("%d talimat" % tn) if tn > 0 else "Düzenle"; tb.custom_minimum_size = Vector2(110, 40)
	_dugme(tb, YUZEY2, Color(1, 1, 1, 0.12), METIN, 15); tb.pressed.connect(func(): _ac("talimat"))
	mac_k.add_child(_ayar_satir("Oyuncu talimatları", "Bek bindirsin, forvet derine insin… (dizilişteki sıraya göre)", tb))
	mac_k.add_child(_dongu("Penaltı atışları", "Lig dışı maç berabere biterse", "penAtis", PEN_SECENEK, "kapali"))
	mac_k.add_child(_ac_kapa("Gol tekrarı", "Golden sonra yavaş çekim tekrar (Pas ya da Şut ile geçilir)", "tekrar", true))
	var dok_k := _ayar_bol("kontrol", v)
	dok_k.add_child(_kayan("Tuş hassasiyeti", "Yüksek değer, küçük hareketle tam hız", "dokunmaHassas", 50, 200, 10, 100, 100.0))
	dok_k.add_child(_kayan("Parlaklık", "Joystick ve düğmelerin görünürlüğü", "dokSaydam", 15, 100, 5, 100, 100.0))
	dok_k.add_child(_kayan("Boyut", "Joystick ve düğmelerin büyüklüğü", "dokBoyut", 70, 150, 5, 100, 100.0))
	var yb := Button.new(); yb.text = "Kontrol yerleşimini düzenle"; yb.custom_minimum_size = Vector2(0, 42)
	_dugme(yb, YUZEY2, Color(1, 1, 1, 0.18), METIN, 15); yb.pressed.connect(func(): if _main: _main.kontrol_duzen_ac())
	dok_k.add_child(yb)
	var dya := _e("Joystick ve Şut, Pas, Koş, Müdahale, Kay düğmelerini ekranda istediğin yere sürükle.", 14, SOLUK); dya.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dok_k.add_child(dya)
	if not OS.has_feature("mobile") and _ayar_bolum == "kontrol": ek.klavye(v)   # telefonda gösterilmez (kökte de yalnız fare/klavyeli cihazda)
	if _main and _ayar_bolum == "kontrol": preload("res://scripts/menu_kol.gd").ozet(self, _ayar_kart("Konsol kolu", v))
	var gor_k := _ayar_bol("goruntu", v)
	gor_k.add_child(_dongu("Grafik", "Gölge ve kenar yumuşatma kalitesi", "kalite", [["dusuk", "Düşük"], ["orta", "Orta"], ["yuksek", "Yüksek"], ["ultra", "Ultra"]], "orta"))
	if ayarlar.al("kalite", "orta") == "ultra" and RenderingServer.get_current_rendering_method() != "forward_plus": gor_k.add_child(T.yazi("Ultra, oyunu kapatıp yeniden açınca başlar. Güçlü telefon ister; açılmazsa oyun kendiliğinden Yüksek'e döner.", 15, SOLUK, T.Y5))
	gor_k.add_child(_ac_kapa("Otomatik kalite", "Kare hızı düşerse grafik kalitesi kendiliğinden iner", "otoKalite", true))
	gor_k.add_child(_dongu("Yazı boyutu", "Menülerdeki yazıların büyüklüğü (maç ekranı etkilenmez)", "yaziOlcek", YAZI_OLCEK, 1.0))
	gor_k.add_child(_ac_kapa("Radar", "Alt ortadaki mini saha", "radar", true))
	gor_k.add_child(_ac_kapa("FPS göstergesi", "Saniyedeki kare sayısı", "fps", true))
	var hes_k := _ayar_bol("hesap", v)
	var hes := HBoxContainer.new(); hes_k.add_child(hes)
	var hl := _e("Hesap: " + (String(veri.ad) if veri.ad != "" else "—"), 17, METIN); hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hes.add_child(hl)
	var c := Button.new(); c.text = "Çıkış yap"; _dugme(c, YUZEY2, Color(1, 1, 1, 0.25), METIN); c.pressed.connect(func(): if await _onay("Çıkış yap", [], "Hesabından çıkış yapılsın mı?", "Çıkış yap", true): emit_signal("cikis_istendi")); hes.add_child(c)
	var gbb := Button.new(); gbb.text = "Geri bildirim gönder" + ("  ·  %d yeni yanıt" % ek.gb_yeni() if ek.gb_yeni() > 0 else ""); gbb.custom_minimum_size = Vector2(0, 42)
	_dugme(gbb, YUZEY2, Color(1, 1, 1, 0.18), METIN, 15); gbb.pressed.connect(func(): _ac("geribildirim")); hes_k.add_child(gbb)
	return kay

# YENİLİKLER (ortak.js SahaDestek.yenilikler): sahaSurumNotlari {v, date, notes}
func _indirme_izle(b: Button):
	while is_instance_valid(b) and _main.ses.indirme >= 0.0: b.text = "%%%d" % int(_main.ses.indirme * 100); await get_tree().create_timer(0.3).timeout
	if is_instance_valid(b) and sekme == "ayarlar": _ac("ayarlar")
static func _yen_kat(n: String) -> Array:   # SahaDestek kategori
	var t := n.replace("İ", "i").replace("I", "ı").to_lower(); var var_mi := func(L: Array): return L.any(func(k): return t.contains(k))
	if var_mi.call(["düzeltildi", "hata", "sorun", "bozuk", "çalışmıyor", "kaybol"]): return ["Hata Düzeltmesi", Color("#f87171")]
	if var_mi.call(["tasarım", "görünüm", "renk", "stil", "ikon"]): return ["Tasarım", Color("#a78bfa")]
	if var_mi.call(["eklendi", "sistemi", "özelliği"]): return ["Yeni Özellik", Color("#4ade80")]
	return ["İyileştirme", Color("#60a5fa")]
const SURUM_NOTU := {"v": "1.1.0", "date": "Ocak 2027", "notes": ["Yeni: Baştan tasarlanan arayüz. Menü solda sabit, kadro tek ekranda, bütün pencereler aynı düzende.",
	"Yeni: Baştan tasarlanan skorbord. Gol, değişiklik, kart, VAR ve uzatma kendi animasyonuyla, en solda açılır.", "Yeni: Oyuncu değişikliği tam ekranda gösterilir; istersen Geç düğmesiyle atlarsın.", "Yeni: Yedek oyuncu yalnız kendi oyun alanındaki oyuncunun yerine girer; yorulan rakip de değişiklik yapar.", "Yeni: Tribünde atkılı, bereli, desenli formalı seyirciler; formalarda kumaş kıvrımları.", "Yeni: Duran toplarda hedef halkası ve topun gideceği yol. Çubukla noktayı sen seçersin.", "Yeni: Oyuncu değişikliği sahnesi. Çıkan oyuncu çizgide giren oyuncuyla çakar, sonra kulübeye gider.",
	"Yeni: Devre arasında maç istatistikleri.", "Düzeltme: Baskı düğmesine basılıyken topu kapınca istemeden şut çekilmiyor.", "Düzeltme: Giriş videosu takılmıyor.", "Düzeltme: Taçtan doğrudan gol sayılmıyor; kalecisi atılan takım kale vuruşu kullanabiliyor.", "Düzeltme: Seyirci ve saha kenarındakilerde siyah leke kalmıyor."]}
func yenilikler():
	if _main and _main.hizmet.surumler.size() > 0: ayarlar.yaz("yenilikGor", String(_main.hizmet.surumler[0].get("v", "")))
	var P := _pencere("Yenilikler", 760, "kitap"); var v: VBoxContainer = P[1]; var L: Array = (_main.hizmet.surumler if _main else []).duplicate(); if L.is_empty() or String(L[0].get("v", "")) != SURUM_NOTU.v: L.push_front(SURUM_NOTU)
	if L.is_empty(): v.add_child(T.yazi("Sürüm notları yüklenemedi ya da henüz yok.", 18, SOLUK, T.Y5))
	else: v.add_child(T.yazi("Bir sürüme dokunarak güncelleme notlarını gör.", 16, SOLUK, T.Y5))
	for i in mini(L.size(), 30):
		var x: Dictionary = L[i]; var b := Button.new(); b.custom_minimum_size.y = 58; T.dugme_zemin(b, T.kutu(Color(1, 1, 1, 0.05), 15, Color(1, 1, 1, 0.12), 14, 8), METIN, 18); v.add_child(b)
		var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(PRESET_FULL_RECT); h.offset_left = 14; h.offset_right = -14; h.add_theme_constant_override("separation", 14); h.mouse_filter = MOUSE_FILTER_IGNORE; b.add_child(h)
		var r := PanelContainer.new(); r.add_theme_stylebox_override("panel", T.kutu(Color("#357a3c"), 10, Color(0, 0, 0, 0), 11, 3)); r.size_flags_vertical = SIZE_SHRINK_CENTER; r.mouse_filter = MOUSE_FILTER_IGNORE; r.add_child(T.yazi(str(x.get("v", "")), 17, Color.WHITE, T.Y8)); h.add_child(r)
		var a := T.yazi(str(x.get("date", "")) + (" · güncel sürüm" if i == 0 else ""), 17, METIN, T.Y7); a.size_flags_horizontal = SIZE_EXPAND_FILL; a.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(a); var ok := T.yazi("›", 24, SOLUK, T.Y7); ok.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(ok)
		b.pressed.connect(func(): P[2].call(); _yenilik_detay(x, i))
	var g := _dug("Geri Bildirim Gönder", func(): P[2].call(); _ac("geribildirim")); v.add_child(g)
	v.add_child(T.yazi("Yüklü sürüm: %s · %s" % [preload("res://scripts/uyari.gd").YAPIM, String(ProjectSettings.get_setting("application/config/version", ""))], 15, SOLUK, T.Y6))
func _yenilik_detay(x: Dictionary, i: int):
	var P := _pencere("Yenilikler", 760, "kitap"); var v: VBoxContainer = P[1]
	v.add_child(T.yazi("%s   %s%s" % [str(x.get("v", "")), str(x.get("date", "")), " · güncel sürüm" if i == 0 else ""], 18, VURGU, T.Y8))
	var n = x.get("notes", []); var nl: Array = n if n is Array else (n.values() if n is Dictionary else str(n).split("\n"))
	for y in nl:
		var yz := str(y.get("text", y.get("t", ""))) if y is Dictionary else str(y)
		if yz.strip_edges() == "": continue
		var k := _yen_kat(yz); v.add_child(T.yazi(k[0], 14, k[1], T.Y8)); var l := T.yazi(yz, 17, METIN, T.Y5); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	v.add_child(_dug("Bütün sürümler", func(): P[2].call(); yenilikler(), true))

# GÖREVLER (saha.html _ligBasarimHtml): günlük / haftalık görevler, başarımlar, günlük giriş ödülü
var _lig_alt := "basarim" if OS.get_cmdline_user_args().has("--lig-basarim") else "maclar"
func _gorevler(v: VBoxContainer):
	var H = _main.hizmet; var G: Array = H.gorev_durumlari()
	for blok in [["gun", "Günlük görevler"], ["hafta", "Haftalık görevler"], ["kalici", "Başarımlar"]]:
		var l := G.filter(func(x): return x.g.d == blok[0])
		if l.is_empty(): continue
		var ek := "  %d/%d" % [l.filter(func(x): return x.alindi).size(), l.size()] if blok[0] == "kalici" else ""
		if blok[0] != "kalici":
			var ms: float = l[0].D.son - H.srv_ms(); var sa := int(ms / 3600000.0); ek = "  · %d gün %d sa kaldı" % [sa / 24, sa % 24] if sa >= 24 else "  · %d sa %d dk kaldı" % [sa, int(fmod(ms, 3600000.0) / 60000.0)]
		v.add_child(T.yazi(blok[1] + ek, 17, Color(METIN, 0.75), T.Y8))
		for x in l:
			var O: Array = H.OLCUT[x.g.olcut]; var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(Color(VURGU, 0.1) if x.tamam and not x.alindi else T.S2, 18, Color(VURGU, 0.35) if x.tamam and not x.alindi else T.BR, 18, 12)); p.modulate.a = 0.62 if x.alindi else 1.0; v.add_child(p)
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); p.add_child(h)
			var m := VBoxContainer.new(); m.size_flags_horizontal = Control.SIZE_EXPAND_FILL; m.add_theme_constant_override("separation", 4); h.add_child(m); m.add_child(T.yazi(x.g.ad, 19, METIN, T.Y8))
			if x.g.ad != O[0]: m.add_child(T.yazi("%s · hedef %d %s" % [O[0], x.g.hedef, O[1]], 15, SOLUK, T.Y5))
			var pb := ProgressBar.new(); pb.max_value = x.g.hedef; pb.value = x.n; pb.show_percentage = false; pb.custom_minimum_size = Vector2(0, 7); pb.add_theme_stylebox_override("background", T.kutu(Color(1, 1, 1, 0.1), 4, Color(0, 0, 0, 0), 0, 0)); pb.add_theme_stylebox_override("fill", T.kutu(VURGU, 4, Color(0, 0, 0, 0), 0, 0)); m.add_child(pb)
			m.add_child(T.yazi("%d / %d %s" % [x.n, x.g.hedef, O[1]], 15, SOLUK, T.Y6))
			if x.tamam and not x.alindi:
				var b := _dug("+%d SL al" % x.g.odul, func(): await H.gorev_al(x.g.id); tazele(); _ac("lig"), false); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(b)
			else: var od := T.yazi(("✓ %d SL" if x.alindi else "+%d SL") % x.g.odul, 18, T.PARA, T.Y8); od.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(od)
	v.add_child(T.yazi("İlerleme, kayıtlı maç geçmişinden hesaplanır (lig, arkadaş ve yapay zekâ maçları).", 15, SOLUK, T.Y5))
	# günlük giriş
	var gk := _ayar_kart("Günlük giriş ödülü", v); var A: Dictionary = H.gunluk_deger(); var g = veri.kayit.get("gunluk", {}); if not (g is Dictionary): g = {}
	var al: bool = String(g.get("son", "")) == H.bugun(); var seri := int(g.get("seri", 1)) if al else (int(g.get("seri", 0)) if String(g.get("son", "")) == H.bugun(-1) else 0)
	var gh := HFlowContainer.new(); gh.add_theme_constant_override("h_separation", 9); gh.add_theme_constant_override("v_separation", 9); gk.add_child(gh)
	for i in range(1, A.gun + 1):
		var on: bool = i <= seri; var gp := PanelContainer.new(); gp.custom_minimum_size = Vector2(86, 0); gp.add_theme_stylebox_override("panel", T.kutu(Color(VURGU, 0.22) if on else T.S3, 14, VURGU if (not al and i == seri + 1) else T.BR, 10, 7)); gh.add_child(gp)
		var gv := VBoxContainer.new(); gp.add_child(gv); for y in [["%d. gün" % i, 14, SOLUK, T.Y6], [str(A.taban + A.artis * (i - 1)), 19, METIN, T.Y9]]: var yl := T.yazi(y[0], y[1], y[2], y[3]); yl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gv.add_child(yl)
	var nt := T.yazi("Bugünün ödülünü aldın (%d SL). Yarın gir, seri devam etsin." % int(g.get("tutar", 0)) if al else "Her gün SAHA'ya gir; seri bozulmazsa ödül her gün artar (en çok %d. gün tutarı)." % A.gun, 16, SOLUK, T.Y5); nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; gk.add_child(nt)

var _main = null   # main.gd (dinamik zorluk önizlemesi için)

func _ayar_kart(baslik: String, ust: Control) -> VBoxContainer:
	var PV := _baslikli(baslik, ""); ust.add_child(PV[0]); PV[1].add_theme_constant_override("separation", 13); return PV[1]

func _ayar_satir(et: String, alt: String, sag: Control) -> Control:   # .sh-ayar
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(T.S2, 14, Color(0, 0, 0, 0), 18, 12))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); p.add_child(h)
	var sv := VBoxContainer.new(); sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sv.add_theme_constant_override("separation", 1); sv.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(sv)
	p.custom_minimum_size.y = 78
	sv.add_child(_e(et, 18, METIN, T.Y7))
	if alt != "":
		var a := _e(alt, 15, SOLUK, T.Y5); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sv.add_child(a)
	sag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sag)
	return p

func _hap(m: String, on: bool, f: Callable) -> Button:   # .sh-ayar button (açık: gradyan hap, kapalı: koyu)
	var b := Button.new(); b.text = m; b.custom_minimum_size = Vector2(112, 48); b.text += "  ›"
	T.dugme_zemin(b, T.kutu(T.S3, 12, T.BR, 16, 8), METIN if on else T.MU, 17, T.Y7)
	b.pressed.connect(func(): get_tree().call_group("ses", "tus"); f.call()); return b

func _ac_kapa(et: String, alt: String, k: String, vars: bool) -> Control:
	var acik: bool = ayarlar.al(k, vars)
	var an := T.Anahtar.new(acik)
	an.pressed.connect(func(): get_tree().call_group("ses", "tus"); ayarlar.yaz(k, not acik); await get_tree().create_timer(0.16).timeout; if is_inside_tree() and sekme == "ayarlar": _ac("ayarlar"))
	return _ayar_satir(et, alt, an)

func _dongu(et: String, alt: String, k: String, secenekler: Array, vars) -> Control:
	var deger = ayarlar.al(k, vars)
	var i := 0
	for j in secenekler.size():
		if str(secenekler[j][0]) == str(deger): i = j
	return _ayar_satir(et, alt, _hap(String(secenekler[i][1]), true, func(): ayarlar.yaz(k, secenekler[(i + 1) % secenekler.size()][0]); _ac("ayarlar")))

func _kayan(et: String, alt: String, k: String, en_az: int, en_cok: int, adim: int, vars: int, bolen := 1.0) -> Control:   # kaydırıcı satırı: yazı üstte, çubuk altta
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(T.S2, 14, Color(0, 0, 0, 0), 18, 10))
	p.custom_minimum_size.y = 78
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); p.add_child(h)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 0); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	var bl := _e(et, 18, METIN, T.Y7); v.add_child(bl)
	if alt != "": var a := _e(alt, 15, SOLUK, T.Y5); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(a)
	var sl := HSlider.new(); sl.min_value = en_az; sl.max_value = en_cok; sl.step = adim; sl.custom_minimum_size = Vector2(190, 48); sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER; sl.mouse_filter = Control.MOUSE_FILTER_PASS
	var cz := T.kutu(Color("#35465a"), 3, Color(0, 0, 0, 0), 0, 3); var dz := T.kutu(VURGU, 3, Color(0, 0, 0, 0), 0, 3)
	sl.add_theme_stylebox_override("slider", cz); sl.add_theme_stylebox_override("grabber_area", dz); sl.add_theme_stylebox_override("grabber_area_highlight", dz)
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]: sl.add_theme_icon_override(n, _topuz())
	sl.value = float(ayarlar.al(k, vars / bolen if bolen != 1.0 else vars)) * bolen
	h.add_child(sl)
	var d := T.yazi("%%%d" % int(sl.value), 21, METIN, T.B7); d.custom_minimum_size = Vector2(56, 0); d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; h.add_child(d)
	sl.value_changed.connect(func(x):
		d.text = "%%%d" % int(x); ayarlar.gecici(k, (x / bolen) if bolen != 1.0 else int(x))
		if k == "sesTus": get_tree().call_group("ses", "tus"))
	sl.drag_ended.connect(func(_c): ayarlar.yaz(k, (sl.value / bolen) if bolen != 1.0 else int(sl.value)))
	return p

static var _topuz_t: Texture2D
static func _topuz() -> Texture2D:
	if _topuz_t == null:
		var im := Image.new(); im.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22"><circle cx="11" cy="11" r="11" fill="#9be15d"/></svg>'); _topuz_t = ImageTexture.create_from_image(im)
	return _topuz_t

func _anahtar(etiket: String, anahtar: String, varsayilan: bool) -> Control:
	var c := CheckButton.new(); c.text = etiket; c.button_pressed = ayarlar.al(anahtar, varsayilan)
	c.add_theme_font_size_override("font_size", 17); c.add_theme_color_override("font_color", METIN); c.add_theme_color_override("font_pressed_color", METIN)
	c.toggled.connect(func(d): ayarlar.yaz(anahtar, d))
	return c

# ── yardımcılar ──
func _e(m: String, b: int, r: Color, f: Font = null) -> Label:
	var l := T.yazi(m, int(round(b * float(ayarlar.al("yaziOlcek", 1.0)))) if ayarlar else b, r, f if f else T.Y6); return l

func _kutu(z: Color, yc: int, kenar: Color, yat: int, dik: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = z; s.set_corner_radius_all(yc); s.border_color = kenar; s.set_border_width_all(1 if kenar.a > 0 else 0)
	s.content_margin_left = yat; s.content_margin_right = yat; s.content_margin_top = dik; s.content_margin_bottom = dik
	return s

# Eski çağrılar için: vurgu rengi zemin → gradyan düğme, diğerleri → koyu ikincil düğme (.sh-dug / .sh-dug.ikincil)
func _dugme(b: Button, z: Color, kenar: Color, yazi: Color, boyut := 17):
	var bz := int(round(boyut * float(ayarlar.al("yaziOlcek", 1.0)))) if ayarlar else boyut
	var vurgulu: bool = z.a > 0.7 and Vector3(z.r - VURGU.r, z.g - VURGU.g, z.b - VURGU.b).length() < 0.1
	T.dugme_zemin(b, T.grad(17, 18, 9) if vurgulu else T.kutu(z, 17, kenar, 18, 9), yazi, bz)
	if not b.has_meta("tus"): b.set_meta("tus", true); b.pressed.connect(func(): get_tree().call_group("ses", "tus"))

# ── OYUNCU TALİMATLARI (saha.html talimatAc / talimatListeHtml): grup başına seçenekler, dizilişteki sıraya uygulanır ──
const TALIMATLAR := {
	1: [["", "Dengeli"], ["bindir", "Hücuma bindirsin"], ["geride", "Geride kalsın"]],
	2: [["", "Dengeli"], ["kutuya", "Ceza sahasına girsin"], ["geride", "Geride kalsın"]],
	3: [["", "Dengeli"], ["derin", "Derine insin"], ["arkaya", "Savunma arkasına koşsun"]],
}
func _talimat_sayfa() -> Control:
	var KE = preload("res://scripts/kadro_esitle.gd")
	var diz: String = veri.dizilis() if veri.kendi_kadro_var() else String(ayarlar.al("diz", "4-4-2"))
	var sl: Array = KE.SAHA_SLOT.get(diz, KE.SAHA_SLOT["4-4-2"])
	var adlar := []
	if veri.kendi_kadro_var():
		var h: Dictionary = veri.kadro_ham()
		for id in h.ilk11: adlar.append(String(veri.havuz.get(id, {}).get("ad", "")) if id != "" else "")
	var T = ayarlar.al("talimat", {})
	if not (T is Dictionary): T = {}
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	var ust := HBoxContainer.new(); v.add_child(ust)
	var geri := Button.new(); geri.text = "‹ Ayarlar"; _dugme(geri, YUZEY2, Color(1, 1, 1, 0.12), METIN, 15); geri.pressed.connect(func(): _ac("ayarlar")); ust.queue_free(); geri.custom_minimum_size = Vector2(0, 48); _bas_orta.add_child(geri)
	_bas_orta.add_child(_e("   Diziliş %s" % diz, 17, SOLUK))
	for G in [[1, "Savunma"], [2, "Orta saha"], [3, "Hücum"]]:
		var kart := _ayar_kart(G[1], v)
		for i in range(1, sl.size()):
			if KE.mevki_grup(sl[i]) != G[0]: continue
			var ad: String = adlar[i] if i < adlar.size() and adlar[i] != "" else "Oyuncu %d" % i
			var soy: String = ad.split(" ")[-1] if ad.strip_edges() != "" else ad
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); kart.add_child(h)
			var et := _e("%s  %s" % [KE.rakamsiz(String(sl[i])), soy], 17, METIN); et.custom_minimum_size.x = 200; h.add_child(et)
			for t in TALIMATLAR[G[0]]:
				var b := _cip(t[1], String(T.get(str(i), "")) == t[0], _talimat_sec.bind(i, t[0]), 150)
				h.add_child(b)
	return kay

func _talimat_sec(i: int, deger: String):
	var T = ayarlar.al("talimat", {})
	T = T.duplicate() if T is Dictionary else {}
	if deger != "": T[str(i)] = deger
	else: T.erase(str(i))
	ayarlar.yaz("talimat", T)
	_ac("talimat")

# ── GERİ BİLDİRİM SAYFASI (ortak.js SahaDestek.geriBildirim ile aynı alanlar: Konu, Mesaj, Geri bildirimlerim) ──
var _gb_tur := "bug"
var _gb_metin := ""
var _gb_liste = null
func _gb_sayfa() -> Control:
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	var ust := HBoxContainer.new(); v.add_child(ust)
	var geri := Button.new(); geri.text = "‹ Ayarlar"; _dugme(geri, YUZEY2, Color(1, 1, 1, 0.12), METIN, 15); geri.pressed.connect(func(): _ac("ayarlar")); ust.queue_free(); geri.custom_minimum_size = Vector2(0, 48); _bas_orta.add_child(geri)
	var k := _ayar_kart("Konu", v)
	var a := _e("Bir hata mı buldun, yoksa bir öneri mi var? Yaz; istersen fotoğraf ya da video (en fazla 50 MB) ekle. Yönetici gönderdiğini görüp inceler, yanıtı burada görünür.", 13, SOLUK)
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; k.add_child(a)
	var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 8); k.add_child(th)
	for t in [["bug", "Hata"], ["suggestion", "Öneri"], ["other", "Diğer"]]:
		var b := _cip(t[1], _gb_tur == t[0], func(): _gb_tur = t[0]; _ac("geribildirim"), 110)
		th.add_child(b)
	var mk := _ayar_kart("Mesajın", v)
	var te := TextEdit.new(); for zk in ["normal", "focus"]: te.add_theme_stylebox_override(zk, T.kutu(T.S2, 12, VURGU if zk == "focus" else T.BR, 14, 10))
	te.add_theme_font_size_override("font_size", 17); te.custom_minimum_size = Vector2(0, 130); te.placeholder_text = "Ne oldu, ne görmek istersin..."; te.text = _gb_metin
	te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	te.text_changed.connect(func(): _gb_metin = te.text.substr(0, 1500))
	mk.add_child(te)
	ek.gb_ekler(mk)
	var gon := Button.new(); gon.text = "Gönder"; gon.custom_minimum_size = Vector2(0, 44)
	_dugme(gon, Color(VURGU, 0.9), VURGU, Color("#06140b"), 16)
	gon.pressed.connect(_gb_gonder.bind(gon))
	mk.add_child(gon)
	var gk := _ayar_kart("Geri bildirimlerim", v)
	if _gb_liste == null:
		gk.add_child(_e("Yükleniyor…", 14, SOLUK))
		_gb_yukle()
	elif ek.gb_goruldu() == null and _gb_liste.is_empty():
		gk.add_child(_e("Henüz geri bildirim göndermedin.", 14, SOLUK))
	else:
		for x in _gb_liste.slice(0, 20):
			var tur_ad: String = {"bug": "Hata", "suggestion": "Öneri"}.get(String(x.get("type", "")), "Diğer")
			var tarih := Time.get_datetime_string_from_unix_time(int(float(x.get("ts", 0)) / 1000.0) + 3 * 3600).replace("T", " ").substr(0, 16)
			var l := _e("%s · %s · %s\n%s" % [tur_ad, tarih, "Yanıtlandı" if x.get("adminReply") else ("İncelendi" if x.get("status") == "reviewed" else "Bekliyor"), String(x.get("text", ""))], 14, METIN); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; gk.add_child(l)
			if x.get("photo") or x.get("video"): gk.add_child(_e(" · ".join([["photo", "Fotoğraf"], ["video", "Video"]].filter(func(z): return x.get(z[0])).map(func(z): return z[1])) + " eklendi", 13, SOLUK))
			var y = x.get("adminReply")
			if y is Dictionary and String(y.get("text", "")) != "":
				var yl := _e("Yönetici: " + String(y.text), 14, VURGU); yl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; gk.add_child(yl)
			gk.add_child(HSeparator.new())
	return kay

func _gb_yukle():
	var l = await veri.geri_bildirimlerim()
	_gb_liste = l
	if sekme == "geribildirim": _ac("geribildirim")

func _gb_gonder(b: Button):
	var m := _gb_metin.strip_edges()
	if ek.gb_yuk > 0: b.text = "Dosya yükleniyor, bitince gönder"; return
	if m.length() < 3 and ek.gb_ek.is_empty():
		b.text = "Bir mesaj yaz ya da fotoğraf/video ekle"; return
	b.disabled = true; b.text = "Gönderiliyor…"
	if _main: _main.hizmet.teshis_topla()
	var ok: bool = await veri.geri_bildirim_gonder(_gb_tur, m, ek.gb_ek)
	if ok:
		_gb_metin = ""; _gb_liste = null; ek.gb_ek = {}
		_ac("geribildirim")
	else:
		b.disabled = false; b.text = "Gönderilemedi · bağlantıyı kontrol edip yeniden dene"

func _kol_sayfa() -> Control: return preload("res://scripts/menu_kol.gd").kur(self)
func _arkadas_sayfa() -> Control: return preload("res://scripts/arkadas_sayfa.gd").kur(self)

func _pencere_kapat(P: Array):
	var n = P[1]
	while is_instance_valid(n) and n.get_parent() != null and n.get_parent() != self: n = n.get_parent()
	if is_instance_valid(n) and n.get_parent() == self: n.queue_free()

var _ark_bek := false
func _ark_tazele():   # liste değişti: yazı yazılırken alan kaybolmasın
	if sekme != "arkadas" or not is_visible_in_tree(): return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		if _ark_bek: return
		_ark_bek = true
		while is_inside_tree() and get_viewport().gui_get_focus_owner() is LineEdit: await get_tree().create_timer(0.5).timeout
		_ark_bek = false
	_ac("arkadas")

func _oda_tazele(_v):
	if sekme == "arkadas": _ac("arkadas")

# ── Lig (saha.html ligSayfaHtml: kulüp özeti solda; sıradaki maç büyük kart + sonraki maçlar sağda; lobi bekleme kartı) ──
var _lig_mesaj := ""
var _lig_yuklendi := false
var _lig_yukleniyor := false
func _lig_sayfa() -> Control:
	var M = _main
	if M and not M.oda_degisti.is_connected(_lig_oda_tazele): M.oda_degisti.connect(_lig_oda_tazele)
	if not _lig_yuklendi:
		_lig_yuklendi = true
		_lig_yukle()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tablo: Array = veri.puan_tablosu()
	var sira := {}
	for x in tablo: sira[x.id] = x
	var ben_id := String(veri.kayit.get("takimId", ""))
	if veri.profil != "" and (ben_id == "" or String(veri.kayit.get("durum", "")) != "onayli"):   # takım yoksa önce o (sayLigCiz)
		var tk := _ayar_kart("Takımın" if ben_id == "" else veri.takim_adi(ben_id), h); tk.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ac: bool = M != null and M.hizmet.takim_secimi; var ds := String(veri.kayit.get("durum", ""))
		var y := _e(("Ligdeki takımlardan birini seç. Seçtiğin takımı başka kimse seçemez; değişikliği yalnızca yönetici yapar." if ac else "Takımını yönetici atayacak.") if ben_id == "" else ("Takım kaydın tamamlanınca maçların burada görünür." if ds == "" else "Hesabın yönetici onayı bekliyor.\nOnaylandıktan sonra maçların burada listelenir."), 16, SOLUK); y.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; tk.add_child(y)
		if ben_id == "" and ac: tk.add_child(_dug("Takımını seç", func():
			if veri.takimlar.is_empty(): _bildir("Lig takımları okunamadı")
			else: M.hizmet.takim_secim_ac()))
		return h
	# sol: kulüp özeti
	var sol := _ayar_kart(veri.takim_adi(ben_id) if ben_id != "" else "Takımın yok", h); sol.get_parent().custom_minimum_size = Vector2(300, 0)
	if ben_id != "":
		var lg := _logo(ben_id, 78); sol.add_child(lg)
	if ben_id != "" and sira.has(ben_id):
		var b: Dictionary = sira[ben_id]
		var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 18); g.add_theme_constant_override("v_separation", 6); sol.add_child(g)
		for p in [["Sıra", ("%d." % b.sira) if b.O > 0 else "—"], ["Puan", str(b.P)], ["G-B-M", "%d-%d-%d" % [b.G, b.B, b.M]], ["Averaj", ("+" if b.AG - b.YG > 0 else "") + str(b.AG - b.YG)], ["Güç", str(ek.takim_guc(ben_id)) if ek.takim_guc(ben_id) >= 0 else "—"]]:
			g.add_child(_e(p[1], 22, METIN)); g.add_child(_e(p[0], 14, SOLUK))
		sol.add_child(_form_satir(b.form))
	else:
		var a := _e("Yönetici seni bir takıma atayınca lig maçların burada görünür. Sahipsiz takımların onaylı maçlarını oynayabilirsin.", 14, SOLUK)
		a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sol.add_child(a)
	# sağ
	var kay := ScrollContainer.new(); kay.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; h.add_child(kay)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	if M and M.has_meta("lig_lobi"):
		var mid := String(M.get_meta("lig_lobi"))
		var m: Dictionary = veri.fikstur.get(mid, {})
		var od = M.oda_veri if M.oda_veri is Dictionary else {}
		var k := _ayar_kart("Maç odası · " + veri.takim_adi(String(m.get("homeId", ""))) + " – " + veri.takim_adi(String(m.get("awayId", ""))), v)
		var var_k: bool = od.get("konuk") != null
		k.add_child(_e(("Rakip geldi: %s · maç başlıyor…" % String(od.get("konukAd" if M.oda_sahibim else "sahipAd", ""))) if (var_k or not M.oda_sahibim) else "Rakip bekleniyor… Rakip maça girince maç kendiliğinden başlar.", 15, METIN if var_k else SOLUK))
		var cb := Button.new(); cb.text = "Bekleme odasından çık"; cb.custom_minimum_size = Vector2(0, 44); _dugme(cb, YUZEY2, Color(1, 1, 1, 0.25), METIN, 15)
		cb.pressed.connect(func(): M.oda_cik(); _ac("lig")); k.add_child(cb)
		return h
	var sek := HBoxContainer.new(); sek.add_theme_constant_override("separation", 9); v.add_child(sek)
	for x in [["maclar", "Maçlar"], ["basarim", "Görevler"]]: sek.add_child(_cip(x[1], _lig_alt == x[0], func(): _lig_alt = x[0]; _ac("lig")))
	if _lig_alt == "basarim": _gorevler(v); ek.sezon_odulleri(v); ek.lig_satiri(v); return h
	var kalan: Array = veri.kalan_maclarim()
	if kalan.is_empty():
		v.add_child(_e("Fikstür yükleniyor…" if _lig_yukleniyor else "Şu an sırada bekleyen maçın yok.", 16, SOLUK))
	else:
		v.add_child(_e("Sıradaki maç", 16, SOLUK))
		v.add_child(_mac_kart(kalan[0], true, sira))
		if kalan.size() > 1:
			v.add_child(_e("Sonraki maçlar  %d" % (kalan.size() - 1), 16, SOLUK))
			for id in kalan.slice(1): v.add_child(_mac_kart(id, false, sira))
	if _lig_mesaj != "": v.add_child(_e(_lig_mesaj, 14, Color("#d8443a")))
	ek.acik_maclar(v); ek.lig_satiri(v)
	return h

func _lig_yukle():
	_lig_yukleniyor = true
	await veri.fikstur_tazele()
	_lig_yukleniyor = false
	if sekme == "lig": _ac("lig")

func _lig_oda_tazele(_v):
	if sekme == "lig": _ac("lig")

func _form_satir(f: Array) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 4)
	for x in f:
		var p := PanelContainer.new(); p.custom_minimum_size = Vector2(24, 24)
		p.add_theme_stylebox_override("panel", _kutu({"G": Color("#2fbf71"), "B": Color("#8a96a3"), "M": Color("#d8443a")}[x], 6, Color(0, 0, 0, 0), 4, 2))
		var l := _e(x, 13, Color.WHITE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(l); h.add_child(p)
	return h

func _mac_kart(id: String, buyuk: bool, sira: Dictionary) -> Control:
	var m: Dictionary = veri.fikstur[id]
	var ben_id := String(veri.kayit.get("takimId", ""))
	var ben_home := String(m.get("homeId", "")) == ben_id
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY if buyuk else YUZEY2, 16 if buyuk else 12, Color("#d8443a") if m.get("isLive", false) else Color(1, 1, 1, 0.08), 16, 12 if buyuk else 8))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	var ust := ", ".join([("%d. Hafta" % int(m.week)) if m.get("week") else "", String(m.get("date", "")), String(m.get("time", ""))].filter(func(x): return x != "")).replace(", ", " · ")
	var oyna: Button = null
	if m.get("isLive", false) or m.get("sahaOnayli", false):
		oyna = Button.new(); oyna.text = "Maça gir" if m.get("isLive", false) else "Oyna"; oyna.custom_minimum_size = Vector2(130, 44)
		_dugme(oyna, Color("#d8443a") if m.get("isLive", false) else Color(VURGU, 0.9), VURGU, Color.WHITE if m.get("isLive", false) else Color("#06140b"), 16)
		oyna.pressed.connect(func():
			oyna.disabled = true; _lig_mesaj = ""
			var hata: String = await _main.lig_lobi_gir(id)
			_lig_mesaj = hata; _ac("lig"))
	if not buyuk:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
		var rid := String(m.awayId if ben_home else m.homeId)
		h.add_child(_e(str(int(m.week)) if m.get("week") else "–", 20, VURGU))
		h.add_child(_logo(rid, 42))
		var sv := VBoxContainer.new(); sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sv.add_theme_constant_override("separation", 0); h.add_child(sv)
		sv.add_child(_e(veri.takim_adi(rid), 16, METIN))
		sv.add_child(_e( (" · ".join([m.get("date"), m.get("time")].filter(func(x): return x != null and String(x) != "")) if m.get("date") or m.get("time") else "Tarih yok") + " · " + ("İç saha" if ben_home else "Deplasman"), 12, SOLUK))
		if oyna: oyna.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(oyna)
		else: h.add_child(_dug("Rakibi incele", ek.analiz.bind(id), true))
		return p
	var uh := HBoxContainer.new(); v.add_child(uh)
	var ul := _e(ust if ust != "" else "Tarih belirtilmedi", 13, SOLUK); ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL; uh.add_child(ul)
	uh.add_child(_e("İç saha" if ben_home else "Deplasman", 13, VURGU))
	var kh := HBoxContainer.new(); kh.add_theme_constant_override("separation", 10); v.add_child(kh)
	for i in 3:
		if i == 1:
			var vs := _e("CANLI" if m.get("isLive", false) else "VS", 22, Color("#d8443a") if m.get("isLive", false) else SOLUK); vs.custom_minimum_size = Vector2(70, 0)
			vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER; kh.add_child(vs); continue
		var tid := String(m.homeId if i == 0 else m.awayId)
		var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tv.alignment = BoxContainer.ALIGNMENT_CENTER; kh.add_child(tv); tv.add_child(_logo(tid, 68))
		var ad := _e(veri.takim_adi(tid), 19, VURGU if tid == ben_id else METIN); ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tv.add_child(ad)
		var s2 = sira.get(tid)
		var al := _e(("%d. sıra · %d puan" % [s2.sira, s2.P]) if s2 and s2.O > 0 else "henüz maç yok", 12, SOLUK); al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tv.add_child(al)
		if s2:
			var fs := _form_satir(s2.form); fs.alignment = BoxContainer.ALIGNMENT_CENTER; tv.add_child(fs)
		var gc: int = ek.takim_guc(tid)
		if gc >= 0: var gl := _e("Güç %d" % gc, 14, VURGU); gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tv.add_child(gl)
	var st := _e((String(m.stadium) if m.get("stadium") else veri.takim_adi(String(m.homeId)) + " sahası") + ek.son_karsilasma(String(m.homeId), String(m.awayId)), 13, SOLUK); st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(st)
	var eh := HBoxContainer.new(); eh.alignment = BoxContainer.ALIGNMENT_END; eh.add_theme_constant_override("separation", 9); v.add_child(eh)
	for x in [["Rakibi incele", ek.analiz.bind(id)], ["Formalar", ek.forma_sec.bind(id)]]: eh.add_child(_dug(x[0], x[1], true))
	if oyna: eh.add_child(oyna)
	else: eh.add_child(_e("Yönetici onayı bekleniyor", 14, SOLUK))
	return p

# ── NASIL OYNANIR? (saha.html REHBER / rehberAc): 6 sayfa, noktalı ilerleme, Atla / İleri ──
const REHBER := [
	["top", "SAHA'ya hoş geldin", "Kendi kulübünü yönet: kadronu kur, ligdeki maçlarını oyna, kazandığın Saha Lirası (SL) ile daha güçlü oyuncular al.", [["Takım", "kadro, diziliş, duran top atıcıları, transferler"], ["Antrenman", "şut, pas, penaltı alıştırmaları ve rastgele maç"], ["Ayarlar", "ses, grafik, kamera, kol"]]],
	["egitim", "Dokunmatik kontroller", "", [["Sol çubuk", "oyuncuyu hareket ettir"], ["Koş", "basılı tut; bar enerjiyi gösterir, bitince koşu biraz yavaşlar"], ["Pas", "yakındaki arkadaşa pas"], ["Şut", "basılı tut, güç dolsun, bırak; savunmadayken düğme Baskı olur"],
		["Şut türü", "Şut düğmesinden parmağını yukarı kaydırıp bırak: aşırtma; yana: plase; aşağı: kontrollü (alçak, isabetli) şut"], ["Kafa", "orta gelirken Şut'a bas; top baş hizasına gelince kafa vurulur"], ["Ver-kaç", "pası verdikten hemen sonra Pas'a bir daha bas: pasör depar atar, alıcı topu koşusunun önüne geri verir"], ["Yerden orta", "rakip yarıda kanattayken Ara pas: ceza sahasındaki arkadaşa sert, yerden orta"],
		["Hedef halkası", "duran topta çubukla halkayı gez: top tam halkanın gösterdiği yere gider; penaltıda kısa basış alçak ve sert"], ["Süper iptal", "Koş'a hızlıca iki kez bas: otomatik koşu ve baskı 1 saniyeliğine durur"], ["Müdahale", "topu almaya çalış; top sendeyken düğme Çalım olur"], ["Kay", "kayarak müdahale (riskli: faul ve kart); top sendeyken Ara pas"], ["Kaleci", "rakip topla kalene yaklaşınca Pas düğmesi Kaleci olur: kaleciyi öne çıkarır"], ["Duran toplar", "korner, serbest vuruş, taç ve penaltıda topu Pas ya da Şut ile sen kullanırsın"]]],
	["serbestMac", "Klavye", "Tuşları Ayarlar > Klavye tuşları bölümünden değiştirebilirsin.", [["W A S D / Oklar", "hareket"], ["Shift", "koş"], ["Boşluk", "şut (basılı tut = güç)"], ["E", "pas"], ["R", "ara pas"], ["T", "uzun pas / orta"], ["F", "müdahale"], ["C", "kayarak müdahale"], ["Q", "kontrol edilen oyuncuyu değiştir"], ["X", "çalım hareketi"], ["G / B", "aşırtma / plase şut (basılı tut)"], ["Z", "kaleciyi öne çıkar"], ["V", "kamera açısı"], ["P / Esc", "duraklat (oyuncu değişikliği buradan)"]]],
	["rastgeleMac", "Konsol kolu", "Kolu bağlayıp herhangi bir tuşa bas; oyun tanır. Atamaları Ayarlar > Konsol kolu ayarları bölümünden değiştirebilirsin.", [["Sol çubuk", "hareket"], ["A / ✕", "pas"], ["B / ○", "şut"], ["X / □", "müdahale"], ["Y / △", "kayarak müdahale"], ["LB / L1", "oyuncu değiştir"], ["RB / R1", "ara pas"], ["LT / L2", "uzun pas"], ["RT / R2", "koş"], ["LB + B", "top sendeyken aşırtma şut"], ["X (top sende)", "çalım"], ["A (rakip kalene yakın)", "kaleciyi öne çıkar"], ["Start / Options", "duraklat"]]],
	["kurtaris", "Maç kuralları", "", [["Kartlar", "kırmızı kart gören oyuncu sonraki lig maçında cezalı; sarı kartlar birikir"], ["Sakatlık", "sakatlanan oyuncunun yerine kadrondan uygun yedek girer"], ["Oyuncu değişikliği", "duraklatma ekranından; yalnız aynı oyun alanındaki (kaleci, defans, orta saha, forvet) oyuncuyla, hak sayısını yönetici belirler; ilk ölü topta uygulanır"], ["Ofsayt, faul, avantaj", "hakem gerçek kurallarla yönetir; uzatmayı oyunun durduğu süreye göre verir"], ["Güç", "oyuncunun gücü arttıkça hızı, şutu, pası ve top hakimiyeti de artar"]]],
	["para", "Saha Lirası", "İyi oyunlar! Bu rehbere Ayarlar > Nasıl oynanır? ile her zaman dönebilirsin.", [["Maç kazancı", "lig, arkadaş ve yapay zekâ maçlarında galibiyet/beraberlik/mağlubiyete göre"], ["Başarımlar", "ilk galibiyet, hat-trick, seri gibi hedefler"], ["Günlük giriş", "her gün gir, seri bozulmazsa ödül artar"], ["Sezon sonu", "lig sırana ve bireysel ödüllere göre"], ["Transfer", "Takım > Transferler: oyuncu al, değeri performansına göre belirlenen oyuncunu sat"]]],
]
signal rehber_kapandi
var _rehber_k: Control
func rehber_ac(i := 0):
	if is_instance_valid(_rehber_k): _rehber_k.queue_free()
	ayarlar.yaz("rehberGor", true)
	var r: Array = REHBER[i]; var P := _pencere(r[1], 1040, r[0]); _rehber_k = P[0].get_parent().get_parent(); var v: VBoxContainer = P[1]
	_rehber_k.tree_exited.connect(func(): if not is_instance_valid(_rehber_k) or _rehber_k.is_queued_for_deletion(): emit_signal("rehber_kapandi"))
	if r[2] != "": var a := T.yazi(r[2], 18, METIN, T.Y5); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(a)
	var rg := GridContainer.new(); rg.columns = 2; rg.add_theme_constant_override("h_separation", 32); rg.add_theme_constant_override("v_separation", 12); v.add_child(rg)
	for x in r[3]:
		var h := VBoxContainer.new(); h.add_theme_constant_override("separation", 0); h.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rg.add_child(h); h.add_child(T.yazi(String(x[0]), 17, VURGU, T.Y7))
		var rt := RichTextLabel.new(); rt.bbcode_enabled = true; rt.fit_content = true; rt.scroll_active = false; rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rt.add_theme_font_override("normal_font", T.Y5); rt.add_theme_font_override("bold_font", T.Y8); for k in ["normal_font_size", "bold_font_size"]: rt.add_theme_font_size_override(k, 16)
		rt.add_theme_color_override("default_color", Color(METIN, 0.82)); rt.text = T.buyuk(String(x[1]).substr(0, 1)) + String(x[1]).substr(1); h.add_child(rt)
	var ana: VBoxContainer = P[0].get_child(0)
	var ap := PanelContainer.new(); var az := T.kutu(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 24, 17); az.border_color = Color(1, 1, 1, 0.1); az.border_width_top = 1; ap.add_theme_stylebox_override("panel", az); ana.add_child(ap)
	var ah := HBoxContainer.new(); ah.add_theme_constant_override("separation", 12); ap.add_child(ah)
	for j in REHBER.size():
		var nk := Panel.new(); nk.mouse_filter = Control.MOUSE_FILTER_STOP; nk.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and j != i: rehber_ac(j)); nk.custom_minimum_size = Vector2(28 if j == i else 11, 11); nk.size_flags_vertical = Control.SIZE_SHRINK_CENTER; nk.add_theme_stylebox_override("panel", T.kutu(Color("#7ee08a") if j == i else Color(1, 1, 1, 0.25), 6, Color(0, 0, 0, 0), 0, 0)); ah.add_child(nk)
	var bs := Control.new(); bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ah.add_child(bs)
	ah.add_child(_dug("← Geri" if i > 0 else "Atla", func(): if i > 0: rehber_ac(i - 1) else: P[2].call(), true))
	ah.add_child(_dug("Tamam" if i == REHBER.size() - 1 else "İleri →", func(): if i == REHBER.size() - 1: P[2].call() else: rehber_ac(i + 1)))

