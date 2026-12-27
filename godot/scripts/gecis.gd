# YAYIN GEÇİŞİ: pozisyon tekrarına girerken / çıkarken, VAR'da ve törende kamera değişirken. Görüntü geçişin tam ortasında değişir (orta çağrısı).
# Logo ve yazı kullanılmaz (AZAT, 25 Ara). Altı tasarım gecis.gdshader içinde; kullanılan: TIP (AZAT 25 Ara: 5, PES 2019 havasında).
extends CanvasLayer
const TIP := 5
const SURELER := {1: 1.1, 2: 0.8, 3: 1.0, 4: 1.3, 5: 1.05, 6: 1.2}
var tip := TIP
var t := -1.0
var orta: Callable
var _c: ColorRect
var _m: ShaderMaterial

func _ready():
	layer = 4; visible = false
	for a in OS.get_cmdline_user_args(): if a.begins_with("--gecis="): tip = clampi(int(a.substr(8)), 1, 6)
	_m = ShaderMaterial.new(); _m.shader = preload("res://scripts/gecis.gdshader"); _m.set_shader_parameter("tip", tip)
	_c = ColorRect.new(); _c.material = _m; _c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_c)

func oynat(r1: Color, r2: Color, orta_: Callable):
	if t >= 0.0 and orta.is_valid(): var f := orta; orta = Callable(); f.call()   # süren geçişin işi kaybolmasın
	orta = orta_; t = 0.0; visible = true; layer = 4
	_m.set_shader_parameter("r1", r1); _m.set_shader_parameter("r2", r2); _m.set_shader_parameter("en", _c.size.x / maxf(1.0, _c.size.y)); _m.set_shader_parameter("p", 0.0)
	get_tree().call_group("ses", "gecis")

func iptal(): t = -1.0; orta = Callable(); visible = false

func ortulecek() -> bool: return t >= 0.0 and t / float(SURELER[tip]) < 0.5   # görüntü henüz örtülmedi

func suruyor() -> bool: return t >= 0.0

func _process(dt):
	if t < 0.0: return
	var s: float = SURELER[tip]; var once := t / s; t += minf(dt, 0.05)
	if t / s >= 0.5 and once < 0.5: t = s * 0.5   # ağır karede bile değişim tam örtülü ana denk gelir
	if t / s >= 0.5 and orta.is_valid(): var f := orta; orta = Callable(); f.call()
	if t >= s: t = -1.0; visible = false; return
	_m.set_shader_parameter("p", t / s)
