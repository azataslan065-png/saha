# YÖNETİCİNİN ÖZEL OYUNCU GÖRÜNÜMÜ (saha.html ozelGorunumUygula): oyuncuHavuzu/{id}/gorunum varsa oyuncu o yüz, saç, sakal ve vücutla oynar.
# Vücut hesabı arka iş parçacığında yapılır (oyun durmaz), sonuç cihazda saklanır; hazır olunca oyuncu yerinde değişir. Olmazsa standart model kalır.
extends Node
const Deform := preload("res://scripts/ozel_deform.gd")
const SAKAL := {"yok": [0, 0, 0], "kirli": [0.5, 0.5, 0.5], "kisa": [1, 1, 1], "hat": [0.8, 0.75, 0], "keci": [0, 1, 1], "biyik": [0, 0, 1], "top": [0, 1, 0], "favori": [1, 0, 0], "favbiyik": [1, 0, 1], "kirlibiyik": [0.45, 0.45, 1], "hafif": [0.28, 0.28, 0.28]}
const KAPSIZ := ["kazima", "uc", "mohawk", "ustuzun"]   # saç tabanı görünmeyen stiller
const PARCA := ["Sort", "Forma", "Tozluk", "Ten", "Krampon", "Goz", "Sac"]
const KLASOR := "user://ozel/"
const SURUM := 1
var ana
var V := {"saçStil": "kisa", "sakal": "kisa", "ten": "#c99b78", "sac": "#2a1d16", "goz": "#4a2c17", "krampon": "#d3360c", "boy": 182.0, "hairL": 1.0, "hairV": 1.0, "scalp": 0.95, "browD": 1.0, "beardD": 0.75, "beardL": 0.0, "yuzG": 1.0, "yuzX": 0.0, "yuzY": 0.0, "yuzS": 0.0, "yuzR": 0.0}
var _tab := {}      # parça → {A, lods, fmt, skin}
var _kemik := {}    # ad → {B: Transform3D (bağlama), pos0}
var _hazir := {}    # anahtar → sonuç
var _surer := {}
var _vp: SubViewport

func kur(a): ana = a

func uygula(L: Array):
	if String(ana.ayarlar.al("kalite", "orta")) == "dusuk": return
	for o in L:
		var h = ana.veri.havuz.get(o.havuz_id) if o.havuz_id != "" else null
		var g = h.get("gorunum") if h is Dictionary else null
		if g is Dictionary and not g.is_empty(): _gecir(o, String(o.havuz_id), g)
		elif o.has_meta("ozel"): _geri(o)

func _taban(o):   # ilk kullanımda standart modelden köşe, kemik ve bağlama bilgisi alınır
	if not _tab.is_empty(): return
	var sk: Skeleton3D = o.model.find_children("*", "Skeleton3D", true, false)[0]
	for ad in PARCA:
		var mi: MeshInstance3D = o.model.find_child(ad, true, false); if mi == null: continue
		var lod := {}
		for l in RenderingServer.mesh_get_surface(mi.mesh.get_rid(), 0).get("lods", []):
			var d: PackedByteArray = l.index_data; var ix := PackedInt32Array(); var n := d.size() / 2; ix.resize(n)
			for i in n: ix[i] = d.decode_u16(i * 2)
			lod[float(l.edge_length)] = ix
		_tab[ad] = {"A": mi.mesh.surface_get_arrays(0), "lod": lod, "skin": mi.skin, "mat": mi.mesh.surface_get_material(0)}
		for i in mi.skin.get_bind_count():
			var k := String(mi.skin.get_bind_name(i))
			if k != "" and not _kemik.has(k): _kemik[k] = {"B": mi.skin.get_bind_pose(i).affine_inverse(), "pos0": sk.get_bone_rest(sk.find_bone(k)).origin}

func _p(g: Dictionary) -> Dictionary:
	var p := V.duplicate(); p.merge(g, true); return p

