# SAHA teması (saha.html #sahaTemasi + sahaTasarim2026G): palet, Inter yazı tipi, saha-ikon simgeleri, gradyanlı düğme zemini.
# Ölçek: saha.html yatay telefonda 914 CSS px genişliğinde çizilir, Godot tuvali 1280 birim → 1 CSS px = 1,4 birim.
class_name SahaTema
extends RefCounted

const BG := Color("#0b1118")
const S := Color("#121b25")
const S2 := Color("#1a2531")
const S3 := Color("#243241")
const AC := Color("#9be15d")
const AC2 := Color("#2fbf71")
const ACTX := Color("#06140b")
const TX := Color("#f2f6f4")
const MU := Color(0.886, 0.925, 0.91, 0.74)
const BR := Color(0.72, 0.82, 0.92, 0.12)
const PARA := Color("#ffd76a")
const GRUP := [Color("#f0a13a"), Color("#3d8ee8"), Color("#34b36b"), Color("#e0524a")]   # KL, DEF, OS, FV

const Y5 := preload("res://assets/yazi/Inter-Medium.otf")
const Y6 := preload("res://assets/yazi/Inter-SemiBold.otf")
const Y7 := preload("res://assets/yazi/Inter-Bold.otf")
const Y8 := preload("res://assets/yazi/Inter-ExtraBold.otf")
const Y9 := preload("res://assets/yazi/Inter-Black.otf")
# v1.1.0: başlık, skor ve rakamlar için dar spor yazısı (Barlow Condensed, OFL)
const B6 := preload("res://assets/yazi/BarlowCondensed_600SemiBold.ttf")
const B7 := preload("res://assets/yazi/BarlowCondensed_700Bold.ttf")
const B8 := preload("res://assets/yazi/BarlowCondensed_800ExtraBold.ttf")
const IKON := preload("res://assets/yazi/saha-ikon.ttf")

# saha-ikon.ttf kodları (saha.html'deki <saha-ik> karakterleri)
const IK := {"egitim": 0xe9c5, "sut": 0xe9f1, "serbest": 0xe9f3, "korner": 0xe9f4, "penalti": 0xe9f6, "kurtaris": 0xe960, "hedefSut": 0xe9f1, "kafa": 0xe9f1,
	"savunma": 0xe9f2, "pasAlis": 0xe9f2, "slalom": 0xe9ef, "kapiAvi": 0xe9ef, "hizSurus": 0xe9ef, "topKoruma": 0xe9ef, "serbestMac": 0xe968, "rastgeleMac": 0xe974,
	"d_penalti": 0xe9f7, "d_serbest": 0xe9f3, "d_korner": 0xe9f4, "d_tac": 0xe9f9, "canli": 0xe988, "top": 0xe95d, "oyna": 0xe938, "para": 0xe9b9, "piyasa": 0xe92a,
	"galeri": 0xe9b2, "kitap": 0xe955, "sablon": 0xea00, "ilan": 0xe956, "terazi": 0xe9c1, "bilgi": 0xe971}

