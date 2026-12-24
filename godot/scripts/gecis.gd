# YAYIN GEÇİŞİ: pozisyon tekrarına girerken / çıkarken ve törende kamera değişirken ekranı eğik bantlar süpürür, ortada SAHA simgesi belirir.
# Görüntü yalnız ekran tamamen örtülüyken değişir (orta çağrısı), izleyici kesmeyi görmez.
extends CanvasLayer
const T := preload("res://scripts/tema.gd")
const GIR := 0.36      # bantların ekranı örtmesi
const TUT := 0.62      # örtülü kalma sonu
const SURE := 1.0
var t := -1.0
var orta: Callable
var renk := Color("#c8102e")
var renk2 := Color.WHITE
var yazi := ""
var _c: Control
var _simge: Texture2D

func _ready():
	layer = 4; visible = false
	_simge = load("res://assets/simge/arka432.png")
	_c = Control.new(); _c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _c.draw.connect(_ciz); add_child(_c)

func oynat(r1: Color, r2: Color, metin: String, orta_: Callable):
	if t >= 0.0 and orta.is_valid(): var f := orta; orta = Callable(); f.call()   # süren geçişin işi kaybolmasın
	renk = r1; renk2 = r2; yazi = metin; orta = orta_; t = 0.0; visible = true
	get_tree().call_group("ses", "gecis")

func iptal(): t = -1.0; orta = Callable(); visible = false

func suruyor() -> bool: return t >= 0.0

func _process(dt):
	if t < 0.0: return
	t += minf(dt, 0.05)
	if t >= (GIR + 0.06) and orta.is_valid(): var f := orta; orta = Callable(); f.call()
	if t >= SURE: t = -1.0; visible = false
	_c.queue_redraw()

func _bant(x0: float, x1: float, r: Color):
	var h := _c.size.y; var e := h * 0.36
	if x1 - x0 < 1.0: return
	_c.draw_colored_polygon(PackedVector2Array([Vector2(x0 + e, 0), Vector2(x1 + e, 0), Vector2(x1, h), Vector2(x0, h)]), r)

func _ciz():
	if t < 0.0: return
	var w := _c.size.x; var h := _c.size.y; var e := h * 0.36
	var bas := -e - 10.0; var son := w + 10.0; var yol := son - bas
	var on := func(g: float) -> float: return bas + yol * (1.0 - pow(1.0 - clampf((t - g) / (GIR - 0.09), 0.0, 1.0), 2.6))
	var ark := func(g: float) -> float: return bas + yol * pow(clampf((t - TUT - g) / (SURE - TUT - 0.09), 0.0, 1.0), 2.2)
	# önden giden üç bant: açık yeşil, ikinci renk, takım rengi; ardından koyu yeşil gövde. Çıkışta aynı sıra arkadan süpürür.
	var L := [[Color("#9be15d"), 0.0, 0.09], [renk2, 0.025, 0.065], [renk, 0.045, 0.04], [Color("#0a2415"), 0.09, 0.0]]
	for b in L: _bant(ark.call(b[2]), on.call(b[1]), b[0])
	var g0: float = ark.call(0.0); var g1: float = on.call(0.09)
	for i in 9:   # gövdede çim şeritleri
		var x := bas + yol * i / 8.0 + t * w * 0.05
		_bant(clampf(x, g0, g1), clampf(x + yol / 16.0, g0, g1), Color(0.11, 0.36, 0.2, 0.55))
	var a := clampf((t - 0.24) / 0.14, 0.0, 1.0) * (1.0 - clampf((t - TUT) / 0.12, 0.0, 1.0))
	if a <= 0.0: return
	var u := clampf((t - 0.24) / 0.24, 0.0, 1.0); var ol := lerpf(1.7, 1.0, 1.0 - pow(1.0 - u, 3.0)) + maxf(0.0, t - TUT) * 1.6
	var m := Vector2(w, h) / 2.0
	var P := PackedVector2Array(); var U := PackedVector2Array(); var R := h * 0.29 * ol
	for i in 48: var v := Vector2.from_angle(TAU * i / 48.0); P.append(m + v * R); U.append(Vector2(0.5, 0.56) + v * 0.42)
	_c.draw_circle(m, R + h * 0.03, Color(0.61, 0.88, 0.36, 0.16 * a), true, -1, true)
	_c.draw_colored_polygon(P, Color(1, 1, 1, a), U, _simge)
	_c.draw_circle(m, R, Color(0.02, 0.08, 0.04, 0.3 * a), true, -1, true)
	_c.draw_arc(m, R, -PI / 2, -PI / 2 + TAU * u, 64, Color(0.61, 0.88, 0.36, a), h * 0.012, true)
	var bs := int(h * 0.15 * ol); var bg := T.Y9.get_string_size("SAHA", HORIZONTAL_ALIGNMENT_LEFT, -1, bs); var bp := m + Vector2(-bg.x / 2, bs * 0.36)
	_c.draw_string_outline(T.Y9, bp, "SAHA", HORIZONTAL_ALIGNMENT_LEFT, -1, bs, int(h * 0.02), Color(0.03, 0.12, 0.07, a))
	_c.draw_string(T.Y9, bp, "SAHA", HORIZONTAL_ALIGNMENT_LEFT, -1, bs, Color(1, 1, 1, a))
	if yazi != "":
		var fs := int(h * 0.05); var g := T.Y9.get_string_size(yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var k := Rect2(m.x - g.x / 2 - h * 0.035, h * 0.835, g.x + h * 0.07, h * 0.078)
		_c.draw_rect(k, Color(renk, a)); _c.draw_rect(Rect2(k.position, Vector2(h * 0.012, k.size.y)), Color(0.61, 0.88, 0.36, a))
		_c.draw_string(T.Y9, Vector2(m.x - g.x / 2, k.position.y + k.size.y * 0.72), yazi, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color((Color("#10161d") if renk.get_luminance() > 0.45 else Color.WHITE), a))