func _gecir(o, id: String, g: Dictionary):
	var an := (JSON.stringify(g, "", true) + str(SURUM)).md5_text()
	if o.get_meta("ozel", "") == an: return
	if not _hazir.has(an):
		if _surer.has(an): _surer[an].append([o, id]); return
		_taban(o); _surer[an] = [[o, id]]; var p := _p(g)
		var ten: Texture2D = await _ten_dokusu(p)
		var kutu := {"s": null}
		var gorev := WorkerThreadPool.add_task(func(): kutu.s = _hesapla(p, an), false, "ozel gorunum")
		while not WorkerThreadPool.is_task_completed(gorev): await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(gorev)
		if kutu.s != null: _hazir[an] = _kurulum(kutu.s, p, ten)
		var bek: Array = _surer[an]; _surer.erase(an)
		if not _hazir.has(an): return
		for b in bek: if is_instance_valid(b[0]) and String(b[0].havuz_id) == b[1]: _giydir(b[0], an)
		return
	_giydir(o, an)

# ── arka iş parçacığı: köşeler, normaller, kemikler, saç ve sakal telleri ──
func _hesapla(p: Dictionary, an: String) -> Dictionary:
	var dy := KLASOR + an + ".bin"
	if FileAccess.file_exists(dy):
		var f := FileAccess.open_compressed(dy, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); var r = f.get_var() if f else null
		if r is Dictionary and r.has("ust"): return r
	var D = Deform.new(); D.ayarla(p); var out := {"pos": {}, "nor": {}, "j": {}}
	const E := 0.004
	for ad in _tab:
		var P: PackedVector3Array = _tab[ad].A[0]; var N: PackedVector3Array = _tab[ad].A[1]; var po := PackedVector3Array(); var no := PackedVector3Array(); po.resize(P.size()); no.resize(P.size())
		for i in P.size():
			var v := P[i]; var n := N[i]; var o: Vector3 = D.deform(v.x, v.y, v.z); po[i] = o
			var t := Vector3(n.y - n.z * 0.3, -n.x + n.z * 0.2, n.x * 0.3 - n.y * 0.2).normalized(); if t == Vector3.ZERO: t = Vector3.RIGHT
			var b := n.cross(t); var a1 := v + t * E; var b1 := v + b * E
			var c: Vector3 = (D.deform(a1.x, a1.y, a1.z) - o).cross(D.deform(b1.x, b1.y, b1.z) - o)
			if c.dot(n) < 0.0: c = -c
			no[i] = c.normalized() if c.length_squared() > 1e-16 else n
		out.pos[ad] = po; out.nor[ad] = no
	for k in _kemik: var q: Vector3 = _kemik[k].B.origin; out.j[k] = D.deform(q.x, q.y, q.z)
	var bas: Vector3 = out.j.get("Head", Vector3.ZERO); var Ri: Basis = _kemik["Head"].B.basis.inverse()
	var sy := "res://assets/ozel/sac_%s.res" % String(p["saçStil"])
	if ResourceLoader.exists(sy): out["sac"] = _kart(D, load(sy), float(p.hairL), float(p.hairV), Ri, bas)
	if float(p.beardL) > 0.05: out["sakal"] = _kart(D, load("res://assets/ozel/sac_sakal.res"), float(p.beardL), 1.0, Ri, bas)
	out["ust"] = D.deform(0.0, 1.785, 0.02).y
	DirAccess.make_dir_recursive_absolute(KLASOR); _temizle()
	var fy := FileAccess.open_compressed(dy, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); if fy: fy.store_var(out); fy.close()
	return out