# Çizgi simgeler (saha.html #shellMenu SVG'leri)
const SVG := {
	"lig": '<path d="M8 4h8v5a4 4 0 0 1-8 0V4z"/><path d="M8 6H5v1.5A2.5 2.5 0 0 0 7.5 10H8"/><path d="M16 6h3v1.5a2.5 2.5 0 0 1-2.5 2.5H16"/><path d="M12 13v3.5"/><path d="M8.5 20.5h7l-.8-3.5h-5.4z"/>',
	"arkadas": '<circle cx="9" cy="8.5" r="3.2"/><path d="M3.5 19.5c.5-3.2 2.7-5 5.5-5s5 1.8 5.5 5"/><circle cx="16.5" cy="9.5" r="2.5"/><path d="M15.8 14.6c2.6 0 4.5 1.7 5 4.4"/>',
	"takim": '<path d="M8.5 3.5 4 6l1.6 4 1.9-.9V20.5h9V9.1l1.9.9L20 6l-4.5-2.5a3.5 3.5 0 0 1-7 0z"/>',
	"antrenman": '<circle cx="12" cy="12" r="8.5"/><path d="M12 8.2 15 10.4l-1.1 3.5h-3.8L9 10.4z"/><path d="M12 8.2V3.6M15 10.4l4.4-1.4M13.9 13.9l2.7 3.8M10.1 13.9l-2.7 3.8M9 10.4 4.6 9"/>',
	"ayarlar": '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2.2"/><circle cx="9" cy="17" r="2.2"/>',
	"cikis": '<path d="M12 3.5v8"/><path d="M7 6.5a7.5 7.5 0 1 0 10 0"/>',
	"mac": '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M12 5v14"/><circle cx="12" cy="12" r="2.6"/><path d="M3 9.2h2.6v5.6H3M21 9.2h-2.6v5.6H21"/>',
	"sut": '<circle cx="17" cy="8" r="3.4"/><path d="M3 19l7-7M3 13l4-4M8 20l4-4"/>',
	"hedefSut": '<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="4.6"/><circle cx="12" cy="12" r="1"/>',
	"kafa": '<circle cx="17.5" cy="6" r="2.8"/><path d="M5 20.5v-3.2C3.7 16 3 14.4 3 12.6 3 9 5.8 6.6 9 6.6c3 0 5 2 5.3 4.6l1.2 2.4-1.5.6v2.1c0 1-.8 1.7-1.8 1.7h-1.4v2.5"/>',
	"pasAlis": '<circle cx="5" cy="17" r="2.4"/><path d="M7.5 15.2C11 12 13 9.6 18.5 8.2M15 5.8l4 2.3-2.4 4"/>',
	"savunma": '<path d="M12 3.5l7.5 2.6v5.4c0 4.4-3 7.6-7.5 9-4.5-1.4-7.5-4.6-7.5-9V6.1z"/><path d="M8.8 12l2.3 2.3 4.2-4.3"/>',
	"slalom": '<path d="M4 20l1.7-5L7.4 20zM10.3 13L12 8l1.7 5zM16.6 20l1.7-5 1.7 5z"/><path d="M8.8 20.2c3.5-.6 4-3.7 6.4-4.6"/>',
	"kapiAvi": '<path d="M5 20V6h14v14M5 10h14"/><path d="M12 20v-6.5M9.6 15.8l2.4-2.4 2.4 2.4"/>',
	"hizSurus": '<path d="M13 3.5L5.5 13.5H11l-1 7 7.5-10H12z"/>',
	"topKoruma": '<circle cx="12" cy="12" r="3"/><path d="M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4"/>',
	"egitim": '<path d="M2.5 9.5L12 5l9.5 4.5L12 14z"/><path d="M6.5 11.6V16c1.6 1.5 3.4 2.2 5.5 2.2s3.9-.7 5.5-2.2v-4.4M21.5 9.5v5"/>',
	"serbest": '<circle cx="6" cy="18" r="2.4"/><path d="M8 15.5C10 8 14 5.5 19.5 6.5M16 3.8l3.7 2.7-2.8 3.6"/><path d="M12 20v-4M15 20v-4M18 20v-4"/>',
	"korner": '<path d="M5 21V4l9 3.3L5 11"/><path d="M5 21h14M12 21a7 7 0 0 0-7-7"/>',
	"penalti": '<path d="M3 16V5h18v11M3 9h18M8 5v11M16 5v11"/><circle cx="12" cy="19.5" r="1.6"/>',
	"kurtaris": '<path d="M7 20v-4.5L4.5 11a1.5 1.5 0 0 1 2.6-1.4L8 11V5.5a1.4 1.4 0 0 1 2.8 0V10 4.4a1.4 1.4 0 0 1 2.8 0V10 5.3a1.4 1.4 0 0 1 2.8 0V11 8a1.4 1.4 0 0 1 2.8 0v6.5c0 2-.8 3.5-2 5.5z"/>',
	"serbestMac": '<path d="M8.5 3.5 4 6l1.6 4 1.9-.9V20.5h9V9.1l1.9.9L20 6l-4.5-2.5a3.5 3.5 0 0 1-7 0z"/>',
	"rastgeleMac": '<rect x="4" y="4" width="16" height="16" rx="3.5"/><circle cx="8.7" cy="8.7" r="1"/><circle cx="15.3" cy="8.7" r="1"/><circle cx="12" cy="12" r="1"/><circle cx="8.7" cy="15.3" r="1"/><circle cx="15.3" cy="15.3" r="1"/>',
	"kay": '<path d="M3 19.5h18"/><path d="M4.5 16.5l6-2.5 3.5 1.5h5.5"/><path d="M10.5 14L8.5 9l3.5-2"/><circle cx="14" cy="5" r="1.8"/><path d="M3 12h3M2 9h3"/>',
	"baski": '<path d="M12 3v5M9.5 5.8L12 8.3l2.5-2.5M12 21v-5M9.5 18.2l2.5-2.5 2.5 2.5M3 12h5M5.8 9.5L8.3 12l-2.5 2.5M21 12h-5M18.2 9.5L15.7 12l2.5 2.5"/>',
	"degis": '<path d="M4 8.5h14M14.5 5L18 8.5 14.5 12M20 15.5H6M9.5 12L6 15.5 9.5 19"/>',
	"devam": '<path d="M7 4.5v15l12-7.5z" fill="#fff"/>', "ev": '<path d="M4 11l8-7 8 7M6.5 9.5V20h11V9.5M10 20v-5.5h4V20"/>', "gorsel": '<rect x="3.5" y="4.5" width="17" height="15" rx="2"/><circle cx="9" cy="10" r="1.7"/><path d="M4 17l5-4 3.5 2.5L16 12l4.5 4"/>',
	"karistir": '<path d="M4 7h3l8 10h3"/><path d="M4 17h3l2-2.5"/><path d="M13 9.5 15 7h3"/><path d="M16 4.5 18.5 7 16 9.5M16 14.5l2.5 2.5-2.5 2.5"/>',
	"kalem": '<path d="M5 19l1-4L16 5l3 3L9 18z"/>',
}
static var _svg_onb := {}
static func svg(ad: String, boy: int) -> Texture2D:
	var an := "%s|%d" % [ad, boy]
	if not _svg_onb.has(an):
		var im := Image.new()
		im.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="none" stroke="#fff" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">%s</svg>' % SVG[ad], boy * 2 / 24.0)
		_svg_onb[an] = ImageTexture.create_from_image(im)
	return _svg_onb[an]

