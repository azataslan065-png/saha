# TÖRENLER (saha.html TOREN): maç başında tünelden çıkış + ısınma + kadro tanıtımı, devre arasında soyunma odasına gidiş, ikinci yarı çıkışı,
# maç sonu sevinci / üzüntüsü. "Geç" ile atlanır. Tören sürerken oyun döngüsü çalışmaz; yalnız oyuncular ve kamera yürür.
extends Node
const T := preload("res://scripts/tema.gd")
const AGIZ := 34.9       # tünelin sahaya açılan ağzı: ana tribün / yayın kamerası tarafı (saha.html SAHA_YAN = 1)
const IC := 38.9        # oyuncuların çıktığı iç nokta
var ana
var aktif := false
var tur := ""
var faz := ""
var t := 0.0
var fazT := 0.0
var K := []
var bitis: Callable
var kazanan := -1        # 1, -1 ya da 0 (berabere)
var kutlamaX := 0.0
var kart_sira := []
var kart_t := -1.0
var _kp := Vector3.ZERO
var _kb := Vector3.ZERO
var _kes := false
var _katman: CanvasLayer
var _gec: Button
# KUPA TÖRENİ (31 Ara, AZAT: "Lig bitince kupa kazanan bir takım olacağından eksikleri gider"): lig şampiyonluğu bu maçla kesinleşince
# ya da mini turnuva finali kazanılınca maç sonu töreninde şampiyon takım podyumun önüne toplanır, kaptan podyumda kupayı kaldırır.
const _I := preload("res://scripts/insan.gd")
const PODYUM := Vector3(0, 0, 8.0)
var kupa := {}           # {takim, tur: "lig"|"turnuva", kaptan}
var _podyum: Node3D
var _kupa_n: Node3D
var _kupa_ba: BoneAttachment3D
var podyum_ust := 1.0     # podyumun basamak yüksekliği (açılışta ölçülür)

func kur(a):
	ana = a
	_katman = CanvasLayer.new(); _katman.layer = 5; add_child(_katman); _katman.visible = false
	_gec = Button.new(); _gec.text = "Geç  ▶"; _gec.custom_minimum_size = Vector2(118, 52)
	T.dugme_zemin(_gec, T.kutu(Color(0.04, 0.055, 0.07, 0.72), 26, Color(1, 1, 1, 0.35), 24, 8), Color.WHITE, 20, T.Y8)
	_gec.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); _gec.offset_left = -136; _gec.offset_right = -18; _gec.offset_top = 14; _gec.offset_bottom = 66
	_gec.pressed.connect(func(): get_tree().call_group("ses", "tus"); bitir()); _katman.add_child(_gec)

