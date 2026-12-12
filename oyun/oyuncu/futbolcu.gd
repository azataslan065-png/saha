# Futbolcu: model + hareket animasyonu (hıza tam senkron) + ayak kilidi.
# Model: Mixamo "Ch38" (kullanıcının seçimi; forma, şort, tozluk, krampon ve saç ayrı mesh'ler).
# Animasyonlar: araclar/kutuphane.gd → varliklar/anim/futbolcu_anim.res (Mixamo + UAL'dan aktarılan ileri hareket).
# Hız eşlemesi: döngülerin doğal hızı ve adım boyu araclar/anim_olc.gd ile ölçülür (varliklar/anim/olcum.json).
# AnimationTree: döngüler ortak 1 birimlik zaman çizgisine gerilir (use_custom_timeline) ve sol ayağın yere
# bastığı an başlangıç yapılır (start_offset) → karışan komşu animasyonlarda adım fazı aynı kalır.
# Tempo (döngü/sn) = gerçek yatay hız / o hızdaki karışık adım boyu.
class_name Futbolcu
extends Node3D

const MODEL := "res://varliklar/mixamo/ch38_nonpbr.fbx"
const ANIM := "res://varliklar/anim/futbolcu_anim.res"
const OLCUM := "res://varliklar/anim/olcum.json"
const P := "mixamorig5_"
# hız ekseni (bekleme hariç): yürüme · hafif koşu · koşu · depar
const DONGU := [["yuru", "yuru"], ["jog", "jog"], ["kos", "kos"], ["depar", "depar"]]
const BEKLE := "bekle"
const AZAMI_HIZ := 8.2
const IVME := 7.5
const FREN := 12.0

static var _olcum := {}
static var _kutuphane: AnimationLibrary

var model: Node3D
var iskelet: Skeleton3D
var oynatici: AnimationPlayer
var agac: AnimationTree
var kilit: AyakKilidi
var hiz := Vector3.ZERO          # gerçek yatay hız (m/s)
var _noktalar := []              # [hız, adım boyu]
var _kumas := {}                 # mesh adı → ShaderMaterial (forma renkleri)

func kur():
	if _olcum.is_empty():
		_olcum = JSON.parse_string(FileAccess.get_file_as_string(OLCUM))
	model = load(MODEL).instantiate()
	add_child(model)
	iskelet = model.find_children("*", "Skeleton3D", true, false)[0]
	for ap in model.find_children("*", "AnimationPlayer", true, false): ap.queue_free()   # modelin kendi "Take 001"i
	if _kutuphane == null:
		_kutuphane = load(ANIM)
		for d in [[BEKLE]] + DONGU:
			var a := _kutuphane.get_animation(d[0])
			Yerinde.yap(a, iskelet, [P + "Hips"])
			a.loop_mode = Animation.LOOP_LINEAR
	oynatici = AnimationPlayer.new(); oynatici.name = "Oynatici"
	model.add_child(oynatici)
	oynatici.root_node = oynatici.get_path_to(model)
	oynatici.add_animation_library("", _kutuphane)
	_kumas_kur()
	_agac_kur()
	kilit = AyakKilidi.new(); kilit.name = "AyakKilidi"
	iskelet.add_child(kilit)
	kilit.kur(iskelet, [P + "LeftUpLeg", P + "LeftLeg", P + "LeftFoot", P + "LeftToeBase"],
		[P + "RightUpLeg", P + "RightLeg", P + "RightFoot", P + "RightToeBase"],
		float(_olcum[BEKLE]["bilek_min"]), float(_olcum[BEKLE]["parmak_min"]))

# Forma, şort ve tozluk beyaz dokulu → renk, dokunun parlaklığıyla çarpılır (kıvrım ve dikiş gölgeleri korunur).
func _kumas_kur():
	for m in model.find_children("*", "MeshInstance3D", true, false):
		var ad := String(m.name)
		if not (ad.ends_with("Shirt") or ad.ends_with("Shorts") or ad.ends_with("Socks")): continue
		var eski: StandardMaterial3D = m.mesh.surface_get_material(0)
		var mt := ShaderMaterial.new(); mt.shader = load("res://oyuncu/kumas.gdshader")
		mt.set_shader_parameter("doku", eski.albedo_texture)
		if eski.normal_texture: mt.set_shader_parameter("normal_doku", eski.normal_texture)
		m.material_override = mt
		_kumas[ad.get_slice("_", 1)] = mt

func forma(renk: Color, ikinci: Color, sort: Color, tozluk: Color):
	for k in [["Shirt", renk, ikinci], ["Shorts", sort, renk], ["Socks", tozluk, ikinci]]:
		if _kumas.has(k[0]):
			_kumas[k[0]].set_shader_parameter("renk", k[1])
			_kumas[k[0]].set_shader_parameter("ikinci", k[2])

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
		n.timeline_length = float(o.get("dongu_sayisi", 1))   # 1 birim = 1 döngü (iki adım); klipte 2 döngü varsa 2 birim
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
