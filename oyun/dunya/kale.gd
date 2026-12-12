# Kale (7,32 x 2,44 m). Yerel uzayda kale çizgisi x = 0, ağ +x yönünde (saha dışına).
# - Direk + üst direk: tek parça yuvarlak boru (Ø 12 cm), köşeler kavisli; zemine 3 cm gömülü → gölge dibinden kopmaz.
# - Ağ: çatı biçimli, zeminde 2,0 m derin. Dört panel, kenarları çerçeveye bağlı; iç noktalar Verlet ile
#   fiziksel tepki verir (top çarpınca dalgalanır, sonra durulur ve uyur).
# - Ağ malzemesi alfa kesmeli (gölge verir); doku mip'leri kapsamayı koruyacak şekilde elle üretilir
#   (bkz. _ag_dokusu): uzakta ağ ve ağ gölgesi kaybolmaz, desen titreşmez.
extends Node3D

const YARI := 3.66
const YUK := 2.44
const R_DIREK := 0.06
const DERIN := 2.0
const ARKA_UST := 1.5
const R_BORU := 0.02
const ARALIK := 0.24          # ağ benzetim noktaları arası (m)
const GOZ := 0.12             # ağ gözü (m), dokuda 8 göz = 0,96 m

class AgPanel:
	var nu: int
	var nv: int
	var p: PackedVector3Array      # şimdiki
	var o: PackedVector3Array      # önceki
	var dinlenme: PackedVector3Array
	var sabit: PackedByteArray
	var uv: PackedVector2Array
	var lu: float
	var lv: float

var paneller: Array[AgPanel] = []
var ag_mesh: ArrayMesh
var ag_dugum: MeshInstance3D
var ag_mat: StandardMaterial3D
var _uyanik := 0.0

func kur(yon: int, ag_golge: bool):
	rotation.y = 0.0 if yon > 0 else PI
	var boya := StandardMaterial3D.new()
	boya.albedo_color = Color(0.97, 0.97, 0.97); boya.roughness = 0.42; boya.metallic_specular = 0.35
	var gri := StandardMaterial3D.new(); gri.albedo_color = Color(0.72, 0.73, 0.75); gri.roughness = 0.5
	# direkler ve üst direk: tek yol, köşeler R_DIREK*2 yarıçaplı kavis
	var k := R_DIREK * 2.0
	var yol := PackedVector3Array([Vector3(0, -0.03, -YARI), Vector3(0, YUK - k, -YARI)])
	for i in range(1, 6):
		var a := PI * 0.5 * i / 6.0
		yol.append(Vector3(0, YUK - k + sin(a) * k, -YARI + k - cos(a) * k))
	yol.append(Vector3(0, YUK, -YARI + k)); yol.append(Vector3(0, YUK, YARI - k))
	for i in range(1, 6):
		var a := PI * 0.5 * i / 6.0
		yol.append(Vector3(0, YUK - k + cos(a) * k, YARI - k + sin(a) * k))
	yol.append(Vector3(0, YUK - k, YARI)); yol.append(Vector3(0, -0.03, YARI))
	_boru(yol, R_DIREK, 24, boya)
	# arka çerçeve (ince borular)
	for sz in [-1.0, 1.0]:
		_boru(PackedVector3Array([Vector3(0.06, YUK - 0.04, sz * YARI), Vector3(DERIN, ARKA_UST, sz * YARI), Vector3(DERIN, -0.02, sz * YARI)]), R_BORU, 8, gri)
		_boru(PackedVector3Array([Vector3(0.06, 0.012, sz * YARI), Vector3(DERIN, 0.012, sz * YARI)]), R_BORU, 8, gri)
	_boru(PackedVector3Array([Vector3(DERIN, ARKA_UST, -YARI), Vector3(DERIN, ARKA_UST, YARI)]), R_BORU, 8, gri)
	_boru(PackedVector3Array([Vector3(DERIN, 0.012, -YARI), Vector3(DERIN, 0.012, YARI)]), R_BORU, 8, gri)
	# ağ panelleri (köşe sırası: u0v0, u1v0, u0v1, u1v1)
	var f := 0.07
	paneller.append(_panel(Vector3(f, YUK, -YARI), Vector3(f, YUK, YARI), Vector3(DERIN, ARKA_UST, -YARI), Vector3(DERIN, ARKA_UST, YARI), 0.06))
	paneller.append(_panel(Vector3(DERIN, ARKA_UST, -YARI), Vector3(DERIN, ARKA_UST, YARI), Vector3(DERIN, 0.0, -YARI), Vector3(DERIN, 0.0, YARI), 0.1))
	for sz in [-1.0, 1.0]:
		paneller.append(_panel(Vector3(f, YUK, sz * YARI), Vector3(DERIN, ARKA_UST, sz * YARI), Vector3(f, 0.0, sz * YARI), Vector3(DERIN, 0.0, sz * YARI), 0.04))
	ag_mat = StandardMaterial3D.new()
	ag_mat.albedo_texture = _ag_dokusu()
	ag_mat.albedo_color = Color(0.95, 0.95, 0.96)
	ag_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	ag_mat.alpha_scissor_threshold = 0.5
	ag_mat.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	ag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ag_mat.roughness = 1.0; ag_mat.metallic_specular = 0.0
	ag_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ag_mesh = ArrayMesh.new()
	ag_dugum = MeshInstance3D.new(); ag_dugum.name = "Ag"; ag_dugum.mesh = ag_mesh
	ag_dugum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ag_golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ag_dugum)
	_mesh_yenile()