func basla(tur_: String, bitis_: Callable, kaz := 0):
	if ana.hakem: ana.hakem.visible = true
	kupa_temizle()
	_kes = false; aktif = true; tur = tur_; bitis = bitis_; t = 0.0; fazT = 0.0; kazanan = kaz; K = []; kart_sira = []; kart_t = -1.0
	faz = {"giris": "cikis", "ikinci": "cikis", "devre": "donus", "son": "son"}[tur]
	if OS.get_cmdline_user_args().has("--durum-yaz"): print("TOREN basla ", tur)
	_katman.visible = true; _gec.visible = true; ana.hud.visible = false; ana.halka.visible = false
	kutlamaX = -46.5 if kazanan == 1 else 46.5   # ev taraftarı x<0 kale arkasında
	if ana.stadyum and ana.stadyum.tema != "notr": kutlamaX = -46.5
	var sira := 0
	var cift := []   # iki takım yan yana çıkar
	for i in 11: cift.append(ana.ev[i]); cift.append(ana.dep[i])
	for o in cift:
		if o.dis: sira += 1; continue
		var k := {"o": o, "hedef": o.position, "kol": -0.95 if o.takim == 1 else 0.95, "gec": 0.0, "agiz": false, "bitti": false, "sn": randf_range(1.0, 3.5), "ry": o.rotation.y}
		o.serbest = true; o.kilit = 0.0; o.kayiyor = 0.0; o.dalis = 0.0; o.kos = false
		if tur in ["giris", "ikinci"]:
			k.gec = 0.6 + (sira >> 1) * (0.3 if tur == "ikinci" else 0.45); sira += 1
			o.position = Vector3(k.kol, 0, IC); o.rotation.y = PI; o.hiz = Vector3.ZERO; o.visible = false
			k["isinma"] = Vector3(k.hedef.x * 0.55 + randf_range(-2, 2), 0, k.hedef.z * 0.7 + randf_range(-2, 2)); k["yon"] = 1.0 if randf() < 0.5 else -1.0
		else:
			k.gec = randf() * 1.2
			if tur == "son":
				if kazanan != 0 and o.takim == kazanan: k["kutla"] = true; k["yer"] = Vector3(kutlamaX + randf_range(-3.5, 3.5), 0, randf_range(-9, 9))
				elif kazanan != 0: k["uzgun"] = true; k["yer"] = o.position * 0.91
				else:   # 30 Ara: berabere biten maçta iki takımın oyuncuları eşleşip tokalaşır (Model Üretme h_tokalasma), sonra tünele yürür
					var es = (ana.dep if o.takim == 1 else ana.ev)[(ana.ev if o.takim == 1 else ana.dep).find(o)]
					if es != null and not es.dis and es.position.distance_to(o.position) < 24.0:
						var orta: Vector3 = (o.position + es.position) * 0.5; orta.y = 0.0; var yn: Vector3 = (o.position - es.position); yn.y = 0.0
						k["tok"] = es; k["yer"] = orta + (yn.normalized() if yn.length() > 0.1 else Vector3(-o.takim, 0, 0)) * 0.42
		K.append(k)
	ana.top.visible = tur != "devre"
	var kn := _kamera_hedef(); _kp = kn[0]; _kb = kn[1]
	if tur in ["giris", "ikinci"]: ana.kamera.position = _kp; ana.kamera.look_at(_kb)
	if ana.stadyum: ana.stadyum.coskula(0.7 if tur in ["giris", "son"] else 0.3, 9.0)

func _kamera_hedef() -> Array:
	if (faz == "cikis" and t < 7.0) or faz == "donus" or (faz == "son" and kazanan == 0): return [Vector3(9, 6.5, 17), Vector3(0, 1.3, 32)]
	if faz == "son" and not kupa.is_empty(): return [PODYUM + Vector3(4.5, 3.4, 11.5), PODYUM + Vector3(0, 1.9, 0)]
	if faz == "son": return [Vector3(kutlamaX * 0.55, 7, -6), Vector3(kutlamaX, 1.4, 0)]
	return [Vector3(0, 24, 44), Vector3(0, 0, -4)]   # maçın kendi yönü: santraya geçerken takımlar yer değiştirmez

# ── ÇEVRİMİÇİ KONUK: yönetenin töreni; oyuncu konumları paketten gelir, burada kamera, geçiş ve kadro kartı izlenir ──
var konukta := false
var kart_takim := 0
var _kka := 0
var _kkes := false
func konuk(dt: float, v: Dictionary):
	if not konukta:
		konukta = true; _katman.visible = true; _gec.visible = false; ana.hud.visible = false; ana.halka.visible = false; _kka = 0; _kkes = false; _kp = Vector3.ZERO
	var k: Array = v.k; var p := Vector3(k[0], k[1], k[2]); var b := Vector3(k[3], k[4], k[5])
	var ks: bool = int(v.get("ks", 0)) == 1
	_kkes = ks
	if _kp == Vector3.ZERO or _kp.distance_to(p) > 12.0 or _kb.dot(b) < 0.3: _kp = p; _kb = b
	_kp = _kp.lerp(p, minf(1.0, dt * 9.0)); _kb = _kb.lerp(b, minf(1.0, dt * 9.0))
	ana.kamera.position = _kp; ana.kamera.fov = float(k[6]); ana.kamera.look_at(_kp + _kb * 10.0)
	var ka := int(v.get("ka", 0))
	if ka != _kka:
		_kka = ka
		if ka != 0: _kart_kapat(); kart_sira = [ka]; kart_t = 0.0
		else: _kart_kapat(); kart_sira = []; kart_t = -1.0
	if _kart != null or not kart_sira.is_empty(): _kart_adim(dt)

