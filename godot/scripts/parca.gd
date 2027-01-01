# KÜÇÜK PARÇALAR (2 Oca 2027): tribün bayrağı direği, yan hakem bayrağı, hakem kartı. Silindir ve kutu yerine gerçek biçimli ağlar.
# Hepsi bir kez üretilir ve paylaşılır; üçgen sayısı düşüktür (telefon).
static var _b := {}
# Profilin (yarıçap, yükseklik) dikey eksende döndürülmesi; yumuşak normal
static func torna(ad: String, P: Array, dilim := 12) -> ArrayMesh:
	if _b.has(ad): return _b[ad]
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); s.set_smooth_group(0); var n := P.size()
	for i in n:
		var a: Vector2 = P[maxi(0, i - 1)]; var c: Vector2 = P[mini(n - 1, i + 1)]; var t := (c - a).normalized()
		for j in dilim + 1:
			var w := TAU * j / dilim; var d := Vector3(cos(w), 0, sin(w)); s.set_normal((d * t.y - Vector3.UP * t.x).normalized()); s.set_uv(Vector2(float(j) / dilim * 2.0, P[i].y * 4.0)); s.add_vertex(d * P[i].x + Vector3.UP * P[i].y)
	for i in n - 1:
		for j in dilim:
			var q := i * (dilim + 1) + j; var r := q + dilim + 1
			for v in [q, r, q + 1, q + 1, r, r + 1]: s.add_index(v)
	s.generate_tangents(); _b[ad] = s.commit(); return _b[ad]
static func mat(ad: String, renk: Color, metal: float, puruz: float) -> StandardMaterial3D:
	if not _b.has("m" + ad): var m := StandardMaterial3D.new(); m.albedo_color = renk; m.metallic = metal; m.roughness = puruz; _b["m" + ad] = m
	return _b["m" + ad]
static func _ek(ust: Node3D, ag: Mesh, m: Material, golge := true) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = ag; i.material_override = m; ust.add_child(i); if not golge: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i
# Tribün bayrağı direkleri: üç parçalı teleskopik alüminyum boru, ek yerlerinde plastik bilezik, altta tutma yeri, tepede yuvarlak başlık.
# Bütün direkler tek çoklu ağda: toplam 4 çizim (eskiden direk başına 1)
static func direkler(yerler: Array, h: float) -> MultiMeshInstance3D:
	var ag := ArrayMesh.new(); var p := func(P: Array, m: Material, yy := [0.0]):
		var s := SurfaceTool.new()
		for y in yy: s.append_from(torna("d%.3f%.3f" % [P[0].x, P[1].x], P), 0, Transform3D(Basis.IDENTITY, Vector3(0, y, 0)))
		s.commit(ag); ag.surface_set_material(ag.get_surface_count() - 1, m)
	p.call([Vector2(0.030, 0.0), Vector2(0.030, h * 0.36), Vector2(0.024, h * 0.365), Vector2(0.024, h * 0.69), Vector2(0.018, h * 0.695), Vector2(0.018, h)], mat("alu", Color(0.72, 0.74, 0.77), 0.85, 0.34))
	p.call([Vector2(0.0, -0.01), Vector2(0.034, -0.005), Vector2(0.038, 0.03), Vector2(0.036, 0.34), Vector2(0.031, 0.37)], mat("kau", Color(0.05, 0.05, 0.06), 0.0, 0.86))
	p.call([Vector2(0.026, -0.035), Vector2(0.036, -0.028), Vector2(0.037, 0.02), Vector2(0.030, 0.035), Vector2(0.024, 0.04)], mat("pla", Color(0.09, 0.1, 0.11), 0.0, 0.5), [h * 0.36, h * 0.69])
	p.call([Vector2(0.018, -0.01), Vector2(0.03, 0.0), Vector2(0.041, 0.022), Vector2(0.044, 0.045), Vector2(0.038, 0.07), Vector2(0.022, 0.087), Vector2(0.0, 0.092)], mat("pir", Color(0.86, 0.66, 0.28), 0.9, 0.28), [h])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = ag; mm.instance_count = yerler.size()
	for i in yerler.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, yerler[i]))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; return n
