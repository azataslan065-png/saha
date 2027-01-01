extends Node3D
# OYUNCU DEĞİŞİKLİĞİ SAHNESİ (v1.1.0; saha.html degisimAnimAdim taşındı + Model Üretme "çak" hareketi):
#   cik: çıkan oyuncu çizgiye koşar, giren çizgide bekler, dördüncü hakem tabelayı kaldırır → cak: iki oyuncu sağ elle çakar →
#   gir: giren yerine koşar, çıkan kulübeye gidip boş koltuğa oturur. Sahne sürerken duran top kullanılmaz, oyun sonra başlar.
# TAM EKRAN (AZAT, 2 Oca 2027: "pip ekran olmaz; tam ekranda eskisi gibi gösterilmeli"): sahneyi ana kamera çeker (saha.html _degKam), köşe penceresi yok.
# Kısa kararma içinde açı değişir, sahne bitince ya da "Geç" düğmesiyle maçın seçili açısı aynen geri gelir. Oyun bu sürede bekler.
const Oyuncu := preload("res://scripts/oyuncu.gd")
const CAK_AN := 0.42                       # elin değdiği an (sn); o anda el gövdeden 0,54 m ileride, 0,15 m yanda
const ARA := 1.20; const YAN := 0.30       # çakarken iki gövdenin arası ve yana kayıklığı
var ana
var faz := ""
var t := 0.0
var p = null                               # sahadaki oyuncu kaydı (artık girenin kimliği)
var cikan: Node3D; var giren: Node3D
var yer := Vector3.ZERO; var koltuk: Node3D; var koltuk_yeri := Vector3.ZERO
var _cakti := false
var _kat: CanvasLayer; var _perde: ColorRect; var _gec: Button
var _bak := Vector3.ZERO; var _yer := Vector3.ZERO; var _fov := 34.0
var cekim := false                         # ana kamera sahnede
var _ka := 0.0; var _kh := 0.0; var _kes: Callable     # kararma: şimdi, hedef, tam karanlıkta yapılacak iş
var _bitiyor := false; var _otur := -1.0   # kulübeye oturduğu an

func aktif() -> bool: return faz != ""     # oyun sahne bitene kadar bekler (saha.html degisimSuruyor)
func suruyor() -> bool: return faz != ""

func _kukla(o, no: String) -> Node3D:
	var k = Oyuncu.new(); k.takim = o.takim; k.no = o.no; k.mevki = o.mevki; k.forma_no = no; k.serbest = true; add_child(k)
	k.kur(o._eski_sahne, o._renkler); k.hiz_kat = 1.0; return k

# çağrıldığında kimlik değişmiş olmalı; eski_no: çıkanın numarası
func basla(o, eski_no: String):
	bitir(); p = o; t = 0.0; _cakti = false; _bitiyor = false; _otur = -1.0; faz = "cik"
	yer = Vector3(-o.takim * 6.5, 0, ana.SAHA_Z - 0.55)
	cikan = _kukla(o, eski_no); cikan.model_sec(o.tip); cikan.position = o.position; cikan.position.y = 0; cikan.rotation.y = o.rotation.y; cikan.hiz = o.hiz; cikan.kond = 30.0
	giren = _kukla(o, String(o.forma_no))
	if o.tip >= 0 and o.tip < 7: giren.model_sec((o.tip + 3) % 7); o.model_sec(giren.tip)   # giren başka biri: sahaya da onun yüzüyle girer
	giren.position = yer + Vector3(-YAN, 0, ARA); giren.rotation.y = PI
	koltuk = null; var en := INF
	for m in ana.stadyum._oturan:
		if is_instance_valid(m) and m.visible and m.has_meta("yedek") and m.get_meta("yedek") == o.takim:
			var d: float = absf(m.position.x - yer.x)
			if d < en: en = d; koltuk = m
	if koltuk: koltuk.visible = false; koltuk_yeri = koltuk.position
	else: koltuk_yeri = Vector3(-o.takim * 12.0, 0, 38.3)
	_sakla(true); _karart(_ac)

func _sakla(s: bool):
	p.visible = not s
	if s: p.hiz = Vector3.ZERO; p.kilit = 0.0; p.position = giren.position if giren else yer; p.rotation.y = PI

func _yuru(k, hedef: Vector3, hiz: float, dt: float) -> float:
	var d: Vector3 = hedef - k.position; d.y = 0; var u := d.length()
	k.kos = hiz > 7.0; k.surus(dt, d.normalized() * minf(hiz, maxf(u * 3.0, 0.9)) if u > 0.12 else Vector3.ZERO, false); return u

