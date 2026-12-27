# MAÇ ÖNCESİ EKRANI (saha.html #macOncesi): arkada maçın statı ve havası, iki yanda takımların formasını giymiş oyuncular,
# üstte stat + hava, altta maç bilgisi, Maç Ayarları ve "Maça Gir". Çevrimiçi maçta 15 sn sonra kendiliğinden girer.
extends Control
const T := preload("res://scripts/tema.gd")
const HAVA_AD := {"gunduz": ["Gündüz", 0xe9a6], "aksam": ["Akşam", 0xe9d6], "gece": ["Gece", 0xe9ad], "sisli": ["Sisli", 0xe9ac], "yagmur": ["Yağmurlu", 0xe9a9], "kar": ["Karlı", 0xe9ab]}
var ana
var acik := false
var _t := 0.0
var _geri_say := -1.0
var _gir: Callable
var _gb: Button
var _fig := []

func kur(a): ana = a; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; visible = false

func _golge(l: Label, b := 5): l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35)); l.add_theme_constant_override("outline_size", b); return l

func ac(b: Dictionary, gir: Callable, geri: Callable, ayar: Callable):   # b: stat, hava, ev{ad,kod,renk}, dep, tur, dk, hakem, zor, cevrimici
	for c in get_children(): c.queue_free()
	_gir = gir; acik = true; visible = true; _t = 0.0; _geri_say = 15.0 if b.get("cevrimici", false) else -1.0
	var gu := TextureRect.new(); var gt := GradientTexture2D.new(); var g := Gradient.new(); g.set_color(0, Color(0.02, 0.05, 0.035, 0.82)); g.set_color(1, Color(0.02, 0.05, 0.035, 0.0)); g.add_point(0.25, Color(0.02, 0.05, 0.035, 0.18)); g.set_offset(1, 0.6); g.add_point(1.0, Color(0.02, 0.05, 0.035, 0.75)); gt.gradient = g; gt.fill_to = Vector2(0, 1)
	gu.texture = gt; gu.set_anchors_and_offsets_preset(PRESET_FULL_RECT); gu.mouse_filter = MOUSE_FILTER_IGNORE; add_child(gu)
	var W := get_viewport_rect().size.x; var H := get_viewport_rect().size.y
	# üst: stat + hava
	var st: Label = _golge(T.yazi(b.stat, 27, Color.WHITE, T.Y8)); st.position = Vector2(W / 2 - 300, 14); st.size = Vector2(600, 36); st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(st)
	var cz := ColorRect.new(); cz.color = Color(1, 1, 1, 0.55); cz.position = Vector2(W / 2 - 182, 56); cz.size = Vector2(364, 1.5); add_child(cz)
	var hv := HBoxContainer.new(); hv.alignment = BoxContainer.ALIGNMENT_CENTER; hv.position = Vector2(W / 2 - 200, 64); hv.size = Vector2(400, 30); hv.add_theme_constant_override("separation", 7); add_child(hv)
	var hi := T.ikon("top", 21, Color.WHITE); hi.text = String.chr(HAVA_AD.get(b.hava, ["", 0xe9ad])[1]); hv.add_child(_golge(hi))
	var hl := T.yazi(HAVA_AD.get(b.hava, ["", 0])[0], 21, Color.WHITE, T.Y7); hv.add_child(_golge(hl))
	# iki yan
	for i in 2:
		var tk: Dictionary = b.ev if i == 0 else b.dep; var cx := W * (0.14 if i == 0 else 0.86)
		var ar := _Arma.new(); ar.kod = tk.kod; ar.renk = tk.renk; ar.position = Vector2(cx, 98); add_child(ar); _logo_koy(ar, String(b.get("ev_id" if i == 0 else "dep_id", "")))
		var ad: Label = _golge(T.yazi(tk.ad, 30, Color.WHITE, T.Y9), 7); ad.position = Vector2(cx - 210, H - 158); ad.size = Vector2(420, 38); ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ad.clip_text = true; add_child(ad)
		var et: Label = _golge(T.yazi("E V   S A H İ B İ" if i == 0 else "D E P L A S M A N", 14, Color(1, 1, 1, 0.8), T.Y8)); et.position = Vector2(cx - 150, H - 116); et.size = Vector2(300, 20); et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; add_child(et)
	# orta
	var vp := PanelContainer.new(); vp.add_theme_stylebox_override("panel", T.kutu(Color(0.024, 0.047, 0.035, 0.6), 22, Color(0, 0, 0, 0), 24, 6)); vp.mouse_filter = MOUSE_FILTER_IGNORE; add_child(vp)
	var vh := HBoxContainer.new(); vh.add_theme_constant_override("separation", 20); vp.add_child(vh)
	vh.add_child(T.yazi(" ".join(b.ev.kod.split("")), 40, Color.WHITE, T.Y9)); var vs := T.yazi("vs", 24, Color(1, 1, 1, 0.7), T.Y8); vs.size_flags_vertical = SIZE_SHRINK_CENTER; vh.add_child(vs); vh.add_child(T.yazi(" ".join(b.dep.kod.split("")), 40, Color.WHITE, T.Y9))
	vp.reset_size(); vp.position = Vector2((W - vp.get_combined_minimum_size().x) / 2, H * 0.42 - 30)
	# bilgi hapları
	var bh := HBoxContainer.new(); bh.alignment = BoxContainer.ALIGNMENT_CENTER; bh.position = Vector2(W * 0.22, H - 134); bh.size = Vector2(W * 0.56, 40); bh.add_theme_constant_override("separation", 9); add_child(bh)
	for xi in [[0xe95d if String(b.tur).begins_with("Lig") else 0xe974, b.tur], [0xe927, "%d dk" % b.dk], [0xe961, ("Hakem: " + b.hakem) if b.get("hakem", "") != "" else ""], [0xea03, b.get("zor", "")]]:
		var x := String(xi[1])
		if x == "": continue
		var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(Color(0.03, 0.063, 0.047, 0.72), 20, Color(1, 1, 1, 0.14), 16, 8)); var ph := HBoxContainer.new(); ph.add_theme_constant_override("separation", 7); p.add_child(ph); var pi := T.ikon("top", 17, Color.WHITE); pi.text = String.chr(xi[0]); ph.add_child(pi); ph.add_child(T.yazi(x, 17, Color.WHITE, T.Y7)); bh.add_child(p)
	var ay := Button.new(); ay.text = "     Maç Ayarları"; ay.position = Vector2(W / 2 - 100, H - 72); ay.size = Vector2(200, 46); T.dugme_zemin(ay, T.kutu(Color(0.03, 0.063, 0.047, 0.8), 23, Color(1, 1, 1, 0.2), 20, 8), Color.WHITE, 18, T.Y8); var ai := T.ikon("top", 19, Color.WHITE); ai.text = String.chr(0xe90e); ai.position = Vector2(22, 12); ay.add_child(ai); ay.pressed.connect(func(): get_tree().call_group("ses", "tus"); ayar.call()); add_child(ay)
	_gb = Button.new(); _gb.text = "Maça Gir   ›"; _gb.position = Vector2(W - 278, H - 82); _gb.size = Vector2(240, 60); T.dugme_zemin(_gb, T.grad(22, 24, 10), T.ACTX, 21, T.Y9); _gb.pressed.connect(func(): get_tree().call_group("ses", "tus"); _girildi()); add_child(_gb)
	if geri.is_valid():
		var gr := Button.new(); gr.text = "‹ Geri"; gr.position = Vector2(18, 14); gr.size = Vector2(104, 54); T.dugme_zemin(gr, T.kutu(Color(0.04, 0.06, 0.05, 0.72), 27, Color(1, 1, 1, 0.2), 20, 8), Color.WHITE, 21, T.Y8); gr.pressed.connect(func(): get_tree().call_group("ses", "tus"); kapat(); geri.call()); add_child(gr)
	_figur_kur()

