# Top fiziği: sabit adımda (60 Hz) kendi entegrasyonu.
# Yerçekimi, hava direnci, Magnus (falso), zıplama, çimde yuvarlanma sürtünmesi, direk ve ağ.
extends Node3D

const R := 0.11
const G := 9.81
const HAVA := 0.0125          # hava direnci katsayısı (a = -k·|v|·v)
const MAGNUS := 0.0042        # falso etkisi
const YUVARLANMA := 1.0      # çimde yavaşlama (m/s²)
const ZIPLAMA := 0.50         # dikey sekme katsayısı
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

var tutan := false            # kaleci elinde: konumu _kaleci_elde verir

func adim(dt: float):
	if tutan:
		_gorsel_dondur(dt)
		return
	# saha.html top fiziği: 1/120 sn'lik alt adımlar; yerde sabit yuvarlanma + hız² direnci, havada direnç ve falso
	var n := maxi(1, int(ceil(dt * 120.0 - 0.001))); var h := dt / n
	for i in n: _alt(h)
	var p := position; var v := hiz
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
		disarida = true; var eski := position; hiz = v
		emit_signal("out_oldu", p, son_dokunan)
		if position != eski: _gorsel_dondur(dt); return   # top taç/korner noktasına kondu: aşağıdaki yazma onu geri alıyordu, görünmeyen top tribünde uçuyor, kamera peşinden dönüyordu (28 Ara)
	hiz = v
	position = p
	_gorsel_dondur(dt)

func _alt(h: float):
	var p := position; var v := hiz
	v.y -= G * h
	if p.y > R + 0.03: v *= maxf(0.0, 1.0 - HAVA * v.length() * h)
	var s := sqrt(v.x * v.x + v.z * v.z)
	if absf(donus.y) > 0.02:
		if p.y > R + 0.06 and s > 0.5:
			var k := -donus.y * h * 9.0 * minf(1.5, s / 26.0) / s; var ox := v.x
			v.x -= v.z * k; v.z += ox * k; donus.y *= pow(0.5, h)
		elif p.y <= R + 0.06: donus.y *= pow(0.02, h)
	p += v * h
	if p.y < R:
		p.y = R
		if v.y < -0.6: v = Vector3(v.x * yatay_k, -v.y * ZIPLAMA * sekme_k, v.z * yatay_k)
		else: v.y = 0.0
	if p.y <= R + 0.03:
		var yh := sqrt(v.x * v.x + v.z * v.z)
		if yh > 0.0: var q := maxf(0.0, yh - (YUVARLANMA * surt_k + HAVA * yh * yh) * h) / yh; v.x *= q; v.z *= q
	# direkler ve üst direk (geri sekme 0,62; sürtünme %10)
	var sx := signf(p.x); var kx := sx * SAHA_X; var rm := R + DIREK_R
	if absf(p.x - kx) < 1.0 and p.y < KALE_H + rm:
		for sz in [-1.0, 1.0]:
			var d := Vector2(p.x - kx, p.z - sz * KALE_YARI); var l := d.length()
			if p.y < KALE_H and l < rm and l > 0.0001:
				var u := d / l; p.x = kx + u.x * rm; p.z = sz * KALE_YARI + u.y * rm; v = _yansit(v, Vector3(u.x, 0, u.y))
		if absf(p.z) < KALE_YARI:
			var e := Vector2(p.x - kx, p.y - KALE_H); var l2 := e.length()
			if l2 < rm and l2 > 0.0001: var u2 := e / l2; p.x = kx + u2.x * rm; p.y = KALE_H + u2.y * rm; v = _yansit(v, Vector3(u2.x, u2.y, 0))
	position = p; hiz = v

func _yansit(v: Vector3, n: Vector3) -> Vector3:
	var vn := v.dot(n)
	if vn >= 0.0: return v
	if v.length() > 6.0: emit_signal("direk", v.length())
	v -= 1.62 * vn * n; donus *= 0.4
	return v - (v - n * v.dot(n)) * 0.1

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
	var yat := Vector2(hiz.x, hiz.z); var h := yat.length()
	if h < 0.05: return Vector3(position.x, 0, position.z)
	var ya := YUVARLANMA * surt_k + HAVA * h * h * 0.6
	var tt: float = min(t, h / ya)
	var yol := h * tt - 0.5 * ya * tt * tt
	var y2 := yat / h * yol
	return Vector3(position.x + y2.x, 0, position.z + y2.y)
