# Seyirci atlası: oyunun futbolcu modelleri 8 duruşta çekilir. 3 geçiş: renk (ışıksız), bölge (r forma, g şort/pantolon, b ten), normal
extends SceneTree
const S := preload("res://scripts/stadyum.gd")
const GW := 192; const GH := 320
func _initialize(): _cek(OS.get_cmdline_user_args()[0])
func _cek(yol: String):
	var vp := SubViewport.new(); vp.size = Vector2i(GW * 8, GH); vp.transparent_bg = true; vp.msaa_3d = Viewport.MSAA_4X; vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(vp)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.0; var we := WorldEnvironment.new(); we.environment = e; vp.add_child(we)
	var k := Camera3D.new(); k.projection = Camera3D.PROJECTION_ORTHOGONAL; k.size = 2.4; k.position = Vector3(1.44 * 3.5, 1.13, 20); vp.add_child(k)
	var P := [["otur", 0.0], ["otur", 1.0], ["Bekleme_Yeni", 0.6], ["Atak_Bekleme", 0.2], ["Alkis", 0.35], ["Alkis", 0.62], ["Sevinc_Kollar_Havada", 1.0], ["Sevinc_Yumruk", 1.0]]
	var sh := Shader.new(); sh.code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2D d : source_color; uniform int tur; uniform int g; uniform vec3 r; varying vec2 bolge; void vertex(){ bolge = COLOR.rg; } void fragment(){ vec4 t = tur == 1 ? vec4(r, 1.0) : texture(d, UV); if (tur == 3 && t.a < 0.5) discard; if (g == 0) { ALBEDO = tur == 0 ? vec3(0.8 * clamp(max(t.r, t.g) * 1.05, 0.35, 1.0)) : (tur == 3 ? r * (0.6 + t.rgb) : t.rgb); } else if (g == 1) { ALBEDO = tur == 0 ? (bolge.r > 0.83 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)) : (tur == 2 ? vec3(0.0, 0.0, 1.0) : vec3(0.0)); } else { vec3 n = normalize(NORMAL * (FRONT_FACING ? 1.0 : -1.0)); vec3 l = n * 0.5 + 0.5; ALBEDO = mix(l / 12.92, pow((l + 0.055) / 1.055, vec3(2.4)), step(0.04045, l)); } }"
	k.current = true
	for t in 7:
		print("tip ", t)
		var ag := []; var kok := Node3D.new(); vp.add_child(kok)
		for p in 8:
			var m: Node3D = load("res://assets/futbolcu/f%d.scn" % t).instantiate(); kok.add_child(m); m.position = Vector3(p * 1.44, 0, 0); m.rotation.y = [0.12, -0.2, 0.25, -0.1, 0.18, -0.22, 0.0, 0.3][(p + t) % 8]
			for b in m.find_children("*", "BoneAttachment3D", true, false): b.queue_free()
			var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false); var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
			var otur: bool = P[p][0] == "otur"; ap.play("Bekleme_Yeni" if otur else P[p][0]); ap.seek(0.3 * t if otur else P[p][1] + 0.05 * t, true); ap.stop(true)
			if otur:
				m.position.y -= 0.40
				for y in ["Left", "Right"]:
					S._kemik_don(sk, y + "UpLeg", Vector3.RIGHT, -1.42); S._kemik_don(sk, y + "Leg", Vector3.RIGHT, 1.42)
					S._kemik_don(sk, y + "Arm", Vector3.RIGHT, -0.5 if P[p][1] == 0.0 else -0.25); S._kemik_don(sk, y + "ForeArm", Vector3.RIGHT, -0.55 if P[p][1] == 0.0 else -1.3)
			for mi in m.find_children("*", "MeshInstance3D", true, false):
				if String(mi.name) == "Eldiven": mi.visible = false; continue
				ag.append(mi)
		print("cek ", ag.size())
		for g in 3:
			for mi in ag:
				var ad := String(mi.name); var q = mi.get_active_material(0); var doku = q.albedo_texture if q is BaseMaterial3D else null
				var m2 := ShaderMaterial.new(); m2.shader = sh; m2.set_shader_parameter("g", g); m2.set_shader_parameter("tur", {"Forma": 0, "Ten": 2, "Sac": 3}.get(ad, 1 if doku == null else 2 if ad == "Goz" else 1))
				if ad == "Forma": m2.set_shader_parameter("d", load("res://assets/futbolcu/forma.png"))
				elif doku: m2.set_shader_parameter("d", doku)
				m2.set_shader_parameter("r", Vector3(0.06, 0.04, 0.03) if ad == "Sac" else Vector3(0.05, 0.05, 0.06)); mi.material_override = m2
			for i in 3: await process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(yol + "_%d_%d.png" % [t, g])
		kok.queue_free(); await process_frame
	quit()