func konuk_bitir():
	konukta = false; _katman.visible = false; _gec.visible = true; _kart_kapat(); kart_sira = []; kart_t = -1.0
	ana.hud.visible = true; ana.halka.visible = true; ana._kam_otur = true

func _yuru(o, h: Vector3, hiz: float, dt: float) -> float:
	var d := Vector3(h.x - o.position.x, 0, h.z - o.position.z); var u := d.length()
	o.kos = hiz > 5.2
	o.surus(dt, d.normalized() * minf(hiz, u * 2.5) if u > 0.12 else Vector3.ZERO, false)
	return u

func adim(dt: float):
	if not aktif: return
	for a in OS.get_cmdline_user_args(): if a.begins_with("--toren-hiz="): dt *= float(a.substr(12))
	t += dt; fazT += dt
	var hepsi := true
	for k in K:
		var o = k.o
		if t < k.gec: hepsi = false; continue
		match faz:
			"cikis":
				o.visible = true
				if not k.agiz:
					hepsi = false
					if _yuru(o, Vector3(k.kol, 0, AGIZ - 1.5), 2.8, dt) < 0.5: k.agiz = true
				elif _yuru(o, k.isinma if tur == "giris" else k.hedef, 5.8 if tur == "giris" else 6.6, dt) > 0.6: hepsi = false
			"isinma":
				var f := fmod(fazT + k.sn, 2.6) / 2.6
				_yuru(o, k.isinma + Vector3((2.2 if f < 0.5 else -0.2) * k.yon, 0, 0), 3.2, dt)
			"yerlere":
				if _yuru(o, k.hedef, 4.6, dt) > 0.4: hepsi = false
			"donus", "son":
				if k.has("kupa_yer"):
					var kap: bool = kupa.get("kaptan") == o
					if _yuru(o, k.kupa_yer, 4.2, dt) < 0.35:
						o.rotation.y = lerp_angle(o.rotation.y, 0.0, minf(1.0, dt * 6.0))   # yüzü yayın kamerasına (+z)
						if kap:
							o.position.y = podyum_ust; _kupa_tak(o)
							if o.kilit <= 0.0: o.tek("h_kupa_kaldirma", 3.0)
						elif o.kilit <= 0.0: o.tek(["Sevinc_Kollar_Havada", "Alkis", "Sevinc_Yumruk", "Sevinc_Genis_Durus"][int(fazT + k.sn) % (4 if o.tip >= 0 else 2)], 2.4)
					elif kap: o.position.y = 0.0
				elif k.has("kutla"):
					if _yuru(o, k.yer, 5.5, dt) < 0.5:
						o.rotation.y = lerp_angle(o.rotation.y, atan2(kutlamaX, -o.position.z * 0.3), 0.2)
						if o.kilit <= 0.0: o.tek(["Sevinc_Kollar_Havada", "Sevinc_Yumruk", "Sevinc_Genis_Durus", "Sevinc_2", "Sevinc_3", "Alkis"][int(fazT + k.sn) % (6 if o.tip >= 0 else 3)], 2.6)
						o.position.y = absf(sin((fazT + k.sn) * 5.0)) * 0.25
				elif k.has("uzgun"):
					if _yuru(o, k.yer, 1.4, dt) < 0.5 and o.kilit <= 0.0 and not k.has("hk"): k["hk"] = true; o.tek("Hayal_Kirikligi", 12.0, 0.6)
				elif k.has("tok") and not k.has("tk"):
					hepsi = false
					if _yuru(o, k.yer, 2.2, dt) < 0.15:
						var es = k.tok; o.rotation.y = lerp_angle(o.rotation.y, atan2(es.position.x - o.position.x, es.position.z - o.position.z), minf(1.0, dt * 8.0))
						if es.position.distance_to(o.position) < 1.05 or fazT > 6.0: k["tk"] = true; o.tek("h_tokalasma", 1.9)
				elif k.has("tk") and o.kilit > 0.0: hepsi = false
				elif not k.bitti:
					hepsi = false
					var hz: float = 1.9 if tur == "son" else 3.4
					if not k.agiz:
						if _yuru(o, Vector3(k.kol, 0, AGIZ - 1.2), hz, dt) < 0.6: k.agiz = true
					elif _yuru(o, Vector3(k.kol, 0, IC), hz, dt) < 0.5: k.bitti = true; o.visible = false
	match faz:
		"cikis":
			if hepsi or t > 26.0:
				if tur == "giris": faz = "isinma"; fazT = 0.0; kart_sira = [1, -1]; kart_t = 1.0
				else: bitir(); return
		"isinma":
			_kart_adim(dt)
			if kart_sira.is_empty() and kart_t < 0.0 and fazT > 6.0: faz = "yerlere"; fazT = 0.0
		"yerlere": if hepsi or fazT > 12.0: bitir(); return
		"donus": if hepsi or fazT > 16.0: bitir(); return
		"son": if fazT > (17.0 if not kupa.is_empty() else 13.0): bitir(); return
	var kn := _kamera_hedef()
	var y0 := _kb - _kp; var y1: Vector3 = kn[1] - kn[0]
	if y0.x * y1.x + y0.z * y1.z < 0.0:   # kamera arkasını dönecekse savrulmaz
		_kp = kn[0]; _kb = kn[1]; ana.kamera.position = _kp; ana.kamera.fov = 44.0   # düz kesme
	_kp = _kp.lerp(kn[0], minf(1.0, dt * 1.2)); _kb = _kb.lerp(kn[1], minf(1.0, dt * 1.6))
	ana.kamera.position = ana.kamera.position.lerp(_kp, minf(1.0, dt * 1.6)); ana.kamera.fov = lerpf(ana.kamera.fov, 44.0, minf(1.0, dt * 2.0)); ana.kamera.look_at(_kb)