func ag_golgesi(acik: bool):
	ag_dugum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if acik else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Top ağdaysa: dünya konumu, hızı ve yarıçapı. Ağ noktaları topun dışına itilir, topa tepki hızı döner.
func top_etkisi(konum: Vector3, hiz: Vector3, r: float) -> Vector3:
	var yk := to_local(konum)
	if yk.x < -0.2 or yk.x > DERIN + 0.4 or absf(yk.z) > YARI + 0.4 or yk.y > YUK + 0.4: return hiz
	var yh := global_transform.basis.inverse() * hiz
	var itme := Vector3.ZERO
	var r2 := (r + 0.03) * (r + 0.03)
	for pn in paneller:
		for i in pn.p.size():
			if pn.sabit[i]: continue
			var d: Vector3 = pn.p[i] - yk
			var l2: float = d.length_squared()
			if l2 < r2:
				var l := sqrt(l2) + 1e-5
				var n: Vector3 = d / l
				var duzelt: Vector3 = n * (r + 0.03 - l)
				pn.p[i] += duzelt
				# noktaya topun hızını aktar (Verlet: önceki konumu geri çek)
				pn.o[i] = pn.p[i] - yh * (1.0 / 60.0) * 0.9
				itme -= n * maxf(yh.dot(n) * -1.0, 0.0)
	if itme != Vector3.ZERO:
		_uyanik = 2.5
		# ağ topu yumuşakça tutar: ağa doğru giden bileşen sönümlenir
		yh += itme * 0.35
		yh *= 0.9
	return global_transform.basis * yh

func _physics_process(dt: float):
	if _uyanik <= 0.0: return
	_uyanik -= dt
	var g := Vector3(0, -9.8, 0) * dt * dt
	var enerji := 0.0
	for pn in paneller:
		for i in pn.p.size():
			if pn.sabit[i]: continue
			var v: Vector3 = (pn.p[i] - pn.o[i]) * 0.965           # sönüm
			pn.o[i] = pn.p[i]
			# dinlenme şekline yay (ağ gergin, sarkmaz) + az yerçekimi
			var geri: Vector3 = (pn.dinlenme[i] - pn.p[i]) * 0.045
			pn.p[i] += v + geri + g * 0.15
			enerji += v.length_squared()
		_kisitla(pn)
	_mesh_yenile()
	if enerji < 1e-7 and _uyanik < 2.0: _uyanik = 0.0

func _kisitla(pn: AgPanel):
	var du: float = pn.lu / pn.nu
	var dv: float = pn.lv / pn.nv
	for _t in 2:
		for j in pn.nv + 1:
			for i in pn.nu + 1:
				var a: int = j * (pn.nu + 1) + i
				if i < pn.nu: _yay(pn, a, a + 1, du * 1.04)
				if j < pn.nv: _yay(pn, a, a + pn.nu + 1, dv * 1.04)

func _yay(pn: AgPanel, a: int, b: int, uz: float):
	var d: Vector3 = pn.p[b] - pn.p[a]
	var l := d.length()
	if l <= uz or l < 1e-6: return     # ağ ipi gerilmez ama gevşeyebilir
	var fark := d * ((l - uz) / l) * 0.5
	if not pn.sabit[a]: pn.p[a] += fark
	if not pn.sabit[b]: pn.p[b] -= fark