func _kart(D, m: ArrayMesh, L: float, hv: float, Ri: Basis, bas: Vector3) -> PackedVector3Array:   # kök sabit, boy ve hacim; sonuç baş kemiği yerel uzayında
	var P: PackedVector3Array = m.surface_get_arrays(0)[0]; var st: PackedInt32Array = m.get_meta("st"); var po := PackedVector3Array(); po.resize(P.size()); var off := 0
	for s in range(0, st.size(), 2):
		var w := st[s + 1]
		for i in range(off, off + st[s], w):
			var r := (P[i] + P[i + 1]) / 2.0
			for j in range(i, i + w):
				var q := r + (P[j] - r) * L
				if hv != 1.0: var v := hv - 1.0; q += Vector3(q.x * v * 0.14, (q.y - 1.68) * v * 0.24, (q.z + 0.01) * v * 0.14)
				po[j] = Ri * (D.deform(q.x, q.y, q.z) - bas)
		off += st[s]
	return po

func _temizle():   # cihazda en çok 60 görünüm saklanır
	var L := Array(DirAccess.get_files_at(KLASOR)); if L.size() < 60: return
	L.sort_custom(func(a, b): return FileAccess.get_modified_time(KLASOR + a) < FileAccess.get_modified_time(KLASOR + b))
	for i in L.size() - 50: DirAccess.remove_absolute(KLASOR + L[i])

# ── ten dokusu: tek kare çizilir ──
func _ten_dokusu(p: Dictionary) -> Texture2D:
	var foto: Texture2D = await ana.hizmet.gorsel_al(String(p.yuzUrl)) if String(p.get("yuzUrl", "")) != "" else null
	while _vp != null: await get_tree().process_frame
	_vp = SubViewport.new(); _vp.size = Vector2i(512, 512); _vp.disable_3d = true; _vp.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(_vp)
	var r := TextureRect.new(); r.texture = load("res://assets/ozel/ten.png"); r.size = Vector2(512, 512); var m := ShaderMaterial.new(); m.shader = load("res://assets/ozel/ten.gdshader"); r.material = m; _vp.add_child(r)
	for k in ["m1", "m2", "har"]: m.set_shader_parameter(k, load("res://assets/ozel/%s.png" % k))
	var tn := Color.from_string(String(p.ten), Color("#c99b78")) * 255.0; var sc := Color.from_string(String(p.sac), Color("#2a1d16")) * 255.0; var sk: Array = SAKAL.get(String(p.sakal), SAKAL.yok)
	for x in [["tr", Vector3(tn.r / 201.0, tn.g / 155.0, tn.b / 120.0)], ["sac", Vector3(sc.r, sc.g, sc.b)], ["sak", Vector3(sk[0], sk[1], sk[2])], ["d", float(p.beardD)], ["bd", float(p.browD)], ["sd", float(p.scalp)], ["yg", float(p.yuzG)], ["yz", Vector4(p.yuzX, p.yuzY, p.yuzS, p.yuzR)], ["foto_var", foto != null], ["foto", foto]]: m.set_shader_parameter(x[0], x[1])
	await get_tree().process_frame; await RenderingServer.frame_post_draw
	var im: Image = _vp.get_texture().get_image(); _vp.queue_free(); _vp = null
	if im == null or im.is_empty(): return null
	im.convert(Image.FORMAT_RGB8); im.generate_mipmaps(); return ImageTexture.create_from_image(im)

func _goz(hex: String) -> Texture2D:
	var E := Color.from_string(hex, Color("#4a2c17")) * 255.0; var e := [E.r, E.g, E.b]; var T := 64; var im := Image.create(T, T, false, Image.FORMAT_RGB8); var v := [222.0, 215.0, 209.0]
	for y in T:
		for x in T:
			var dx := x - T / 2.0 + 0.5; var dy := y - T / 2.0 + 0.5; var rr := Vector2(dx, dy).length() / (T / 2.0); var a := atan2(dy, dx); var ra := (sin(a * 48) * 0.5 + 0.5) * 0.35 + (sin(a * 19 + 1) * 0.5 + 0.5) * 0.3
			var sh := (0.7 + ra * 1.1) * (1.25 - 0.55 * rr / 0.238); var mm := clampf((0.238 - rr) / 0.012, 0, 1); var ri := exp(-pow((rr - 0.238) / 0.022, 2)); var hl := exp(-(pow((x - T * 0.535) / (T / 85.0), 2) + pow((y - T * 0.46) / (T / 85.0), 2))); var c := []
			for i in 3: var k: float = (v[i] * (1 - mm) + e[i] * sh * mm) * (1 - ri * 0.75); var m2 := clampf((0.092 - rr) / 0.012, 0, 1); k = (k * (1 - m2) + 4 * m2) * (1 - 0.42 * clampf((0.42 - float(y) / T) / 0.3, 0, 1)); c.append(minf(255, k + hl * 150) / 255.0)
			im.set_pixel(x, y, Color(c[0], c[1], c[2]))
	return ImageTexture.create_from_image(im)

