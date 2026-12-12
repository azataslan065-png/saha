# Işık ve gölge (tek yer). Tek DirectionalLight3D gölge kaynağıdır: kale, ağ, oyuncu ve top aynı yöne gölge verir.
# Gölge haritası: yüksek 4096 · orta 2048 · düşük 1024 (düşük modda ağ gölgesi kapanır, direk gölgesi kalır).
extends Node3D

const AZAMI_MESAFE := 115.0      # yayın kamerasından uzak kaleye en kötü durum ~102 m

var gunes: DirectionalLight3D
var ortam: Environment
var cim_mat: ShaderMaterial      # temas gölgesi için

func kur(saat := "gunduz"):
	ortam = Environment.new()
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.3, 0.5, 0.82); sm.sky_horizon_color = Color(0.7, 0.78, 0.88)
	sm.ground_horizon_color = Color(0.55, 0.6, 0.62); sm.ground_bottom_color = Color(0.18, 0.2, 0.22)
	sky.sky_material = sm; ortam.sky = sky
	ortam.background_mode = Environment.BG_SKY
	ortam.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; ortam.ambient_light_energy = 0.7
	ortam.tonemap_mode = Environment.TONE_MAPPER_AGX; ortam.tonemap_exposure = 1.0
	ortam.glow_enabled = true; ortam.glow_intensity = 0.3; ortam.glow_bloom = 0.0; ortam.glow_hdr_threshold = 1.4  # yalnız ışık kaynakları
	ortam.fog_enabled = false; ortam.ssao_enabled = false
	var we := WorldEnvironment.new(); we.environment = ortam; add_child(we)

	gunes = DirectionalLight3D.new(); gunes.name = "Gunes"
	# güneş açısı maç saatine göre sabit
	gunes.rotation_degrees = Vector3(-50, 150, 0) if saat == "gunduz" else Vector3(-35, 120, 0)
	gunes.light_energy = 1.6; gunes.light_color = Color(1.0, 0.96, 0.9)
	gunes.light_angular_distance = 0.0
	add_child(gunes)
	_golge_ayarla()

func _golge_ayarla():
	var k: String = Ayar.kalite
	var g := gunes
	g.shadow_enabled = true
	# Godot yönlü ışıkta 2 ya da 4 dilim sunar; 4 dilimde 3. sınır en uca çekilir → pratikte 3 dilim.
	g.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if k == "dusuk" else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	g.directional_shadow_max_distance = AZAMI_MESAFE
	g.directional_shadow_split_1 = 0.3
	g.directional_shadow_split_2 = 0.6
	g.directional_shadow_split_3 = 0.98
	g.directional_shadow_blend_splits = true          # dilim geçişinde zıplama yok
	g.directional_shadow_fade_start = 0.94
	g.directional_shadow_pancake_size = 25.0
	# Bias: ince direğin gölgesi dibinden kopmasın (küçük sabit bias), kendi üstünde tırtık olmasın (normal bias).
	g.shadow_bias = 0.02
	g.shadow_normal_bias = 0.7
	g.shadow_blur = 0.35                              # yumuşak ama 12 cm direği silmeyecek kadar
	var boyut: int = {"yuksek": 4096, "orta": 2048, "dusuk": 1024}.get(k, 2048)
	RenderingServer.directional_shadow_atlas_set_size(boyut, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW if k == "dusuk" else RenderingServer.SHADOW_QUALITY_SOFT_LOW)

# En yakın dilim kameranın baktığı bölgeyi kapsar. Yayın kamerası 16–18 m yukarıda ve odaktan ~40 m uzakta;
# sabit bölme en keskin dilimi boşluğa/tribüne harcar.
func odakla(kam: Camera3D, odak: Vector3):
	var d := kam.global_position.distance_to(odak)
	var s1 := clampf((d + 12.0) / AZAMI_MESAFE, 0.1, 0.6)
	gunes.directional_shadow_split_1 = s1
	gunes.directional_shadow_split_2 = clampf(s1 + 0.22, s1 + 0.1, 0.9)

func temas(oyuncular: Array, top: Node3D):
	if cim_mat == null: return
	var dizi := PackedVector4Array()
	for o in oyuncular:
		dizi.append(Vector4(o.global_position.x, o.global_position.z, 0.42, 0.0))
	if top != null:
		dizi.append(Vector4(top.global_position.x, top.global_position.z, 0.2, maxf(top.global_position.y - 0.11, 0.0)))
	while dizi.size() < 24: dizi.append(Vector4(0, 0, 0, 99))
	cim_mat.set_shader_parameter("temas", dizi)
