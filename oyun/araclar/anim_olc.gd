# Döngülü hareket animasyonlarını ölçer → varliklar/anim/olcum.json
#   godot --headless --path . -s araclar/anim_olc.gd
# Her döngü için: süre, doğal hız (yere basan ayağın geriye kayış hızı, m/s), adım boyu (hız·süre),
# sol ayağın yere bastığı an (faz işareti, 0–1), kalça yüksekliği. Klip önce "yerinde" yapılır (kök/kalça yatay izi sıfır).
extends SceneTree

const KAYNAK := "res://varliklar/mixamo/ch38_nonpbr.fbx"
const ANIM := "res://varliklar/anim/futbolcu_anim.res"
const DONGULER := ["bekle", "yuru", "jog", "kos", "depar"]
const SOL := "mixamorig5_LeftFoot"
const SAG := "mixamorig5_RightFoot"
const UC := {"mixamorig5_LeftFoot": "mixamorig5_LeftToeBase", "mixamorig5_RightFoot": "mixamorig5_RightToeBase"}

func _initialize():
	create_timer(120).timeout.connect(func(): quit(1))
	var n: Node3D = load(KAYNAK).instantiate()
	root.add_child(n)
	await process_frame
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	for x in n.find_children("*", "AnimationPlayer", true, false): x.free()
	var ap := AnimationPlayer.new(); n.add_child(ap); ap.root_node = ap.get_path_to(n)
	ap.add_animation_library("", load(ANIM))
	var sonuc := {}
	var zemin_a := 0.0; var zemin_p := 0.0
	for ad in DONGULER:
		var a: Animation = ap.get_animation(ad)
		Yerinde.yap(a, sk, ["mixamorig5_Hips"])
		ap.play(ad); ap.speed_scale = 0.0
		var T := a.length
		var N := int(T * 240)
		var ayak := {SOL: [], SAG: []}
		var parmak := {SOL: [], SAG: []}
		var kalca := 0.0
		for i in N + 1:
			var t := T * i / N
			ap.seek(t, true)
			sk.force_update_all_bone_transforms()
			for b in [SOL, SAG]:
				ayak[b].append(sk.get_bone_global_pose(sk.find_bone(b)).origin)
				parmak[b].append(sk.get_bone_global_pose(sk.find_bone(UC[b])).origin)
			kalca += sk.get_bone_global_pose(sk.find_bone("mixamorig5_Hips")).origin.y
		kalca /= N + 1
		var bilek := minf(ayak[SOL].map(func(p): return p.y).min(), ayak[SAG].map(func(p): return p.y).min())
		var uc := minf(parmak[SOL].map(func(p): return p.y).min(), parmak[SAG].map(func(p): return p.y).min())
		var r := {"sure": T, "kalca": kalca, "bilek_min": bilek, "parmak_min": uc}
		if ad != "bekle":
			var hizlar: Array[float] = []
			var temas_bas := -1.0
			# Doğal hız: gövde v hızıyla ilerlerken (dünya = iskelet + v·t) yere basan noktanın (topuk bandında bilek,
			# değilse parmak ucu) temas boyunca kaymasını EN AZ yapan v. Kayma testinin ölçtüğü büyüklüğün kendisi.
			var en_iyi := 0.0; var en_az := 1e9
			for k in 1200:
				var v := 0.01 * k
				var top := 0.0; var adet := 0
				for b in [SOL, SAG]:
					# temas bandı klibin kendi en alt seviyelerine göre (aktarılan kliplerde ayak açısı farklı)
					var ymin_a: float = ayak[b].map(func(p): return p.y).min()
					var ymin_p: float = parmak[b].map(func(p): return p.y).min()
					var bas_a = null; var bas_p = null; var azami := 0.0
					for i in N * 2:
						var j := i % N
						var ya: float = ayak[b][j].y - ymin_a
						var yp: float = parmak[b][j].y - ymin_p
						var za: float = ayak[b][j].z + v * (T * i / N)
						var zp: float = parmak[b][j].z + v * (T * i / N)
						if ya < 0.025:
							if bas_a == null: bas_a = za
							azami = maxf(azami, absf(za - bas_a))
						elif yp < 0.025:
							if bas_p == null: bas_p = zp
							azami = maxf(azami, absf(zp - bas_p))
						elif bas_a != null or bas_p != null:
							if i >= N: top += azami; adet += 1
							bas_a = null; bas_p = null; azami = 0.0
				var ort := top / maxf(adet, 1)
				if ort < en_az: en_az = ort; en_iyi = v
			# Kalan kayma büyükse (ayak ucuyla basan hızlı koşu: temas bandı belirsiz) yedek yöntem: dinlenme
			# yüksekliğine en yakın noktanın (bilek ya da parmak) temas karelerindeki anlık geri hızlarının ortancası.
			if en_az > 0.05:
				var anlik: Array[float] = []
				for b in [SOL, SAG]:
					for i in N:
						var oa: float = ayak[b][i].y - zemin_a; var op: float = parmak[b][i].y - zemin_p
						if minf(oa, op) < 0.015:
							var dizi: Array = ayak[b] if oa < op else parmak[b]
							anlik.append(-(dizi[i + 1].z - dizi[i].z) / (T / N))
				anlik.sort()
				if anlik.size() > 0: en_iyi = anlik[anlik.size() / 2]
				r["yontem"] = "anlik_ortanca"
			hizlar.append(en_iyi)
			r["kayma_kalan_cm"] = en_az * 100.0
			for b in [SOL]:
				var ymin_a := zemin_a; var ymin_p := zemin_p
				var onceki := true
				for i in N:
					var yerde: bool = ayak[b][i].y - ymin_a < 0.025 or parmak[b][i].y - ymin_p < 0.025
					if yerde and not onceki and temas_bas < 0.0: temas_bas = float(i) / N
					onceki = yerde
			hizlar.sort()
			var v: float = hizlar[hizlar.size() / 2]   # ortanca: temasa giriş/çıkış anlarındaki sapmalar elenir
			# klipteki döngü sayısı: sol bileğin ileri-geri salınımındaki en öne çıkış (yerel azami z) sayısı
			var dongu := 0
			var adim := maxi(N / 48, 1)
			for i in range(0, N, adim):
				var z0: float = ayak[SOL][(i - adim + N) % N].z; var z1: float = ayak[SOL][i].z; var z2: float = ayak[SOL][(i + adim) % N].z
				if z1 > z0 and z1 >= z2 and z1 > 0.05: dongu += 1
			r["dongu_sayisi"] = maxi(dongu, 1)
			r["dogal_hiz"] = v
			r["adim_boyu"] = v * T / maxi(dongu, 1)   # BİR döngüde (iki adım) kat edilen yol
			r["sol_temas"] = maxf(temas_bas, 0.0)
		if ad == "bekle": zemin_a = bilek; zemin_p = uc
		sonuc[ad] = r
		print(ad, " ", r)
	var f := FileAccess.open("res://varliklar/anim/olcum.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(sonuc, "  "))
	f.close()
	quit()
