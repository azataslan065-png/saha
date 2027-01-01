# GÖRÜNTÜ HATTI (adım 31): HDRI gökyüzünden ışık ve yansıma, güneş/projektör, ton eşleme, parlama, sis, temas gölgeleri ve kalite kademeleri.
# Kademeler: dusuk, orta, yuksek (Mobile işleyici) · ultra (Forward+: SSAO, SSR, TAA, hareket bulanıklığı). Hava değerleri HV tablosunda.
extends Node3D
const HV := {   # gok, parl: gökyüzü çarpanı, ort: çevre ışığı, gun: ana ışık, yuk/az: ışığın yönü (derece), proj: projektör, poz: pozlama
	"gunduz": {"gok": "gunduz", "az_g": 214.0, "parl": Color(1.0, 1.0, 1.0), "ort": 1.0, "gun": 2.0, "renk": Color(1.0, 0.945, 0.86), "yuk": 48.0, "az": 55.0, "sis": 0.0009, "proj": 0.0, "poz": 0.98, "dolgu": 0.0, "trb": 0.85},
	"aksam": {"gok": "aksam", "az_g": 219.0, "parl": Color(0.20, 0.165, 0.17), "ort": 1.0, "gun": 1.45, "renk": Color(1.0, 0.80, 0.60), "yuk": 33.0, "az": 40.0, "sis": 0.0016, "proj": 0.7, "poz": 1.05, "dolgu": 0.55, "trb": 0.62},
	"gece": {"gok": "gece", "az_g": 216.0, "parl": Color(0.030, 0.036, 0.055), "ort": 1.0, "gun": 1.55, "renk": Color(0.93, 0.97, 1.0), "yuk": 52.0, "az": 60.0, "sis": 0.0010, "proj": 1.0, "poz": 1.05, "dolgu": 0.85, "trb": 0.68},
	"sisli": {"gok": "kapali", "az_g": 213.0, "parl": Color(0.55, 0.56, 0.55), "ort": 1.15, "gun": 0.55, "renk": Color(1.0, 0.98, 0.95), "yuk": 50.0, "az": 55.0, "sis": 0.0072, "proj": 0.45, "poz": 1.0, "dolgu": 0.25, "trb": 0.8},
	"yagmur": {"gok": "yagmur", "az_g": 169.0, "parl": Color(0.26, 0.28, 0.32), "ort": 1.2, "gun": 0.75, "renk": Color(0.90, 0.95, 1.0), "yuk": 55.0, "az": 60.0, "sis": 0.0022, "proj": 0.9, "poz": 1.12, "dolgu": 0.55, "trb": 0.62},
	"kar": {"gok": "kapali", "az_g": 213.0, "parl": Color(0.48, 0.51, 0.56), "ort": 1.0, "gun": 0.70, "renk": Color(0.96, 0.98, 1.0), "yuk": 48.0, "az": 55.0, "sis": 0.0040, "proj": 0.6, "poz": 0.85, "dolgu": 0.35, "trb": 0.8},
}
var ana; var env: Environment; var gunes: DirectionalLight3D; var dolgu: DirectionalLight3D
var gok: ShaderMaterial; var golge: MultiMeshInstance3D; var golge_mat: ShaderMaterial
var q := "orta"; var proj := 0.0
var _son := ["", "", -1.0]

