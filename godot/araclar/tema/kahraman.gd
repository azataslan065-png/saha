# GİRİŞ TEMASI: oyunun kendi futbolcusunun stüdyo çekimi (saydam zemin). godot --path . -s araclar/tema/kahraman.gd -- cikti tip hareket sn gen yuk kam(x,y,z,hx,hy,fov)
extends SceneTree
const O := preload("res://scripts/oyuncu.gd")
func isik(k: Node, yer: Vector3, hedef: Vector3, renk: Color, guc: float, boy := 1.2, aci := 38.0):
	var s := SpotLight3D.new(); k.add_child(s); s.look_at_from_position(yer, hedef); s.light_color = renk; s.light_energy = guc; s.spot_range = 14.0; s.spot_angle = aci; s.light_size = boy; s.shadow_enabled = true; s.shadow_bias = 0.05; s.shadow_normal_bias = 5.0; s.shadow_blur = 2.5; s.spot_attenuation = 0.6; s.light_specular = 1.1
func _initialize():
	var a := OS.get_cmdline_user_args(); _cek(a)
func _cek(a):
	var K: PackedFloat64Array = a[6].split_floats(",")
	var vp := SubViewport.new(); vp.size = Vector2i(int(a[4]), int(a[5])); vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_8X; vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.positional_shadow_atlas_size = 8192; root.add_child(vp)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA); RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_HIGH)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA, false, 0.5, 4, 50, 300)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.35, 0.6, 0.75); e.ambient_light_energy = 0.05
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.ssao_enabled = true; e.ssao_radius = 0.18; e.ssao_intensity = 2.2; e.ssao_light_affect = 0.35
	var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var t := int(a[1]); var m: Node3D = load("res://assets/futbolcu/f%d.scn" % t).instantiate(); vp.add_child(m)
	for b in m.find_children("*", "BoneAttachment3D", true, false): b.queue_free()
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		print(mi.name, " ", mi.mesh.get_surface_count(), " üçgen ", mi.mesh.get_faces().size() / 3)
		if String(mi.name) == "Forma":
			var f: ShaderMaterial = O.forma_malzeme(t); f.set_shader_parameter("renk_a", Color("#0b4a3a")); f.set_shader_parameter("renk_b", Color("#d8f36a")); f.set_shader_parameter("sort_renk", Color("#0a2c2a")); f.set_shader_parameter("tozluk_renk", Color("#0b4a3a")); f.set_shader_parameter("yazi", Color.WHITE); f.set_shader_parameter("desen", 0); f.set_shader_parameter("numara", 10); mi.set_surface_override_material(0, f)
		elif String(mi.name) == "Eldiven": mi.visible = false
		else:
			for i in mi.mesh.get_surface_count():
				var q = mi.get_active_material(i)
				if q is StandardMaterial3D and String(mi.name).to_lower().contains("ten"):
					q = q.duplicate(); q.subsurf_scatter_enabled = true; q.subsurf_scatter_strength = 0.12; q.subsurf_scatter_skin_mode = true; q.roughness = 0.46; q.metallic_specular = 0.45; mi.set_surface_override_material(i, q)
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false); print(ap.get_animation_list()); ap.play(a[2]); ap.seek(float(a[3]), true); ap.speed_scale = 0.0
	var sm = m.find_child("Sac", true, false); if sm: var q2 = sm.get_active_material(0).duplicate(); q2.albedo_color = Color(0.10, 0.075, 0.06); q2.roughness = 0.6; q2.metallic_specular = 0.25; sm.set_surface_override_material(0, q2)
	var c := Vector3(0, 1.45, 0)
	# oyuncu +z'ye bakar; kamera arkasında (z < 0). Işık önünden gelir: omuzlarda ve başta parlak kenar, sırt loş
	isik(vp, Vector3(-2.0, 3.0, 2.4), c, Color(0.86, 1.0, 0.62), 17.0, 0.45)
	isik(vp, Vector3(2.3, 2.3, 1.9), c, Color(0.16, 0.78, 1.0), 13.0, 0.5)
	isik(vp, Vector3(-2.6, 2.4, -1.3), c, Color(0.75, 0.95, 0.90), 0.30, 1.6)
	isik(vp, Vector3(2.2, 1.6, -2.8), c, Color(0.30, 0.62, 0.95), 0.16, 1.8)
	var k := Camera3D.new(); vp.add_child(k); k.look_at_from_position(Vector3(K[0], K[1], K[2]), Vector3(K[3], K[4], 0)); k.fov = K[5]; k.current = true
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(a[0]); quit()