func bitir():
	if not aktif: return
	if OS.get_cmdline_user_args().has("--durum-yaz"): print("TOREN bitti %s faz=%s t=%.1f" % [tur, faz, t])
	ana.hud.birak()
	_kes = false; aktif = false; _katman.visible = false; _kart_kapat(); kart_sira = []; kart_t = -1.0
	kupa_temizle()
	for k in K:
		k.o.serbest = false; k.o.position = Vector3(k.o.position.x, 0, k.o.position.z); k.o.kilit = 0.0; k.o.hiz = Vector3.ZERO
		if tur in ["giris", "ikinci"]: k.o.position = k.hedef; k.o.rotation.y = k.ry; k.o.visible = true
		elif tur == "devre": k.o.visible = false
	ana.top.visible = true
	ana.hud.visible = true; ana.halka.visible = true
	ana._kam_otur = true
	if tur == "giris": ana.ses.anons_sustur()
	var b := bitis; bitis = Callable()
	if b.is_valid(): b.call()

# ── KADRO TANITIM KARTI (saha.html #kadroAnons): takım şeridi, saha üstünde ilk 11, okunan oyuncu, yedekler ──
var _kart: Control
var _kart_v := {}
var _kart_i := -2
func _kart_adim(dt: float):
	kart_t -= dt
	if _kart == null:
		if kart_t <= 0.0 and not kart_sira.is_empty(): _kart_ac(kart_sira.pop_front())
		return
	var sure: float = _kart_v.sure - kart_t
	if _kart_v.anons:   # okunan oyuncu vurgulanır; anons bitmeden kapanmaz (en çok 60 sn)
		var ok: int = ana.ses.anons_sirasi(_kart_v.id)
		if ok >= 0: _vurgu(mini(ok - 1, 10)); kart_t = maxf(kart_t, 1.4)
		if sure > 60.0: kart_t = 0.0
	else: _vurgu(mini(int((sure - 1.2) / 0.62), 10) if sure > 1.2 else -1)
	if kart_t <= 0.0:
		_kart_kapat()
		kart_t = 0.8 if not kart_sira.is_empty() else -1.0

func _kart_kapat():
	kart_takim = 0
	if _kart != null:
		var k := _kart; _kart = null
		var tw := k.create_tween(); tw.tween_property(k, "modulate:a", 0.0, 0.3); tw.tween_callback(k.queue_free)

func _soyad(a: String) -> String:
	var p := a.strip_edges().split(" ", false); return p[p.size() - 1] if p.size() > 0 else ""