func kur(a, gun: DirectionalLight3D) -> Environment:
	ana = a; gunes = gun; env = Environment.new()
	gok = ShaderMaterial.new(); gok.shader = preload("res://scripts/gok.gdshader")
	var sky := Sky.new(); sky.sky_material = gok; sky.radiance_size = Sky.RADIANCE_SIZE_128; sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL; env.sky = sky
	env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	for ar in OS.get_cmdline_user_args(): if ar.begins_with("--ton="): env.tonemap_mode = int(ar.substr(6)) as Environment.ToneMapper
	env.glow_enabled = true; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_ADDITIVE; env.glow_intensity = 0.55; env.glow_strength = 1.0; env.glow_bloom = 0.02; env.glow_hdr_threshold = 1.25; env.glow_hdr_scale = 1.6
	env.adjustment_enabled = true; env.adjustment_saturation = 1.17; env.adjustment_contrast = 1.07; env.adjustment_brightness = 1.0
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_sky_affect = 0.25; env.fog_aerial_perspective = 0.35
	dolgu = DirectionalLight3D.new(); dolgu.shadow_enabled = false; dolgu.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY; add_child(dolgu); gunes.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	golge = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true
	var p := PlaneMesh.new(); p.size = Vector2(6.0, 6.0); mm.mesh = p; mm.instance_count = 120; golge.multimesh = mm; golge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	golge_mat = ShaderMaterial.new(); golge_mat.shader = preload("res://scripts/yer_golge.gdshader"); golge_mat.render_priority = 1; golge.material_override = golge_mat; golge.custom_aabb = AABB(Vector3(-80, -1, -60), Vector3(160, 3, 120)); add_child(golge)
	return env

# İki hava arasında (s: 0→1) ışık, gökyüzü ve sis; tek hava için e == y
func hava(e: String, y: String, s: float):
	s = snappedf(s, 0.02)
	if _son[0] == e and _son[1] == y and _son[2] == s: return
	_son = [e, y, s]; var E: Dictionary = HV.get(e, HV.gece); var Y: Dictionary = HV.get(y, HV.gece); var f := func(k): return lerpf(E[k], Y[k], s)
	var az: float = deg_to_rad(f.call("az")); var yk: float = deg_to_rad(f.call("yuk"))
	var gy := Vector3(cos(az) * cos(yk), sin(yk), sin(az) * cos(yk))   # güneşe giden yön
	gunes.look_at_from_position(gy, Vector3.ZERO); gunes.light_energy = f.call("gun"); gunes.light_color = E.renk.lerp(Y.renk, s)
	dolgu.look_at_from_position(Vector3(-gy.x, gy.y * 0.8, -gy.z), Vector3.ZERO); dolgu.light_energy = f.call("dolgu"); dolgu.visible = dolgu.light_energy > 0.01; dolgu.light_color = Color(0.86, 0.93, 1.0)
	for i in 2:
		var H: Dictionary = [E, Y][i]; var c: Color = H.parl; var ad: String = ["ga", "gb"][i]
		gok.set_shader_parameter(ad, load("res://assets/goruntu/gok_%s.hdr" % H.gok)); gok.set_shader_parameter(["ka", "kb"][i], Vector4(c.r, c.g, c.b, (H.az_g - H.az) / 360.0))
	gok.set_shader_parameter("oran", s)
	proj = f.call("proj"); env.ambient_light_energy = f.call("ort"); env.tonemap_exposure = f.call("poz") * 1.25
	# projektörlü havada saha ve tribünden dönen ışık: gökyüzü tek başına yetmez
	env.ambient_light_color = Color(0.62, 0.70, 0.74); env.ambient_light_sky_contribution = 1.0 - 0.72 * proj
	env.fog_enabled = true; env.fog_density = f.call("sis"); var pc: Color = E.parl.lerp(Y.parl, s); var sy := clampf(env.fog_density / 0.0072, 0.0, 1.0); env.fog_light_color = Color(0.62, 0.70, 0.80).lerp(Color(0.80, 0.83, 0.85), sy) * (0.25 + pc.get_luminance() * (0.9 + 0.35 * sy)); env.fog_light_energy = 0.9
	golge_mat.set_shader_parameter("projektor", proj); golge_mat.set_shader_parameter("ana_yon", Vector2(gy.x, gy.z).normalized()); gunes.shadow_opacity = 1.0 - 0.25 * proj
	if ana.stadyum: ana.stadyum.isik_guc(lerpf(0.55, 1.9, proj), lerpf(E.trb, Y.trb, s) * (1.0 if ana.stadyum.tema == "notr" else lerpf(0.66, 1.0, proj)))   # takım statlarında tribün gündüz güneşi doğrudan alıyor: soluk pembeye yanmasın

