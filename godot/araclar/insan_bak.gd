# Yeni insanları ve hareketleri yan yana gösterip kare çeker (yalnız deneme).
# xvfb-run godot --path . --rendering-method gl_compatibility -s araclar/insan_bak.gd -- <çıktı klasörü> <kare süreleri: 0.3,0.9>
extends SceneTree
const I = preload("res://scripts/insan.gd")
func _initialize(): _yap()
func _yap():
	await process_frame
	var A := OS.get_cmdline_user_args(); var cik: String = A[0]; var sahne: String = A[1] if A.size() > 1 else "hakem"
	var w := Node3D.new(); root.add_child(w)
	var g := DirectionalLight3D.new(); g.rotation_degrees = Vector3(-50, 30, 0); g.shadow_enabled = true; w.add_child(g)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.55, 0.65, 0.75); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.6, 0.65); e.ambient_light_energy = 0.7; we.environment = e; w.add_child(we)
	var zem := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); zem.mesh = pm; var zm := StandardMaterial3D.new(); zm.albedo_color = Color(0.2, 0.45, 0.2); zem.material_override = zm; w.add_child(zem)
	var kam := Camera3D.new(); w.add_child(kam)
	var dizi := []   # [düğüm, hareket]
	match sahne:
		"hakem":
			var L := [["hakem", "h_hakem_kart"], ["hakem", "h_hakem_penalti"], ["hakem", "Kosu_Hafif"], ["hakem", "h_hakem_var"], ["direktor", "h_direktor_yonlendirme"], ["yardimci", "Atak_Bekleme"]]
			for i in L.size():
				var n: Node3D = I.insan(L[i][0], [L[i][1]] if String(L[i][1]).begins_with("h_") else []); n.position = Vector3(i * 1.4 - 3.5, 0, 0); w.add_child(n); dizi.append([n, L[i][1]])
			kam.position = Vector3(0, 1.2, 4.6); kam.look_at(Vector3(0, 0.95, 0))
		"futbolcu", "futbolcu2", "futbolcu3", "futbolcu4", "futbolcu5":
			var H: Array = {"futbolcu": ["h_makas", "h_ayakta_mudahale", "h_gogus_kontrol", "h_kaleci_yumruk", "h_kaleci_alcak_sag", "h_kaleci_degaj"],
				"futbolcu2": ["h_roulette", "h_topuk_cekme", "h_kaleci_kapanma", "Kaleci_Elle_Atis", "Itiraz", "Ayaga_Kalkma"],
				"futbolcu3": ["h_sevinc_diz", "h_sevinc_ziplama", "h_sevinc_ucak", "h_dusus_one", "Yorgun", "Top_Karsilama"],
				"futbolcu4": ["h_vole", "h_rovesata", "h_asirtma", "h_dalis_kafa", "h_kafa_uzaklastirma", "h_ayak_blok"],
				"futbolcu5": ["h_topuk_pas", "h_omuz", "h_fren_donus", "h_kaleci_penalti", "h_topallama", "h_tokalasma"]}[sahne]
			var ETK := {"h_vole": "Vole", "h_rovesata": "Röveşata", "h_asirtma": "Aşırtma", "h_dalis_kafa": "Dalarak kafa", "h_kafa_uzaklastirma": "Kafayla uzaklaştırma", "h_ayak_blok": "Ayakla blok",
				"h_topuk_pas": "Topuk pas", "h_omuz": "Omuz", "h_fren_donus": "Fren dönüş", "h_kaleci_penalti": "Kaleci penaltı", "h_topallama": "Topallama", "h_tokalasma": "Tokalaşma"}
			print("eklenen ", I.futbolcuya(H))
			for i in H.size():
				var n: Node3D = (load("res://assets/futbolcu/f%d.scn" % (i % 7)) as PackedScene).instantiate(); n.position = Vector3(i * 1.4 - 3.5, 0, 0); w.add_child(n); dizi.append([n, H[i]])
				if ETK.has(H[i]): var y := Label3D.new(); y.text = ETK[H[i]]; y.font_size = 40; y.pixel_size = 0.004; y.outline_size = 10; y.position = Vector3(i * 1.4 - 3.5, 2.25, 0); w.add_child(y)
			kam.position = Vector3(0, 1.2, 4.6); kam.look_at(Vector3(0, 0.95, 0))
		"podyum":
			var pd: Node3D = I.nesne("podyum"); w.add_child(pd)
			var k1: Node3D = I.nesne("kupa_lig"); w.add_child(k1); k1.position = Vector3(-5.5, 0, 1)
			var k2: Node3D = I.nesne("kupa_turnuva"); w.add_child(k2); k2.position = Vector3(-6.2, 0, 1)
			var mk: Node3D = I.nesne("manken"); w.add_child(mk); mk.position = Vector3(6, 0, 0)
			var ts: Node3D = I.nesne("taraftar_seti"); w.add_child(ts); ts.position = Vector3(0, 0, -5)
			var an: Node3D = I.nesne("antrenman_seti"); w.add_child(an); an.position = Vector3(0, 0, 4)
			kam.position = Vector3(5, 3.2, 10.5); kam.look_at(Vector3(0, 1.0, 0))
		"nesne":
			I.futbolcuya(["h_kulube_oturma"])
			var k: Node3D = I.nesne("kulube"); w.add_child(k); k.position = Vector3(-3, 0, 0)
			for i in 4:
				var n: Node3D = (load("res://assets/futbolcu/f%d.scn" % i) as PackedScene).instantiate(); n.position = Vector3(-3 + (i - 1.5) * 0.85, 0, 0); w.add_child(n); dizi.append([n, "h_kulube_oturma"])
			var tn: Node3D = I.nesne("tunel"); w.add_child(tn); tn.position = Vector3(4, 0, 0)
			var ka: Node3D = I.nesne("kale"); w.add_child(ka); ka.position = Vector3(0, 0, -9)
			var ko: Node3D = I.nesne("korner"); w.add_child(ko); ko.position = Vector3(7.5, 0, 1)
			var vm: Node3D = I.nesne("var_monitor"); w.add_child(vm); vm.position = Vector3(1, 0, 2)
			for x in [k, tn, ka, ko, vm]:
				var b := AABB(); var ilk := true
				for mi: MeshInstance3D in x.find_children("*", "MeshInstance3D", true, false):
					var a: AABB = mi.global_transform * mi.get_aabb(); b = a if ilk else b.merge(a); ilk = false
				print("OLCU ", x.name, " ", b)
			kam.position = Vector3(0, 4.5, 10.5); kam.look_at(Vector3(0, 0.8, -1))
	for d in dizi:
		var ap: AnimationPlayer = d[0].find_children("*", "AnimationPlayer", true, false)[0]
		print(d[1], " var=", ap.has_animation(d[1]))
		if ap.has_animation(d[1]): ap.get_animation(d[1]).loop_mode = Animation.LOOP_LINEAR; ap.play(d[1])
	var sureler: PackedStringArray = (A[2] if A.size() > 2 else "0.4,0.9,1.4").split(",")
	var gecen := 0.0
	for s in sureler:
		while gecen < float(s): await process_frame; gecen += 1.0 / 30.0
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_jpg(cik + "/%s_%s.jpg" % [sahne, s], 0.88); print("KARE ", s)
	quit()
