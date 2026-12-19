# Top fiziği: sabit adımda (60 Hz) kendi entegrasyonu.
# Yerçekimi, hava direnci, Magnus (falso), zıplama, çimde yuvarlanma sürtünmesi, direk ve ağ.
extends Node3D

const R := 0.11
const G := 9.81
const HAVA := 0.0125          # hava direnci katsayısı (a = -k·|v|·v)
const MAGNUS := 0.0042        # falso etkisi
const YUVARLANMA := 1.45      # çimde yavaşlama (m/s²)
const ZIPLAMA := 0.52         # dikey sekme katsayısı
const SAHA_X := 52.5
const SAHA_Z := 34.0
const KALE_YARI := 3.66
const KALE_H := 2.44
const DIREK_R := 0.06

var hiz := Vector3.ZERO
var surt_k := 1.0            # hava (saha.html HAVA_FIZIK): yerde sürtünme, dikey sekme, sekmede korunan yatay hız
var sekme_k := 1.0
var yatay_k := 0.86
var donus := Vector3.ZERO     # açısal hız (falso), rad/s
var sahip = null              # topu süren oyuncu
var son_dokunan = null
var mesh: MeshInstance3D
var golde := false            # ağda (gol sonrası)
var disarida := false

signal gol(taraf)             # taraf: +1 → x=+52.5 kalesine gol, -1 → x=-52.5
signal out_oldu(nokta, son)
signal direk(hiz)                 # adım 9: direğe/üst direğe çarptı (ses, spiker)

func _ready():
	mesh = MeshInstance3D.new()
	var s := SphereMesh.new(); s.radius = R; s.height = R * 2; s.radial_segments = 24; s.rings = 12
	mesh.mesh = s
	var m := ShaderMaterial.new(); m.shader = load("res://scripts/top.gdshader")
	mesh.material_override = m
	add_child(mesh)
	var golge := MeshInstance3D.new()   # temas gölgesi (ucuz, her zaman görünür)
	var q := QuadMesh.new(); q.size = Vector2(0.34, 0.34); q.orientation = PlaneMesh.FACE_Y
	golge.mesh = q
	var gm := StandardMaterial3D.new(); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_texture = _golge_doku(); gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	golge.material_override = gm; golge.name = "Golge"; golge.top_level = true
	golge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(golge)

func _golge_doku() -> Texture2D:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			img.set_pixel(x, y, Color(0, 0, 0, clamp(1.0 - d, 0.0, 1.0) * 0.55))
	return ImageTexture.create_from_image(img)

func vur(v: Vector3, falso := Vector3.ZERO, kim = null):
	sahip = null
	hiz = v
	donus = falso
	if kim != null: son_dokunan = kim

func adim(dt: float):
	if sahip != null:
		_gorsel_dondur(dt)
		return
	var p := position
	var v := hiz
	var havada := p.y > R + 0.02 or v.y > 0.1
	if havada:
		var a := Vector3(0, -G, 0) - HAVA * v.length() * v + MAGNUS * donus.cross(v)
		v += a * dt
		donus *= exp(-0.35 * dt)
	p += v * dt
	if p.y <= R:
		p.y = R
		if v.y < -1.1:
			v.y = -v.y * ZIPLAMA * sekme_k
			v.x *= yatay_k; v.z *= yatay_k
			donus *= 0.6
		else:
			v.y = 0.0
			var yat := Vector2(v.x, v.z)
			var h := yat.length()
			if h > 0.0:
				var yeni: float = max(0.0, h - (YUVARLANMA * surt_k + 0.06 * h) * dt)
				yat = yat * (yeni / h)
				v.x = yat.x; v.z = yat.y
			donus = donus.lerp(Vector3.ZERO, 3.0 * dt)
	# direkler ve üst direk
	for sx in [-1.0, 1.0]:
		var kx: float = sx * SAHA_X
		for sz in [-1.0, 1.0]:
			var d := Vector2(p.x - kx, p.z - sz * KALE_YARI)
			if p.y < KALE_H + R and d.length() < R + DIREK_R:
				var n := d.normalized(); var v2 := Vector2(v.x, v.z)
				if v2.dot(n) < 0:
					if v2.length() > 6.0: emit_signal("direk", v2.length())
					v2 = v2 - 1.7 * v2.dot(n) * n
					v.x = v2.x; v.z = v2.y
				var pp := Vector2(kx, sz * KALE_YARI) + n * (R + DIREK_R + 0.001)
				p.x = pp.x; p.z = pp.y
		var dd := Vector2(p.x - kx, p.y - KALE_H)
		if abs(p.z) < KALE_YARI and dd.length() < R + DIREK_R:
			var n2 := dd.normalized(); var v3 := Vector2(v.x, v.y)
			if v3.dot(n2) < 0:
				if v3.length() > 6.0: emit_signal("direk", v3.length())
				v3 = v3 - 1.6 * v3.dot(n2) * n2
				v.x = v3.x; v.y = v3.y
	# gol ve ağ
	if not golde and abs(p.x) > SAHA_X + R and abs(p.z) < KALE_YARI and p.y < KALE_H:
		golde = true
		emit_signal("gol", 1 if p.x > 0 else -1)
	if golde:
		var ic: float = sign(p.x) * (SAHA_X + 1.8)
		if abs(p.x) > abs(ic): p.x = ic; v.x *= -0.15
		if abs(p.z) > KALE_YARI - 0.1: p.z = sign(p.z) * (KALE_YARI - 0.1); v.z *= -0.2
		if p.y > KALE_H - 0.1: p.y = KALE_H - 0.1; v.y = min(v.y, 0.0)
		v *= exp(-2.5 * dt)
	elif not disarida and (abs(p.x) > SAHA_X + 0.5 or abs(p.z) > SAHA_Z + 0.5):
		disarida = true
		emit_signal("out_oldu", p, son_dokunan)
	hiz = v
	position = p
	_gorsel_dondur(dt)

func _gorsel_dondur(dt: float):
	var g: Node3D = get_node("Golge")
	g.global_position = Vector3(position.x, 0.012, position.z)
	var yat := Vector3(hiz.x, 0, hiz.z)
	var h := yat.length()
	if h > 0.01:
		var eksen := Vector3.UP.cross(yat / h)
		mesh.rotate(eksen, h / R * dt)
	if donus.length() > 0.1:
		mesh.rotate(donus.normalized(), donus.length() * dt * 0.3)

# Topun t saniye sonraki yaklaşık yeri (yalnız yerde yuvarlanma; yapay zekâ tahmini için)
func tahmin(t: float) -> Vector3:
	if sahip != null: return sahip.global_position + sahip.ileri() * 0.7
	var yat := Vector2(hiz.x, hiz.z); var h := yat.length()
	if h < 0.05: return Vector3(position.x, 0, position.z)
	var dur := h / YUVARLANMA
	var tt: float = min(t, dur)
	var yol := h * tt - 0.5 * YUVARLANMA * tt * tt
	var y2 := yat / h * yol
	return Vector3(position.x + y2.x, 0, position.z + y2.y)
