# DURAN TOP HEDEFİ (saha.html duranHedefHesapla / duranHedefIsaretAdim / _penOdak / topHedefHiz; 1 Oca 2027, AZAT: "duran toplar için topu
# nereye atacağını gösteren bir sistem var, bunu da taşı"). Top, halkanın gösterdiği noktadan geçer; gösterilen yol, vuruşun gerçek yoludur.
#   penaltı ve kaleye yakın serbest vuruş : çubuk kale ağzında nokta seçer (direkler ve üst direk dahil), halka kalede
#   korner ve uzak serbest vuruş          : çubuk sahadaki noktayı kaydırır (yukarı = uzağa ve havadan), halka çimde
#   taç ve kale vuruşu                    : halka, topun gideceği arkadaşın önünde
#   rakibin penaltısı                     : mavi halka, kalecinin atlayacağı nokta
# Seçilen nokta çubuk bırakılınca da durur. Yalnız nişan alanın ekranında görünür.
extends Node3D
const Top = preload("res://scripts/top.gd")
const SX := 52.5; const SZ := 34.0
const SARI := Color(1.0, 0.80, 0.16); const MAVI := Color(0.30, 0.74, 1.0)
var ana
var nisan := Vector2.ZERO; var secildi := false; var _ky := ""; var _son := ""
var H := {}             # {kale, p, v, tip, hava}
var halka: MeshInstance3D; var yol: MeshInstance3D; var _hm: ShaderMaterial; var _ym: ShaderMaterial; var _im := ImmediateMesh.new()
var _gor := 0.0; var _pt := PackedVector3Array()

func kur(a):
	ana = a; name = "DuranHedef"
	halka = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1, 1); halka.mesh = q; _hm = ShaderMaterial.new(); _hm.shader = preload("res://scripts/hedef_halka.gdshader"); _hm.render_priority = 20; halka.material_override = _hm
	yol = MeshInstance3D.new(); yol.mesh = _im; _ym = ShaderMaterial.new(); _ym.shader = preload("res://scripts/hedef_yol.gdshader"); _ym.render_priority = 19; yol.material_override = _ym
	for n in [yol, halka]: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.visible = false; n.extra_cull_margin = 200.0; add_child(n)

static func kare(c: Vector2) -> Vector2:   # dairesel çubuk → kare: çaprazda köşeler tam seçilir
	var k := maxf(absf(c.x), absf(c.y)); return Vector2.ZERO if k < 1e-5 else (c * (minf(1.0, c.length()) / k)).clamp(-Vector2.ONE, Vector2.ONE)
static func odak(c: Vector2, zs: float) -> Vector2:   # çubuk → kale ağzı (z, y)
	var q := kare(c); return Vector2(zs * q.x * Top.KALE_YARI, Top.R + (q.y + 1.0) * 0.5 * (Top.KALE_H - Top.R))

# Kullanıcının kullanacağı duran topun hedefi; yoksa {}
func hesapla(tip: String, takim: int, cubuk: Vector2) -> Dictionary:
	var b: Vector3 = Vector3(ana.top.position.x, Top.R, ana.top.position.z); var h: float = ana.hy(takim); var gx := h * SX
	var kam: Camera3D = ana.kamera; var sag := kam.global_basis.x; sag.y = 0.0; sag = sag.normalized(); var ile := -kam.global_basis.z; ile.y = 0.0; ile = ile.normalized()
	if cubuk.length() > 0.15: nisan = Vector2(cubuk.x, -cubuk.y); secildi = true
	var kaleye := Vector2(gx - b.x, b.z).length()
	if tip == "penalti" or (tip == "serbest" and ana._dolayli == null and kaleye < 32.0):
		var zs := signf(sag.z) if sag.z != 0.0 else 1.0; var o := odak(nisan, zs)
		if tip == "serbest":
			o = Vector2(zs * kare(nisan).x * (Top.KALE_YARI - 0.16), clampf(1.55 + kare(nisan).y * (0.75 if nisan.y > 0.0 else 1.35), 0.2, Top.KALE_H - 0.16))
			var don: float = ana._dk_aci   # ekranı kaydırdıysa nişan da kayar
			o.x = clampf(o.x - zs * don * 7.0 * absf(sag.z), -Top.KALE_YARI - 1.0, Top.KALE_YARI + 1.0)
		var p := Vector3(gx, o.y, o.x); return {"kale": true, "p": p, "tip": tip, "v": _kale_hizi(tip, b, p), "hava": true}
	if tip in ["korner", "serbest"]:
		var u: Vector3 = ana._dk_bak()
		if u == Vector3.ZERO: u = (Vector3(h * (SX - 11.0), 0, 0) - b) if tip == "korner" else Vector3(h * 20.0, 0, b.z * -0.4)
		var d0: float = Vector2(h * (SX - 11.0) - b.x, b.z).length() if tip == "korner" else 22.0; u.y = 0.0; u = u.normalized()
		var p := b + u * d0 + sag * nisan.x * (12.0 if tip == "korner" else 15.0) + ile * nisan.y * (10.0 if tip == "korner" else 14.0)
		p = Vector3(clampf(p.x, -SX + 1.0, SX - 1.0), 0.0, clampf(p.z, -SZ + 1.0, SZ - 1.0))
		var hava: bool = tip == "korner" or nisan.y > 0.35; return {"kale": false, "p": p, "tip": tip, "hava": hava, "v": yer_hizi(b, p, hava)}
	return {}

