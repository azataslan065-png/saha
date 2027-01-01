# Yalnız test (--hareket-test): Model Üretme'nin yeni modelleri ve hareketleri maçta doğru anda oynuyor mu? (30 Ara, AZAT: "bu işe bunları yapacağız")
# Hakem/yan hakem yeni modelde mi, kart-penaltı-bayrak-VAR hareketleri, çalımlar, ayakta müdahale, düşüp kalkma, itiraz, kaleci hareketleri,
# göğüsle kontrol, kulübe (oturma, gol sevinci), yeni kale/korner/tünel/kulübe, eski kutular statta yok, bütün hareketler aktarılmış mı.
extends Node
const I = preload("res://scripts/insan.gd")
var ana; var hata := 0; var say := 0
func _k(i: int): for q in i: await get_tree().physics_frame
func b(ad: String, iyi: bool, ek = ""):
	say += 1; if not iyi: hata += 1; print("HRKT HATA ", ad, " ", ek)
func an(o) -> String: return String(o.ap.current_animation) if o.ap else ""
func temiz():
	ana._panel_kapat(); ana.TEK = {}; ana.VAR = {}; ana.PEN = {}; ana.durum = "oyun"; ana.sure = 60.0; ana.duran_oyuncu = null; ana.toplayici.sifirla()
	ana.top.sahip = null; ana.top.disarida = false; ana.top.golde = false; ana.top.hiz = Vector3.ZERO; ana.top.position = Vector3(0, 0.11, 0)
	for o in ana.oyuncular: o.kilit = 0.0; o.dalis = 0.0; o.remove_meta("beceri"); o.remove_meta("bcd"); o.remove_meta("mud_cd"); o.remove_meta("elde_t")
	await _k(4)
