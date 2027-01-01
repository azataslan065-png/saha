# STADYUM (saha.html _stadInsa'dan dışa aktarılan geometri: assets/stad/*.res): 5 stat — tarafsız Saha Stadyum ve dört kulüp stadı.
# Seyirci, LED bantları, kenar panoları ve dev ekranlar gölgelendiriciyle; renkler maçın takımlarından gelir. Bir stat ~8 çizim çağrısı.
extends Node3D
const T := preload("res://scripts/tema.gd")
const TEMALAR := {"notr": "Saha Stadyum", "azatspor": "Azatspor Arena", "fehimspor": "Fehimspor Stadı", "mazlumsp": "Mazlumspor Stadı", "naimspor": "Naimspor Stadı"}
var tema := ""
var ag: MeshInstance3D
var tribun_mat := []
var led_mat := []
var duz_mat: ShaderMaterial
var isik_mat: ShaderMaterial
var atlas_vp: SubViewport
var ekran_vp: SubViewport
var _kod := ["AZA", "FEH"]
var _bayrak := []
var _cosku := 0.15
var _cosku_t := 0.0
var _e_skor: Label; var _e_sure: Label; var _e_kod: Array = []; var _e_logo: Array = []; var _logo_no := 0

static func takim_temasi(ad: String) -> String:   # saha.html _stadTakimTema
	var a := ad.to_lower().replace(" ", "").replace("ı", "i")
	for x in [["azatspor", "azatspor"], ["fehimspor", "fehimspor"], ["mazlumsp", "mazlumsp"], ["naimspor", "naimspor"]]: if a.contains(x[0]): return x[1]
	return "notr"

func _ready():
	ag = MeshInstance3D.new(); ag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ag)
	duz_mat = _renk_mat(false); isik_mat = _renk_mat(true)
	atlas_vp = SubViewport.new(); atlas_vp.size = Vector2i(2048, 288); atlas_vp.disable_3d = true; atlas_vp.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(atlas_vp)
	ekran_vp = SubViewport.new(); ekran_vp.size = Vector2i(512, 320); ekran_vp.disable_3d = true; ekran_vp.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(ekran_vp)
	_ekran_kur(); _bayraklar(); kur("notr")
	_yapilar()
	var ty := Label3D.new(); ty.text = "SOYUNMA ODASI"; ty.font = T.Y9; ty.font_size = 64; ty.pixel_size = 0.0052; ty.modulate = Color("#161a20"); ty.outline_size = 0; ty.position = Vector3(0, TUNEL_YAZI.y, TUNEL_YAZI.z - 0.03); ty.rotation.y = PI; add_child(ty)
	var tz := MeshInstance3D.new(); var tq := QuadMesh.new(); tq.size = Vector2(3.42, 0.44); tz.mesh = tq; var tm := StandardMaterial3D.new(); tm.albedo_color = Color("#e0a02c"); tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; tz.material_override = tm; tz.position = Vector3(0, TUNEL_YAZI.y, TUNEL_YAZI.z); tz.rotation.y = PI; add_child(tz)

# YEDEK KULÜBESİ: iki kulübede oturan yedekler + teknik ekip (saha.html KULUBE). Duruş bir kez verilir, hareket etmez; düşük kalitede çizilmez.
const _FUT := preload("res://scripts/oyuncu.gd")
var _oturan := []
func kulube(sahne: PackedScene, renkler: Dictionary, sayilar: Dictionary):
	for o in _oturan: o.queue_free()
	_oturan = []
	_I.futbolcuya(["h_kulube_oturma", "h_kulube_sevinc"])
	for t in [1, -1]:
		var n: int = mini(int(sayilar.get(t, 5)), 7); var kx: float = -t * KULUBE_X
		for i in n:   # yedekler kulübenin ortasındaki koltuklarda
			var tp: int = (i * 3 + (1 if t < 0 else 0)) % 7; var m: Node3D = load("res://assets/futbolcu/f%d.scn" % tp).instantiate(); add_child(m); _oturan.append(m); m.set_meta("yedek", t)
			var k: int = i - n / 2 + 4; m.position = Vector3(kx + (k - 4) * KOLTUK, KULUBE_ZEMIN, KULUBE_Z + 0.25); m.rotation.y = PI
			for b in m.find_children("*", "BoneAttachment3D", true, false): b.queue_free()
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if String(mi.name) == "Forma":
					var fm: ShaderMaterial = _FUT.forma_malzeme(tp); var kf: ShaderMaterial = renkler[t]["Forma"]
					fm.set_shader_parameter("renk_a", kf.get_shader_parameter("renk_a")); fm.set_shader_parameter("renk_b", kf.get_shader_parameter("renk_b")); fm.set_shader_parameter("desen", kf.get_shader_parameter("desen"))
					fm.set_shader_parameter("sort_renk", renkler[t]["Sort"].albedo_color); fm.set_shader_parameter("tozluk_renk", renkler[t]["Tozluk"].albedo_color); mi.set_surface_override_material(0, fm)
			var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false); ap.play("h_kulube_oturma"); ap.seek(randf() * 3.5, true); ap.speed_scale = randf_range(0.85, 1.1)
		# teknik ekip: direktör çizgide ayakta yönlendirir, yardımcı en uçtaki koltukta
		var d: Node3D = _I.insan("direktor", ["h_direktor_yonlendirme", "h_direktor_kizma", "h_kulube_sevinc"]); add_child(d); _oturan.append(d)
		d.position = Vector3(kx + t * 5.2, 0, KULUBE_Z - 2.6); d.rotation.y = PI + t * 0.35
		var dap: AnimationPlayer = d.find_child("AnimationPlayer", true, false); dap.play("h_direktor_yonlendirme"); dap.seek(randf() * 3.0, true)
		var y: Node3D = _I.insan("yardimci", ["h_kulube_oturma", "h_kulube_sevinc"]); add_child(y); _oturan.append(y)
		y.position = Vector3(kx - t * 4 * KOLTUK, KULUBE_ZEMIN, KULUBE_Z + 0.25); y.rotation.y = PI
		var yap: AnimationPlayer = y.find_child("AnimationPlayer", true, false); yap.play("h_kulube_oturma"); yap.seek(randf() * 3.0, true)
		_ekip[t] = d
		var su := _I.nesne("su_seti"); add_child(su); _oturan.append(su); su.position = Vector3(kx + t * 6.6, 0, KULUBE_Z - 0.7); su.rotation.y = PI   # kulübenin dış ucunda su şişeleri
	_cevre()

