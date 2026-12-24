# YAYIN GEÇİŞİ: pozisyon tekrarına girerken / çıkarken, VAR'da ve törende kamera değişirken futbol topu dönerek ekrana gelir, görüntüyü kaplar
# ve öbür yana uzaklaşır. Görüntü yalnız top ekranı tamamen örtmüşken değişir (orta çağrısı). Logo ve yazı kullanılmaz (AZAT, 25 Ara).
extends CanvasLayer
const GIR := 0.46
const TUT := 0.60
const SURE := 1.06
var t := -1.0
var orta: Callable
var _c: ColorRect
var _m: ShaderMaterial
var _yon := 1.0

func _ready():
	layer = 4; visible = false
	_m = ShaderMaterial.new(); _m.shader = preload("res://scripts/gecis.gdshader")
	_c = ColorRect.new(); _c.material = _m; _c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_c)

func oynat(r1: Color, _r2: Color, orta_: Callable):   # r1: topun koyu beşgenlerinin tonu (takım rengi, koyulaştırılmış)
	if t >= 0.0 and orta.is_valid(): var f := orta; orta = Callable(); f.call()   # süren geçişin işi kaybolmasın
	orta = orta_; t = 0.0; visible = true; _yon = -_yon
	_m.set_shader_parameter("renk", Color("#14181e").lerp(r1, 0.55)); _uygula()
	get_tree().call_group("ses", "gecis")

func iptal(): t = -1.0; orta = Callable(); visible = false

func suruyor() -> bool: return t >= 0.0

func _process(dt):
	if t < 0.0: return
	t += minf(dt, 0.05)
	if t >= GIR + 0.04 and orta.is_valid(): var f := orta; orta = Callable(); f.call()
	if t >= SURE: t = -1.0; visible = false; return
	_uygula()

func _uygula():
	var en := _c.size.x / maxf(1.0, _c.size.y); var tam := Vector2(en, 1.0).length() * 0.5 * 1.5   # ekranı köşelere dek örten yarıçap
	var r: float; var c: Vector2; var hz := 0.0
	if t < GIR:
		var u := t / GIR; r = lerpf(0.015, tam, pow(u, 2.7)); c = Vector2(-_yon * en * 0.34, 0.26).lerp(Vector2.ZERO, smoothstep(0.0, 0.85, u)); c.y -= sin(u * PI) * 0.16; hz = u
	elif t < TUT: r = tam * (1.0 + 0.12 * sin((t - GIR) / (TUT - GIR) * PI)); c = Vector2.ZERO
	else:
		var u := 1.0 - (t - TUT) / (SURE - TUT); r = lerpf(0.012, tam, pow(u, 2.7)); c = Vector2(_yon * en * 0.36, -0.2).lerp(Vector2.ZERO, smoothstep(0.0, 0.85, u)); c.y -= sin(u * PI) * 0.1; hz = u
	var b := Basis(Vector3(0.35, _yon, 0.18).normalized(), t * 5.2) * Basis(Vector3.RIGHT, 0.5)
	_m.set_shader_parameter("r", r); _m.set_shader_parameter("c", c); _m.set_shader_parameter("en", en); _m.set_shader_parameter("don", b); _m.set_shader_parameter("hiz", hz)
