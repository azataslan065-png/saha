# Futbolcu: model + hareket animasyonu (hıza tam senkron) + ayak kilidi.
# Hız eşlemesi: her döngünün doğal hızı ve adım boyu araclar/anim_olc.gd ile ölçülür (varliklar/anim/olcum.json).
# AnimationTree: döngüler ortak 1 birimlik zaman çizgisine gerilir (use_custom_timeline) ve sol ayağın yere
# bastığı an başlangıç yapılır (start_offset) → karışan komşu animasyonlarda adım fazı aynı kalır.
# Tempo (döngü/sn) = gerçek yatay hız / o hızdaki karışık adım boyu.
class_name Futbolcu
extends Node3D

const MODEL := "res://varliklar/karakter/Superhero_Male_FullBody.gltf"   # Quaternius Universal Base Characters (CC0)
const ANIM := "res://varliklar/anim/futbolcu_anim.res"                     # araclar/retarget.gd çıktısı
const SAC := "res://varliklar/karakter/Hair_Buzzed.gltf"
const OLCUM := "res://varliklar/anim/olcum.json"
# hız ekseni: bekleme · yürüme · koşu · depar (adlar kaynak kütüphanedeki döngüler)
const DONGU := [["Walk", "yuru"], ["Jog_Fwd", "kos"], ["Sprint", "depar"]]
const BEKLE := "Idle"
const AZAMI_HIZ := 8.2
const IVME := 7.5
const FREN := 12.0

static var _olcum := {}
static var _kutuphane: AnimationLibrary
static var _govde_mesh: ArrayMesh      # CUSTOM0 = dinlenme konumu eklenmiş gövde (tüm oyuncular paylaşır)
static var _krampon_mesh: ArrayMesh    # ayak bölgesinden üretilen, gövdeyle aynı kemiklere bağlı krampon kabuğu

var model: Node3D
var iskelet: Skeleton3D
var oynatici: AnimationPlayer
var agac: AnimationTree
var kilit: AyakKilidi
var hiz := Vector3.ZERO          # gerçek yatay hız (m/s)
var _noktalar := []              # [hız, adım boyu]

func kur():
	if _olcum.is_empty():
		_olcum = JSON.parse_string(FileAccess.get_file_as_string(OLCUM))
	model = load(MODEL).instantiate()
	add_child(model)
	iskelet = model.find_children("*", "Skeleton3D", true, false)[0]
	if _kutuphane == null:
		_kutuphane = load(ANIM)
		for ad in _kutuphane.get_animation_list():
			var a := _kutuphane.get_animation(ad)
			Yerinde.yap(a, iskelet, ["root", "pelvis"])
			a.loop_mode = Animation.LOOP_LINEAR
	oynatici = AnimationPlayer.new(); oynatici.name = "Oynatici"
	model.add_child(oynatici)
	oynatici.root_node = oynatici.get_path_to(model)
	oynatici.add_animation_library("", _kutuphane)
	_govde_kur()
	_sac_kur()
	_agac_kur()
	kilit = AyakKilidi.new(); kilit.name = "AyakKilidi"
	iskelet.add_child(kilit)
	kilit.kur(iskelet, ["thigh_l", "calf_l", "foot_l", "ball_l"], ["thigh_r", "calf_r", "foot_r", "ball_r"],
		float(_olcum[BEKLE]["bilek_min"]), float(_olcum[BEKLE]["parmak_min"]))

var forma_mat: ShaderMaterial
var sac_rengi := Color(0.16, 0.1, 0.07)
var krampon_mat: ShaderMaterial