static func ikon_svg(ad: String, boy: int, renk: Color) -> TextureRect:
	var t := TextureRect.new(); t.texture = svg(ad, boy); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(boy, boy); t.modulate = renk; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t

static func ikon(ad: String, boy: int, renk: Color) -> Label:
	var l := Label.new(); l.text = String.chr(IK.get(ad, 0xe95d)); l.add_theme_font_override("font", IKON); l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", renk); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l

# Türkçe büyük harf: i → İ, ı → I
static func buyuk(m: String) -> String: return m.replace("i", "İ").replace("ı", "I").to_upper()

static func yazi_temasi() -> Theme:
	var t := Theme.new(); t.default_font = Y6
	for k in ["VScrollBar", "HScrollBar"]:   # ince, sessiz kaydırma çubuğu
		var z := kutu(Color(1, 1, 1, 0.0), 3, Color(0, 0, 0, 0), 0, 0); z.content_margin_left = 3; z.content_margin_right = 3; t.set_stylebox("scroll", k, z)
		for d in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(d, k, kutu(Color(1, 1, 1, 0.22), 3, Color(0, 0, 0, 0), 0, 0))
	return t

# Yuvarlak köşeli, köşeden köşeye gradyanlı zemin (CSS linear-gradient(150deg, ac, ac2)); isteğe bağlı kenar ve parıltı
class Grad extends StyleBox:
	var c1 := AC
	var c2 := AC2
	var yc := 20.0
	var kenar := Color(0, 0, 0, 0)
	var kenar_g := 1.5
	var parilti := Color(0, 0, 0, 0)
	var par_boy := 10
	var par_y := 1.0
	var kesik := false      # kesik çizgili kenar (dashed)
	func _get_draw_rect(r: Rect2) -> Rect2: return r.grow(par_boy + 6)
	func _draw(ci: RID, r: Rect2):
		if r.size.x < 2.0 or r.size.y < 2.0: return
		var y: float = minf(yc, minf(r.size.x, r.size.y) / 2.0)
		if parilti.a > 0.0:
			var g := StyleBoxFlat.new(); g.bg_color = Color(c2, 0.0); g.draw_center = false; g.set_corner_radius_all(int(y)); g.shadow_color = parilti; g.shadow_size = par_boy; g.shadow_offset = Vector2(0, par_y); g.draw(ci, r)
		var p := PackedVector2Array(); var c := PackedColorArray()
		var koseler := [[r.position + Vector2(y, y), PI], [Vector2(r.end.x - y, r.position.y + y), 1.5 * PI], [r.end - Vector2(y, y), 0.0], [Vector2(r.position.x + y, r.end.y - y), 0.5 * PI]]
		for k in koseler:
			for i in 9:
				var a: float = k[1] + i * PI / 16.0
				var n: Vector2 = k[0] + Vector2(cos(a), sin(a)) * y
				p.append(n)
				var u: float = clampf(((n.x - r.position.x) / r.size.x * 0.5 + (n.y - r.position.y) / r.size.y * 0.866) / 1.366, 0.0, 1.0)
				c.append(c1.lerp(c2, u))
		if c1.a > 0.0 or c2.a > 0.0:
			RenderingServer.canvas_item_add_polygon(ci, p, c)
			var kp := p.duplicate(); kp.append(p[0]); var kc := c.duplicate(); kc.append(c[0])
			RenderingServer.canvas_item_add_polyline(ci, kp, kc, 1.0, true)
		if kenar.a > 0.0:
			var q := p.duplicate(); q.append(p[0])
			if not kesik: RenderingServer.canvas_item_add_polyline(ci, q, PackedColorArray([kenar]), kenar_g, true)
			else:
				var kal := 6.0; var ciz := true
				for i in q.size() - 1:
					var a2: Vector2 = q[i]; var b2: Vector2 = q[i + 1]; var L := a2.distance_to(b2); var g2 := 0.0
					while g2 < L:
						var ad: float = minf(kal, L - g2)
						if ciz: RenderingServer.canvas_item_add_line(ci, a2.lerp(b2, g2 / L), a2.lerp(b2, (g2 + ad) / L), kenar, kenar_g, true)
						g2 += ad; kal -= ad
						if kal <= 0.01: kal = 6.0 if not ciz else 5.0; ciz = not ciz