func _panel(p00: Vector3, p10: Vector3, p01: Vector3, p11: Vector3, bel: float) -> AgPanel:
	var pn := AgPanel.new()
	pn.lu = p00.distance_to(p10); pn.lv = p00.distance_to(p01)
	pn.nu = maxi(2, int(round(pn.lu / ARALIK))); pn.nv = maxi(2, int(round(pn.lv / ARALIK)))
	var orta := (p00 + p10 + p01 + p11) * 0.25
	var normal := (p10 - p00).cross(p01 - p00).normalized()
	if normal.dot(orta - Vector3(DERIN * 0.5, 1.0, 0.0)) < 0.0: normal = -normal   # dışa doğru
	for j in pn.nv + 1:
		for i in pn.nu + 1:
			var u := float(i) / pn.nu; var v := float(j) / pn.nv
			var q := (p00.lerp(p10, u)).lerp(p01.lerp(p11, u), v)
			var kenar := i == 0 or j == 0 or i == pn.nu or j == pn.nv
			# hafif dışa bel verme: gerçek ağ düz değil
			if not kenar: q += normal * bel * sin(u * PI) * sin(v * PI)
			pn.p.append(q); pn.o.append(q); pn.dinlenme.append(q)
			pn.sabit.append(1 if kenar else 0)
			pn.uv.append(Vector2(u * pn.lu, v * pn.lv) / (GOZ * 8.0))
	return pn

func _mesh_yenile():
	var v := PackedVector3Array(); var t := PackedVector2Array(); var idx := PackedInt32Array()
	for pn in paneller:
		var b: int = v.size()
		v.append_array(pn.p); t.append_array(pn.uv)
		for j in pn.nv:
			for i in pn.nu:
				var a: int = b + j * (pn.nu + 1) + i
				idx.append_array([a, a + 1, a + pn.nu + 1, a + 1, a + pn.nu + 2, a + pn.nu + 1])
	var n := PackedVector3Array(); n.resize(v.size())
	for i in range(0, idx.size(), 3):
		var fn: Vector3 = (v[idx[i + 1]] - v[idx[i]]).cross(v[idx[i + 2]] - v[idx[i]])
		n[idx[i]] += fn; n[idx[i + 1]] += fn; n[idx[i + 2]] += fn
	for i in n.size(): n[i] = n[i].normalized()
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = t; arr[Mesh.ARRAY_INDEX] = idx
	ag_mesh.clear_surfaces()
	ag_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	ag_mesh.surface_set_material(0, ag_mat)

# Yol boyunca yuvarlak kesitli boru (kendi geometrisi).
func _boru(yol: PackedVector3Array, r: float, kesit: int, mat: Material):
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var halkalar := []
	var onceki_yan := Vector3.ZERO
	for i in yol.size():
		var ileri: Vector3
		if i == 0: ileri = yol[1] - yol[0]
		elif i == yol.size() - 1: ileri = yol[i] - yol[i - 1]
		else: ileri = (yol[i + 1] - yol[i - 1])
		ileri = ileri.normalized()
		var yan := onceki_yan
		if yan == Vector3.ZERO or absf(yan.dot(ileri)) > 0.99:
			yan = ileri.cross(Vector3.RIGHT if absf(ileri.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD)
		yan = (yan - ileri * yan.dot(ileri)).normalized()
		onceki_yan = yan
		var ust := ileri.cross(yan)
		var h := []
		for s in kesit + 1:
			var a := TAU * s / kesit
			h.append([yol[i] + (yan * cos(a) + ust * sin(a)) * r, (yan * cos(a) + ust * sin(a))])
		halkalar.append(h)
	for i in yol.size() - 1:
		for s in kesit:
			var a0 = halkalar[i][s]; var a1 = halkalar[i][s + 1]; var b0 = halkalar[i + 1][s]; var b1 = halkalar[i + 1][s + 1]
			for q in [a0, b0, a1, a1, b0, b1]:
				st.set_normal(q[1]); st.add_vertex(q[0])
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat
	add_child(m)

# Ağ dokusu: 256² = 8x8 göz. Her mip elle çizilir: ip kalınlığı en az 1 teksel kalır (desen kaybolmaz);
# göz 4 tekselden küçülünce desen yerine %50 dama (dither) yazılır → alfa kesmede yarı saydam görünüm/gölge,
# ama asla tam opak "çarşaf" ya da tamamen boşluk olmaz.
func _ag_dokusu() -> ImageTexture:
	var veri := PackedByteArray()
	var boyut := 256
	var seviye := 0
	while boyut >= 1:
		var goz_px := boyut / 8.0
		for y in boyut:
			for x in boyut:
				var a := 0
				if goz_px >= 4.0:
					var ip := maxf(goz_px * 0.1, 1.0)          # 1,2 cm / 12 cm
					var gx := fmod(x + 0.5, goz_px); var gy := fmod(y + 0.5, goz_px)
					if gx < ip or gy < ip: a = 255
				else:
					a = 255 if (x + y) % 2 == 0 else 0
				veri.append_array([242, 242, 245, a])
		boyut /= 2; seviye += 1
	var img := Image.create_from_data(256, 256, true, Image.FORMAT_RGBA8, veri)
	return ImageTexture.create_from_image(img)