func _ready():
	while ana.menu == null or ana.veri.takimlar.is_empty(): await _k(5)
	ana._mac_baslat("rastgele"); await _k(15)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat()
	ana._mac_gir("rastgele", "", {}); await _k(10)
	if ana.toren != null and ana.toren.aktif: ana.toren.bitis = Callable(); ana.toren.bitir()
	await _k(40)
	# 1) bütün hareketler aktarılmış
	var lib: AnimationLibrary = I.futbolcu().kutup
	for h in I.FUTBOLCU: b("futbolcuda " + h, lib.has_animation(h))
	# 2) yeni yapılar sahnede, eski kutular yok
	var st = ana.stadyum; var adlar := []
	for i in (st.ag.mesh as ArrayMesh).get_surface_count(): adlar.append((st.ag.mesh as ArrayMesh).surface_get_name(i))
	b("stat eski kulübe camı yok", not adlar.has("cam"), adlar)
	var ust := {}
	for n in ana.find_children("*", "Node3D", true, false): for k in ["kulube_", "tunel", "kale_", "korner_"]: if String(n.name).begins_with(k): ust[k] = ust.get(k, 0) + 1
	b("iki kulübe", int(ust.get("kulube_", 0)) >= 2, ust); b("tünel", int(ust.get("tunel", 0)) >= 1, ust); b("iki kale", int(ust.get("kale_", 0)) >= 2, ust); b("dört korner", int(ust.get("korner_", 0)) >= 4, ust)
	# 3) hakemler yeni modelde, hareketleri
	b("hakem yeni model", ana.hakem.tip >= ana.hakem.INSAN and ana.hakem.ap.has_animation("h_hakem_kart"), ana.hakem.tip)
	for y in ana.yan_hakemler: b("yan hakem yeni model", y.tip >= y.INSAN and y.ap.has_animation("h_yardimci_bayrak"))
	await temiz(); ana.hakem.kart_goster(Color("#f0c14b")); await _k(3); b("hakem kart hareketi", an(ana.hakem) == "h_hakem_kart", an(ana.hakem))
	var p0: Vector3 = ana.hakem.position; var gor := false
	for q in 60: await _k(1); ana._hakemler_adim(1.0 / 60.0); if ana.hakem._kart and ana.hakem._kart.visible: gor = true
	b("kart elde görünür", gor); b("kart gösterirken hakem durur", ana.hakem.position.distance_to(p0) < 0.3, ana.hakem.position.distance_to(p0))
	await _k(60); await temiz(); ana._hakem_gosterir(Vector3(40, 0, 0)); await _k(3); b("hakem penaltı hareketi", an(ana.hakem) == "h_hakem_penalti", an(ana.hakem))
	await _k(100); ana._bayrak_kaldir(-10.0); await _k(3); b("yan hakem bayrak hareketi", an(ana.yan_hakemler[0]) == "h_yardimci_bayrak", an(ana.yan_hakemler[0]))
	b("hakem VAR kulaklık", ana.hakem.hakem_hareket("h_hakem_kulaklik", 1.0))
	await _k(100)
	# 4) çalımlar: yön yok = dönerek, geri = topuk, yan = makas
	var c = ana.ev[9]
	for d in [[Vector3.ZERO, "h_roulette"], [-1.0, "h_topuk_cekme"], [0.0, "h_makas"]]:
		await temiz(); c.position = Vector3(10, 0, 0); c.rotation.y = PI / 2; ana.top.sahip = c; await _k(2)
		var yon: Vector3 = d[0] if d[0] is Vector3 else (c.ileri() * -1.0 if d[0] < 0.0 else Vector3(-c.ileri().z, 0, c.ileri().x))
		ana._beceri(c, yon); await _k(2); b("çalım " + d[1], an(c) == d[1], an(c))
		await _k(50)
	# 5) ayakta müdahale
	await temiz(); var r = ana.dep[6]; r.position = Vector3(5, 0, 5); ana.top.sahip = r; ana.top.position = r.position + Vector3(0.5, 0.11, 0); var m = ana.ev[6]; m.position = Vector3(6.2, 0, 5.4); r.rotation.y = atan2(1.2, 0.4)   # önden girer (arkadan faul olmasın)
	ana._mudahale(m); await _k(2); b("ayakta müdahale hareketi", an(m) == "h_ayakta_mudahale", an(m))
	# 6) faulde düşüp kalkma, sarı kartta itiraz
	await temiz(); var mg = ana.dep[8]; mg.position = Vector3(-5, 0, -5); ana._dusur(mg, false); await _k(2)
	b("faulde düşer", an(mg) in ["Faul_Dusme", "h_dusus_one"], an(mg)); var kalkti := false
	for q in 150: await _k(1); if an(mg) == "Ayaga_Kalkma" or (q > 40 and an(mg).begins_with("Kosu")): kalkti = true   # top yakınsa kalkar kalkmaz koşuya geçer
	b("sonra ayağa kalkar", kalkti, an(mg))
	await temiz(); var sg = ana.dep[3]; ana._kart_ses("sari", sg); await _k(30); b("sarı kartta itiraz", an(sg) == "Itiraz", an(sg))
	# 7) kaleci: yerden yakın şutta yana çöker, bire birde kapanır, elle atar, degaj yapar
	await temiz(); var k = ana.dep[0]; k.dal(Vector3(0, 0, 3), true); await _k(2); b("kaleci yere yatış", an(k).begins_with("h_kaleci_alcak"), an(k))
	await temiz(); k.dal(Vector3(0, 0, 5), false); await _k(2); b("kaleci uzun plonjon", an(k).begins_with("Kaleci_Plonjon"), an(k))
	await temiz(); var kx: float = -ana.hy(k.takim) * ana.SAHA_X; k.position = Vector3(kx + ana.hy(k.takim) * 5.0, 0, 0); var hu = ana.ev[9]; hu.position = k.position + Vector3(ana.hy(k.takim) * 3.0, 0, 0.5); ana.top.sahip = hu
	ana.top.position = hu.position + Vector3(0, 0.11, 0); k.remove_meta("kapanma_t"); await _k(2); ana._kaleci(k, 1.0 / 60.0); await _k(2); b("kaleci bire birde kapanır", an(k) == "h_kaleci_kapanma", an(k))
	await temiz(); k.position = Vector3(kx + ana.hy(k.takim) * 6.0, 0, 0); ana.top.sahip = k; k.set_meta("elde_t", 0.0)
	var ar = ana.dep[2]; ar.position = k.position + Vector3(ana.hy(k.takim) * 14.0, 0, 3.0); for rq in ana.ev: if rq.position.distance_to(ar.position) < 8.0: rq.position.z += 20.0
	var dd: Vector3 = ar.position - k.position; dd.y = 0; ana._pas_zorla = ar; ana._pas(k, dd.normalized()); ana._pas_zorla = null; await _k(2)
	b("kaleci elle atar", an(k) == "Kaleci_Elle_Atis", an(k))
	await temiz(); ana.top.sahip = k; ana._kaleci_uzak(k, 18.0, 60.0, 38.0, Vector3.ZERO, 1.0, true); await _k(2); b("kaleci degaj", an(k) == "h_kaleci_degaj", an(k))
	# 8) havadan gelen topu göğüsle yumuşatır
	await temiz(); var g = ana.ev[7]; g.position = Vector3(0, 0, 10); ana.top.position = g.position + Vector3(0.6, 1.2, 0); ana.top.hiz = Vector3(-14, 0, 0); ana.top.sahip = null
	ana.oyn.ilk_dokunus(g); await _k(2); b("göğüsle kontrol", an(g) == "h_gogus_kontrol", an(g))
	# 9) kulübe: yedekler oturur, direktör yönlendirir, golde kalkarlar
	var otur := 0; var dir := 0
	for o in st._oturan:
		var apo: AnimationPlayer = o.find_child("AnimationPlayer", true, false)
		if apo == null: continue
		var a := String(apo.current_animation)
		if a == "h_kulube_oturma": otur += 1
		if a == "h_direktor_yonlendirme": dir += 1
	b("kulübede oturanlar", otur >= 4, otur); b("iki direktör yönlendirir", dir == 2, dir)
	# 30 Ara (AZAT buldu): oturanların ayakları kulübenin yükseltilmiş zeminine gömülüyordu. Ayaklar zemin (0,13 m) üstünde, kalça koltukta (0,53 m) olmalı.
	for o in st._oturan:
		var ap2: AnimationPlayer = o.find_child("AnimationPlayer", true, false); if ap2 == null or String(ap2.current_animation) != "h_kulube_oturma": continue
		var sk2: Skeleton3D = o.find_children("*", "Skeleton3D", true, false)[0]; var en_alt := 9.0
		for t in 8:
			ap2.seek(t * 0.5, true); sk2.force_update_all_bone_transforms()
			for kb in ["LeftToeBase", "RightToeBase", "LeftFoot", "RightFoot"]: en_alt = minf(en_alt, (sk2.global_transform * sk2.get_bone_global_pose(sk2.find_bone(kb))).origin.y)
		var kal: float = (sk2.global_transform * sk2.get_bone_global_pose(sk2.find_bone("Hips"))).origin.y
		b("kulübede ayak zemine gömülmez", en_alt > st.KULUBE_ZEMIN - 0.015, "ayak=%.3f zemin=%.3f" % [en_alt, st.KULUBE_ZEMIN]); b("kulübede kalça koltukta", kal > 0.57 and kal < 0.78, "kalca=%.3f" % kal)
	st.kulube_gol(1); await _k(3); var sev := 0
	for o in st._oturan: if o.find_child("AnimationPlayer", true, false) and String((o.find_child("AnimationPlayer", true, false) as AnimationPlayer).current_animation) == "h_kulube_sevinc": sev += 1
	b("golde kulübe sevinci", sev >= 3, sev)
	# 10) yorgun duruş
	var yo = ana.ev[5]; var kd: float = yo.kond; yo.kond = 30.0; b("yorgun duruş", yo.bekle_ad() == "Yorgun", yo.bekle_ad()); yo.kond = kd
	# 11) VAR (30 Ara, AZAT: "VAR ekranı, hakem izlerken pozisyonu canlı olarak gösterecek"): monitörün ekranında tekrar canlı oynar
	await temiz(); await _k(30); ana._var_baslat("penalti", func(): pass, func(): pass, {"karar": "onay", "neden": ""}, {"p": ana.dep[4], "takim": 1})
	var izle := false; var canli := false; var omuz := false; var tekrar := false; var dokusu := false; var degisti := false; var ilk_kare := Vector3.INF
	for q in 60 * 30:
		await _k(1)
		if ana.VAR.is_empty(): break
		if ana.VAR.get("faz", "") == "izle":
			izle = true
			if ana._mon_vp and ana._mon_vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS: canli = true
			if ana._mon_mat and ana._mon_mat.get_shader_parameter("t") is ViewportTexture and ana._mon_mat.get_shader_parameter("acik"): dokusu = true
			if ana.kamera.global_position.distance_to(ana._monitor.global_position) < 3.5: omuz = true
			if ana.hud.var_ekran: tekrar = true
			if ana._mon_kam:
				if ilk_kare == Vector3.INF: ilk_kare = ana._mon_kam.global_position
				elif ana._mon_kam.global_position.distance_to(ilk_kare) > 0.5: degisti = true
	b("VAR izleme fazına geldi", izle); b("monitör izlerken canlı çizilir", canli); b("monitör ekranında tekrar görüntüsü", dokusu)
	b("hakemin omzunun üstünden monitör gösterilir", omuz); b("tam ekran tekrar da gösterilir", tekrar); b("monitördeki görüntü pozisyonu izler (kamera kayar)", degisti)
	b("VAR bitince monitör çizimi kapanır", ana._mon_vp == null or ana._mon_vp.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	b("monitörün ekran parçası bulundu", ana._mon_ekran != null)
	# top toplayıcılar: yeni modelde, topu göğsünde tutar, iki elle atar; yalnız topu tutan oynar
	await temiz(); var tl: Array = ana.toplayici._L; var yeni := 0
	for x in tl: if x.n is Node3D and not (x.n is MeshInstance3D) and x.ap and x.ap.has_animation("h_toplayici_atma"): yeni += 1
	b("top toplayıcılar yeni modelde", yeni == tl.size() and yeni >= 17, "%d/%d" % [yeni, tl.size()])
	var oyn := 0
	for x in tl: if x.ap and x.ap.is_playing(): oyn += 1
	b("boştaki toplayıcılar hareketsiz bekler", oyn == 0, oyn)
	ana.durum = "duran"; ana.toplayici.basla(Vector3(20, 0, 34), "tac", Vector3(21, 0.3, 35.5), Vector3(1, 0, 3), -1); await _k(5)
	var ab: Dictionary = tl[ana.toplayici.aktif.b]
	b("toplayıcı topu göğsünde tutar", ab.poz == 1 and String(ab.ap.assigned_animation) == "h_toplayici_atma", [ab.poz, ab.ap.assigned_animation])
	var tp: Vector3 = ana.toplayici._top.position; var yat := Vector2(tp.x - ab.n.position.x, tp.z - ab.n.position.z).length()
	b("top toplayıcının ellerinde", tp.y > 0.85 and tp.y < 1.35 and yat < 0.6, [tp.y, yat])
	ana.toplayici.at(0.7, 0.11); for q in 4: await _k(1); ana.toplayici.adim(1.0 / 60.0, null, false)
	b("toplayıcı topu atar", ab.poz == 2 and ab.ap.is_playing() and String(ab.ap.current_animation) == "h_toplayici_atma", [ab.poz, ab.ap.current_animation])
	oyn = 0
	for x in tl: if x.ap and x.ap.is_playing(): oyn += 1
	b("atarken yalnız o toplayıcı oynar", oyn == 1, oyn)
	ana.toplayici.sifirla()
	# sakatlık: oyuncu topallar, sağlık ekibi sedyeyle çizgi boyunca oyuncunun hizasına gelir, oyuncu iyileşince/değişince döner
	await temiz(); var sy = ana.saglik; b("sağlık ekibi sahnede", sy != null and sy.on != null and sy.sedye != null and sy.faz == "bekle", sy.faz if sy else "yok")
	var sk = null
	for o in ana.ev: if o.mevki != "K" and not o.dis and absf(o.position.x - sy.YER.x) > 12.0: sk = o; break
	ana._sakatlik_ver(sk); await _k(2); b("sakatlıkta sağlık ekibi çağrılır", sy.faz == "git", sy.faz)
	var yuk := []; var topal := false; var x0: float = sy.orta()
	for q in 150:
		await _k(1); if sk.simdiki == "h_topallama": topal = true
		if q % 30 == 15: yuk.append(sy.sedye.position.y)
	b("sedye taşınırken elde (yerden yüksek)", yuk.min() > 0.35 and yuk.max() < 1.1, yuk)
	b("taşıyıcılar sedye taşıma hareketinde", String(sy._ap[0].current_animation) == "h_sedye_tasima" and String(sy._ap[1].current_animation) == "h_sedye_tasima", [sy._ap[0].current_animation, sy._ap[1].current_animation])
	b("sedye oyuncuya doğru gidiyor", absf(sy.orta() - sy.hedef_x) < absf(x0 - sy.hedef_x) - 3.0, [x0, sy.orta(), sy.hedef_x])
	b("sağlık ekibi sahaya girmez", absf(sy.on.position.z) > ana.SAHA_Z + 0.5 and absf(sy.arka.position.z) > ana.SAHA_Z + 0.5, sy.on.position.z)
	sk.hiz = Vector3(1.5, 0, 0); for q in 40: await _k(1); if sk.simdiki == "h_topallama": topal = true
	b("sakat oyuncu topallar", topal, sk.simdiki)
	sk.sakat = false; ana._hiz_katlari(); ana.deg_kuyruk = []; await _k(3); b("oyuncu iyileşince ekip yerine döner", sy.faz == "don", sy.faz)
	sy.sifirla()
	# berabere maç sonu: oyuncular eşleşip tokalaşır
	await temiz(); ana.ev[5].position = Vector3(3, 0, 4); ana.dep[5].position = Vector3(6, 0, 5); var tr = ana._toren(); tr.basla("son", func(): pass, 0)
	var tok := 0; var tok_es := false
	for q in 420:
		await _k(1)
		for o in ana.ev + ana.dep: if an(o) == "h_tokalasma": tok += 1
		if an(ana.ev[5]) == "h_tokalasma" and an(ana.dep[5]) == "h_tokalasma" and ana.ev[5].position.distance_to(ana.dep[5].position) < 1.3: tok_es = true
	b("berabere biten maçta tokalaşma", tok > 0, tok); b("eşleşen iki oyuncu yüz yüze tokalaşır", tok_es)
	if tr.aktif: tr.bitis = Callable(); tr.bitir()
	# saha çevresi: kameramanlar, foto muhabirleri, güvenlik, su setleri, dördüncü hakem ve değişiklik tabelası
	await temiz(); var cv := {}
	for n in ana.stadyum.get_children(): for kc in ["kameraman_", "fotografci_", "guvenlik_", "dorduncu_hakem"]: if String(n.name).begins_with(kc): cv[kc] = cv.get(kc, []) + [n]
	b("iki kameraman", cv.get("kameraman_", []).size() == 2, cv.keys()); b("dört foto muhabiri", cv.get("fotografci_", []).size() == 4); b("dört güvenlik", cv.get("guvenlik_", []).size() == 4)
	var kam_oyn := true
	for km in cv.get("kameraman_", []): var kap: AnimationPlayer = km.find_child("AnimationPlayer", true, false); if not (kap.is_playing() and String(kap.current_animation) == "h_kameraman"): kam_oyn = false
	b("kameramanlar çekim hareketinde", kam_oyn)
	var icerde := []
	for kc in cv.keys(): for n in cv[kc]: if absf(n.position.x) < ana.SAHA_X + 0.8 and absf(n.position.z) < ana.SAHA_Z + 0.8: icerde.append(String(n.name))
	b("saha çevresindekiler sahanın dışında", icerde.is_empty(), icerde)
	var stc = ana.stadyum; b("dördüncü hakem ve tabela", stc.dorduncu != null and stc._tabela != null and not stc._tabela.visible, [stc.dorduncu, stc._tabela, stc._tabela.visible if stc._tabela else null, stc._tabela_t])
	var dp = ana.ev[9]; var eski_no: String = String(dp.forma_no); var y_kop: Array = ana.yedekler[1].duplicate(true); ana.durum = "duran"; var e: String = ana.degisim_iste(dp, ana.deg_uygun_yedek(dp)); await _k(3)
	b("değişiklikte tabela kalkar", e == "" and stc._tabela.visible and stc._tabela_yazi.text == eski_no and stc._tabela_yazi2.text != "", [e, stc._tabela_yazi.text, eski_no])
	b("değişiklik sahnesi başlar, sahadaki oyuncu saklanır", ana.degs.faz == "cik" and not dp.visible and ana.degs.cikan != null and ana.degs.giren != null, [ana.degs.faz, dp.visible])
	var el_y: float = stc._tabela.global_position.y; b("tabela elde, baş hizasında", el_y > 1.5 and el_y < 2.6, el_y)
	for q in 260: await _k(1)
	b("tabela 3,5 sn sonra iner", not stc._tabela.visible)
	var cak_oldu := false; var en_el := 9.0; ana.durum = "duran"; var tam := false; var dug := true; var kam_y := 99.0; var skor_var := false; var top_bekler := true; var saat0 := -1.0; var saat1 := -1.0
	ana.degs.bitir(); ana.deg_hak[1] = 3; dp = ana.ev[8]; dp.position = Vector3(-4, 0, 20); ana.degisim_iste(dp, ana.deg_uygun_yedek(dp)); await _k(3)
	for q in 1400:
		ana.durum = "duran"; await _k(1)
		if ana.degs.cekim: saat1 = ana.sure; saat0 = ana.sure if saat0 < 0.0 else saat0
		if ana.degs.cekim: tam = true; dug = dug and ana.hud.sahne_gizle; kam_y = minf(kam_y, ana.kamera.position.y); skor_var = ana.hud.sb.gorunur(); top_bekler = top_bekler and ana.durum_sure > 0.0
		if ana.degs.faz == "cak" and ana.degs._cakti and ana.degs.giren != null:
			cak_oldu = true; var els := []
			for kk in [ana.degs.cikan, ana.degs.giren]: var sk2: Skeleton3D = kk.model.find_children("*", "Skeleton3D", true, false)[0]; els.append((sk2.global_transform * sk2.get_bone_global_pose(sk2.find_bone("RightHand"))).origin)
			en_el = minf(en_el, (els[0] as Vector3).distance_to(els[1]))
		if not ana.degs.suruyor(): break
	b("iki oyuncu çakar, elleri buluşur", cak_oldu and en_el < 0.25, [cak_oldu, snappedf(en_el, 0.01)])
	b("değişiklik tam ekranda: ana kamera çeker, köşe penceresi yok", tam and kam_y < 3.0 and ana.degs.find_children("*", "SubViewport", true, false).is_empty(), [tam, snappedf(kam_y, 0.1)])
	b("sahnede düğmeler gizli, skorbord görünür, oyun bekler", dug and skor_var and top_bekler, [dug, skor_var, top_bekler])
	b("sahne sürerken maç saati durur", saat0 >= 0.0 and absf(saat1 - saat0) < 0.05, [saat0, saat1])
	await _k(3); b("sahne bitince maçın açısı ve düğmeler geri gelir", not ana.hud.sahne_gizle and ana.kamera.position.y > 4.0 and ana._kam_ad() == String(ana.ayarlar.al("kamera", "yayin")), [ana.hud.sahne_gizle, ana.kamera.position.y])
	ana.deg_hak[1] = 3; ana.yedekler[1] = y_kop; ana.durum = "duran"; var dq = ana.ev[7]
	for a7 in ana.ev: if a7.mevki != "K" and not a7.dis and a7 != ana.duran_oyuncu and ana.deg_uygun_yedek(a7) >= 0: dq = a7
	dq.position = Vector3(0, 0, -20); var de: String = ana.degisim_iste(dq, ana.deg_uygun_yedek(dq))
	for q in 60: ana.durum = "duran"; await _k(1); if ana.degs.cekim: break
	var cz: float = ana.degs.cikan.position.distance_to(ana.degs.yer) if ana.degs.cikan else 99.0; ana.degs.gec(); var gsay := 0
	while ana.degs.suruyor() and gsay < 60: ana.durum = "duran"; await _k(1); gsay += 1
	b("uzaktaki oyuncu en çok 9 m yürür, Geç düğmesi sahneyi kapatır", cz < 9.3 and gsay < 30 and dq.visible and not ana.hud.sahne_gizle, [snappedf(cz, 0.1), gsay, dq.visible, de, dq == ana.duran_oyuncu, dq == ana._atici])
	b("sahne biter, giren sahada görünür", not ana.degs.suruyor() and dp.visible and dp.ad != "", [ana.degs.faz, dp.visible])
	# şut ve savunma hareketleri: aşırtma, vole, röveşata, dalarak kafa, kafayla uzaklaştırma, ayakla blok, topuk pas, omuz, fren dönüş, kaleci penaltı
	await temiz(); var sv = ana.ev[9]; sv.position = Vector3(30, 0, 0); sv.rotation.y = PI / 2.0; ana.top.position = sv.position + Vector3(0.5, 0.11, 0)
	ana._sut(sv, 0.6, Vector3(1, 0, 0), false, "asirtma"); await _k(2); b("aşırtma hareketi", an(sv) == "h_asirtma", an(sv))
	await temiz(); sv.position = Vector3(30, 0, 0); sv.rotation.y = PI / 2.0; ana.top.position = sv.position + Vector3(0.5, 0.9, 0); ana._sut(sv, 0.6, Vector3(1, 0, 0)); await _k(2); b("havadaki topa vole", an(sv) == "h_vole", an(sv))
	await temiz(); var hx: float = ana.hy(sv.takim); sv.position = Vector3(hx * 40.0, 0, 0); sv.rotation.y = -hx * PI / 2.0; ana.top.position = sv.position + Vector3(0, 1.8, 0); ana._sut(sv, 0.7, Vector3(hx, 0, 0)); await _k(2)
	b("sırtı kaleye baş hizasında röveşata", an(sv) == "h_rovesata", an(sv))
	await temiz(); sv.position = Vector3(hx * 44.0, 0, 2); ana.top.position = sv.position + Vector3(0, 0.8, 0); ana._kafa_vur(sv, 0.6, Vector3.ZERO); await _k(2); b("bel hizasında dalarak kafa", an(sv) == "h_dalis_kafa", an(sv))
	await temiz(); sv.position = Vector3(-hx * 40.0, 0, 2); ana.top.position = sv.position + Vector3(0, 2.0, 0); ana._kafa_uzaklastir(sv, Vector3(hx, 0, 0)); await _k(2); b("kafayla uzaklaştırma", an(sv) == "h_kafa_uzaklastirma", an(sv))
	await temiz(); var bl = ana.ev[4]; bl.position = Vector3(-30, 0, 0); ana.top.position = bl.position + Vector3(0.4, 0.3, 0); ana.top.hiz = Vector3(-20, 0, 0); ana._son_sut_takim = -bl.takim; ana._top_blok(bl); await _k(2)
	b("alçak şutu ayakla blok", an(bl) == "h_ayak_blok", an(bl))
	await temiz(); var tp1 = ana.ev[8]; var tp2 = ana.ev[7]; tp1.position = Vector3(0, 0, 0); tp1.rotation.y = PI / 2.0; tp2.position = Vector3(-8, 0, 0); ana.top.sahip = tp1; ana.top.position = Vector3(0.5, 0.11, 0)
	for o2 in ana.dep: if o2.mevki != "K": o2.position = Vector3(30, 0, o2.no * 3.0)
	ana._pas_zorla = tp2; ana._pas(tp1, Vector3(-1, 0, 0)); ana._pas_zorla = null; await _k(2); b("arkaya kısa pas topukla", an(tp1) == "h_topuk_pas", an(tp1))
	await temiz(); var sr = ana.ev[8]; var rk = ana.dep[5]; sr.position = Vector3(10, 0, 0); sr.rotation.y = PI / 2.0; ana.top.sahip = sr; ana.top.position = Vector3(10.5, 0.11, 0); rk.position = Vector3(11.2, 0, 0.3); rk.vurus_bekle = 0.0; rk.kayiyor = 0.0; rk.remove_meta("kap_kilit")
	var nk: float = rk.nKap; rk.nKap = 0.001; var omz := false
	for q in 12:
		sr.position = Vector3(9.4, 0, 0); ana.top.sahip = sr; ana.top.position = Vector3(10.5, 0.11, 0); ana.top.hiz = Vector3.ZERO; rk.position = Vector3(11.1, 0, 0.3); rk.vurus_bekle = 0.0; rk.kap_t = 0.0; sr.kilit = 0.0; sr.vurus_bekle = 0.0
		ana.oyn.sur(sr, 1.0 / 60.0); if an(sr) == "h_omuz": omz = true; break
	rk.nKap = nk; b("kapmaya gelene omuz verir", omz, an(sr))
	await temiz(); var fd = ana.ev[8]; var fd_ok := false
	for q in 30:
		fd.position = Vector3(5, 0, 0); fd.rotation.y = PI / 2.0; fd.hiz = Vector3(-4.0, 0, 0); fd.kilit = 0.0; fd._fren_cd = 0.0; ana.top.sahip = fd; ana.top.position = Vector3(4.6, 0.11, 0)
		await _k(1); if an(fd) == "h_fren_donus": fd_ok = true; break
	b("topla ani geri dönüşte fren", fd_ok, an(fd))
	await temiz(); ana.durum = "duran"; ana.duran_tur = "penalti"; ana.duran_oyuncu = ana.ev[9]; var gk = null
	for o2 in ana.dep: if o2.mevki == "K": gk = o2
	var pk := false
	for q in 300: await _k(1); if gk != null and an(gk) == "h_kaleci_penalti": pk = true; break
	b("kaleci penaltıda çizgide bekler", pk, an(gk) if gk else "yok")
	ana.durum = "oyun"; ana.duran_tur = ""; ana.duran_oyuncu = null
	# AVANTAJ (31 Ara): faule rağmen atak sürerse düdük yok; top rakibe geçerse faul ilk yerinde; kart ilk duran topta
	await temiz(); var hk = ana.hakem; ana.AVT = {}; ana.avt_kart = []
	await ana._senaryo("avantaj"); await _k(2)
	b("avantajda düdük çalmaz, oyun sürer", not ana.AVT.is_empty() and ana.durum == "oyun", [ana.AVT.size(), ana.durum])
	b("hakem avantaj hareketini yapar", hk != null and an(hk) == "h_hakem_avantaj", an(hk) if hk else "yok")
	b("ekranda AVANTAJ yazar", ana.hud.mesaj == "AVANTAJ", ana.hud.mesaj)
	b("faule uğrayan düşmez, sendeler", an(ana.ev[8]) == "h_topallama", an(ana.ev[8]))
	b("top ayağından çıkıp öne yuvarlanır", ana.top.sahip != ana.ev[8] and ana.top.hiz.x * ana.hy(1) > 2.0, ana.top.hiz)
	var avx: float = ana.AVT.get("x", 0.0)
	for q in 200: await _k(1); if ana.AVT.is_empty(): break
	b("atak sürünce avantaj kapanır, kart bekler", ana.AVT.is_empty() and ana.avt_kart.size() == 2 and ana.durum == "oyun", [ana.AVT.size(), ana.avt_kart.size(), ana.durum])
	ana._duran_baslat("tac", 1, Vector3(0, 0, 34.0)); await _k(2)
	b("bekleyen kart ilk duran topta gösterilir", ana.avt_kart.is_empty())
	await temiz(); ana.AVT = {}; ana.avt_kart = []; await ana._senaryo("avantaj"); avx = ana.AVT.get("x", 0.0); await _k(10)
	var kp = ana.dep[5]; ana.top.sahip = kp; ana.top.son_dokunan = kp; ana.top.position = kp.position + Vector3(0, 0.11, 0); await _k(2)
	b("top rakibe geçince faul ilk yerinde verilir", ana.AVT.is_empty() and ana.durum in ["duran", "var"] and ana.duran_tur == "serbest" and absf(ana.top.position.x - avx) < 3.5, [ana.durum, ana.duran_tur, ana.top.position.x, avx])
	await temiz(); ana.AVT = {}; var d1: float = ana.hy(1); var ya = ana.ev[8]; ya.position = Vector3(d1 * 6.0, 0, -4.0); ya.hiz = Vector3(d1 * 6.0, 0, 0); ana.top.sahip = ya; ana.top.position = ya.position + Vector3(d1 * 0.5, 0.11, 0)
	for q in ana.ev: if q != ya and q.mevki != "K": q.position = Vector3(-d1 * 30.0, 0, q.no * 2.0)
	for q in ana.dep: if q.mevki != "K": q.position = Vector3(d1 * 9.0, 0, -6.0 + q.no * 1.2)
	ana.set_meta("var_kacmaz", true); ana._faul(ya, ana.dep[4], false); ana.remove_meta("var_kacmaz")
	b("arkadaşı yoksa avantaj yok, faul çalınır", ana.AVT.is_empty() and ana.durum == "duran", [ana.AVT.size(), ana.durum])
	ana.durum = "oyun"; ana.duran_tur = ""; ana.duran_oyuncu = null
	# KUPA TÖRENİ (31 Ara): şampiyon takım podyumda, kaptan kupayı kaldırır; tören bitince podyum kalkar
	await temiz(); ana.durum = "bitti"; ana._toren().basla("son", func(): pass, 1); await _k(10)
	ana.skor = [2, 1]; await ana._kupa_kontrol(["sonTurnuvaSampiyon"], null)
	var tr_z = ana.toren; b("turnuva finali kazanılınca kupa töreni başlar", tr_z.kupa.get("takim", 0) == 1 and tr_z.kupa.get("tur", "") == "turnuva", tr_z.kupa)
	tr_z.kupa_temizle(); tr_z.kupa_baslat(1, "lig"); var kpt = tr_z.kupa.get("kaptan")
	b("podyum sahada görünür", tr_z._podyum != null and tr_z._podyum.visible)
	var kld := false; var elde := false
	for q in 600:
		await _k(1)
		if kpt and an(kpt) == "h_kupa_kaldirma": kld = true
		if tr_z._kupa_ba != null and is_instance_valid(tr_z._kupa_ba) and tr_z._kupa_n != null and tr_z._kupa_n.get_parent() == tr_z._kupa_ba: elde = true
		if kld and elde: break
	b("kaptan kupayı kaldırır", kld, an(kpt) if kpt else "yok"); b("kupa kaptanın elinde", elde)
	b("kaptan podyumda", kpt != null and kpt.position.y > 0.3, kpt.position.y if kpt else -1)
	var kam_u: float = ana.kamera.global_position.distance_to(tr_z.PODYUM); b("kamera podyuma bakar", kam_u < 16.0, kam_u)
	var es := 0
	for q in 900:
		es = 0
		for kq in tr_z.K: if kq.o.takim == 1 and kq.has("kupa_yer") and Vector2(kq.o.position.x - kq.kupa_yer.x, kq.o.position.z - kq.kupa_yer.z).length() < 1.0: es += 1
		if es >= 8 or not tr_z.aktif: break
		await _k(1)
	b("takım arkadaşları podyumun önüne toplanır", es >= 8, es)
	tr_z.bitir(); await _k(3)
	b("tören bitince podyum kalkar, kaptan yere iner", (tr_z._podyum == null or not tr_z._podyum.visible) and kpt.position.y < 0.05 and tr_z.kupa.is_empty())
	# TARAFTAR SETİ (31 Ara): yan tribünlerin ön sırası üç boyutlu taraftar
	var stz = ana.stadyum; var f3 := 0
	for f in stz._fig: if f.name.begins_with("on_sira"): f3 += 1
	b("tribün ön sırasında üç boyutlu taraftarlar", stz.on_sira >= 150 and f3 >= 6, [stz.on_sira, f3])
	b("taraftar formaları takım rengine boyanır", stz._f3_mat.size() >= 2 and stz._f3_mat.any(func(m): return float(m.get_shader_parameter("forma")) > 0.5))
	# BARAJ MANKENİ (31 Ara): serbest vuruş antrenmanında baraj mankenleri, top çarpınca seker
	await temiz(); ana._ant_basla("serbest"); await _k(10)
	b("serbest vuruş antrenmanında 4 manken baraj kurar", ana._manken.size() == 4, ana._manken.size())
	var mk0 = ana._manken[1] if ana._manken.size() > 1 else null; var sek := false
	if mk0:
		ana.durum = "oyun"; ana.top.sahip = null; var ydn: Vector3 = mk0.position - Vector3(ana.top.position.x, 0, ana.top.position.z); ydn.y = 0
		ana.top.position = mk0.position - ydn.normalized() * 2.0 + Vector3(0, 0.6, 0); ana.top.vur(ydn.normalized() * 20.0 + Vector3(0, 0.5, 0), Vector3.ZERO, null)
		for q in 30:
			await _k(1); if ana.top.hiz.dot(ydn) < 0.0: sek = true; break
	b("top mankene çarpınca geri seker", sek)
	b("ekranda 'Barajda kaldı' yazar", ana.hud.mesaj == "Barajda kaldı", ana.hud.mesaj)
	ana.ant_tur = ""; ana._manken_temizle(); b("antrenman bitince mankenler kalkar", ana._manken.is_empty())
	# ANTRENMAN SETİ (31 Ara): slalomda direkler, koşuda huni ve disk, kenarda merdiven, engel ve diskler
	await temiz(); ana._hrk_basla("slalom"); await _k(5)
	var say_ad := func(on: String) -> int: return ana._hrk_nesne.filter(func(n): return is_instance_valid(n) and ("ant_" + String(n.get_meta("ant", ""))) == on).size()
	b("slalom kapıları slalom direğinden", say_ad.call("ant_slalom_diregi") == 14, say_ad.call("ant_slalom_diregi"))
	b("kenarda çeviklik merdiveni, engeller ve diskler", say_ad.call("ant_merdiven") == 1 and say_ad.call("ant_engel") == 3 and say_ad.call("ant_disk") == 6)
	ana._hrk_basla("hizSurus"); await _k(5)
	b("hızlı top sürme koridorunda huni ve disk", say_ad.call("ant_huni") >= 10 and say_ad.call("ant_disk") >= 10, [say_ad.call("ant_huni"), say_ad.call("ant_disk")])
	ana._hrk_temizle(); ana.ant_tur = ""; await temiz()
	# v1.1.0: Baskı basılıyken top kazanılınca şut çekmesin
	var hh = ana.hud; hh.birak(); hh.rakip_topta = true; hh._bas("sut", true); b("rakip toptayken düğme Baskı", hh.baski_basili and not hh.sut_basili)
	hh.rakip_topta = false; hh.etiket.sut = "Şut"; hh._bas("sut", false); b("top kazanılınca Baskı bırakılır, şut çekilmez", hh.sut_birakti < 0.0 and not hh.baski_basili and not hh.sut_basili, hh.sut_birakti)
	hh._bas("sut", true); b("yeniden basınca Şut dolar", hh.sut_basili); hh.birak()
	# v1.1.0: duran topta top, halkanın gösterdiği yerden geçer
	for kn in [["penalti", Vector3(ana.hy(1) * 41.5, 0.11, 0)], ["serbest", Vector3(ana.hy(1) * 29.0, 0.11, 8)], ["korner", Vector3(ana.hy(1) * 52.0, 0.11, 33.5)]]:
		await temiz(); ana.remove_meta("baraj"); ana.top.position = kn[1]; ana.duran_tur = kn[0]; ana.dh.sifirla()
		for cb in [Vector2.ZERO, Vector2(0.8, -0.6), Vector2(-0.9, 0.3)]:
			var Hh: Dictionary = ana.dh.hesapla(kn[0], 1, cb); if Hh.is_empty(): b("hedef var %s" % kn[0], false); continue
			var yl: PackedVector3Array = ana.dh.ucus(Vector3(kn[1].x, 0.11, kn[1].z), Hh.v, Hh.p, true); var so: Vector3 = yl[yl.size() - 2]; var sp: float = so.distance_to(Hh.p) if Hh.kale else Vector2(so.x - Hh.p.x, so.z - Hh.p.z).length()
			b("%s: top halkadan geçer %s" % [kn[0], cb], sp < 0.6, snappedf(sp, 0.01))
	# ESKİ SAHA'DAN TAŞINANLAR (2 Oca 2027): oyun alanı kuralı, taçtan doğrudan gol, rakibin kendi değişikliği
	await temiz(); for q in ana.ev + ana.dep: q.dis = false
	ana.deg_hak = {1: 5, -1: 5}; ana.deg_kuyruk = []; var kal_o = ana.ev.filter(func(q): return q.mevki == "K")[0]; var for_o = ana.ev.filter(func(q): return q.mevki == "F")[0]; var def_o = ana.ev.filter(func(q): return q.mevki == "D")[0]
	b("forvet yedeği yalnız forvetin yerine uyar", ana.deg_uyumlu(for_o, {"mevki": "SF"}) and not ana.deg_uyumlu(def_o, {"mevki": "SF"}) and not ana.deg_uyumlu(kal_o, {"mevki": "SF"})); b("yedek kaleci yalnız kaleye", ana.deg_uyumlu(kal_o, {"mevki": "KL"}) and not ana.deg_uyumlu(for_o, {"mevki": "KL"}))
	ana.yedekler[1] = [{"ad": "Yedek Kaleci", "no": "12", "mevki": "KL"}, {"ad": "Yedek Stoper", "no": "13", "mevki": "STP"}, {"ad": "Yedek Forvet", "no": "14", "mevki": "SF"}]
	b("forvete uygun yedek forvettir", ana.deg_uygun_yedek(for_o) == 2, ana.deg_uygun_yedek(for_o)); var ret: String = ana.degisim_iste(for_o, 0); b("forvetin yerine kaleci giremez", ret != "" and ana.yedekler[1].size() == 3 and ana.deg_kuyruk.is_empty(), ret)
	ana.yedekler[-1] = [{"ad": "Rakip Kaleci", "no": "12", "mevki": "KL"}, {"ad": "Rakip Orta", "no": "15", "mevki": "OOS"}]; var ro = ana.dep.filter(func(q): return q.mevki == "O" and not q.dis)[0]; ro.kond = 38.0
	ana.devre = 1; ana.sure = 60.0; ana._rak_deg_t = 0.0; ana._rakip_degisim(0.1); b("rakip 55. dakikadan önce değiştirmez", ana.deg_kuyruk.is_empty())
	ana.devre = 2; ana.sure = ana.HALF * 1.6; ana._rak_deg_t = 0.0; ana._rakip_degisim(0.1); b("rakip yorulan oyuncusunu değiştirir, kaleciyi değil ortayı seçer", ana.deg_kuyruk.size() == 1 and ana.deg_kuyruk[0].p == ro and ana.deg_kuyruk[0].yedek.ad == "Rakip Orta", [ana.deg_kuyruk.size(), ana.durum, ana.mac_dakika(), ana.deg_hak, ro.kond, ro.dis, ro.ad, ana.yedekler[-1].size(), ana._serbest(), ana.ag_rol, ana.ant_tur]); ana.deg_kuyruk = []
	await temiz(); var rkl = ana.dep.filter(func(q): return q.mevki == "K")[0]; var rk_dis: bool = rkl.dis; rkl.dis = true; ana._out_oldu(Vector3(ana.hy(1) * 53.0, 0.1, 12), for_o); b("kalecisi atılan takım kale vuruşu kullanabilir", ana.duran_tur == "kale" and ana.duran_oyuncu != null and not ana.duran_oyuncu.dis, [ana.duran_tur, ana.duran_oyuncu]); rkl.dis = rk_dis
	for dg in [[true, "taçtan doğrudan gol sayılmaz"], [false, "taçtan sonra başkasına değen top goldür"]]:
		await temiz(); ana.skor = [0, 0]; ana._dolayli = null; ana.durum = "duran"; ana.duran_tur = "tac"; ana._tac_at(for_o); ana.durum = "oyun"; ana.top.son_dokunan = for_o
		if not dg[0]: ana.top.son_dokunan = ana.ev[8] if ana.ev[8] != for_o else ana.ev[7]; ana._dolayli = null
		ana.top.position = Vector3(ana.hy(1) * 53.0, 0.5, 0.0); ana._gol_oldu(int(ana.hy(1))); b(dg[1], (ana.skor[0] == 0) == dg[0] or not ana.VAR.is_empty(), [ana.skor, ana.durum, ana.duran_tur]); await _k(4)
	# SKORBORD (skorbord.gd): her olay kendi şeridini açar, kapanır; skor ve VAR doğru
	await temiz(); var hd = ana.hud; var sb = hd.sb; hd.tekrar_gizle = false; hd.skor_gizli = false; b("skorbord eski tabelanın boyunu aşmaz", sb._w() * 0.70 <= 225.0 and sb.UST * 0.70 <= 38.0, [sb._w() * 0.70]); hd.var_bant = ""; hd.var_kutu = "VAR"; hd.deg_bant = []; hd.gol_bant = {}; ana.skor = [0, 0]; ana.olaylar = []; ana.devre = 1; await _k(40); sb.kuyruk = []; sb.e = {}; await _k(40)
	b("skorbord görünür, kodlar ve skor doğru", sb.gorunur() and sb._kod[0] != "" and sb._skor == [0, 0], [sb._kod, sb._skor])
	b("boşta şerit yok", sb._serit().is_empty(), sb._serit())
	ana.skor[0] = 1; hd.gol_bant = {"kod": hd.kod[0], "renk": hd.renk[0], "yazi": hd.yazi[0], "ad": "Mert Ateş", "dk": 12, "kk": false}; hd._gb_t = 0.0; await _k(60); var srt: Dictionary = sb._serit()
	b("gol şeridi: başlık GOL, golcü adı", srt.get("b", "") == "GOL" and srt.L.size() == 1 and srt.L[0].ad == "MERT ATEŞ" and srt.L[0].ac > 0.95, srt); b("skor sayısı yuvarlanır", not sb.say[0].is_empty() and sb.say[1].is_empty() and sb._skor == [1, 0])
	await _k(270); b("gol şeridi kapanır", sb.e.is_empty() and sb._serit().is_empty(), sb.e)
	ana._olay("yellow", ana.dep[4]); ana._hakem_kart(Color("#f0c14b"), ana.dep[4]); ana._olay("red", ana.dep[5]); ana._hakem_kart(Color("#d8443a"), ana.dep[5]); await _k(50); srt = sb._serit()
	b("sarı kart şeridi, oyuncu adıyla", srt.get("b", "") == "SARI KART" and srt.L.size() == 1 and srt.L[0].ad.ends_with(String(ana.dep[4].forma_no)), srt); b("kırmızı kart sırada bekler", sb.kuyruk.size() == 1, sb.kuyruk)
	await _k(190); srt = sb._serit(); b("sırası gelince kırmızı kart", srt.get("b", "") == "KIRMIZI KART", srt); b("kırmızı kart takım kodunda kalır", sb.kirm == [0, 1], sb.kirm); await _k(200)
	for x in [["cik", "Mert Şahin"], ["gir", "Kaan Öztürk"]]: hd.deg_bant.append({"faz": x[0], "ad": x[1], "kod": hd.kod[0], "renk": hd.renk[0], "yazi": hd.yazi[0], "sira": ""})
	hd._db_t = 0.0; await _k(60); srt = sb._serit(); b("değişiklik: çıkan oyuncu", srt.get("L", []).size() >= 1 and srt.L[0].t == "cik" and srt.L[0].ac > 0.9, srt)
	await _k(110); srt = sb._serit(); b("değişiklik: giren oyuncu yanında", srt.get("L", []).size() == 2 and srt.L[1].t == "gir" and srt.L[1].ac > 0.9, srt); await _k(180); b("değişiklik şeridi kapanır", sb._deg.is_empty() and hd.deg_bant.is_empty(), sb._deg)
	hd.var_bant = "VAR KONTROLÜ"; hd.var_alt = "Gol inceleniyor"; hd.var_renk = Color("#8b5cf6"); await _k(50); srt = sb._serit(); b("VAR şeridi açılır", srt.get("b", "") == "VAR" and srt.L[0].ac > 0.9 and sb._var.m == "VAR KONTROLÜ", srt)
	hd.var_bant = "GOL İPTAL"; hd.var_renk = Color("#d8443a"); ana.skor[0] = 0; await _k(40); b("VAR kararı aynı şeritte, kırmızı", sb._var.m == "GOL İPTAL" and sb._var.r == sb.KIRMIZI, sb._var); b("iptalde skor geri yuvarlanır", sb._skor[0] == 0 and sb.say[0].get("dus", false), sb.say)
	hd.var_bant = ""; await _k(40); b("VAR şeridi kapanır", sb._var.is_empty() and sb._serit().is_empty(), sb._var)
	hd.tekrar_gizle = true; ana._hakem_kart(Color("#f0c14b"), ana.dep[4]); await _k(260); hd.tekrar_gizle = false; await _k(50); srt = sb._serit(); b("tekrar sırasında gelen kart sonra gösterilir", srt.get("b", "") == "SARI KART", srt)
	ana.skor = [3, 2]; await _k(3); b("devam eden maçta skor animasyonsuz oturur", sb._skor == [3, 2] and sb.say[0].is_empty() and sb.say[1].is_empty(), sb.say)
	print("HRKT SONUC kontrol=", say, " hata=", hata); get_tree().quit()