# v1.1.0 düğme kuralı: dolu vurgu yalnız ekrandaki asıl iş içindir; parıltı yok, köşe en çok 14 (yuvarlak simge kutuları yat = 0 ile çağrılır)
static func grad(yc: float, yat: float, dik: float, c1 := AC, c2 := AC2, parilti := 0.0, kenar := Color(0, 0, 0, 0)) -> Grad:
	parilti = 0.0; if yat > 0.0: yc = minf(yc, 14.0)
	if c1 == AC and c2 == AC2: c1 = Color("#a8ea6a"); c2 = Color("#83d64b")
	var g := Grad.new(); g.c1 = c1; g.c2 = c2; g.yc = yc; g.kenar = kenar
	if parilti > 0.0: g.parilti = Color(c2, parilti)
	g.content_margin_left = yat; g.content_margin_right = yat; g.content_margin_top = dik; g.content_margin_bottom = dik
	return g

static func kutu(z: Color, yc: float, kenar: Color, yat: float, dik: float, golge := 0.0) -> StyleBoxFlat:
	if yat > 0.0: yc = minf(yc, 14.0)
	var s := StyleBoxFlat.new(); s.anti_aliasing_size = 0.8; s.bg_color = z; s.set_corner_radius_all(int(yc)); s.corner_detail = 8; s.border_color = kenar; s.set_border_width_all(1 if kenar.a > 0 else 0)
	s.content_margin_left = yat; s.content_margin_right = yat; s.content_margin_top = dik; s.content_margin_bottom = dik
	if golge > 0.0: s.shadow_color = Color(0, 0, 0, golge); s.shadow_size = 10; s.shadow_offset = Vector2(0, 5)
	return s

# Seçili sekme / çip: dolu değil, vurgu çerçeveli koyu zemin (asıl düğmeyle karışmasın)
static func secim(yat: float, dik: float, yc := 12.0) -> StyleBoxFlat:
	return kutu(Color("#26391f"), yc, Color(AC, 0.75), yat, dik)

# Açık / kapalı anahtarı (dokunma alanı 84×48)
class Anahtar extends Button:
	var u := 0.0
	func _init(acik := false):
		flat = true; toggle_mode = true; button_pressed = acik; u = 1.0 if acik else 0.0; custom_minimum_size = Vector2(84, 48); focus_mode = Control.FOCUS_NONE
		for d in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]: add_theme_stylebox_override(d, StyleBoxEmpty.new())
		toggled.connect(func(d): var tw := create_tween(); tw.tween_method(func(x): u = x; queue_redraw(), u, 1.0 if d else 0.0, 0.14))
	func _draw():
		var r := Rect2(size.x - 62, size.y / 2.0 - 16, 62, 32); var z := StyleBoxFlat.new(); z.set_corner_radius_all(16); z.bg_color = Color("#2b3a4a").lerp(AC, u); draw_style_box(z, r)
		draw_circle(Vector2(lerpf(r.position.x + 16, r.end.x - 16, u), r.get_center().y), 12, Color("#c3ced8").lerp(ACTX, u), true, -1.0, true)

