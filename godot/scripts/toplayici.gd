# TOP TOPLAYICILAR (saha.html TT): top taç, korner ya da kale vuruşuna çıkınca çıkan top yoluna devam edip panoların önünde durur; duran top
# noktasına en yakın top toplayıcı elindeki topu tutar, atıcı yaklaşınca (en geç 3,2 sn) ona atar. Top varana dek vuruş yapılmaz.
extends Node3D
const R := 0.11
const X := 52.5
const Z := 34.0
var ana
var aktif := {}         # {b, t, faz, at, u, son, tur, bas}
var _L := []            # {n: MeshInstance3D, ry0, poz}
var _top: MeshInstance3D
var _terk: MeshInstance3D
var _tv := Vector3.ZERO
var _tt := 9.0

func kur(a, top_mesh: Mesh, top_mat: Material):
	ana = a
	var Y := []
	for sz in [-1.0, 1.0]:
		for x in ([-45.0, -29.0, 29.0, 45.0] if sz > 0 else [-45.0, -23.0, 0.0, 23.0, 45.0]): Y.append(Vector3(x, 0, sz * (Z + 1.75)))
	for sx in [-1.0, 1.0]:
		for k in [-1.0, 1.0]: Y.append(Vector3(sx * (X + 2.3), 0, k * (3.66 + 4.3))); Y.append(Vector3(sx * (X + 2.3), 0, k * (Z - 5.0)))
	for p in Y:
		# 30 Ara: Model Üretme saha_toplayici (topu göğsünde tutar, iki elle atar); hareket yalnız topu tutan oyuncuda oynar, diğerleri duruşta donar
		var m: Node3D = _INS.insan("toplayici", ["h_toplayici_atma"]); m.position = p
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ry := atan2(-p.x, 0.0) if absf(p.x) > X else atan2(0.0, -p.z); m.rotation.y = ry; add_child(m)
		var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false); var b := {"n": m, "ry0": ry, "poz": -1, "ap": ap}; _L.append(b); _poz(b, 0)
	for i in 2:
		var t := MeshInstance3D.new(); t.mesh = top_mesh; t.material_override = top_mat; t.visible = false; add_child(t)
		if i == 0: _top = t
		else: _terk = t

func basla(nokta: Vector3, tur: String, cikis: Vector3, hiz: Vector3, i := -1):
	if i < 0:
		var ed := 1e9
		for j in _L.size(): var d: float = _L[j].n.position.distance_to(nokta); if d < ed: ed = d; i = j
	aktif = {"b": i, "t": 0.0, "faz": 0, "at": 0.0, "u": 0.7, "tur": tur, "son": Vector3(nokta.x, R, nokta.z), "bas": Vector3.ZERO}
	ana.top.visible = false; _top.visible = true; _elde()
	_terk.position = Vector3(cikis.x, maxf(R, cikis.y), cikis.z); _tv = Vector3(hiz.x * 0.7, hiz.y * 0.5, hiz.z * 0.7); _tt = 0.0; _terk.visible = true
	if _tv.length() < 2.0: _tv = (_tv.normalized() if _tv.length() > 0.05 else Vector3(sign(cikis.x) if absf(cikis.x) > X else 0.0, 0, sign(cikis.z) if absf(cikis.z) > Z else 0.0)) * 2.0

const _INS := preload("res://scripts/insan.gd")
func _elde(): var b = _L[aktif.b].n; _top.position = b.position + Vector3(sin(b.rotation.y) * 0.32, 1.08, cos(b.rotation.y) * 0.32)
# duruş: 0 bekler, 1 topu göğsünde tutar, 2 atar
func _poz(b: Dictionary, pz: int):
	if pz == b.poz: return
	b.poz = pz; var ap: AnimationPlayer = b.ap; ap.speed_scale = 1.0
	match pz:
		0: ap.play("Atak_Bekleme"); ap.seek(0.4, true); ap.pause()
		1: ap.play("h_toplayici_atma"); ap.seek(0.05, true); ap.pause()
		2: ap.play("h_toplayici_atma"); ap.seek(0.25, true); ap.speed_scale = 1.6

