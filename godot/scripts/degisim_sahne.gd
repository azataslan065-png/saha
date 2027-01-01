extends Node3D
# OYUNCU DEĞİŞİKLİĞİ SAHNESİ (v1.1.0; saha.html degisimAnimAdim taşındı + Model Üretme "çak" hareketi):
#   cik: çıkan oyuncu çizgiye koşar, giren çizgide bekler, dördüncü hakem tabelayı kaldırır → cak: iki oyuncu sağ elle çakar →
#   gir: giren yerine koşar, çıkan kulübeye gidip boş koltuğa oturur. Sahne sürerken duran top kullanılmaz, oyun sonra başlar.
# Kullanıcı kuralı: maçta seçili kamera açısı kendiliğinden değişmez; sahne ana kamera yerine köşede küçük yayın penceresinde görünür.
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
var _kat: CanvasLayer; var _kutu: Control; var _vp: SubViewport; var _kam: Camera3D; var _bak := Vector3.ZERO

func aktif() -> bool: return faz == "cik" or faz == "cak"     # oyun bu sürede bekler
func suruyor() -> bool: return faz != ""

func _kukla(o, no: String) -> Node3D:
	var k = Oyuncu.new(); k.takim = o.takim; k.no = o.no; k.mevki = o.mevki; k.forma_no = no; k.serbest = true; add_child(k)
	k.kur(o._eski_sahne, o._renkler); k.hiz_kat = 1.0; return k

# çağrıldığında kimlik değişmiş olmalı; eski_no: çıkanın numarası
func basla(o, eski_no: String):
	bitir(); p = o; t = 0.0; _cakti = false; faz = "cik"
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
	_sakla(true); _pencere(); _kamera(1.0)

func _sakla(s: bool):
	p.visible = not s
	if s: p.hiz = Vector3.ZERO; p.kilit = 0.0; p.position = giren.position if giren else yer; p.rotation.y = PI

func _yuru(k, hedef: Vector3, hiz: float, dt: float) -> float:
	var d: Vector3 = hedef - k.position; d.y = 0; var u := d.length()
	k.kos = hiz > 7.0; k.surus(dt, d.normalized() * minf(hiz, maxf(u * 3.0, 0.9)) if u > 0.12 else Vector3.ZERO, false); return u

func adim(dt: float):
	if faz == "": return
	t += dt
	if p == null or not is_instance_valid(p) or p.dis or not ana.durum in ["duran", "baslama", "oyun"] or (aktif() and ana.durum == "oyun"): bitir(); return   # oyun başladıysa oyuncu hemen serbest kalır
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
			if (h != on and u < 0.16) or t > 8.0: bitir()
	if faz != "": _kamera(dt)

func bitir():
	if faz == "": return
	if p and is_instance_valid(p):
		if aktif(): p.position = Vector3(yer.x, 0, yer.z)
		p.visible = not p.dis
	for k in [cikan, giren]: if k and is_instance_valid(k): k.queue_free()
	if koltuk and is_instance_valid(koltuk): koltuk.visible = true
	cikan = null; giren = null; p = null; koltuk = null; faz = ""
	if _kutu and _kutu.visible:
		var tw := _kutu.create_tween(); tw.tween_property(_kutu, "modulate:a", 0.0, 0.25); tw.tween_callback(func(): if faz == "": _kutu.visible = false; _vp.render_target_update_mode = SubViewport.UPDATE_DISABLED)

# ── köşedeki yayın penceresi ──
func _pencere():
	if _kat == null:
		_kat = CanvasLayer.new(); _kat.layer = 3; add_child(_kat)
		_kutu = Control.new(); _kutu.mouse_filter = Control.MOUSE_FILTER_IGNORE; _kat.add_child(_kutu)
		_vp = SubViewport.new(); _vp.size = Vector2i(512, 288); _vp.positional_shadow_atlas_size = 0; _vp.world_3d = ana.get_world_3d(); _kutu.add_child(_vp)
		_kam = Camera3D.new(); _kam.fov = 38.0; _kam.far = 220.0; _vp.add_child(_kam); _kam.current = true
		var r := TextureRect.new(); r.texture = _vp.get_texture(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new(); sm.shader = Shader.new(); sm.shader.code = "shader_type canvas_item;\nuniform vec2 boy=vec2(288.0,162.0);uniform float y=14.0;\nvoid fragment(){vec2 p=abs(UV-0.5)*boy-boy*0.5+y;float d=length(max(p,vec2(0.0)))+min(max(p.x,p.y),0.0)-y;vec3 c=texture(TEXTURE,UV).rgb;c=mix(c,vec3(1.0),0.28*smoothstep(-2.2,-1.2,d));COLOR=vec4(c,1.0-smoothstep(-1.0,0.0,d));}"; r.material = sm; _kutu.add_child(r)
	_kutu.size = Vector2(288, 162); _kutu.position = Vector2(14, 66); _kutu.visible = true; _kutu.modulate.a = 0.0; _vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_kutu.create_tween().tween_property(_kutu, "modulate:a", 1.0, 0.25); _bak = Vector3.ZERO
func _kamera(dt: float):
	if _kam == null or cikan == null: return
	var c: Vector3 = cikan.position; var yakin: float = clampf(1.0 - (c.distance_to(yer) - 1.5) / 5.0, 0.0, 1.0) if faz != "gir" else 0.0
	var h := c.lerp(yer + Vector3(-YAN / 2, 0, ARA / 2), yakin) + Vector3(0, lerpf(1.0, 1.25, yakin), 0)
	var k := (c + Vector3(3.2 * signf(-c.x + 0.01), 1.9, -4.4)).lerp(yer + Vector3(-3.1 * signf(yer.x), 1.65, -0.9), yakin) if faz != "gir" else c + Vector3(-2.6 * signf(c.x), 1.9, -4.6)
	if _bak == Vector3.ZERO: _bak = h; _kam.position = k
	var s := 1.0 - exp(-dt * 4.0); _bak = _bak.lerp(h, s); _kam.position = _kam.position.lerp(k, s); _kam.look_at(_bak)
