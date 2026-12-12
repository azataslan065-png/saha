# Kale gölgesi kabul görüntüleri (bkz. istem §3):
#   godot --path . -s araclar/golge_testi.gd -- <klasör> [--kalite=orta]
# Oyuncu modeli henüz yok: gölge yönünü karşılaştırmak için kapsül işaretçiler ve top kullanılır.
extends SceneTree

func _initialize():
	create_timer(240.0).timeout.connect(func(): quit(1))   # güvenlik: takılırsa çık
	var klasor: String = OS.get_cmdline_user_args()[0]
	var ana: Node3D = load("res://ana.tscn").instantiate()
	root.add_child(ana)
	await process_frame
	var isaret := StandardMaterial3D.new(); isaret.albedo_color = Color(0.85, 0.2, 0.15)
	for p in [Vector3(47, 0, -2.5), Vector3(49.5, 0, 2.2), Vector3(44, 0, 5), Vector3(51.7, 0, 0.4), Vector3(-50, 0, 1)]:
		var m := MeshInstance3D.new(); var c := CapsuleMesh.new(); c.radius = 0.22; c.height = 1.8
		m.mesh = c; m.material_override = isaret; m.position = p + Vector3(0, 0.9, 0); ana.add_child(m)
		ana.oyuncular.append(m)
	var top := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.11; s.height = 0.22; top.mesh = s
	top.position = Vector3(48.4, 0.11, -0.7); ana.add_child(top); ana.top = top
	var cekimler := [
		["1_yayin", Vector3(36, 17.0, 33), Vector3(46, 0, -2), 34.0],
		["2_yayin_uzak_kale", Vector3(-38, 17.0, 33), Vector3(30, 0, -2), 40.0],
		["3_kale_onu_yakin", Vector3(43.0, 1.6, 7.0), Vector3(52.5, 1.0, -0.8), 52.0],
		["4_kaleci_arkasi", Vector3(55.6, 2.1, 1.2), Vector3(38, 0.4, -1.0), 64.0],
		["5_ust", Vector3(50.0, 13.0, 0.01), Vector3(50.0, 0, 0), 50.0],
	]
	for c in cekimler:
		ana.kamera.fov = c[3]; ana.kamera.position = c[1]; ana.kamera.look_at(c[2]); ana.odak = c[2]
		for i in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [klasor, c[0]])
	# ağ dalgası: top 24 m/s ile ağın arkasına
	var kale = ana.saha.kaleler[1]
	var p := Vector3(51.0, 1.2, 1.0); var v := Vector3(24, 1.5, 0.5)
	ana.kamera.fov = 55.0; ana.kamera.position = Vector3(46.5, 1.8, 6.5); ana.kamera.look_at(Vector3(53.5, 1.0, 0.0))
	for k in 14:
		v = kale.top_etkisi(p, v, 0.11)
		v.y -= 9.8 / 60.0
		p += v / 60.0
		if p.y < 0.11: p.y = 0.11; v.y = absf(v.y) * 0.4
		top.position = p
		await physics_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("%s/6_ag_dalgasi.png" % klasor)
	quit()