func adim(dt: float):
	if faz == "": return
	t += dt
	if p == null or not is_instance_valid(p) or p.dis or not ana.durum in ["duran", "baslama", "oyun"] or ana.durum == "oyun": bitir(); return   # oyun başladıysa oyuncu hemen serbest kalır
	match faz:
		"cik":
			_sakla(true); var u := _yuru(cikan, yer, 7.6 if cikan.position.distance_to(yer) > 9.0 else (4.6 if cikan.position.distance_to(yer) > 3.5 else 2.2), dt)
			giren.surus(dt, Vector3.ZERO, false)
			if u < 0.14 or t > 11.0:
				cikan.position = Vector3(yer.x, 0, yer.z) if u < 0.5 else cikan.position
				faz = "cak"; t = -0.25
		"cak":
			_sakla(true); cikan.hiz = Vector3.ZERO; cikan.rotation.y = lerp_angle(cikan.rotation.y, 0.0, minf(1.0, dt * 12.0)); giren.rotation.y = PI
			if t < 0.0: cikan.surus(dt, Vector3.ZERO, false); giren.surus(dt, Vector3.ZERO, false)
			elif not _cakti:
				_cakti = true; for k in [cikan, giren]: k.tek("h_cak", 1.2)
			else: cikan.kilit = maxf(0.0, cikan.kilit - dt); giren.kilit = cikan.kilit
			if t >= CAK_AN and t - dt < CAK_AN and ana.ses: ana.ses.cak()
			if t >= 1.05:
				faz = "gir"; t = 0.0; p.position = giren.position; p.rotation.y = PI; p.hiz = Vector3.ZERO; giren.queue_free(); giren = null; p.visible = true
				p.oynat("Atak_Bekleme", 0.0)
		"gir":
			var on := Vector3(koltuk_yeri.x, 0, 37.1); var h := on if cikan.position.z < 36.9 else Vector3(koltuk_yeri.x, 0, koltuk_yeri.z - 0.35)
			var u := _yuru(cikan, h, 3.2, dt)
			if _otur < 0.0 and h != on and u < 0.16:   # koltuğa vardı: kukla kalkar, kulübede oturan figür görünür
				_otur = t; cikan.visible = false
				if koltuk and is_instance_valid(koltuk): koltuk.visible = true
			if (_otur >= 0.0 and t - _otur > 0.7) or t > 6.5: gec()

# sahneyi kapat: kararıp maç kamerasına döner ("Geç" düğmesi de bunu çağırır)
func gec():
	if faz == "" or _bitiyor: return
	_bitiyor = true; if _gec: _gec.visible = false
	_karart(bitir)

func bitir():
	if faz == "": return
	if p and is_instance_valid(p):
		if faz != "gir": p.position = Vector3(yer.x, 0, yer.z)
		p.visible = not p.dis
	for k in [cikan, giren]: if k and is_instance_valid(k): k.queue_free()
	if koltuk and is_instance_valid(koltuk): koltuk.visible = true
	cikan = null; giren = null; p = null; koltuk = null; faz = ""
	_kes = Callable(); _kh = 0.0; if _gec: _gec.visible = false
	if cekim:
		cekim = false; ana.hud.sahne_gizle = false; ana.hud.birak(); ana._kam_otur = true; ana.halka.visible = true
		if ana.durum in ["duran", "baslama"]: ana.durum_sure = maxf(ana.durum_sure, 1.0)   # oyuncu açıya alışsın, sonra top kullanılır

# ── kararma ve kamera ──
func _karart(is_: Callable):
	if _kat == null:
		_kat = CanvasLayer.new(); _kat.layer = 2; add_child(_kat)
		_perde = ColorRect.new(); _perde.color = Color(0.01, 0.015, 0.02, 0.0); _perde.mouse_filter = Control.MOUSE_FILTER_IGNORE; _perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _kat.add_child(_perde)
		var T := preload("res://scripts/tema.gd")
		_gec = Button.new(); _gec.text = "Geç  ▶"; T.dugme_zemin(_gec, T.kutu(Color(0.04, 0.055, 0.07, 0.72), 26, Color(1, 1, 1, 0.35), 24, 8), Color.WHITE, 20, T.Y8)
		_gec.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); _gec.offset_left = -136; _gec.offset_right = -18; _gec.offset_top = 14; _gec.offset_bottom = 66; _gec.visible = false; _gec.pressed.connect(gec); _kat.add_child(_gec)
	_kes = is_; _kh = 1.0
func _ac():   # tam karanlıkta: açı değişir; çok uzaktaki oyuncu çizgiye yakın bir yerden yürümeye başlar
	if faz == "": return
	cekim = true; ana.hud.birak(); ana.hud.sahne_gizle = true; _gec.visible = true; _bak = Vector3.ZERO
	var d: Vector3 = cikan.position - yer; d.y = 0.0
	if faz == "cik" and d.length() > 9.0: cikan.position = yer + d.normalized() * 9.0; cikan.rotation.y = atan2(-d.x, -d.z)
func _process(dt: float):
	if _perde == null or (_ka == _kh and _ka == 0.0): return
	_ka = move_toward(_ka, _kh, dt / 0.2); _perde.color.a = smoothstep(0.0, 1.0, _ka)
	if _ka >= 1.0 and _kh >= 1.0:
		var f := _kes; _kes = Callable(); _kh = 0.0
		if f.is_valid(): f.call()

# main._kamera her karede çağırır; true: bu kare sahnenin
func kamera(k: Camera3D, dt: float) -> bool:
	if not cekim: return false
	if cikan == null or not is_instance_valid(cikan): return false
	ana.halka.visible = false
	var c: Vector3 = cikan.position; var yakin: float = clampf(1.0 - (c.distance_to(yer) - 1.5) / 5.0, 0.0, 1.0) if faz != "gir" else 0.0; yakin = smoothstep(0.0, 1.0, yakin)
	var h := c.lerp(yer + Vector3(-YAN / 2, 0, ARA / 2), yakin) + Vector3(0, lerpf(1.0, 1.15, yakin), 0); var yer2: Vector3
	if faz == "gir": yer2 = c + Vector3(-3.6 * signf(c.x), 2.2, -5.4)
	else: yer2 = (c + Vector3(3.6 * signf(-c.x + 0.01), 1.9, -4.8)).lerp(yer + Vector3(-3.15 * signf(yer.x), 1.65, -0.62), yakin)
	if _bak == Vector3.ZERO: _bak = h; _yer = yer2
	var s := 1.0 - exp(-dt * 3.2); _bak = _bak.lerp(h, s); _yer = _yer.lerp(yer2, s)
	k.position = _yer; k.fov = _fov; k.look_at(_bak)
	if faz == "gir" and p and is_instance_valid(p): p.visible = not p.dis and Vector2(p.position.x - _yer.x, p.position.z - _yer.z).length() > 1.4   # yerine koşarken merceğe girmesin
	return true