# Gövde mesh'ine dinlenme konumu (CUSTOM0) eklenir → forma bölgeleri kemik hareketinden bağımsız seçilir.
func _govde_kur():
	var govde: MeshInstance3D = null
	for m in model.find_children("*", "MeshInstance3D", true, false):
		if m.mesh.get_aabb().size.y > 1.0: govde = m
	if _govde_mesh == null:
		var kaynak: Mesh = govde.mesh
		var diziler := kaynak.surface_get_arrays(0)
		var v: PackedVector3Array = diziler[Mesh.ARRAY_VERTEX]
		var c := PackedFloat32Array(); c.resize(v.size() * 4)
		for i in v.size():
			c[i * 4] = v[i].x; c[i * 4 + 1] = v[i].y; c[i * 4 + 2] = v[i].z; c[i * 4 + 3] = 1.0
		diziler[Mesh.ARRAY_CUSTOM0] = c
		_govde_mesh = ArrayMesh.new()
		var bicim := (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		_govde_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, diziler, [], {}, bicim)
	var eski: StandardMaterial3D = govde.mesh.surface_get_material(0)
	govde.mesh = _govde_mesh
	forma_mat = ShaderMaterial.new(); forma_mat.shader = load("res://oyuncu/forma.gdshader")
	forma_mat.set_shader_parameter("ten", eski.albedo_texture)
	forma_mat.set_shader_parameter("ten_normal", eski.normal_texture)
	forma_mat.set_shader_parameter("ten_puruz", eski.roughness_texture)
	govde.material_override = forma_mat
	_krampon_kur(govde)