# SAHA ÇEVRESİ (30 Ara, Model Üretme): karşı çizgide yayın kameramanları, kale arkalarında foto muhabirleri, köşelerde güvenlik,
# tünelin yanında dördüncü hakem (değişiklikte tabelayı kaldırır). Kameramanlar oynar; ötekiler duruşta donar (telefonu yormasın).
const KAMERAMAN := [Vector3(-16, 0, -36.0), Vector3(16, 0, -36.0)]
const FOTO := [Vector3(-55.1, 0, 12.5), Vector3(-55.1, 0, -17.5), Vector3(55.1, 0, -12.5), Vector3(55.1, 0, 17.5)]
const GUVENLIK := [Vector3(-48, 0, 36.1), Vector3(48, 0, 36.1), Vector3(-48, 0, -36.1), Vector3(48, 0, -36.1)]
const DORDUNCU := Vector3(-4.3, 0, 35.0)
var dorduncu: Node3D
var _tabela: Node3D
var _tabela_yazi: Label3D
var _tabela_yazi2: Label3D
var _tabela_t := 0.0
var _tabela_an := -1.0
var _d_sk: Skeleton3D
var _d_el := -1
static func _don(n: Node3D, ad: String, t: float):
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	if ap and ap.has_animation(ad): ap.play(ad); ap.seek(t, true); ap.pause()
func _cevre():
	for p in KAMERAMAN:
		var k := _I.insan("kameraman", ["h_kameraman"]); add_child(k); _oturan.append(k); k.name = "kameraman_%d" % _oturan.size(); k.position = p; k.rotation.y = 0.0
		_don(k, "Atak_Bekleme", 0.2); var kap: AnimationPlayer = k.find_child("AnimationPlayer", true, false); kap.play("h_kameraman"); kap.seek(randf() * 4.0, true)
		var c := _I.nesne("kamera"); add_child(c); _oturan.append(c); c.position = p + Vector3(0, 0, 0.75); c.rotation.y = 0.0
	for i in FOTO.size():
		# foto muhabiri iskeletsiz, duruşu modelin içinde
		var f: Node3D = (load(_I.I_YOL % "fotografci") as PackedScene).instantiate(); add_child(f); _oturan.append(f); f.name = "fotografci_%d" % i; f.position = FOTO[i]; f.rotation.y = -signf(FOTO[i].x) * PI / 2.0; _don(f, "", 0.0)
	for i in GUVENLIK.size():
		var g := _I.insan("guvenlik", []); add_child(g); _oturan.append(g); g.name = "guvenlik_%d" % i; g.position = GUVENLIK[i]; g.rotation.y = 0.0 if GUVENLIK[i].z > 0.0 else PI; _don(g, "Atak_Bekleme", 0.3 + i * 0.5)
	dorduncu = _I.insan("hakem", ["h_hakem_kart"]); add_child(dorduncu); _oturan.append(dorduncu); dorduncu.name = "dorduncu_hakem"; dorduncu.position = DORDUNCU; dorduncu.rotation.y = PI; _don(dorduncu, "Atak_Bekleme", 0.9)
	_d_sk = dorduncu.find_children("*", "Skeleton3D", true, false)[0]; _d_el = _d_sk.find_bone("RightHand")
	_tabela = _I.nesne("tabela"); add_child(_tabela); _oturan.append(_tabela); _tabela.visible = false   # elin üstünde, yüzü sahaya dönük (her kare elden konumlanır)
	_tabela_yazi = Label3D.new(); _tabela_yazi.font_size = 64; _tabela_yazi.pixel_size = 0.0028; _tabela_yazi.modulate = Color("#ff3b2f"); _tabela_yazi.outline_size = 0
	_tabela_yazi.position = Vector3(-0.13, 0.22, 0.03); _tabela_yazi.double_sided = true; _tabela.add_child(_tabela_yazi)
	_tabela_yazi2 = _tabela_yazi.duplicate(); _tabela_yazi2.modulate = Color("#35e06a"); _tabela_yazi2.position.x = 0.13; _tabela.add_child(_tabela_yazi2)   # çıkan kırmızı, giren yeşil
	_tabela_t = 0.0

# Oyuncu değişikliği: dördüncü hakem tabelayı kaldırır (çıkan kırmızı, giren yeşil numara), 3,5 sn
func tabela_goster(cikan_no: String, giren_no: String):
	if dorduncu == null or not is_instance_valid(dorduncu): return
	_tabela_yazi.text = cikan_no; _tabela_yazi2.text = giren_no; _tabela.visible = true; _tabela_t = 3.5
	var ap: AnimationPlayer = dorduncu.find_child("AnimationPlayer", true, false); ap.play("h_hakem_kart")
	if _tabela_an < 0.0:   # kart hareketinde elin en yüksek olduğu an (bir kez ölçülür)
		var sk: Skeleton3D = dorduncu.find_children("*", "Skeleton3D", true, false)[0]; var el := sk.find_bone("RightHand"); var en := -1.0
		for k in int(ap.current_animation_length / 0.05):
			ap.seek(k * 0.05, true); sk.force_update_all_bone_transforms(); var y := sk.get_bone_global_pose(el).origin.y
			if y > en: en = y; _tabela_an = k * 0.05
	ap.seek(_tabela_an, true); ap.pause()