static func dugme_zemin(b: Button, s: StyleBox, yazi: Color, boy: int, font: Font = Y8):
	for d in ["normal", "hover", "pressed", "disabled", "hover_pressed"]: b.add_theme_stylebox_override(d, s)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for k in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, yazi)
	b.add_theme_font_override("font", font); b.add_theme_font_size_override("font_size", boy)

static func yazi(m: String, b: int, r: Color, font: Font = Y6) -> Label:
	var l := Label.new(); l.text = m; l.add_theme_font_size_override("font_size", b); l.add_theme_color_override("font_color", r); l.add_theme_font_override("font", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# Oyuncu avatarı (_oyuncuAvatarHtml): renkli halka, içinde adın baş harfi
static func gen(f: Font, m: String, b: int) -> float: return f.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, b).x
class Avatar extends Control:
	static func foto_daire(c: CanvasItem, m: Vector2, r: float, d: Texture2D):
		var p := PackedVector2Array(); var u := PackedVector2Array(); var g := d.get_size(); var o := minf(g.x, g.y)
		for i in 40: var y := Vector2.from_angle(TAU * i / 40.0); p.append(m + y * r); u.append((g / 2.0 + y * o / 2.0) / g)
		c.draw_polygon(p, PackedColorArray([Color.WHITE]), u, d)
	var harf := "?"; var renk := Color.WHITE; var halka := Color(0, 0, 0, 0); var boy := 48.0; var foto: Texture2D; var yuvarlak := false
	func _init(h := "?", r := Color.WHITE, b := 48.0, hl := Color(0, 0, 0, 0)):
		harf = h; renk = r; boy = b; halka = hl; custom_minimum_size = Vector2(b, b); mouse_filter = MOUSE_FILTER_IGNORE; size_flags_vertical = SIZE_SHRINK_CENTER; size_flags_horizontal = SIZE_SHRINK_CENTER
	func _draw():
		var m := size / 2.0; var R := boy / 2.0
		if foto != null and yuvarlak:   # oyuncu fotoğrafı: daire + mevki rengi halka
			foto_daire(self, m, R - 1.0, foto); draw_arc(m, R - 1.5, 0, TAU, 40, renk, 3.0, true); return
		if foto != null: var fk := boy / maxf(foto.get_width(), foto.get_height()); var fb := foto.get_size() * fk; draw_texture_rect(foto, Rect2(m - fb / 2.0, fb), false); return
		if halka.a > 0.0: draw_circle(m, R + 2.5, halka, true, -1.0, true)
		draw_circle(m, R, Color("#141c1a"), true, -1.0, true); draw_circle(m, R, Color(renk, 0.2), true, -1.0, true)
		draw_arc(m, R - 1.5, 0, TAU, 40, renk, 3.0, true)
		var fs := int(boy * 0.4); var g := Y9.get_string_size(harf, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(Y9, m + Vector2(-g.x / 2.0, fs * 0.36), harf, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

# TAM EKRAN FOTOĞRAF: kırpılmaz. Oranı ekrana yakınsa (en çok %14 fark) tam oturtulur; değilse tamamı gösterilir, kalan kenarı aynı fotoğrafın bulanığı doldurur.
static func ark_sigdir(a: TextureRect):
	if a.texture == null or a.size.y < 2.0: return
	var o: float = (a.texture.get_width() / float(a.texture.get_height())) / (a.size.x / a.size.y); var tam := o > 0.86 and o < 1.16
	a.stretch_mode = TextureRect.STRETCH_SCALE if tam else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var b: TextureRect = a.get_node_or_null("bulanik")
	if b == null:
		if tam: return
		b = TextureRect.new(); b.name = "bulanik"; b.show_behind_parent = true; b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; b.stretch_mode = TextureRect.STRETCH_SCALE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.modulate = Color(0.62, 0.62, 0.62); a.add_child(b); a.move_child(b, 0)
	b.visible = not tam
	if not tam and (not b.has_meta("kay") or b.get_meta("kay") != a.texture):
		b.set_meta("kay", a.texture); var g: Image = a.texture.get_image(); if g.is_compressed(): g.decompress()
		g.resize(16, 8, Image.INTERPOLATE_LANCZOS); g.resize(256, 128, Image.INTERPOLATE_CUBIC); b.texture = ImageTexture.create_from_image(g)
static func ark_bagla(a: TextureRect): a.resized.connect(func(): ark_sigdir(a))
