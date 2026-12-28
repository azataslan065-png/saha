# Yalnız test (--insan-test): ekrandaki çubuk ve düğmelerle oynar; yön doğruluğu, tepki süresi, pas/şut/müdahale sonuçları ve denetçi (denet.gd)
extends Node
var ana; var D; var S := {}
func _k(n: int): for i in n: await get_tree().physics_frame
func say(k: String, v := 1.0): S[k] = float(S.get(k, 0.0)) + v
func _bos(): ana.hud._joy_id = 9; ana.hud.joy = Vector2.ZERO; ana.hud.kos_basili = false; ana.hud.sut_basili = false
func _mac():
	ana.set_meta("hizli_mac", true); ana._mac_baslat("rastgele"); await _k(30)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat(); ana._mac_gir("rastgele", "", {})
	if ana.toren != null and ana.toren.aktif: ana.toren.bitir()
	await _k(60)
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; await _k(120); ana.sure_ayarla(20.0); await _mac()
	print("INSAN durum acik=%s durakli=%s durum=%s kontrol=%s demo=%s oto=%s ant=%s" % [ana.oyun_acik, get_tree().paused, ana.durum, ana.kontrol != null, ana.demo, ana.has_meta("oto"), ana.ant_tur])
	_bos()
	# 1) ekran yönü ve hızlanma
	for kam in ["yayin", "yakin", "arkadan", "kus"]:
		ana.ayarlar.yaz("kamera", kam); ana._kam_otur = true; var enb := 0.0; var t90 := []
		for i in 8:
			ana.durum = "test"; ana.durum = "oyun"; ana.VAR = {}; var o = ana.kontrol
			for q in ana.oyuncular: if q != o: q.position = q.taban + Vector3(0, 0, 0); q.hiz = Vector3.ZERO
			o.position = Vector3(0, 0, 0); o.hiz = Vector3.ZERO; ana.top.sahip = null; ana.top.position = Vector3(0, 0.11, 30); ana.top.hiz = Vector3.ZERO; ana._iptal_t = ana._zaman() + 3.0
			ana._kam_otur = true; await _k(2); ana.kontrol = o; var a := i * PI / 4.0; ana.hud.joy = Vector2(cos(a), sin(a)); var p0: Vector3 = o.position; var c = ana.kamera; var e0: Vector2 = c.unproject_position(p0); var n := 0; var hz := -1
			for f in 36: await _k(1); ana.kontrol = o; n += 1; if hz < 0 and o.hiz.length() > 4.6: hz = n
			var y3: Vector3 = o.hiz.normalized() * 0.5; var cr: Vector3 = c.global_basis.x; var cf: Vector3 = -c.global_basis.z; cf.y = 0.0; cf = cf.normalized(); var e := Vector2(y3.dot(cr), -y3.dot(cf))
			var fark := absf(rad_to_deg(wrapf(e.angle() - ana.hud.joy.angle(), -PI, PI))); enb = maxf(enb, fark) ; t90.append(hz); _bos(); await _k(6)
		print("INSAN yon kamera=%s 8 yönde en büyük sapma=%.0f° 4,6 m/sn'ye varış (kare)=%s" % [kam, enb, t90])
	ana.ayarlar.yaz("kamera", OS.get_environment("KAM") if OS.has_environment("KAM") else "arkadan")
	# 2) pas yönü: 8 yön × 12
	var hatalar := []; var ok := 0; var top := 0; var yok := 0
	for i in 96:
		ana.durum = "oyun"; ana.VAR = {};
		for q in ana.oyuncular: q.position = ana.oyn.blok(q, 1) if q.mevki != "K" else q.taban; q.hiz = Vector3.ZERO; q.vurus_bekle = 0.0; q.kilit = 0.0
		var o = ana.ev[[6, 7, 8, 5][i % 4]]; ana.kontrol = o; ana.top.sahip = o; ana.top.position = o.position + Vector3(ana.hy(1) * 0.5, 0.11, 0); ana.top.hiz = Vector3.ZERO; ana.top.son_dokunan = o; ana.oyn.pa = {}; o.rotation.y = atan2(ana.hy(1), 0.0)
		var a := (i % 8) * PI / 4.0; ana.hud.joy = Vector2(cos(a), sin(a)); await _k(4); ana.kontrol = o; ana.top.sahip = o; var p0: int = ana._ist.pas; ana.hud.pas_bas = true; await _k(3)
		if ana._ist.pas == p0: yok += 1; _bos(); continue
		var w: Vector2 = ana._cubuk(ana.hud.joy); var v: Vector3 = ana.top.hiz; hatalar.append(absf(rad_to_deg(wrapf(atan2(v.z, v.x) - atan2(w.y, w.x), -PI, PI)))); _bos(); top += 1
		for f in 200: await _k(1); if ana.top.sahip != null and ana.top.sahip != o or ana.durum != "oyun": break
		if ana.top.sahip != null and ana.top.sahip.takim == 1 and ana.top.sahip != o: ok += 1
	hatalar.sort(); print("INSAN pas verildi=%d çıkmadı=%d arkadaşa=%d%% yön sapması orta=%.0f° %%90=%.0f°" % [top, yok, 100 * ok / maxi(1, top), hatalar[hatalar.size() / 2], hatalar[int(hatalar.size() * 0.9)]])
	# 3) şut: 12/18/25 m, güç 0,3 / 0,6 / 1
	for u in [12.0, 18.0, 25.0]:
		for g in [0.3, 0.6, 1.0]:
			var kale := 0; var gol := 0; var dis := 0
			for i in 16:
				ana.durum = "oyun"; ana.TEK = {}; ana.VAR = {}; var o = ana.ev[9]
				for q in ana.dep: if q.mevki != "K": q.position = Vector3(-ana.hy(1) * 20.0, 0, q.taban.z); q.hiz = Vector3.ZERO
				var kl = ana.dep.filter(func(q): return q.mevki == "K")[0]; kl.position = Vector3(ana.hy(1) * 51.0, 0, 0); kl.hiz = Vector3.ZERO; kl.dalis = 0.0; kl.kilit = 0.0
				o.position = Vector3(ana.hy(1) * (52.5 - u), 0, randf_range(-6, 6)); o.rotation.y = atan2(ana.hy(1), 0.0); o.hiz = Vector3(ana.hy(1) * 4.0, 0, 0); o.vurus_bekle = 0.0; o.kilit = 0.0; ana.kontrol = o; ana.top.golde = false; ana.top.disarida = false; ana.top.sahip = o; ana.top.position = o.position + Vector3(ana.hy(1) * 0.6, 0.11, 0); ana.top.hiz = o.hiz; ana.top.son_dokunan = o
				var h: Vector3 = Vector3(ana.hy(1) * 52.5, 0, [-2.6, 2.6][i % 2]) - o.position; h = h.normalized(); var f: float = ana._kam_ileri(); ana.hud.joy = Vector2(h.z * f, -h.x * f) if ana.ayarlar.al("kamera") == "arkadan" else Vector2(h.x, h.z)
				var s0: Array = ana.skor.duplicate(); await _k(2); ana.kontrol = o; ana.top.sahip = o; ana.hud.sut_birakti = g; await _k(2); _bos(); var son := ""
				var zc := Vector3.ZERO; var vv := 0.0
				for k in 110:
					await _k(1)
					if absf(ana.top.position.x) < 52.4: zc = ana.top.position; vv = maxf(vv, ana.top.hiz.length())
					if ana.skor != s0: son = "gol"; break
					if ana.durum != "oyun": son = "dis"; break
				if son == "gol": gol += 1; if u > 20.0: S["g25"] = S.get("g25", []) + ["z%.1f y%.1f kz%.1f dal%.1f v%.0f" % [zc.z, zc.y, kl.position.z, kl.dalis, vv]]
				elif son == "dis": dis += 1
				ana.skor = [0, 0]; if ana.stadyum: ana.stadyum.gol(false)
			print("INSAN şut %.0f m güç %.1f: gol %d kurtarış/blok %d dışarı %d (16)" % [u, g, gol, 16 - gol - dis, dis])
	print("INSAN 25m goller ", S.get("g25", [])); S.erase("g25")
	if OS.has_environment("SUTT"): get_tree().quit(); return
	# 4) çubukla 6 dakikalık maç
	var K := {}; var kd := 0; var sonk = null; var istem := 0; D = load("res://scripts/denet.gd").new(); D.m = ana; D.bitis = 1e9; ana.skor = [0, 0]; await _mac(); ana.sure_ayarla(20.0); ana._dnt = D
	var t0: float = D.sn; var pt := 0.0; var fr := 0; var sr: float = float(OS.get_environment("SR")) if OS.has_environment("SR") else 360.0
	while D.sn - t0 < sr:
		await _k(1); fr += 1; var o = ana.kontrol; if o == null: continue
		if ana.durum in ["devre"]: ana._ikinci_yari(); continue
		if get_tree().paused: ana._devam()
		if ana.durum == "bitti": break
		var bn: bool = ana.top.sahip == o; var ds: float = ana.oyn.d2(o.position, ana.top.position)
		if o != sonk:
			if sonk != null and ana.durum == "oyun" and ana.oyn.d2(sonk.position, ana.top.position) < 3.0 and not bn and ana.top.sahip == null and ana.oyn.pa.is_empty(): say("istemsiz_degisim")
			sonk = o; say("degisim")
		var w := Vector3.ZERO; var kos := false; ana.hud.sut_basili = false
		if ana._duran_bekliyor():
			if o == ana.duran_oyuncu and ana.durum_sure <= 0.0 and fr % 40 == 0: ana.hud.pas_bas = true
			w = Vector3(ana.hy(1), 0, 0)
		elif bn:
			var er := 99.0; var er_o = null
			for r in ana.dep: if not r.dis: var dd: float = ana.oyn.d2(r.position, o.position); if dd < er: er = dd; er_o = r
			var kx: float = 52.5 - o.position.x * ana.hy(1); w = Vector3(ana.hy(1) * maxf(4.0, kx), 0, -o.position.z * (1.0 if kx < 30.0 else 0.2)).normalized(); kos = er > 4.0
			if kx < 20.0 and absf(o.position.z) < 14.0 and D.sn - pt > 0.5: w = Vector3(ana.hy(1) * kx, 0, (2.5 if o.position.z < 0 else -2.5) - o.position.z).normalized(); ana.hud.sut_birakti = randf_range(0.4, 0.8); pt = D.sn; say("b_sut")
			elif er < 3.0 and D.sn - pt > 0.7: ana.hud.pas_bas = true; pt = D.sn; say("b_pas")
		else:
			var h: Vector3 = ana.top.position + ana.top.hiz * minf(0.6, ds / 9.0) - o.position; h.y = 0; w = h.normalized() if h.length() > 0.3 else Vector3.ZERO; kos = ds > 4.0
			if ana.oyn.pa.has("p") and ana.oyn.pa.p == o: w = Vector3.ZERO
			if ana.top.sahip != null and ana.top.sahip.takim == -1 and ds < 2.2 and D.sn - pt > 1.2: ana.hud.mud_bas = true; pt = D.sn; say("b_mud")
		var f2: float = ana._kam_ileri(); ana.hud.joy = Vector2(w.z * f2, -w.x * f2) if ana.ayarlar.al("kamera") == "arkadan" else Vector2(w.x, w.z); ana.hud.kos_basili = kos
	_bos(); print("INSAN maç sn=%.0f skor=%s ev=%s dep=%s bot=%s" % [D.sn - t0, ana.skor, ana.istat[1], ana.istat[-1], S]); D.bitis = 0.0; await _k(3); get_tree().quit()