# ── hesaptan mesh, bağlama ve malzemeler ──
func _kurulum(s: Dictionary, p: Dictionary, ten: Texture2D) -> Dictionary:
	var R := {"mesh": {}, "skin": {}, "mat": {}, "kemik": {}, "gizle": String(p["saçStil"]) in KAPSIZ, "tel": []}
	for ad in _tab:
		var A: Array = _tab[ad].A.duplicate(); A[0] = s.pos[ad]; A[1] = s.nor[ad]
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], _tab[ad].lod); m.surface_set_material(0, _tab[ad].mat); R.mesh[ad] = m
		var e: Skin = _tab[ad].skin; var y := Skin.new()
		for i in e.get_bind_count(): var k := String(e.get_bind_name(i)); y.add_named_bind(k, Transform3D(_kemik[k].B.basis, s.j[k]).affine_inverse())
		R.skin[ad] = y
	R.kemik = s.j; var sc := Color.from_string(String(p.sac), Color("#2a1d16"))
	if ten != null: var t: BaseMaterial3D = _tab.Ten.mat.duplicate(); t.albedo_texture = ten; t.albedo_color = Color.WHITE; R.mat["Ten"] = t
	var gz: BaseMaterial3D = _tab.Goz.mat.duplicate(); gz.albedo_texture = _goz(String(p.goz)); gz.albedo_color = Color.WHITE; R.mat["Goz"] = gz
	var sm: BaseMaterial3D = _tab.Sac.mat.duplicate(); sm.albedo_texture = load("res://assets/ozel/sacg.png"); sm.albedo_color = sc; R.mat["Sac"] = sm
	if String(p.krampon) != "#d3360c": var kr: BaseMaterial3D = _tab.Krampon.mat.duplicate(); kr.albedo_color = Color.from_string(String(p.krampon), Color("#d3360c")); R.mat["Krampon"] = kr
	# not: bilgisayardaki yazılım Vulkan (lavapipe) alpha scissor telleri siyah çiziyor; telefon ve gl_compatibility doğru
	var tm := StandardMaterial3D.new(); tm.albedo_texture = load("res://assets/ozel/tel.png"); tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; tm.alpha_scissor_threshold = 0.42; tm.cull_mode = BaseMaterial3D.CULL_DISABLED; tm.roughness = 0.9
	var l := sc.srgb_to_linear(); tm.albedo_color = Color(l.r * 1.7, l.g * 1.7, l.b * 1.7).linear_to_srgb().clamp()
	if s.has("sac"): R.tel.append(_tel_mesh(load("res://assets/ozel/sac_%s.res" % String(p["saçStil"])), s.sac, tm, PackedInt32Array()))
	if s.has("sakal"):
		var b: ArrayMesh = load("res://assets/ozel/sac_sakal.res"); var reg: PackedByteArray = b.get_meta("r"); var ix: PackedInt32Array = b.surface_get_arrays(0)[Mesh.ARRAY_INDEX]; var tut := PackedInt32Array(); var B: Array = SAKAL.get(String(p.sakal), SAKAL.yok)
		for c in reg.size(): if float(B[reg[c]]) > 0.2: tut.append_array(ix.slice(c * 12, c * 12 + 12))
		if tut.size() > 0: R.tel.append(_tel_mesh(b, s.sakal, tm, tut))
	R["olcek"] = float(p.boy) / 100.0 / float(s.ust); R["dy"] = (s.j.Hips.y - _kemik.Hips.B.origin.y) * R.olcek
	return R