func cevre_adim(dt: float):
	if _tabela_t <= 0.0: return
	_tabela_t -= dt
	if _d_sk and _d_el >= 0:
		var el: Vector3 = (_d_sk.global_transform * _d_sk.get_bone_global_pose(_d_el)).origin
		_tabela.global_transform = Transform3D(Basis(Vector3.UP, PI if dorduncu.global_position.z > 0.0 else 0.0), el + Vector3(0, 0.02, 0))
	if _tabela_t <= 0.0: _tabela.visible = false; _don(dorduncu, "Atak_Bekleme", 0.9)

# Gol olunca kulübe sevinci: o takımın direktörü ve yedekleri; yiyen takımın direktörü kızar
var _ekip := {}
func kulube_gol(atan: int):
	for o in _oturan:
		var ap: AnimationPlayer = o.find_child("AnimationPlayer", true, false); if ap == null: continue
		var t: int = 1 if o.position.x < 0.0 else -1
		if t == atan and ap.has_animation("h_kulube_sevinc"):
			var ad := String(ap.current_animation); ap.play("h_kulube_sevinc", 0.15); ap.queue(ad if ad != "" else "h_kulube_oturma")
		elif o == _ekip.get(-atan) and ap.has_animation("h_direktor_kizma"): ap.play("h_direktor_kizma", 0.15); ap.queue("h_direktor_yonlendirme")

# YENİ YAPILAR (30 Ara, Model Üretme): yedek kulübeleri, oyuncu tüneli, kenar VAR monitörü. Statın eski düz kutuları ayıklanır.
const _I := preload("res://scripts/insan.gd")
const KULUBE_X := 12.0; const KULUBE_Z := 38.3; const KOLTUK := 0.86
const KULUBE_ZEMIN := 0.135   # kulübenin yükseltilmiş zemini (kauçuk), koltuk üstü 0,53 m
const TUNEL_Z := 37.6; const TUNEL_YAZI := Vector3(0, 2.33, 34.47)
func _yapilar():
	for t in [1, -1]:
		var k := _I.nesne("kulube"); k.name = "kulube_%d" % (t + 1); add_child(k); k.position = Vector3(-t * KULUBE_X, 0, KULUBE_Z); k.rotation.y = PI
	var tn := _I.nesne("tunel"); tn.name = "tunel"; add_child(tn)
	for mi: MeshInstance3D in tn.find_children("*", "MeshInstance3D", true, false):   # ışık şeridi bembeyaz patlıyordu
		for si in mi.mesh.get_surface_count(): var tm_ = mi.mesh.surface_get_material(si); if tm_ is BaseMaterial3D and tm_.emission_enabled: tm_.emission_energy_multiplier = 1.15
	pass; tn.position = Vector3(0, 0, TUNEL_Z); tn.rotation.y = PI

# Statın birleşik ağından eski kulübe ve tünel kutuları ile kulübe camı çıkarılır (yerlerine yeni modeller gelir)
const _ESKI := [AABB(Vector3(-17.8, -0.1, 36.6), Vector3(11.6, 2.2, 3.4)), AABB(Vector3(6.2, -0.1, 36.6), Vector3(11.6, 2.2, 3.4)), AABB(Vector3(-2.0, -0.1, 34.4), Vector3(4.0, 2.9, 5.1))]
static func _kutulari_ayikla(am: ArrayMesh) -> ArrayMesh:
	var y := ArrayMesh.new()
	for i in am.get_surface_count():
		var ad := am.surface_get_name(i); if ad == "cam": continue
		var A := am.surface_get_arrays(i)
		if ad == "duz":
			var P: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = A[Mesh.ARRAY_INDEX]; var J := PackedInt32Array()
			for t in range(0, I.size(), 3):
				var sil := false
				for b: AABB in _ESKI:
					if b.has_point(P[I[t]]) and b.has_point(P[I[t + 1]]) and b.has_point(P[I[t + 2]]) and maxf(P[I[t]].y, maxf(P[I[t + 1]].y, P[I[t + 2]].y)) > 0.04: sil = true; break
				if not sil: J.append(I[t]); J.append(I[t + 1]); J.append(I[t + 2])
			A[Mesh.ARRAY_INDEX] = J
		y.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A); y.surface_set_name(y.get_surface_count() - 1, ad)
	return y

# Kemiği iskelet uzayında verilen eksende döndürür
static func _kemik_don(sk: Skeleton3D, ad: String, eksen: Vector3, aci: float):
	var i := sk.find_bone(ad)
	if i < 0: return
	var g := sk.get_bone_global_pose(i); var ust := sk.get_bone_parent(i); var u := sk.get_bone_global_pose(ust).basis.orthonormalized() if ust >= 0 else Basis()
	sk.set_bone_pose_rotation(i, (u.inverse() * Basis(eksen, aci) * g.basis.orthonormalized()).get_rotation_quaternion())