# Krampon: ayağın dinlenme pozundaki köşe bulutundan dilim dilim zarf çıkarılır (genişlik, yükseklik) ve her dilime
# yumuşak bir süper-elips halka oturtulur → parmak ayrıntısı olmayan, ayağı saran ayakkabı biçimi. Topuk kısmı ayak,
# burun kısmı parmak (ball) kemiğine bağlıdır; ikisi arasında yumuşak geçiş → adımda burun bükülür.
func _krampon_kur(govde: MeshInstance3D):
	if _krampon_mesh == null:
		var d := _govde_mesh.surface_get_arrays(0)
		var v: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var skin: Skin = govde.skin
		var bag := {}
		for i in skin.get_bind_count():
			var ad := skin.get_bind_name(i)
			if ad == "": ad = iskelet.get_bone_name(skin.get_bind_bone(i))
			bag[ad] = i
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for yan in [1.0, -1.0]:
			var ek := "_l" if yan > 0 else "_r"
			var bilek := iskelet.get_bone_global_rest(iskelet.find_bone("foot" + ek)).origin
			var top := iskelet.get_bone_global_rest(iskelet.find_bone("ball" + ek)).origin
			var bulut := []
			for p in v:
				if p.y < 0.13 and p.x * yan > 0.02 and absf(p.x - bilek.x) < 0.12: bulut.append(p)
			var zmin := 9.0; var zmax := -9.0
			for p in bulut: zmin = minf(zmin, p.z); zmax = maxf(zmax, p.z)
			zmin -= 0.008; zmax += 0.012
			const N := 18
			var dilim := []
			for i in N:
				var z := lerpf(zmin, zmax, float(i) / (N - 1))
				var x0 := 9.0; var x1 := -9.0; var y1 := 0.0
				for p in bulut:
					if absf(p.z - z) < (zmax - zmin) / N:
						x0 = minf(x0, p.x); x1 = maxf(x1, p.x); y1 = maxf(y1, p.y)
				dilim.append([z, x0, x1, y1])
			# boş uç dilimleri komşudan doldur, sonra zarfı yumuşat
			for i in N:
				if dilim[i][1] > 8.0:
					var j := i + 1 if i < N / 2 else i - 1
					while dilim[j][1] > 8.0: j += 1 if i < N / 2 else -1
					dilim[i] = [dilim[i][0], dilim[j][1], dilim[j][2], dilim[j][3]]
			for _t in 3:
				var y := dilim.duplicate(true)
				for i in range(1, N - 1):
					for k in [1, 2, 3]: y[i][k] = (dilim[i - 1][k] + dilim[i][k] * 2.0 + dilim[i + 1][k]) * 0.25
				dilim = y
			const M := 20
			var halkalar := []
			for i in N:
				var u := float(i) / (N - 1)
				var z: float = dilim[i][0]
				var cx: float = (dilim[i][1] + dilim[i][2]) * 0.5
				var w: float = (dilim[i][2] - dilim[i][1]) * 0.5 + 0.007
				var h: float = dilim[i][3] + 0.008
				# burun ve topuk yuvarlatılır
				var uc := sqrt(clampf(minf(u, 1.0 - u) * 7.0, 0.0, 1.0))
				w *= lerpf(0.55, 1.0, uc); h *= lerpf(0.6, 1.0, uc)
				var wb := smoothstep(top.z - 0.035, top.z + 0.015, z)
				var halka := []
				for m in M:
					var a := TAU * m / M
					var ca := cos(a); var sa := sin(a)
					var px := cx + w * signf(ca) * pow(absf(ca), 0.7)
					var py := maxf(h * 0.5 + h * 0.5 * signf(sa) * pow(absf(sa), 0.7), 0.0)
					halka.append([Vector3(px, py, z), wb])
				halkalar.append(halka)
			var fi: int = bag["foot" + ek]; var bi: int = bag["ball" + ek]
			var koy := func(q):
				st.set_bones(PackedInt32Array([fi, bi, 0, 0])); st.set_weights(PackedFloat32Array([1.0 - q[1], q[1], 0, 0]))
				st.add_vertex(q[0])
			for i in N - 1:
				for m in M:
					var a = halkalar[i][m]; var b = halkalar[i][(m + 1) % M]; var c = halkalar[i + 1][m]; var e = halkalar[i + 1][(m + 1) % M]
					for q in [a, c, b, b, c, e]: koy.call(q)
			# uç kapakları
			for uc_i in [0, N - 1]:
				var orta := Vector3.ZERO
				for q in halkalar[uc_i]: orta += q[0]
				var oq := [orta / M, halkalar[uc_i][0][1]]
				for m in M:
					var a = halkalar[uc_i][m]; var b = halkalar[uc_i][(m + 1) % M]
					for q in ([oq, a, b] if uc_i == N - 1 else [oq, b, a]): koy.call(q)
		st.generate_normals()
		_krampon_mesh = st.commit()
		var mt := ShaderMaterial.new(); mt.shader = load("res://oyuncu/krampon.gdshader")
		_krampon_mesh.surface_set_material(0, mt)
	var k := MeshInstance3D.new(); k.name = "Krampon"
	k.mesh = _krampon_mesh
	k.skin = govde.skin
	govde.get_parent().add_child(k)
	k.transform = govde.transform
	k.skeleton = k.get_path_to(iskelet)
	krampon_mat = (_krampon_mesh.surface_get_material(0) as ShaderMaterial).duplicate()
	k.material_override = krampon_mat

func forma(renk: Color, ikinci: Color, sort: Color, tozluk: Color):
	forma_mat.set_shader_parameter("forma_rengi", renk)
	forma_mat.set_shader_parameter("forma_ikinci", ikinci)
	forma_mat.set_shader_parameter("sort_rengi", sort)
	forma_mat.set_shader_parameter("tozluk_rengi", tozluk)

# Saç (iskeletsiz, "Origin at 0"): baş kemiğine bağlanır; dinlenme pozundaki yeri korunur.
func _sac_kur():
	var bag := BoneAttachment3D.new(); bag.bone_name = "Head"
	iskelet.add_child(bag)
	var sac: Node3D = load(SAC).instantiate()
	bag.add_child(sac)
	var bas := iskelet.get_bone_global_rest(iskelet.find_bone("Head"))
	sac.transform = bas.affine_inverse()
	# saç dokusu gri tonlu (renk kaynak sürümde gölgelendiriciyle veriliyor) → koyu kahve ile çarpılır
	for m in sac.find_children("*", "MeshInstance3D", true, false):
		var mt: StandardMaterial3D = m.mesh.surface_get_material(0).duplicate()
		mt.albedo_color = sac_rengi
		m.material_override = mt