func yer_hizi(b: Vector3, p: Vector3, hava: bool) -> Vector3:
	var d := Vector3(p.x - b.x, 0, p.z - b.z); var u := maxf(1.0, d.length()); d = d / u
	if hava: var L: Vector2 = ana.oyn.lob_hizi(u, 0.75 + u * 0.027); return d * L.x + Vector3.UP * L.y
	return d * minf(ana.oyn.yer_pas_hizi(u, ana.oyn.pas_varis(u)), 26.0) + Vector3.UP * 0.5

func _kale_hizi(tip: String, b: Vector3, p: Vector3) -> Vector3:
	if tip == "penalti": return ana._hedef_hiz(b, p, 29.0)
	var baraj: bool = not ana.get_meta("baraj", []).is_empty() or not ana._manken.is_empty()
	if not baraj: return ana._hedef_hiz(b, p, 27.0)
	var D := Vector2(p.x - b.x, p.z - b.z).length(); var iyi := Vector3.ZERO
	for vh in [27.0, 24.5, 22.0, 20.0, 18.0, 16.5, 15.0]:   # en sert vuruştan başlayıp barajın üstünden geçen ilk yol
		var v: Vector3 = ana._hedef_hiz(b, p, vh); iyi = v
		if D < 9.0 or ana._ucus_y(Vector2(v.x, v.z).length(), v.y, 6.9) > 2.42: break
	return iyi

static func ucus(b: Vector3, v: Vector3, bit: Vector3, kale: bool) -> PackedVector3Array:   # oyunun top fiziğiyle yol
	var P := PackedVector3Array([b]); var p := b; var dt := 1.0 / 120.0; var uz := Vector2(bit.x - b.x, bit.z - b.z).length()
	for i in 600:
		v.y -= Top.G * dt
		if p.y > Top.R + 0.03: v *= maxf(0.0, 1.0 - Top.HAVA * v.length() * dt)
		p += v * dt; if p.y < Top.R: p.y = Top.R; v.y = absf(v.y) * 0.5 if v.y < -0.6 else 0.0
		if i % 3 == 2: P.append(p)
		if Vector2(p.x - b.x, p.z - b.z).length() >= uz: break
	P.append(bit if kale else Vector3(bit.x, maxf(0.06, p.y), bit.z)); return P

func sifirla(): nisan = Vector2.ZERO; secildi = false; H = {}

# Vuruş anında: o oyuncunun hedefi (yerel kullanıcı). Konuğunki ana._uzak.nh ile gelir.
func al(o) -> Dictionary: return H if not H.is_empty() and o == ana.kontrol and ana.duran_tur == H.tip else {}