func kalite(k: String):
	q = k; var u := k == "ultra" and RenderingServer.get_current_rendering_method() == "forward_plus"
	env.glow_enabled = k != "dusuk"; env.ssao_enabled = u; env.ssr_enabled = u
	if u: env.ssao_radius = 0.6; env.ssao_intensity = 2.0; env.ssao_light_affect = 0.15; env.ssr_max_steps = 48; env.ssr_fade_in = 0.1; env.ssr_fade_out = 1.5
	var v := get_viewport(); v.use_taa = u
	var we: WorldEnvironment = ana.cevre_dugum
	if u and we.compositor == null: var c := Compositor.new(); c.compositor_effects = [load("res://scripts/hareket_izi.gd").new()]; we.compositor = c
	elif not u: we.compositor = null
	golge.visible = k != "dusuk" or true

var _isk := {}   # oyuncu modeli → [iskelet, sol ayak, sağ ayak]
func adim():
	var i := 0; var mm := golge.multimesh; var kam := get_viewport().get_camera_3d(); var ky: Vector3 = kam.global_position if kam else Vector3.ZERO
	for g in [ana.oyuncular, [ana.hakem] if ana.hakem != null else [], ana.yan_hakemler]:
		for o in g:
			if o == null or not is_instance_valid(o) or i > 100: continue
			if not o.visible or (("dis" in o) and o.dis and o.position.y < -1.0): continue
			mm.set_instance_transform(i, Transform3D(Basis(), Vector3(o.position.x, 0.012, o.position.z))); mm.set_instance_custom_data(i, Color(1.0 - clampf(o.position.y * 0.8, 0.0, 0.7), 0, 0)); i += 1
			if o.model == null or q == "dusuk" or o.position.distance_squared_to(ky) > 4200.0: continue
			var s = _isk.get(o.model)
			if s == null:
				if _isk.size() > 80: _isk.clear()
				var sk: Skeleton3D = o.model.find_children("*", "Skeleton3D", true, false)[0]; s = [sk, sk.find_bone("LeftToeBase"), sk.find_bone("RightToeBase"), sk.find_bone("LeftFoot"), sk.find_bone("RightFoot")]; _isk[o.model] = s
			for a in 2:
				var u: Vector3 = s[0].global_transform * s[0].get_bone_global_pose(s[1 + a]).origin; var t: Vector3 = s[0].global_transform * s[0].get_bone_global_pose(s[3 + a]).origin
				var yk := clampf(1.0 - (minf(u.y, t.y - 0.07) - 0.02) / 0.16, 0.0, 1.0)
				if yk <= 0.01: continue
				var yn := Vector3(u.x - t.x, 0, u.z - t.z); yn = yn.normalized() if yn.length() > 0.02 else Vector3.FORWARD; var or_: Vector3 = (u + t) * 0.5
				var bs := Basis(Vector3(yn.z, 0, -yn.x) * 0.17, Vector3.UP, yn * 0.34)
				mm.set_instance_transform(i, Transform3D(bs, Vector3(or_.x, 0.014, or_.z))); mm.set_instance_custom_data(i, Color(0, yk, 0)); i += 1
	for t in ana.toplayici._L if ana.toplayici else []:
		if i < 119: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(t.n.position.x, 0.012, t.n.position.z))); mm.set_instance_custom_data(i, Color(1, 0, 0)); i += 1
	mm.visible_instance_count = i

# ULTRA (Forward+) bir sonraki açılışta user://isleyici.cfg ile seçilir. Güvenlik: oyun Forward+ ile açılınca dosya hemen silinir, 20 sn
# sorunsuz çalışınca yeniden yazılır; açılışta çökerse bir sonraki açılış kendiliğinden Mobile olur ve kalite Yüksek'e iner.
const ISL := "user://isleyici.cfg"
func isleyici_yaz(k):
	if not OS.has_feature("mobile") and not OS.get_cmdline_user_args().has("--isleyici-test"): return
	if k == "ultra": var f := FileAccess.open(ISL, FileAccess.WRITE); f.store_string("[rendering]\nrenderer/rendering_method=\"forward_plus\"\nrenderer/rendering_method.mobile=\"forward_plus\"\n")
	elif FileAccess.file_exists(ISL): DirAccess.remove_absolute(ISL)