# Yan hakem bayrağı: yivli köpük sap, ince mil, kılıf dikişi ve dalgalanan çapraz sarı-kırmızı kumaş
static func yan_bayrak() -> Node3D:
	var g := Node3D.new(); var P := [Vector2(0.0, -0.075), Vector2(0.015, -0.073)]
	for i in 9: var y := -0.068 + i * 0.0165; P.append(Vector2(0.0185, y)); P.append(Vector2(0.0185, y + 0.0105)); P.append(Vector2(0.0162, y + 0.0135))
	P.append(Vector2(0.008, 0.083)); _ek(g, torna("sapyh", P, 14), mat("kopuk", Color(0.045, 0.045, 0.05), 0.0, 0.92))
	_ek(g, torna("milyh", [Vector2(0.0065, 0.07), Vector2(0.006, 0.475), Vector2(0.0085, 0.478), Vector2(0.0085, 0.49), Vector2(0.0, 0.496)], 10), mat("krom", Color(0.78, 0.8, 0.83), 0.95, 0.22))
	_ek(g, torna("kilifyh", [Vector2(0.0095, 0.165), Vector2(0.0105, 0.17), Vector2(0.0105, 0.465), Vector2(0.0095, 0.47)], 10), mat("kilif", Color("#e8c61a"), 0.0, 0.9), false)
	var pm := PlaneMesh.new(); pm.orientation = PlaneMesh.FACE_Z; pm.size = Vector2(0.38, 0.30); pm.subdivide_width = 14; pm.subdivide_depth = 6
	var m := ShaderMaterial.new(); m.shader = preload("res://scripts/bayrak.gdshader"); m.set_shader_parameter("desen", 4); m.set_shader_parameter("c1", Color("#f4d31c")); m.set_shader_parameter("c2", Color("#e02a1d")); m.set_shader_parameter("olcek", 0.15); m.set_shader_parameter("faz", 0.7)
	var b := _ek(g, pm, m); b.position = Vector3(0.198, 0.318, 0); return g
# Hakem kartı: köşeleri yuvarlak, kenarı pahlı ince plastik (8,5 × 12 cm)
static func kart() -> ArrayMesh:
	if _b.has("kart"): return _b["kart"]
	var w := 0.0425; var h := 0.06; var r := 0.008; var k := 0.0011; var C := []
	for q in 4: for i in 5: var a := PI / 2 * q + PI / 8 * i; C.append(Vector2([w, -w, -w, w][q] - [r, -r, -r, r][q], [h, h, -h, -h][q] - [r, r, -r, -r][q]) + Vector2(cos(a), sin(a)) * r)
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var n := C.size()
	for yuz in [1.0, -1.0]:
		for i in n:
			var a: Vector2 = C[i]; var b: Vector2 = C[(i + 1) % n]
			for v in ([Vector2.ZERO, b, a] if yuz > 0 else [Vector2.ZERO, a, b]): s.set_normal(Vector3(v.x * 2.0, v.y * 1.2, yuz).normalized()); s.set_uv(v * 10.0); s.add_vertex(Vector3(v.x, v.y, yuz * k))
	for i in n:
		var a: Vector2 = C[i]; var b: Vector2 = C[(i + 1) % n]; var d := Vector3(a.x + b.x, a.y + b.y, 0).normalized()
		for v in [[a, k], [b, k], [b, -k], [a, k], [b, -k], [a, -k]]: s.set_normal(d); s.set_uv(Vector2.ZERO); s.add_vertex(Vector3(v[0].x, v[0].y, v[1]))
	_b["kart"] = s.commit(); return _b["kart"]