func at(u: float, h: float):
	if aktif.is_empty() or aktif.faz != 0: return
	aktif.faz = 1; aktif.at = aktif.t; aktif.u = u; aktif.son.y = h; aktif.bas = _top.position + Vector3(0, 0.75, 0)

func bitir():
	if aktif.is_empty(): return
	aktif = {}; _top.visible = false; ana.top.visible = true

func sifirla(): bitir(); if _terk: _terk.visible = false

func adim(dt: float, alici, yerel := true):
	if _terk.visible: _yuvarla(dt)
	for j in _L.size():
		var b: Dictionary = _L[j]; var hr: float = b.ry0; var pz := 0
		if not aktif.is_empty() and aktif.b == j:
			hr = atan2(aktif.son.x - b.n.position.x, aktif.son.z - b.n.position.z); pz = 1 if aktif.faz == 0 else (2 if aktif.t - aktif.at < 0.35 else 0)
		if absf(angle_difference(b.n.rotation.y, hr)) > 0.002: b.n.rotation.y = lerp_angle(b.n.rotation.y, hr, minf(1.0, dt * 6.0))
		if pz == 2 and b.poz == 2: pass
		elif pz == 0 and b.poz == 2 and b.ap.is_playing(): pass   # atış hareketi bitsin
		else: _poz(b, pz)
	if aktif.is_empty(): return
	aktif.t += dt
	if aktif.faz == 0:
		_elde()
		if yerel:
			var ad: float = Vector2(alici.position.x - aktif.son.x, alici.position.z - aktif.son.z).length() if alici != null else 0.0
			if aktif.t > 0.85 and (ad < 9.0 or aktif.t > 3.2): at(clampf(aktif.son.distance_to(_top.position) / 12.0, 0.45, 1.15), 1.9 if aktif.tur == "tac" and ad < 2.5 else R)
		elif aktif.t > 5.0: at(0.7, R)
	else:
		var k := minf(1.0, (aktif.t - aktif.at) / aktif.u); var y := minf(4.2, 0.8 + aktif.bas.distance_to(aktif.son) * 0.13)
		_top.position = aktif.bas.lerp(aktif.son, k) + Vector3(0, 4.0 * y * k * (1.0 - k), 0); _top.rotate_x(dt * 9.0)
		if k >= 1.0: bitir()

func _yuvarla(dt: float):   # çıkan top: seker, yavaşlar, panoya çarpıp durur; 7 sn sonra kaldırılır
	_tt += dt; _tv.y -= 9.8 * dt; var p := _terk.position + _tv * dt
	if p.y < R:
		p.y = R; _tv.y = absf(_tv.y) * 0.42 if absf(_tv.y) > 1.4 else 0.0
		var f := maxf(0.0, 1.0 - 1.6 * dt); _tv.x *= f; _tv.z *= f
	if absf(p.z) > Z + 2.15: p.z = sign(p.z) * (Z + 2.15); _tv.z *= -0.3
	if absf(p.x) > X + 3.15: p.x = sign(p.x) * (X + 3.15); _tv.x *= -0.3
	if absf(p.z) < Z + 0.3 and absf(p.x) < X + 0.3:   # sahanın içine geri yuvarlanmasın
		if absf(p.x) > X - 0.5: p.x = sign(p.x) * (X + 0.3); _tv.x = 0.0
		else: p.z = (sign(p.z) if p.z != 0.0 else 1.0) * (Z + 0.3); _tv.z = 0.0
	_terk.position = p; _terk.rotate_x(_tv.z * dt / R); _terk.rotate_z(-_tv.x * dt / R)
	if _tt > 7.0 or (_tt > 1.6 and absf(_tv.x) + absf(_tv.z) < 0.5): _terk.visible = false   # duran ikinci top sahada unutulmuş gibi görünmesin