func _figur_kur():
	for f in _fig: if is_instance_valid(f): f.queue_free()
	_fig = []
	for i in 2:
		var f = ana.figur_yap(1 if i == 0 else -1); if f == null: return
		_fig.append(f)
	adim(0.0)

func _logo_koy(ar, tid: String):
	var d: Texture2D = await ana.hizmet.logo_al(tid) if tid != "" else null
	if d != null and is_instance_valid(ar): ar.logo = d; ar.queue_redraw()

func _girildi():
	if not acik: return
	acik = false; if is_instance_valid(_gb): _gb.disabled = true   # ekran, geçiş görüntüyü örtünce kapanır
	ana.gecisle(func(): kapat(); _gir.call())

func kapat():
	acik = false; visible = false
	for f in _fig: if is_instance_valid(f): f.queue_free()
	_fig = []

# Kamera orta yuvarlağın yakınında göz hizasında yavaşça kayar; figürler ekranın iki yanında çimin üstünde durur
func adim(dt: float):
	_t += dt
	var a := sin(_t * 0.09) * 0.35 + 0.35
	var cam: Camera3D = ana.kamera
	cam.position = Vector3(sin(a) * 15.0, 1.85, cos(a) * 15.0); cam.fov = 40.0; cam.look_at(Vector3(sin(a) * -6.0, 2.0, cos(a) * -6.0))
	for i in _fig.size():
		var f = _fig[i]; var s := -1.0 if i == 0 else 1.0
		var ileri := -cam.global_transform.basis.z; ileri.y = 0; ileri = ileri.normalized(); var sag := Vector3(-ileri.z, 0, ileri.x)
		var as_ := get_viewport_rect().size.x / get_viewport_rect().size.y
		f.position = Vector3(cam.position.x, 0, cam.position.z) + ileri * 5.6 + sag * s * 5.6 * tan(deg_to_rad(20.0)) * as_ * 0.72
		f.rotation.y = atan2(cam.position.x - f.position.x, cam.position.z - f.position.z) - s * 0.35
	if _geri_say > 0.0 and dt > 0.0:
		_geri_say -= dt; _gb.text = "Maça Gir  %d  ›" % ceili(_geri_say)
		if _geri_say <= 0.0: _girildi()

class _Arma extends Control:
	const Tm := preload("res://scripts/tema.gd")
	var kod := ""; var renk := Color.WHITE; var logo: Texture2D
	func _init(): mouse_filter = MOUSE_FILTER_IGNORE
	func _draw():
		if logo != null: var k := 96.0 / maxf(logo.get_width(), logo.get_height()); var b := logo.get_size() * k; draw_texture_rect(logo, Rect2(-b / 2, b), false); return
		draw_circle(Vector2(0, 4), 46, Color(0, 0, 0, 0.3), true, -1, true); draw_circle(Vector2.ZERO, 43, Color(1, 1, 1, 0.8), true, -1, true); draw_circle(Vector2.ZERO, 39, renk, true, -1, true)
		var w := Tm.Y9.get_string_size(kod, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x; draw_string(Tm.Y9, Vector2(-w / 2, 9), kod, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color("#10161d") if renk.get_luminance() > 0.62 else Color.WHITE)