func _kart_ac(tk: int):
	kart_takim = tk
	var tl: Array = ana.ev if tk == 1 else ana.dep; var ad: String = ana.ev_tam if tk == 1 else ana.dep_tam; var renk: Color = ana._boya_renk[tk][0]
	if ad == "": ad = ana.ev_ad if tk == 1 else ana.dep_ad
	if renk.get_luminance() < 0.06: renk = renk.lightened(0.3)
	var il := tl.filter(func(o): return not o.dis); il.sort_custom(func(a, b): return a.mevki == "K" and b.mevki != "K")
	var yd: Array = ana.yedekler[tk]
	var xm := 99.0; var xb := -99.0
	for o in il: if o.mevki != "K": xm = minf(xm, o.taban.x * ana.hy(tk)); xb = maxf(xb, o.taban.x * ana.hy(tk))
	_kart_i = -2
	_kart_v = {"il": il, "ikon": [], "sure": 8.6, "id": Time.get_ticks_msec(), "anons": false, "renk": renk}
	kart_t = 8.6
	_kart_v.anons = ana.ses.kadro_anonsu(ad, il.map(func(o): return String(o.ad)), _kart_v.id)
	var kok := Control.new(); kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); kok.mouse_filter = Control.MOUSE_FILTER_IGNORE; _katman.add_child(kok); _katman.move_child(kok, 0); _kart = kok
	var pr := ColorRect.new(); pr.color = Color(0, 0, 0, 0.45); pr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); pr.mouse_filter = Control.MOUSE_FILTER_IGNORE; kok.add_child(pr)
	var vp := ana.get_viewport().get_visible_rect().size as Vector2
	var w := minf(1204.0, vp.x * 0.97); var h := minf(500.0, vp.y - 84.0)
	var p := Panel.new(); p.position = Vector2((vp.x - w) / 2.0, vp.y - h - 10.0); p.size = Vector2(w, h); p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW; p.add_theme_stylebox_override("panel", T.kutu(Color("#0b1a12"), 28, Color(1, 1, 1, 0.14), 0, 0, 0.5)); kok.add_child(p)
	var se := ColorRect.new(); se.color = renk; se.size = Vector2(8, h); p.add_child(se)
	# başlık
	var bh := HBoxContainer.new(); bh.position = Vector2(26, 8); bh.size = Vector2(w - 46, 58); bh.add_theme_constant_override("separation", 16); p.add_child(bh)
	var av := T.Avatar.new(ad.substr(0, 2).to_upper(), renk, 52); bh.add_child(av)
	(func(): var lg: Texture2D = await ana.hizmet.logo_al(String(ana.get_meta("ev_tid" if tk == 1 else "dep_tid", ""))); if lg != null and is_instance_valid(av): av.foto = lg; av.queue_redraw()).call()
	var bv := VBoxContainer.new(); bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bv.alignment = BoxContainer.ALIGNMENT_CENTER; bv.add_theme_constant_override("separation", -4); bh.add_child(bv)
	bv.add_child(T.yazi(("EV SAHİBİ" if tk == 1 else "KONUK") + " · MAÇ KADROSU", 14, Color(1, 1, 1, 0.7), T.Y9)); bv.add_child(T.yazi(ad.replace("i", "İ").to_upper(), 24, Color.WHITE, T.Y9))
	var dz := PanelContainer.new(); dz.size_flags_vertical = Control.SIZE_SHRINK_CENTER; dz.add_theme_stylebox_override("panel", T.kutu(Color(1, 1, 1, 0.1), 12, Color(1, 1, 1, 0.18), 15, 6)); dz.add_child(T.yazi(ana.dizilis_adi(tk), 18, Color.WHITE, T.Y9)); bh.add_child(dz)
	var gc := Button.new(); gc.text = "Geç ›"; gc.size_flags_vertical = Control.SIZE_SHRINK_CENTER; T.dugme_zemin(gc, T.kutu(Color("#f2c230"), 22, Color(0, 0, 0, 0), 21, 9), Color("#1b2410"), 17, T.Y9); bh.add_child(gc)
	gc.pressed.connect(func(): get_tree().call_group("ses", "tus"); ana.ses.anons_sustur(); _kart_kapat(); kart_sira = []; kart_t = -1.0; fazT = maxf(fazT, 6.0))
	var iz := ColorRect.new(); iz.color = Color(1, 1, 1, 0.08); iz.position = Vector2(8, 70); iz.size = Vector2(w - 8, 4); p.add_child(iz)
	var il2 := ColorRect.new(); il2.color = Color("#f2c230"); il2.position = iz.position; il2.size = Vector2(0, 4); p.add_child(il2); _kart_v["cubuk"] = il2; _kart_v["cg"] = w - 8
	# saha
	var sh := h - 74.0 - 24.0; var sg := minf(sh * 1.25, w * 0.52)
	var sa := Panel.new(); sa.position = Vector2(26 + maxf(0.0, (w * 0.54 - 26 - sg) / 2.0), 84); sa.size = Vector2(sg, sh); sa.add_theme_stylebox_override("panel", T.kutu(Color("#1f6b38"), 20, Color(1, 1, 1, 0.25), 0, 0)); p.add_child(sa)
	sa.draw.connect(func():
		for i in 6: if i % 2 == 0: sa.draw_rect(Rect2(2, 6 + i * (sh - 12) / 6.0, sg - 4, (sh - 12) / 6.0), Color(1, 1, 1, 0.04))
		sa.draw_arc(Vector2(sg / 2, 0), sg * 0.17, 0, PI, 32, Color(1, 1, 1, 0.35), 2.5, true)
		sa.draw_rect(Rect2(sg * 0.24, sh * 0.83, sg * 0.52, sh * 0.17 - 2), Color(1, 1, 1, 0.4), false, 2.5); sa.draw_rect(Rect2(sg * 0.38, sh * 0.93, sg * 0.24, sh * 0.07 - 2), Color(1, 1, 1, 0.35), false, 2.5))
	for i in il.size():
		var o = il[i]; var x: float = o.taban.x * ana.hy(tk); var z: float = o.taban.z * ana.hy(tk)
		var yy: float = 0.9 if o.mevki == "K" else 0.68 - (x - xm) / maxf(1.0, xb - xm) * 0.54; var xx: float = 0.5 if o.mevki == "K" else clampf(0.5 + z / 30.0 * 0.43, 0.08, 0.92)
		var ok := _KOyuncu.new(); ok.no = String(o.forma_no) if String(o.forma_no) != "" else "·"; ok.ad = _soyad(String(o.ad)); ok.gk = o.mevki == "K"; ok.renk = renk; ok.position = Vector2(xx * sg, yy * sh); ok.scale = Vector2(0.4, 0.4); ok.modulate.a = 0.0; sa.add_child(ok); _kart_v.ikon.append(ok)
		var tw := ok.create_tween().set_parallel(); tw.tween_property(ok, "scale", Vector2.ONE, 0.35).set_delay(0.35 + i * 0.06).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(ok, "modulate:a", 1.0, 0.25).set_delay(0.35 + i * 0.06)
	# sağ sütun
	var sx := w * 0.55; var yv := VBoxContainer.new(); yv.position = Vector2(sx, 84); yv.size = Vector2(w - sx - 20, sh); yv.add_theme_constant_override("separation", 9); p.add_child(yv)
	var sp := PanelContainer.new(); sp.custom_minimum_size = Vector2(0, 88); sp.add_theme_stylebox_override("panel", T.grad(20, 16, 10, Color(renk, 0.45), Color(1, 1, 1, 0.04), 0.0, Color(1, 1, 1, 0.12))); yv.add_child(sp); _kart_v["spot"] = sp
	yv.add_child(T.yazi("YEDEKLER" + (" · %d" % yd.size() if yd.size() > 0 else ""), 15, Color(1, 1, 1, 0.7), T.Y9))
	if yd.is_empty(): yv.add_child(T.yazi("Yedek yok", 17, Color(1, 1, 1, 0.55)))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); yv.add_child(g)
	for y in yd:
		var yp := PanelContainer.new(); yp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; yp.add_theme_stylebox_override("panel", T.kutu(Color(1, 1, 1, 0.055), 14, Color(0, 0, 0, 0), 8, 6)); g.add_child(yp)
		var yh := HBoxContainer.new(); yh.add_theme_constant_override("separation", 10); yp.add_child(yh)
		var yo := _KOyuncu.new(); yo.no = str(y.get("no", "·")); yo.boy = 32.0; yo.custom_minimum_size = Vector2(32, 32); yo.kutuda = true; yh.add_child(yo)
		var yl := T.yazi(String(y.get("ad", "")), 17, Color.WHITE, T.Y7); yl.clip_text = true; yl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; yh.add_child(yl)
	kok.modulate.a = 0.0; p.position.x -= 60; var tk2 := kok.create_tween().set_parallel(); tk2.tween_property(kok, "modulate:a", 1.0, 0.3); tk2.tween_property(p, "position:x", p.position.x + 60, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_vurgu(-1)

func _vurgu(i: int):
	if _kart == null or i == _kart_i: return
	_kart_i = i
	var il: Array = _kart_v.il
	for j in _kart_v.ikon.size():
		var ok = _kart_v.ikon[j]; ok.su = j == i; if j <= i: ok.okundu = true
		if ok.scale.x > 0.95: ok.scale = Vector2.ONE * (1.3 if j == i else 1.0)
		ok.z_index = 1 if j == i else 0; ok.queue_redraw()
	_kart_v.cubuk.size.x = _kart_v.cg * (0.04 if i < 0 else float(i + 1) / maxi(1, il.size()))
	var sp: PanelContainer = _kart_v.spot
	for c in sp.get_children(): c.queue_free()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); sp.add_child(h)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", -2)
	if i >= 0 and i < il.size():
		var o = il[i]; var no: String = String(o.forma_no) if String(o.forma_no) != "" else "·"
		var bo := _KOyuncu.new(); bo.no = no; bo.boy = 64.0; bo.custom_minimum_size = Vector2(64, 64); bo.kutuda = true; h.add_child(bo); h.add_child(v)
		v.add_child(T.yazi("KALECİ" if o.mevki == "K" else "İLK 11 · %d/%d" % [i + 1, il.size()], 14, Color(1, 1, 1, 0.7), T.Y9)); v.add_child(T.yazi(String(o.ad), 24, Color.WHITE, T.Y9)); h.add_child(T.yazi(no, 38, Color(1, 1, 1, 0.9), T.Y9))
	else:
		h.add_child(v); v.add_child(T.yazi("MAÇ KADROSU", 14, Color(1, 1, 1, 0.7), T.Y9)); v.add_child(T.yazi("İlk 11 açıklanıyor", 24, Color.WHITE, T.Y9))

