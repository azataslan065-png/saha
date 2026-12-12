# Kale: yuvarlak kesitli direkler (Ø12 cm), üst direk, çatı biçimli derin ağ (2,0 m) ve arka destek boruları.
# Yerel uzayda kale çizgisi x=0'da, ağ +x yönüne (sahanın dışına) uzanır. Kurulurken yön verilir.
# Gölge: direkler ve ağ gölge VERİR (ağ alfa kesmeli; bkz. ag.gdshader). Direkler zemine 4 cm gömülü
# başlar → gölge direğin dibinden kopmadan çıkar.
extends Node3D

const YARI := 3.66           # 7,32 / 2
const YUK := 2.44
const DIREK_R := 0.06        # Ø 12 cm
const DERIN := 2.0           # ağ derinliği (zeminde)
const ARKA_YUK := 1.55       # ağın arka üst kenarı (çatı eğimi)
const BORU_R := 0.022

var ag_mat: ShaderMaterial
var _carp_t := 100.0

func kur(yon: float, ag_golge := true):
	# yon: +1 → x=+52.5 kalesi (ağ +x'e), -1 → x=-52.5
	rotation.y = 0.0 if yon > 0 else PI
	var beyaz := StandardMaterial3D.new()
	beyaz.albedo_color = Color(0.96, 0.96, 0.96); beyaz.roughness = 0.32; beyaz.metallic_specular = 0.6
	var gri := StandardMaterial3D.new()
	gri.albedo_color = Color(0.78, 0.79, 0.8); gri.roughness = 0.45
	# direkler: 4 cm zemine gömülü; üst direk direklerin üstünü örter
	for sz in [-1.0, 1.0]:
		_silindir(Vector3(0, -0.04, sz * YARI), Vector3(0, YUK + DIREK_R, sz * YARI), DIREK_R, beyaz, 20)
	_silindir(Vector3(0, YUK, -YARI - DIREK_R), Vector3(0, YUK, YARI + DIREK_R), DIREK_R, beyaz, 20)
	# arka destek boruları (ince): üstten arkaya eğik kollar, arka üst boru, zemin çerçevesi
	for sz in [-1.0, 1.0]:
		_silindir(Vector3(0.05, YUK - 0.05, sz * YARI), Vector3(DERIN, ARKA_YUK, sz * YARI), BORU_R, gri, 8)
		_silindir(Vector3(DERIN, -0.02, sz * YARI), Vector3(DERIN, ARKA_YUK, sz * YARI), BORU_R, gri, 8)
		_silindir(Vector3(0.05, 0.01, sz * YARI), Vector3(DERIN, 0.01, sz * YARI), BORU_R, gri, 8)
	_silindir(Vector3(DERIN, ARKA_YUK, -YARI), Vector3(DERIN, ARKA_YUK, YARI), BORU_R, gri, 8)
	_silindir(Vector3(DERIN, 0.01, -YARI), Vector3(DERIN, 0.01, YARI), BORU_R, gri, 8)
	# ağ
	ag_mat = ShaderMaterial.new(); ag_mat.shader = load("res://dunya/ag.gdshader")
	ag_mat.set_shader_parameter("golge_acik", 1.0 if ag_golge else 0.0)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := 0.07   # ağ direklerin hemen arkasından başlar
	# çatı (üst direk → arka üst)
	_panel(st, Vector3(a, YUK, -YARI), Vector3(a, YUK, YARI), Vector3(DERIN, ARKA_YUK, -YARI), Vector3(DERIN, ARKA_YUK, YARI), 30, 10)
	# arka
	_panel(st, Vector3(DERIN, ARKA_YUK, -YARI), Vector3(DERIN, ARKA_YUK, YARI), Vector3(DERIN, 0.0, -YARI), Vector3(DERIN, 0.0, YARI), 30, 8)
	# yanlar (dörtgen: ön üst, arka üst, arka alt, ön alt)
	for sz in [-1.0, 1.0]:
		_panel(st, Vector3(a, YUK, sz * YARI), Vector3(DERIN, ARKA_YUK, sz * YARI), Vector3(a, 0.0, sz * YARI), Vector3(DERIN, 0.0, sz * YARI), 10, 10)
	st.generate_normals()
	var ag := MeshInstance3D.new(); ag.name = "Ag"
	ag.mesh = st.commit(); ag.material_override = ag_mat
	ag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(ag)

func ag_golgesi(acik: bool):
	ag_mat.set_shader_parameter("golge_acik", 1.0 if acik else 0.0)

# Top ağa çarptı: dünya noktası ve hızı → dalgalanma
func carp(dunya_nokta: Vector3, hiz: Vector3):
	var yerel := to_local(dunya_nokta)
	var yon := global_transform.basis.inverse() * hiz
	ag_mat.set_shader_parameter("carp_nokta", yerel)
	ag_mat.set_shader_parameter("carp_yon", yon.limit_length(28.0) * 0.012)
	_carp_t = 0.0

func _process(dt: float):
	if _carp_t < 4.0:
		_carp_t += dt
		ag_mat.set_shader_parameter("carp_zaman", _carp_t)

func _silindir(a: Vector3, b: Vector3, r: float, mat: Material, kesit: int):
	var m := MeshInstance3D.new(); var c := CylinderMesh.new()
	c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(b); c.radial_segments = kesit; c.rings = 1
	m.mesh = c; m.material_override = mat
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if abs(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(x, y, x.cross(y)).orthonormalized(), (a + b) * 0.5)
	add_child(m)

# Çift doğrusal ağ paneli. UV metre cinsinden (desen hücresi = 12 cm), UV2.x = kenara yakınlık (1: sabit kenar).
func _panel(st: SurfaceTool, p00: Vector3, p10: Vector3, p01: Vector3, p11: Vector3, nu: int, nv: int):
	var lu := p00.distance_to(p10); var lv := p00.distance_to(p01)
	var nok := []
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu; var v := float(j) / nv
			var p := (p00.lerp(p10, u)).lerp(p01.lerp(p11, u), v)
			var kenar := minf(minf(u * lu, (1.0 - u) * lu), minf(v * lv, (1.0 - v) * lv))
			nok.append([p, Vector2(u * lu, v * lv), Vector2(1.0 - clampf(kenar / 0.7, 0.0, 1.0), 0)])
	for j in nv:
		for i in nu:
			var k := j * (nu + 1) + i
			for idx in [k, k + 1, k + nu + 1, k + 1, k + nu + 2, k + nu + 1]:
				st.set_uv(nok[idx][1]); st.set_uv2(nok[idx][2]); st.add_vertex(nok[idx][0])
