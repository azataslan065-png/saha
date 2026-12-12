# Aydınlatma ve gölge. Gölge kaynağı TEK DirectionalLight3D: kale, ağ, oyuncu ve top aynı yöne gölge verir.
extends Node3D

# Kalite profilleri: gölge haritası çözünürlüğü, dilim modu, süzgeç
const PROFIL := {
	"yuksek": {"harita": 4096, "dilim": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "suzgec": RenderingServer.SHADOW_QUALITY_SOFT_LOW},
	"orta":   {"harita": 2048, "dilim": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "suzgec": RenderingServer.SHADOW_QUALITY_SOFT_LOW},
	"dusuk":  {"harita": 1024, "dilim": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "suzgec": RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW},
}
const MESAFE := 115.0       # yayın kamerasından uzak kaleye en kötü durum ~102 m

var gunes: DirectionalLight3D
var ortam: Environment
var zemin_mat: ShaderMaterial

func kur(saat: String):
	ortam = Environment.new()
	var gok := Sky.new(); var gm := ProceduralSkyMaterial.new()
	gm.sky_top_color = Color(0.28, 0.48, 0.8); gm.sky_horizon_color = Color(0.68, 0.77, 0.87)
	gm.ground_horizon_color = Color(0.5, 0.55, 0.58); gm.ground_bottom_color = Color(0.16, 0.18, 0.2)
	gok.sky_material = gm; ortam.sky = gok; ortam.background_mode = Environment.BG_SKY
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; ortam.ambient_light_energy = 0.9
	ortam.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	ortam.tonemap_mode = Environment.TONE_MAPPER_AGX
	ortam.glow_enabled = true; ortam.glow_bloom = 0.0; ortam.glow_hdr_threshold = 1.5; ortam.glow_intensity = 0.35
	ortam.fog_enabled = false; ortam.ssao_enabled = false
	var we := WorldEnvironment.new(); we.environment = ortam; add_child(we)

	gunes = DirectionalLight3D.new(); gunes.name = "Gunes"
	# maç saatine göre sabit güneş açısı (yükseklik, azimut)
	var aci: Vector2 = {"gunduz": Vector2(-48, 155), "aksam": Vector2(-22, 115)}.get(saat, Vector2(-48, 155))
	gunes.rotation_degrees = Vector3(aci.x, aci.y, 0)
	gunes.light_energy = 1.7 if saat == "gunduz" else 1.2
	gunes.light_color = Color(1.0, 0.96, 0.9) if saat == "gunduz" else Color(1.0, 0.8, 0.6)
	add_child(gunes)
	_golge(Ayar.kalite)

func _golge(k: String):
	var p: Dictionary = PROFIL.get(k, PROFIL["orta"])
	gunes.shadow_enabled = true
	gunes.directional_shadow_mode = p["dilim"]
	gunes.directional_shadow_max_distance = MESAFE
	gunes.directional_shadow_split_3 = 0.985          # 4 dilimli modda son dilim ~yok → pratikte 3 dilim
	gunes.directional_shadow_blend_splits = true       # geçişte zıplama yok
	gunes.directional_shadow_fade_start = 0.95
	gunes.directional_shadow_pancake_size = 25.0
	# direk 12 cm: bias küçük (gölge dibinden kopmasın), normal bias orta (tırtık olmasın), bulanıklık az
	gunes.shadow_bias = 0.015
	gunes.shadow_normal_bias = 0.6
	gunes.shadow_blur = 0.3
	RenderingServer.directional_shadow_atlas_set_size(p["harita"], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(p["suzgec"])

# En yakın dilim kameranın baktığı bölgeye: yayın kamerası odağa ~40 m uzak; sabit bölme keskin dilimi boşa harcar.
func odakla(kam: Camera3D, odak: Vector3):
	var d := kam.global_position.distance_to(odak)
	var s1 := clampf((d + 12.0) / MESAFE, 0.1, 0.6)
	gunes.directional_shadow_split_1 = s1
	gunes.directional_shadow_split_2 = minf(s1 + 0.25, 0.9)

func temas_guncelle(oyuncular: Array, top: Node3D):
	if zemin_mat == null: return
	var d := PackedVector4Array()
	for o in oyuncular: d.append(Vector4(o.global_position.x, o.global_position.z, 0.42, 0.0))
	if top: d.append(Vector4(top.global_position.x, top.global_position.z, 0.2, maxf(top.global_position.y - 0.11, 0.0)))
	while d.size() < 24: d.append(Vector4(0, 0, 0, 99))
	zemin_mat.set_shader_parameter("temas", d)