class _KOyuncu extends Control:   # .ka-o / .ka-av
	const Tm := preload("res://scripts/tema.gd")
	var no := ""; var ad := ""; var gk := false; var su := false; var okundu := false; var renk := Color.WHITE; var boy := 45.0; var kutuda := false
	func _ready(): mouse_filter = MOUSE_FILTER_IGNORE
	func _draw():
		var m := size / 2.0 if kutuda else Vector2(0, -8); var r := boy / 2.0
		if su: draw_circle(m, r + 12, Color(0.95, 0.76, 0.19, 0.35), true, -1, true)
		draw_circle(m, r + 3, Color("#f2c230") if gk or su else Color(1, 1, 1, 0.55), true, -1, true); draw_circle(m, r, Color("#eef3ee"), true, -1, true)
		var fs := int(boy * 0.42); var g := Tm.Y9.get_string_size(no, HORIZONTAL_ALIGNMENT_LEFT, -1, fs); draw_string(Tm.Y9, m + Vector2(-g.x / 2, fs * 0.36), no, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#13301d"))
		if ad != "":
			var w := minf(Tm.Y9.get_string_size(ad, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 98.0); var z := StyleBoxFlat.new(); z.bg_color = renk.darkened(0.3) if okundu else Color(0, 0, 0, 0.45); z.set_corner_radius_all(7); draw_style_box(z, Rect2(-w / 2 - 7, r - 4, w + 14, 20))
			draw_string(Tm.Y9, Vector2(-w / 2, r + 11), ad, HORIZONTAL_ALIGNMENT_LEFT, 98, 15, Color.WHITE)


# ── KUPA TÖRENİ ──
# takim: 1 ya da -1 (şampiyon), tur: "lig" ya da "turnuva". Tören "son" fazındayken çağrılır (maç sonu bağlamı hesaplanınca).
func kupa_baslat(takim: int, tur_k := "lig"):
	if not aktif or tur != "son" or takim == 0: return
	var tk: Array = (ana.ev if takim == 1 else ana.dep).filter(func(q): return not q.dis)
	if tk.is_empty(): return
	var kaptan = tk.filter(func(q): return q.mevki != "K").back() if tk.any(func(q): return q.mevki != "K") else tk[0]   # kaptan: en öndeki oyuncu (forvet)
	kupa = {"takim": takim, "tur": tur_k, "kaptan": kaptan}
	_podyum_kur()
	var sira := 0
	for k in K:
		if k.o.takim != takim: continue
		k.erase("kutla"); k.erase("uzgun"); k.erase("tok")
		if k.o == kaptan: k["kupa_yer"] = PODYUM + Vector3(0, 0, 0.35)
		else:
			var i: int = sira; sira += 1; var sat: int = i / 5; var sut: int = i % 5
			k["kupa_yer"] = PODYUM + Vector3((sut - 2) * 1.3 + (0.65 if sat % 2 == 1 else 0.0), 0, 2.4 + sat * 1.2)
	fazT = 0.0
	if ana.stadyum: ana.stadyum.coskula(1.0, 16.0, float(takim))
	if ana.has_method("_kupa_ses"): ana._kupa_ses(takim, tur_k)

func _podyum_kur():
	if _podyum == null or not is_instance_valid(_podyum):
		_podyum = _I.nesne("podyum"); _podyum.name = "podyum"; ana.add_child(_podyum); _podyum.position = PODYUM
		podyum_ust = 0.45   # sahne yüksekliği (arka pano 3,1 m; kaptan sahnenin önünde, panonun önünde durur)
	_podyum.visible = true
	if _kupa_n == null or not is_instance_valid(_kupa_n):
		_kupa_n = _I.nesne("kupa_lig" if kupa.get("tur", "lig") == "lig" else "kupa_turnuva"); _kupa_n.name = "kupa"
	if _kupa_n.get_parent() == null: ana.add_child(_kupa_n); _kupa_n.position = PODYUM + Vector3(0, podyum_ust, -0.3)

func _kupa_tak(o):
	if _kupa_ba != null and is_instance_valid(_kupa_ba) and _kupa_ba.get_parent() != null and _kupa_ba.get_parent().get_parent() == o.model: return
	var sk_l: Array = o.model.find_children("*", "Skeleton3D", true, false) if o.model else []
	if sk_l.is_empty() or _kupa_n == null: return
	var sk: Skeleton3D = sk_l[0]
	_kupa_ba = BoneAttachment3D.new(); _kupa_ba.bone_name = "RightHand"; sk.add_child(_kupa_ba)
	if _kupa_n.get_parent(): _kupa_n.get_parent().remove_child(_kupa_n)
	_kupa_ba.add_child(_kupa_n); _kupa_n.position = Vector3(0, 0.08, 0.06); _kupa_n.rotation = Vector3.ZERO; _kupa_n.scale = Vector3.ONE / maxf(0.01, sk.global_transform.basis.get_scale().x)

func kupa_temizle():
	if kupa.has("kaptan") and is_instance_valid(kupa.kaptan): kupa.kaptan.position.y = 0.0
	kupa = {}
	if _kupa_n != null and is_instance_valid(_kupa_n): _kupa_n.queue_free()
	_kupa_n = null
	if _kupa_ba != null and is_instance_valid(_kupa_ba): _kupa_ba.queue_free()
	_kupa_ba = null
	if _podyum != null and is_instance_valid(_podyum): _podyum.visible = false

# Konuk: yönetenin paketinden kupa töreni ([takim, tur 0/1, kaptan sırası])
func kupa_konuk(kp):
	if not (kp is Array) or kp.size() < 3:
		if not kupa.is_empty(): kupa_temizle()
		return
	if not kupa.is_empty():
		var kp_o = kupa.kaptan
		if is_instance_valid(kp_o) and Vector2(kp_o.position.x - PODYUM.x, kp_o.position.z - PODYUM.z).length() < 1.2: _kupa_tak(kp_o)
		return
	var tk: Array = ana.ev if int(kp[0]) == 1 else ana.dep; var i := int(kp[2])
	if i < 0 or i >= tk.size(): return
	kupa = {"takim": int(kp[0]), "tur": "lig" if int(kp[1]) == 0 else "turnuva", "kaptan": tk[i]}
	_podyum_kur()