func _tel_mesh(m: ArrayMesh, pos: PackedVector3Array, mat: Material, ix: PackedInt32Array) -> ArrayMesh:
	var A := m.surface_get_arrays(0); A[0] = pos; var N: PackedVector3Array = A[1]; var Ri: Basis = _kemik["Head"].B.basis.inverse()
	for i in N.size(): N[i] = Ri * N[i]
	A[1] = N; if ix.size() > 0: A[Mesh.ARRAY_INDEX] = ix
	var y := ArrayMesh.new(); y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); y.surface_set_material(0, mat); return y

# ── oyuncuya giydir / geri al ──
func _sakla(o):
	if o.has_meta("oz_eski"): return
	var e := {"olcek": o.model.scale, "y": o.model.position.y}
	for ad in PARCA + ["SacTel"]:
		var mi: MeshInstance3D = o.model.find_child(ad, true, false); if mi: e[ad] = [mi.mesh, mi.skin, mi.visible]
	o.set_meta("oz_eski", e)

func _giydir(o, an: String):
	if o.get_meta("ozel", "") == an: return
	_sakla(o); _tel_sil(o); var R: Dictionary = _hazir[an]; var sk: Skeleton3D = o.model.find_children("*", "Skeleton3D", true, false)[0]
	for ad in R.mesh:
		var mi: MeshInstance3D = o.model.find_child(ad, true, false); mi.mesh = R.mesh[ad]; mi.skin = R.skin[ad]
		if ad in ["Ten", "Goz", "Sac", "Krampon"]: mi.set_surface_override_material(0, R.mat.get(ad))
	o.model.find_child("Sac", true, false).visible = not R.gizle
	var st = o.model.find_child("SacTel", true, false); if st: st.visible = false
	_kemik_yaz(sk, R.kemik)
	var b := BoneAttachment3D.new(); b.name = "OzelTel"; sk.add_child(b); b.bone_name = "Head"
	for m in R.tel: var t := MeshInstance3D.new(); t.mesh = m; t.visibility_range_end = 34.0; t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.add_child(t)
	o.model.scale = Vector3.ONE * R.olcek; o.model.position.y = R.dy; o.set_meta("ozel", an)

func _kemik_yaz(sk: Skeleton3D, J: Dictionary):   # kemik uzunlukları yeni vücuda göre (Hips canlandırmadan gelir)
	for k in _kemik:
		var i := sk.find_bone(k); var u := sk.get_bone_parent(i); if u < 0: continue
		var un := sk.get_bone_name(u); if not _kemik.has(un): continue
		var fark: Vector3 = Vector3.ZERO if J.is_empty() else (J[k] - J[un]) - (_kemik[k].B.origin - _kemik[un].B.origin)
		var y: Vector3 = _kemik[k].pos0 + _kemik[un].B.basis.inverse() * fark; var r := sk.get_bone_rest(i); r.origin = y; sk.set_bone_rest(i, r); sk.set_bone_pose_position(i, y)

func _tel_sil(o):
	var b = o.model.find_child("OzelTel", true, false)
	if b: b.get_parent().remove_child(b); b.queue_free()

func _geri(o):
	var e: Dictionary = o.get_meta("oz_eski"); _tel_sil(o)
	for ad in PARCA + ["SacTel"]:
		if e.has(ad): var mi: MeshInstance3D = o.model.find_child(ad, true, false); mi.mesh = e[ad][0]; mi.skin = e[ad][1]; mi.visible = e[ad][2]; if ad in ["Ten", "Goz", "Sac", "Krampon"]: mi.set_surface_override_material(0, null)
	_kemik_yaz(o.model.find_children("*", "Skeleton3D", true, false)[0], {}); o.model.scale = e.olcek; o.model.position.y = e.y; o.remove_meta("ozel")