func _agac_kur():
	var kok := AnimationNodeBlendTree.new()
	var bekle := AnimationNodeAnimation.new(); bekle.animation = BEKLE
	var bs := AnimationNodeBlendSpace1D.new()
	bs.sync = true
	bs.blend_mode = AnimationNodeBlendSpace1D.BLEND_MODE_INTERPOLATED
	var vmin := 99.0; var vmax := 0.0
	for d in DONGU:
		var o: Dictionary = _olcum[d[0]]
		var n := AnimationNodeAnimation.new(); n.animation = d[0]
		n.use_custom_timeline = true
		n.timeline_length = 1.0                     # 1 birim = 1 döngü (iki adım)
		n.stretch_time_scale = true
		n.start_offset = float(o["sol_temas"]) * float(o["sure"])   # faz 0 = sol ayak yere basar
		n.loop_mode = Animation.LOOP_LINEAR
		var v := float(o["dogal_hiz"])
		bs.add_blend_point(n, v)
		_noktalar.append([v, float(o["adim_boyu"])])
		vmin = minf(vmin, v); vmax = maxf(vmax, v)
	bs.min_space = vmin; bs.max_space = vmax
	var tempo := AnimationNodeTimeScale.new()
	var karis := AnimationNodeBlend2.new()
	kok.add_node("bekle", bekle, Vector2(0, 0))
	kok.add_node("hareket", bs, Vector2(0, 200))
	kok.add_node("tempo", tempo, Vector2(200, 200))
	kok.add_node("karis", karis, Vector2(400, 100))
	kok.connect_node("tempo", 0, "hareket")
	kok.connect_node("karis", 0, "bekle")
	kok.connect_node("karis", 1, "tempo")
	kok.connect_node("output", 0, "karis")
	agac = AnimationTree.new(); agac.name = "Agac"
	agac.tree_root = kok
	model.add_child(agac)
	agac.anim_player = agac.get_path_to(oynatici)
	agac.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	agac.active = true

# Hız → (blend konumu, tempo). Komşu iki nokta arasında adım boyu doğrusal karışır.
func _hiz_esle(v: float) -> Vector2:
	var a = _noktalar[0]; var b = _noktalar[0]
	for i in _noktalar.size() - 1:
		if v >= _noktalar[i][0]: a = _noktalar[i]; b = _noktalar[i + 1]
	if v >= _noktalar[-1][0]: a = _noktalar[-1]; b = _noktalar[-1]
	var w := 0.0 if b[0] == a[0] else clampf((v - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var adim: float = lerpf(a[1], b[1], w)
	var konum := clampf(v, _noktalar[0][0], _noktalar[-1][0])
	return Vector2(konum, v / adim)        # tempo: döngü/sn

# hedef: istenen yatay hız vektörü (m/s). Kod konumu sürer, animasyon hıza uyar.
func sur(hedef: Vector3, dt: float):
	hedef.y = 0.0
	hedef = hedef.limit_length(AZAMI_HIZ)
	var hizlaniyor := hedef.length() > hiz.length()
	hiz = hiz.move_toward(hedef, (IVME if hizlaniyor else FREN) * dt)
	position += hiz * dt
	var v := hiz.length()
	if v > 0.3:
		var aci := atan2(hiz.x, hiz.z)
		var donus := clampf((12.0 - v) * dt, 0.0, 1.0)            # hız arttıkça dönüş yarıçapı büyür
		rotation.y = lerp_angle(rotation.y, aci, donus)
	var e := _hiz_esle(v)
	agac.set("parameters/hareket/blend_position", e.x)
	agac.set("parameters/tempo/scale", e.y)
	agac.set("parameters/karis/blend_amount", smoothstep(0.0, _noktalar[0][0], v))
