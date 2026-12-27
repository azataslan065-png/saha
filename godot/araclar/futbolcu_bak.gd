extends SceneTree
# Görüntü denetimi: -- <ad> <klasör yok> ; her satır bir hareket, sütunlar zaman
const S := [["Atak_Bekleme", 0.3], ["Kosu", 0.1], ["Kosu", 0.6], ["Top_Surme", 0.3], ["Depar", 0.1], ["Depar", 0.6], ["Yan_Sol", 0.3], ["Geri", 0.3],
	["Sut_1", 0.35], ["Sut_1", 0.5], ["Kosarak_Sut", 0.45], ["Pas", 0.45], ["Kafa_1", 0.4], ["Tac_Atisi", 0.45], ["Kayarak_Mudahale_1", 0.4], ["Faul_Dusme", 0.6],
	["Kaleci_Bekleme", 0.3], ["Kaleci_Tutma_1", 0.5], ["Kaleci_Plonjon_1", 0.35], ["Kaleci_Plonjon_2", 0.5], ["Kaleci_Elle_Atis", 0.5], ["Kaleci_Top_Tutma", 0.5], ["Sevinc_Yumruk", 0.4], ["Sevinc_Genis_Durus", 0.5],
	["Sevinc_1", 0.4], ["Sevinc_2", 0.5], ["Sevinc_3", 0.5], ["Itiraz", 0.4], ["Alkis", 0.4], ["Sut_Yeni", 0.5], ["Plase_Yeni", 0.5], ["Uzun_Top", 0.5]]
func _initialize(): bas()
func bas():
	await process_frame
	var mod: String = OS.get_cmdline_user_args()[0]; root.size = Vector2i(1600, 900)
	var e := WorldEnvironment.new(); var v := Environment.new(); v.background_mode = Environment.BG_COLOR; v.background_color = Color("#7f9688"); v.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; v.ambient_light_color = Color(0.8, 0.87, 0.95); v.ambient_light_energy = 0.42; e.environment = v; root.add_child(e)
	var g := DirectionalLight3D.new(); g.rotation_degrees = Vector3(-42, 32, 0); g.light_energy = 0.75; g.shadow_enabled = true; g.directional_shadow_max_distance = 40; root.add_child(g)
	var kam := Camera3D.new(); root.add_child(kam); kam.current = true
	var z := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); z.mesh = pm; var zm := StandardMaterial3D.new(); zm.albedo_color = Color("#2f7a35"); z.material_override = zm; root.add_child(z)
	if mod == "hareket":
		z.visible = false; kam.projection = Camera3D.PROJECTION_ORTHOGONAL; kam.size = 9.2; kam.position = Vector3(0, 4.35, 10); g.shadow_enabled = false
		for i in S.size(): var o := oyuncu(i % 8, Vector3((i % 8 - 3.5) * 1.95, (3 - i / 8) * 2.25, 0), 0.65, S[i][0], S[i][1], i >= 16 and i < 22)
	elif mod == "boy":
		kam.fov = 19; kam.position = Vector3(0, 1.1, 11.5); kam.look_at(Vector3(0, 0.92, 0))
		for i in 8: oyuncu(i, Vector3(-2.98 + i * 0.85, 0, 0), 0.0 if i % 2 == 0 else PI, "Atak_Bekleme", 0.3, i == 7)
	else:
		kam.fov = 17; kam.position = Vector3(0, 1.45, 4.6); kam.look_at(Vector3(0, 1.3, 0))
		for i in 4: oyuncu([0, 4, 5, 7][i], Vector3(-0.95 + i * 0.63, 0, 0), 0.25, "Atak_Bekleme", 0.3, i == 3)
	for i in 5: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("/tmp/kars/f_%s.png" % mod); quit()
func oyuncu(i: int, p: Vector3, y: float, an: String, t: float, kaleci: bool) -> Node3D:
	var s: Node3D = load("res://assets/futbolcu/f%d.scn" % i).instantiate(); root.add_child(s); s.position = p; s.rotation.y = y
	var m := ShaderMaterial.new(); m.shader = load("res://scripts/futbolcu.gdshader"); m.set_shader_parameter("doku", load("res://assets/futbolcu/forma%s.png" % ("7" if i == 7 else ""))); m.set_shader_parameter("kabarti", load("res://assets/futbolcu/forma_n%s.png" % ("7" if i == 7 else ""))); m.set_shader_parameter("rakam", load("res://assets/futbolcu/rakam.png"))
	m.set_shader_parameter("renk_a", Color("#c4122e") if not kaleci else Color("#e8b923")); m.set_shader_parameter("tozluk_renk", Color("#c4122e")); m.set_shader_parameter("numara", i + 3); m.set_shader_parameter("desen", i % 6)
	s.find_child("Forma", true, false).set_surface_override_material(0, m); s.find_child("Eldiven", true, false).visible = kaleci
	var ap: AnimationPlayer = s.get_node("AnimationPlayer"); ap.play(an); ap.seek(ap.get_animation(an).length * t, true); ap.pause(); return s