func isleyici_ac(ayar):
	ayar.degisti.connect(func(a, v): if a == "kalite": isleyici_yaz(v))
	if ayar.al("kalite", "orta") != "ultra": return
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		if FileAccess.file_exists(ISL): DirAccess.remove_absolute(ISL)
		await get_tree().create_timer(20.0, true).timeout
		if ayar.al("kalite", "orta") == "ultra": isleyici_yaz("ultra")
	elif not FileAccess.file_exists(ISL) and OS.has_feature("mobile"): ayar.yaz("kalite", "yuksek")

# UYARLANAN GÖRÜNTÜ (28 Ara, S24 FE): renk, ışık, doku, gölge ve tribün hiçbir basamakta değişmez; yalnız kenar yumuşatma ve 3B çözünürlük oynar.
# Basamak: [3B çözünürlük, MSAA]. İnmek kare kaçınca hemen; çıkmak yalnız top oyunda değilken (hedef yeniden kurulurken kare kaçar) ve uzun
# rahatlıktan sonra. Çıktığı basamak tutmazsa o maçta bir daha denenmez. Bulunan basamak saklanır: sonraki maç doğru yerden başlar.
const KAD := {"dusuk": [[0.62, 0], [0.55, 0], [0.48, 0]], "orta": [[0.82, 1], [0.76, 1], [0.70, 1], [0.62, 1], [0.55, 1]],
	"yuksek": [[1.0, 2], [1.0, 1], [0.92, 1], [0.85, 1], [0.78, 1], [0.70, 1], [0.62, 1]], "ultra": [[0.85, 0], [0.77, 0], [0.70, 0], [0.62, 0], [0.55, 0]]}
var kad := 0; var _uz := 0.0; var _un := 0; var _iyi := 0.0; var _kotu := 0; var _tavan := 0; var _cikis_t := 1e9
func kad_kur():
	_uz = 0.0; _un = 0; _iyi = 0.0; _tavan = 0; _cikis_t = 1e9
	var oto: bool = OS.has_feature("mobile") and ana.ayarlar.al("otoKalite", true)
	kad = clampi(int(ana.ayarlar.al("kad_" + q, 1 if q == "yuksek" else 0)), 0, KAD[q].size() - 1) if oto else 0
	for a in OS.get_cmdline_user_args(): if a.begins_with("--kad="): kad = clampi(int(a.substr(6)), 0, KAD[q].size() - 1)
	_kad_uygula()
func _kad_uygula():
	var v := get_viewport(); var k: Array = KAD[q][kad]; var u := q == "ultra" and RenderingServer.get_current_rendering_method() == "forward_plus"
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if u else Viewport.SCALING_3D_MODE_BILINEAR
	if u: v.fsr_sharpness = 0.35
	if absf(v.scaling_3d_scale - k[0]) > 0.001: v.scaling_3d_scale = k[0]
	if v.msaa_3d != k[1]: v.msaa_3d = k[1]
func olcek_adim(dt: float, serbest: bool):   # serbest: top oyunda değil
	if dt > 0.4: _uz = 0.0; _un = 0; return   # arka plandan dönüş / yükleme
	_uz += dt; _un += 1; _cikis_t += dt
	if _uz < 1.5: return
	var fps := _un / _uz; _uz = 0.0; _un = 0; var son: int = KAD[q].size() - 1
	if fps < 53.0:
		_iyi = 0.0; _kotu += 1
		if kad >= son or (_kotu < 2 and fps > 40.0): return   # tek anlık takılma basamak düşürmez
		_kotu = 0
		if _cikis_t < 20.0: _tavan = kad + 1   # az önce çıkılan basamak tutmadı
		kad = mini(kad + (2 if fps < 40.0 else 1), son); _kad_uygula(); ana.ayarlar.yaz_sessiz("kad_" + q, kad)
	elif fps > 58.0:
		_kotu = 0; _iyi += 1.5
		if _iyi >= 30.0 and serbest and kad > _tavan: _iyi = 0.0; _cikis_t = 0.0; kad -= 1; _kad_uygula(); ana.ayarlar.yaz_sessiz("kad_" + q, kad)
	else: _iyi = 0.0