func adim(dt: float):
	var tip: String = ana._dk_tur(); var konuk: bool = ana.ag_rol == "konuk"; var gk := false
	var ky := "%s%d%d%d" % [tip, roundi(ana.top.position.x), roundi(ana.top.position.z), ana.devre]
	if ky != _ky: _ky = ky; sifirla(); _son = ""
	var h := {}
	if tip != "" and ana.oyun_acik and ana.hud.is_visible_in_tree():
		var benim: bool = konuk or (ana.duran_oyuncu != null and ana.duran_oyuncu == ana.kontrol and not ana.demo and not ana.has_meta("oto"))
		if benim and not (not konuk and ana._atici != null): h = hesapla(tip, -1 if konuk else 1, ana.hud.joy); if h.is_empty(): h = _alici(tip)
		elif tip == "penalti" and not konuk and ana.kontrol != null and ana.kontrol.mevki == "K" and ana.duran_oyuncu != null and ana.duran_oyuncu.takim == -1:   # kaleci sensin
			if ana.hud.joy.length() > 0.25: nisan = Vector2(ana.hud.joy.x, -ana.hud.joy.y); secildi = true
			if secildi:
				var zs := signf(ana.kamera.global_basis.x.z); var o := odak(nisan, zs if zs != 0.0 else 1.0); gk = true
				h = {"kale": true, "p": Vector3(ana.hy(-1) * SX, o.y, o.x), "tip": "kaleci"}; ana.set_meta("pen_hedef", o); ana.set_meta("pen_secim", clampf(o.x / Top.KALE_YARI, -1.0, 1.0))
	if not h.is_empty() and tip == "korner" and not secildi and ana._korner_var != "" and not ana._korner_rol.is_empty() and ana.ag_rol != "konuk":   # panelden seçilen korner: koşucunun varacağı yer
		var yr: Vector3 = ana._korner_rol.values()[0]; h.p = Vector3(yr.x, 0, yr.z); h.v = yer_hizi(Vector3(ana.top.position.x, Top.R, ana.top.position.z), h.p, ana._korner_var != "kisa"); h["rol"] = true
	H = h; _gor = move_toward(_gor, 0.0 if h.is_empty() else 1.0, dt * 6.0)
	halka.visible = _gor > 0.01; yol.visible = halka.visible and not gk
	_hm.set_shader_parameter("guc", _gor); _ym.set_shader_parameter("guc", _gor)
	if h.is_empty(): return
	var renk := MAVI if gk else SARI; _hm.set_shader_parameter("renk", renk); _ym.set_shader_parameter("renk", renk)
	var p: Vector3 = h.p; var uz: float = ana.kamera.global_position.distance_to(p)   # uzakta da ekranda aynı okunur boyda kalır
	if h.kale: halka.transform = Transform3D(Basis(Vector3.UP, PI / 2.0 * -signf(p.x)).scaled(Vector3.ONE * clampf(uz * 0.042, 1.15, 2.0)), p - Vector3(signf(p.x) * 0.04, 0, 0))
	else: halka.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3.ONE * clampf(uz * 0.085, 2.6, 5.2)), Vector3(p.x, 0.035, p.z))
	if gk: return
	var an := "%.2f %.2f %.2f %s" % [p.x, p.y, p.z, str(h.v.snappedf(0.05))]
	if an != _son: _son = an; _pt = ucus(Vector3(ana.top.position.x, Top.R, ana.top.position.z), h.v, p, h.kale)
	_serit(_pt)

func _alici(tip: String) -> Dictionary:   # taç ve kale vuruşu: pas hangi arkadaşa gidecek
	if not (tip in ["tac", "kale"]) or ana.duran_oyuncu == null or ana.ag_rol == "konuk": return {}
	var j: Vector2 = ana._cubuk(ana.hud.joy); var y := Vector3(j.x, 0, j.y); if y.length() <= 0.2: y = ana._dk_bak()
	var P: Dictionary = ana.oyn.pas_sec(ana.duran_oyuncu, y.normalized() if y.length() > 0.1 else Vector3.ZERO, "")
	if P.is_empty() or P.get("al") == null: return {}
	var v: Vector3 = P.v; var b := Vector3(ana.top.position.x, Top.R, ana.top.position.z); var hd: Vector3 = P.hedef
	if tip == "tac": b.y = 1.9; v = yer_hizi(b, hd, true); v.y *= 0.7
	return {"kale": false, "p": Vector3(hd.x, 0, hd.z), "v": v, "tip": tip, "pas": true, "hava": v.y > 2.0}

func _serit(P: PackedVector3Array):   # kameraya dönük ince şerit; uv.x metre cinsinden (kesik çizgi akar)
	_im.clear_surfaces(); if P.size() < 2: return
	var k: Vector3 = ana.kamera.global_position; var m := 0.0; _im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in P.size():
		var t: Vector3 = (P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]).normalized(); if i > 0: m += P[i].distance_to(P[i - 1])
		var y := t.cross((k - P[i]).normalized()).normalized() * (0.06 + 0.0036 * k.distance_to(P[i])); var or_ := float(i) / (P.size() - 1)
		for s in [-1.0, 1.0]: _im.surface_set_uv(Vector2(m, s * 0.5 + 0.5)); _im.surface_set_uv2(Vector2(or_, 0)); _im.surface_add_vertex(P[i] + y * s)
	_im.surface_end()