# isik yüzeyinin 2,6 m altı saha panosunun üst çıtasıdır: ışık değil fırçalı metal (gece bembeyaz parlayıp titriyordu)
func _renk_mat(isik: bool) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial; render_mode cull_disabled%s;
uniform vec3 kulup : source_color = vec3(0.78, 0.06, 0.18); uniform float guc = 1.0; uniform sampler2D beton : filter_linear_mipmap, repeat_enable; varying vec3 yer; varying vec3 nd;
void vertex(){ yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nd = NORMAL; }
void fragment(){ vec3 c = COLOR.rgb; c = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); if (COLOR.a < 0.7) c = kulup;
%s }""" % [", unshaded" if isik else "", "	ALBEDO = yer.y < 2.6 ? vec3(0.15, 0.155, 0.165) : c * guc;" if isik else """	vec3 an = abs(nd); vec2 u = an.y > 0.6 ? yer.xz : (an.x > an.z ? yer.zy : yer.xy); vec4 b = texture(beton, u * 0.30); vec4 b2 = texture(beton, u * 0.043);
	float yk = clamp(fwidth(u.x) * 6.0, 0.0, 1.0); float acik = clamp((c.r + c.g + c.b) * 1.2, 0.0, 1.0);
	float dv = (1.0 - smoothstep(0.0, 2.6, yer.y)) * (1.0 - step(0.6, an.y)); c *= mix(1.0, 0.55 + 0.25 * b2.r, dv); c *= mix(1.0, 0.55, dv * step(0.985, fract((an.x > an.z ? yer.z : yer.x) / 3.0)));   // alt duvar: kir ve derzler
	c = min(c, vec3(0.42, 0.43, 0.45)) * 0.9 + max(c - vec3(0.42), vec3(0.0)) * 0.15; ALBEDO = c * mix(1.0, (0.55 + 0.9 * b.r) * (0.70 + 0.6 * b2.r), 0.85); ROUGHNESS = clamp(0.45 + b.a * 0.55, 0.0, 1.0); SPECULAR = 0.4;
	vec3 t = an.y > 0.6 ? vec3(1, 0, 0) : (an.x > an.z ? vec3(0, 0, 1) : vec3(1, 0, 0)); vec3 y = an.y > 0.6 ? vec3(0, 0, 1) : vec3(0, 1, 0); vec2 n = (b.gb * 2.0 - 1.0) * 0.7 * (1.0 - yk);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(t * n.x + y * n.y, 0.0)).xyz);"""]
	var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("beton", load("res://assets/goruntu/beton.png")); return m

func isik_guc(g: float, tr := 1.0):
	isik_mat.set_shader_parameter("guc", g)
	for m in tribun_mat + [_fig_mat] + _f3_mat: if m: m.set_shader_parameter("isik", tr)
	_isik = [g, tr]
var _isik := [1.0, 1.0]
   # projektörler: gündüz sönük, gece parlar

func kur(ad: String):
	if not TEMALAR.has(ad): ad = "notr"
	if ad == tema: return
	tema = ad; tribun_mat = []; led_mat = []
	var am: ArrayMesh = _kutulari_ayikla(load("res://assets/stad/%s.res" % ad)); ag.mesh = am
	for i in am.get_surface_count():
		var k := am.surface_get_name(i); var m: Material
		if k.begins_with("tribun"):
			var sm := ShaderMaterial.new(); sm.shader = preload("res://scripts/seyirci.gdshader"); sm.set_shader_parameter("sira", float(k.split("_")[2])); sm.set_shader_parameter("kulup", 0.0 if ad == "notr" else 1.0); sm.set_shader_parameter("beton", load("res://assets/goruntu/beton.png")); sm.set_shader_parameter("atlas", load("res://assets/goruntu/seyirci.png")); sm.set_shader_parameter("atlas_b", load("res://assets/goruntu/seyirci_b.png")); sm.set_shader_parameter("boyali", 0.0 if figur_acik else 1.0); tribun_mat.append(sm); m = sm
		elif k in ["led", "pano"]:
			var lm := ShaderMaterial.new(); lm.shader = preload("res://scripts/led.gdshader"); lm.set_shader_parameter("atlas", atlas_vp.get_texture()); lm.set_shader_parameter("satir", 0.0 if k == "led" else 1.0); lm.set_shader_parameter("bolme", 4.0 if k == "led" else 3.0); led_mat.append(lm); m = lm
		elif k in ["ekran", "ekranust"]:
			var em := StandardMaterial3D.new(); em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; em.cull_mode = BaseMaterial3D.CULL_DISABLED; em.albedo_texture = ekran_vp.get_texture()
			em.uv1_scale = Vector3(1, -0.8 if k == "ekran" else -0.2, 1); em.uv1_offset = Vector3(0, 1.0 if k == "ekran" else 0.2, 0); m = em
		elif k == "cam":
			var cm := StandardMaterial3D.new(); cm.vertex_color_use_as_albedo = true; cm.vertex_color_is_srgb = true; cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cm.cull_mode = BaseMaterial3D.CULL_DISABLED; cm.roughness = 0.2; m = cm
		else: m = isik_mat if k == "isik" else duz_mat
		ag.set_surface_override_material(i, m)
	_kale_arkasi(); _figurler(am); isik_guc(_isik[0], _isik[1])
	renk(_r[0], _r[1], _r[2], _r[3])

# Kale arkası: panolar iki yanda bitiyordu, arada düz duvar kalıyordu; ağın arkasına aynı LED panodan
var _ka := []
func _kale_arkasi():
	for x in _ka: x.queue_free()
	_ka = []
	var lm: ShaderMaterial = led_mat[0] if led_mat.size() > 0 else null
	for m in led_mat: if m.get_shader_parameter("satir") == 1.0: lm = m
	if lm == null: return
	for sx in [-1.0, 1.0]:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.set_uv(Vector2(v[0], v[1])); st.set_uv2(Vector2(16.0 if sx < 0 else 20.0, 0)); st.set_normal(Vector3(-sx, 0, 0)); st.add_vertex(Vector3(sx * (55.85 if v[1] > 0 else 55.72), 0.08 + 0.91 * v[1], sx * (v[0] - 0.5) * 9.1))
		var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = lm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ag.add_child(mi); _ka.append(mi)

# Taraftar figürleri: her sırada ~0,8 m arayla ayakta/oturan kişi; statı 8 dilime böler (görünmeyen dilim çizilmez). Düşük kalitede yalnız doku.
var figur_acik := true
var _fig := []
var _fig_mat: ShaderMaterial
var _f3_mat: Array = []      # ön sıradaki üç boyutlu taraftarların gövde ve forma malzemeleri
var on_sira := 0             # ön sıraya konan üç boyutlu taraftar sayısı (sınama okur)
# Grafik kalitesi: düşükte taraftar figürleri ve kulübe yok (yalnız tribün dokusu); ortada uzak dilimlerde seyrek
func kalite(q: String):
	var ac := q != "dusuk"; canli_yayin = ac
	for o in _oturan: o.visible = ac and (o != _tabela or _tabela_t > 0.0)
	if ac != figur_acik: figur_acik = ac; if ag and ag.mesh: _figurler(ag.mesh); renk(_r[0], _r[1], _r[2], _r[3])
	for f in _fig: f.multimesh.visible_instance_count = -1 if q in ["yuksek", "ultra"] else int(f.multimesh.instance_count * 0.8)

func _figurler(am: ArrayMesh):
	for f in _fig: f.queue_free()
	_fig = []
	if _fig_mat == null: _fig_mat = ShaderMaterial.new(); _fig_mat.shader = preload("res://scripts/taraftar.gdshader"); _fig_mat.set_shader_parameter("atlas", load("res://assets/goruntu/seyirci.png")); _fig_mat.set_shader_parameter("atlas_b", load("res://assets/goruntu/seyirci_b.png"))
	_fig_mat.set_shader_parameter("kulup", 0.0 if tema == "notr" else 1.0)
	for tm in tribun_mat: tm.set_shader_parameter("boyali", 0.0 if figur_acik else 1.0)
	if not figur_acik: return
	var rs := RandomNumberGenerator.new(); rs.seed = 7
	var D := []; for i in 8: D.append([])
	var F3 := []   # TARAFTAR SETİ (31 Ara): alt tribünlerin en ön sırası üç boyutlu taraftar olur
	for si in am.get_surface_count():
		var ad := am.surface_get_name(si)
		if not ad.begins_with("tribun"): continue
		var n := int(ad.split("_")[2]); var A := am.surface_get_arrays(si); var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var U: PackedVector2Array = A[Mesh.ARRAY_TEX_UV]
		var on := {}; var ar := {}   # sıra → {u: nokta}: basamağın ön ve arka kenarı
		for i in V.size():
			var k := (1.0 - U[i].y) * n; var yk := roundi(k * 2.0); var h: Dictionary = on if yk % 2 == 0 else ar; var r := yk / 2
			if not h.has(r): h[r] = {}
			var uk := roundi(U[i].x * 10000.0)
			if not h[r].has(uk) or V[i].y < h[r][uk].y: h[r][uk] = V[i]
		for r in n:
			if not on.has(r) or not ar.has(r): continue
			var us: Array = on[r].keys(); us.sort()
			for j in us.size() - 1:
				if not ar[r].has(us[j]) or not ar[r].has(us[j + 1]): continue
				var p0: Vector3 = on[r][us[j]].lerp(ar[r][us[j]], 0.60); var p1: Vector3 = on[r][us[j + 1]].lerp(ar[r][us[j + 1]], 0.60)
				if p0.distance_to(p1) > 12.0: continue
				p0.y = ar[r][us[j]].y; p1.y = p0.y
				for kl in range(ceili(us[j] / 10000.0 * 788.0 - 0.5), ceili(us[j + 1] / 10000.0 * 788.0 - 0.5)):   # koltuk ortaları
					if posmod(kl, 28) < 2 or rs.randf() > 0.94: continue   # merdiven boşluğu, boş koltuk
					var p := p0.lerp(p1, ((kl + 0.5 + (0.5 if r % 2 == 1 else 0.0) + rs.randf_range(-0.22, 0.22)) / 788.0 * 10000.0 - us[j]) / float(us[j + 1] - us[j])); p += Vector3(rs.randf_range(-0.04, 0.04), 0, rs.randf_range(-0.04, 0.04))
					var o := rs.randf_range(0.90, 1.04)
					if ad.contains("alt") and r == n - 1 and absf(p.z) > 30.0 and rs.randf() < 0.55:   # yan tribünlerin ön sırası: korkuluğa yaslanan, ayakta taraftar
						F3.append([p, rs.randf(), Color(rs.randf(), rs.randf(), rs.randf(), rs.randf())]); continue
					D[int(fposmod(atan2(p.z, p.x), TAU) / TAU * 8.0) % 8].append([Transform3D(Basis().scaled(Vector3(o, o, o)), p), Color(rs.randf(), rs.randf(), 0.98 if ad.contains("alt") and r >= n - 2 else rs.randf(), rs.randf())])   # LED bandının altındaki iki sıra oturur
	var kisi := _kisi_mesh()
	for l in D:
		if l.is_empty(): continue
		for i in l.size(): var j := rs.randi_range(0, l.size() - 1); var tmp = l[i]; l[i] = l[j]; l[j] = tmp   # karışık sıra: azaltılınca boşluk eşit dağılır
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = kisi; mm.instance_count = l.size()
		for i in l.size(): mm.set_instance_transform(i, l[i][0]); mm.set_instance_custom_data(i, l[i][1])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = _fig_mat; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ag.add_child(mi); _fig.append(mi)
	_on_sira_kur(F3)

# 8 kişilik taraftar setinden 8 MultiMesh: her koltuğa sıradaki kişi, yüzü sahaya dönük; formaları tarafının renginde
func _on_sira_kur(F3: Array):
	on_sira = 0
	if F3.is_empty(): return
	var set_s: Node3D = preload("res://scripts/insan.gd").nesne("taraftar_seti")
	var M := []
	for mi: MeshInstance3D in set_s.find_children("*", "MeshInstance3D", true, false): M.append(mi)
	M.sort_custom(func(a, b): return a.name < b.name)
	if _f3_mat.is_empty():
		for k in 2:
			var sm := ShaderMaterial.new(); sm.shader = preload("res://scripts/taraftar3d.gdshader"); sm.set_shader_parameter("forma", float(k)); _f3_mat.append(sm)
	var L := []; for i in M.size(): L.append([])
	for i in F3.size(): L[i % M.size()].append(F3[i])
	for vi in M.size():
		if L[vi].is_empty(): continue
		var src: MeshInstance3D = M[vi]; var me: Mesh = src.mesh.duplicate()
		var mx: float = src.get_aabb().get_center().x   # kişiler sette yan yana: kendi ortasına çek
		for si in me.get_surface_count():
			var sm0 = src.get_active_material(si); var tx: Texture2D = sm0.albedo_texture if sm0 is BaseMaterial3D else null
			var sm: ShaderMaterial = (_f3_mat[1] if (sm0 != null and String(sm0.resource_name).begins_with("ust")) else _f3_mat[0]).duplicate()
			sm.set_shader_parameter("tex", tx); me.surface_set_material(si, sm); if not sm in _f3_mat: _f3_mat.append(sm)
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = me; mm.instance_count = L[vi].size()
		for i in L[vi].size():
			var p: Vector3 = L[vi][i][0]; var ry: float = atan2(-p.x * 0.35, -p.z)   # sahanın ortasına bakar
			var o: float = 0.92 + L[vi][i][1] * 0.12
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, ry).scaled(Vector3(o, o, o)), p) * Transform3D(Basis(), Vector3(-mx, 0, 0)))
			mm.set_instance_custom_data(i, L[vi][i][2])
		var mi3 := MultiMeshInstance3D.new(); mi3.multimesh = mm; mi3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi3.name = "on_sira_%d" % vi; ag.add_child(mi3); _fig.append(mi3)
		on_sira += L[vi].size()
	set_s.free()
	for m in _f3_mat:
		m.set_shader_parameter("a1", _r[0]); m.set_shader_parameter("a2", _r[1]); m.set_shader_parameter("b1", _r[2]); m.set_shader_parameter("b2", _r[3])
		m.set_shader_parameter("kulup", 0.0 if tema == "notr" else 1.0); m.set_shader_parameter("isik", _isik[1]); m.set_shader_parameter("cosku", _cosku)

static func _kisi_mesh() -> ArrayMesh:   # atlas karesi: 1,44 × 2,4 m dörtgen (ayak hizası alttan 0,07 m)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]: st.set_uv(Vector2(v[0], 1 - v[1])); st.set_normal(Vector3(0, 0, 1)); st.add_vertex(Vector3((v[0] - 0.5) * 1.44, v[1] * 2.4 - 0.07, 0))
	return st.commit()

var _r := [Color("#c8102e"), Color.WHITE, Color("#f2c230"), Color("#1a7a34")]
# x<0 tarafındaki takım (a) ve x>0 tarafındaki (b): ana renk, ikinci renk
func renk(a1: Color, a2: Color, b1: Color, b2: Color, kod_a := "", kod_b := ""):
	_r = [a1, a2, b1, b2]
	if kod_a != "": _kod = [kod_a, kod_b]
	for m in tribun_mat + [_fig_mat] + _f3_mat: m.set_shader_parameter("a1", a1); m.set_shader_parameter("a2", a2); m.set_shader_parameter("b1", b1); m.set_shader_parameter("b2", b2)
	for m in [duz_mat, isik_mat]: m.set_shader_parameter("kulup", a1)
	_atlas_ciz()
	for i in _bayrak.size():
		var bm: ShaderMaterial = _bayrak[i].material_override; var sol: bool = tema != "notr" or _bayrak[i].global_position.x < 0.0
		var r1: Color = a1 if sol else b1; var r2: Color = a2 if sol else b2
		if Vector3(r1.r - r2.r, r1.g - r2.g, r1.b - r2.b).length() < 0.25: r2 = Color(0.95, 0.95, 0.93) if r1.get_luminance() < 0.6 else Color(0.08, 0.09, 0.12)   # tek renkli takım: bayrak düz karton gibi kalmasın
		bm.set_shader_parameter("c1", r1); bm.set_shader_parameter("c2", r2)
	for i in 2: if _e_kod.size() == 2: _e_kod[i].text = _kod[i]

# Yönetici reklamları (reklamPanolari): pano = saha kenarı, tribun = tribün LED bandı. Öğe: {yazi, zemin, renk} ya da {_doku}
var _rek := {"pano": [], "tribun": []}
func reklam(pano: Array, trb: Array):
	_rek = {"pano": pano, "tribun": trb}; _vid = []
	for o in pano + trb: if o.get("_akis") != null and not o._akis in _vid: o._akis.ilerlet(0.0); _vid.append(o._akis)
	_atlas_ciz()

func _atlas_ciz():
	for c in atlas_vp.get_children(): c.queue_free()
	var L := [["SÜPER LİG", Color("#101a2c"), Color.WHITE], [_kod[0], _r[0], T_yazi(_r[0])], ["SAHA", Color("#12304a"), Color.WHITE], [_kod[1], _r[2], T_yazi(_r[2])],
		["CANLI YAYIN", Color("#2a2f6b"), Color.WHITE], ["FUTBOL", Color("#0f4a33"), Color.WHITE], ["SAHA", Color("#0d1420"), Color("#9be15d")], ["SÜPER LİG", Color("#8f1d1d"), Color.WHITE]]
	for s in 2:
		var R: Array = _rek.tribun if s == 0 else _rek.pano
		for i in 8:
			if R.size() > 0:
				var o: Dictionary = R[i % R.size()]; var rz := ColorRect.new(); rz.color = Color.from_string(String(o.get("zemin", "")), Color("#06131f")); rz.position = Vector2(i * 256, s * 96); rz.size = Vector2(256, 96); atlas_vp.add_child(rz)
				if o.get("_akis") != null: o["_doku"] = o._akis.doku
				if o.get("_doku") is Texture2D:
					var tr := TextureRect.new(); tr.texture = o._doku; tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; tr.position = rz.position; tr.size = rz.size; atlas_vp.add_child(tr); continue
				var ym := String(o.get("yazi", "SAHA")); var fb := clampi(int(420.0 / maxf(1.0, ym.length()) * 1.0), 16, 44); var ry := T.yazi(ym, fb, Color.from_string(String(o.get("renk", "")), Color("#eaf2f6")), T.Y9); ry.position = rz.position; ry.size = rz.size; ry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ry.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ry.clip_text = true; atlas_vp.add_child(ry); continue
			var z := ColorRect.new(); z.color = L[i][1]; z.position = Vector2(i * 256, s * 96); z.size = Vector2(256, 96); atlas_vp.add_child(z)
			var y := T.yazi(L[i][0], 32 if L[i][0].length() > 8 else (44 if s == 0 else 38), L[i][2], T.Y9); y.position = z.position; y.size = z.size; y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; y.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; y.clip_text = true; atlas_vp.add_child(y)
	var gz := ColorRect.new(); gz.color = Color.BLACK; gz.position = Vector2(0, 192); gz.size = Vector2(2048, 96); atlas_vp.add_child(gz)
	for i in 4:
		var gy := T.yazi("GOOOL!", 76, Color.WHITE, T.Y9); gy.position = Vector2(i * 512, 192); gy.size = Vector2(512, 96); gy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gy.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; atlas_vp.add_child(gy)
	atlas_vp.render_target_update_mode = SubViewport.UPDATE_ONCE; _atlas_mip()

# Görüntü alanı dokusunun küçültülmüş katmanları olmadığından uzaktaki pano yazıları kare kare titriyordu: çizilen atlas mip'li dokuya kopyalanır
var _mip_no := 0
func _atlas_mip():
	_mip_no += 1; var no := _mip_no
	for m in led_mat: m.set_shader_parameter("atlas", atlas_vp.get_texture())
	if not is_inside_tree() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if no != _mip_no or not _vid.is_empty(): return   # video reklamda canlı doku kalır
	var im := atlas_vp.get_texture().get_image()
	if im == null or im.is_empty(): return
	im.generate_mipmaps(); var t := ImageTexture.create_from_image(im)
	for m in led_mat: m.set_shader_parameter("atlas", t)

static func T_yazi(z: Color) -> Color: return Color("#10161d") if z.get_luminance() > 0.45 else Color.WHITE

# DEV EKRANLAR (saha.html _stadEkran): üst şerit takım kodları, skor ve süre; altta maç kamerasının canlı yayını. Yayın KOPYADIR: bir önceki
# karenin orta bölümü ekrana aktarılır, sahne ikinci kez çizilmez. Düşük kalitede yayın yerine büyük skor yazar.
var _e_yayin: TextureRect
var _e_atlas: AtlasTexture
var _e_buyuk: Label
var _e_kare := 0
var canli_yayin := true
func _ekran_kur():
	var z := ColorRect.new(); z.color = Color("#0a1220"); z.size = Vector2(512, 320); ekran_vp.add_child(z)
	_e_yayin = TextureRect.new(); _e_yayin.position = Vector2(0, 64); _e_yayin.size = Vector2(512, 256); _e_yayin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _e_yayin.stretch_mode = TextureRect.STRETCH_SCALE; _e_yayin.visible = false; ekran_vp.add_child(_e_yayin)
	var u := ColorRect.new(); u.color = Color("#12304a"); u.size = Vector2(512, 64); ekran_vp.add_child(u)
	for i in 2:   # logo · kod · skor · kod · logo · süre
		var lg := TextureRect.new(); lg.position = Vector2(8 + i * 326, 9); lg.size = Vector2(46, 46); lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; ekran_vp.add_child(lg); _e_logo.append(lg)
		var k := T.yazi(_kod[i], 33, Color.WHITE, T.Y9); k.position = Vector2(56 + i * 196, 0); k.size = Vector2(80, 64); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ekran_vp.add_child(k); _e_kod.append(k)
	_e_skor = T.yazi("0 - 0", 38, Color("#ffd76a"), T.Y9); _e_skor.position = Vector2(138, 0); _e_skor.size = Vector2(112, 64); _e_skor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _e_skor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ekran_vp.add_child(_e_skor)
	_e_sure = T.yazi("00:00", 34, Color("#9be15d"), T.Y8); _e_sure.position = Vector2(392, 0); _e_sure.size = Vector2(114, 64); _e_sure.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _e_sure.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ekran_vp.add_child(_e_sure)
	_e_buyuk = T.yazi("0 - 0", 130, Color("#ffd76a"), T.Y9); _e_buyuk.position = Vector2(0, 64); _e_buyuk.size = Vector2(512, 256); _e_buyuk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _e_buyuk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; ekran_vp.add_child(_e_buyuk)

# Dev ekrandaki takım logoları; indirilince yerine konur (kayıtlı logo yoksa boş kalır)
func ekran_logo(hizmet, a: String, b: String):
	_logo_no += 1; var no := _logo_no
	for i in 2:
		if _e_logo.size() == 2: _e_logo[i].texture = null
		var d: Texture2D = await hizmet.logo_al([a, b][i]) if [a, b][i] != "" else null
		if no != _logo_no: return   # bu arada başka maç kuruldu
		if _e_logo.size() == 2: _e_logo[i].texture = d; ekran_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func ekran_yaz(skor: String, sure: String):
	if _e_skor == null or (_e_skor.text == skor and _e_sure.text == sure): return
	_e_skor.text = skor; _e_buyuk.text = skor; _e_sure.text = sure; ekran_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _yayin_adim():
	if _e_yayin == null or ag == null: return
	var ana := get_parent(); var ac: bool = canli_yayin and "oyun_acik" in ana and (ana.oyun_acik or ana.demo) and not get_viewport().disable_3d
	if _e_yayin.visible != ac:
		_e_yayin.visible = ac; _e_buyuk.visible = not ac; ekran_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		if ac and _e_atlas == null: _e_atlas = AtlasTexture.new(); _e_atlas.atlas = get_viewport().get_texture(); _yayin_alan(); _e_yayin.texture = _e_atlas
	if not ac: return
	_e_kare += 1; if _e_kare % 3 != 0: return
	_yayin_alan(); ekran_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
func _yayin_alan():
	var b := Vector2(_e_atlas.atlas.get_size()); var g := minf(b.x * 0.47, b.y * 0.62 * 2.0); _e_atlas.region = Rect2((b.x - g) / 2.0, b.y * 0.13, g, g / 2.0)   # göstergelerin dışında kalan orta bölüm

# Köşe bayrakları ve ön sıradaki sallanan dev bayraklar
func _bayraklar():
	var sh := preload("res://scripts/bayrak.gdshader")
	var dm := StandardMaterial3D.new(); dm.albedo_color = Color(0.42, 0.43, 0.45); dm.metallic = 0.6; dm.roughness = 0.4
	var Y := []
	for x in [-20.0, -9.0, 9.0, 20.0]: Y.append(Vector3(-63.8, 3, x)); Y.append(Vector3(63.8, 3, x))
	for x in [-42.0, -13.0, 13.0, 42.0]: Y.append(Vector3(x, 3, -44.3))   # yalnız karşı tribün: bu yanda kameranın önünü kapatır
	for i in Y.size() + 4:
		var kose: bool = i >= Y.size(); var p: Vector3 = Vector3([-52.4, 52.4][(i - Y.size()) % 2], 0, [-33.9, 33.9][(i - Y.size()) / 2]) if kose else Y[i]
		if kose:   # korner direği (30 Ara, Model Üretme saha_korner): bayrak sahanın dışına bakar
			var kn: Node3D = _I.nesne("korner"); kn.name = "korner_%d" % i; add_child(kn); kn.position = p; kn.rotation.y = atan2(-signf(p.z), signf(p.x)) + signf(p.x) * signf(p.z) * 0.95; continue
		var d := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.height = 1.6 if kose else 3.4; cy.top_radius = 0.02 if kose else 0.035; cy.bottom_radius = cy.top_radius; cy.radial_segments = 6; d.mesh = cy; d.material_override = dm; d.position = p + Vector3(0, cy.height / 2, 0); d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(d)
		var b := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.orientation = PlaneMesh.FACE_Z; pm.size = Vector2(0.55, 0.4) if kose else Vector2(2.6, 1.7); pm.subdivide_width = 18; pm.subdivide_depth = 5; b.mesh = pm
		b.position = p + Vector3(pm.size.x / 2, cy.height - pm.size.y / 2, 0); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("faz", i * 1.7); m.set_shader_parameter("desen", [0, 2, 1, 3, 4, 2, 0, 3, 1, 4, 0, 2][i % 12]); b.material_override = m; add_child(b)
		if not kose and absf(p.x) > 60.0: b.rotation.y = PI / 2; b.position = p + Vector3(0, cy.height - pm.size.y / 2, -pm.size.x / 2)
		if kose: m.set_shader_parameter("c1", Color("#d8443a")); m.set_shader_parameter("c2", Color.WHITE)
		else: _bayrak.append(b)

# Coşku: gol/şut sonrası tribün zıplar, yavaşça durulur (taraf: -1 x<0, 1 x>0, 0 hepsi)
func coskula(miktar: float, sure := 5.0, taraf := 0.0):
	_cosku = clampf(miktar, 0.15, 1.0); _cosku_t = sure
	for m in tribun_mat + [_fig_mat] + _f3_mat: m.set_shader_parameter("cosku", _cosku); m.set_shader_parameter("cosku_taraf", taraf)

var gol_vp: SubViewport
var led_gol
var _gol_ciz := 0.0
var _vid: Array = []      # reklamlardaki video akışları (medya.gd Akis)
var _vid_t := 0.0
func gol(ac: bool, renk_ := Color.WHITE, b := {}):   # b: ad, takim, renk2, yazi, foto, akis, f1, f2
	if not ac:
		if led_gol: led_gol.t = -1.0
	else:
		if b.has("f1") and b.f1 + b.f2 <= 0.0: return   # yönetici iki süreyi de 0 yaptı
		if gol_vp == null:
			gol_vp = SubViewport.new(); gol_vp.size = Vector2i(1024, 128); gol_vp.disable_3d = true; gol_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(gol_vp)
			led_gol = preload("res://scripts/led_gol.gd").new(); led_gol.size = Vector2(1024, 128); gol_vp.add_child(led_gol)
		led_gol.renk = renk_; led_gol.renk2 = b.get("renk2", Color.WHITE); led_gol.yazi = b.get("yazi", "MÜKEMMEL BİR GOL"); led_gol.ad = b.get("ad", ""); led_gol.takim = b.get("takim", ""); led_gol.foto = b.get("foto"); led_gol.akis = b.get("akis"); led_gol.f1 = b.get("f1", 5.0); led_gol.f2 = b.get("f2", 5.0)
		if led_gol.akis != null: led_gol.akis.ilerlet(0.0)
		led_gol.basla(); gol_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		for m in led_mat: m.set_shader_parameter("gol_doku", gol_vp.get_texture())
	for m in led_mat: m.set_shader_parameter("gol", 1.0 if ac else 0.0)

var led_dur := false   # gol videosu çekilirken bant videonun saatiyle ilerler
func led_elle(dt: float): _led_adim(dt)
func _led_adim(dt: float):
	if led_gol != null and led_gol.t >= 0.0:
		led_gol.t += dt; _gol_ciz += dt
		if led_gol.t >= led_gol.f1 + led_gol.f2: gol(false)
		elif _gol_ciz > 0.033: _gol_ciz = 0.0; if led_gol.akis != null: led_gol.akis.ilerlet(led_gol.t)
		if led_gol.t >= 0.0 and _gol_ciz == 0.0: led_gol.queue_redraw(); gol_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if not _vid.is_empty():
		_vid_t += dt; var yeni := false
		for v in _vid: if v.ilerlet(_vid_t): yeni = true
		if yeni: atlas_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _process(dt):
	cevre_adim(dt)
	if not led_dur: _led_adim(dt)
	_yayin_adim()
	if _cosku_t > 0.0:
		_cosku_t -= dt
		if _cosku_t <= 0.0: _cosku = 0.15; for m in tribun_mat + [_fig_mat] + _f3_mat: m.set_shader_parameter("cosku", _cosku); m.set_shader_parameter("cosku_taraf", 0.0)
