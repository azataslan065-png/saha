# GOL KLİBİ (saha.html golKlibiKaydet): maç sonu ekranındaki gol düğmesi golü mp4 olarak kaydeder. Akış: pozisyonun canlısı → altıgen geçiş →
# üç açıdan yavaş tekrar. Görüntü ayrı bir pencerede kare kare çizilir (telefon yavaş olsa da video akıcıdır). Yalnız cihazda üretilir.
extends Node
const Medya := preload("res://scripts/medya.gd")
const T := preload("res://scripts/tema.gd")
const FPS := 30
var ana
var suruyor := false
var _v1: SubViewport   # sahne + yazılar
var _v2: SubViewport   # NV12
var _kam: Camera3D
var _ust: Control
var _gec: ColorRect
var _nv: ShaderMaterial

func kur(a): ana = a; process_mode = Node.PROCESS_MODE_ALWAYS

func _kur_vp():
	var W: int = Medya.Kayit.W; var H: int = Medya.Kayit.H
	_v2 = SubViewport.new(); _v2.size = Vector2i(W / 4, H * 3 / 2); _v2.disable_3d = true; _v2.transparent_bg = true; _v2.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(_v2)
	_v1 = SubViewport.new(); _v1.size = Vector2i(W, H); _v1.world_3d = ana.get_viewport().world_3d; _v1.msaa_3d = Viewport.MSAA_2X; _v1.render_target_update_mode = SubViewport.UPDATE_DISABLED; _v2.add_child(_v1)
	_kam = Camera3D.new(); _kam.far = 600.0; _v1.add_child(_kam); _kam.current = true
	_ust = Control.new(); _ust.size = Vector2(W, H); _ust.draw.connect(_ust_ciz); _v1.add_child(_ust)
	_gec = ColorRect.new(); _gec.size = Vector2(W, H); var gm := ShaderMaterial.new(); gm.shader = load("res://scripts/gecis.gdshader"); gm.set_shader_parameter("tip", 5); gm.set_shader_parameter("en", float(W) / H); _gec.material = gm; _gec.visible = false; _v1.add_child(_gec)
	var r := ColorRect.new(); r.size = Vector2(_v2.size); _nv = ShaderMaterial.new(); _nv.shader = load("res://scripts/nv12.gdshader"); _nv.set_shader_parameter("kaynak", _v1.get_texture()); _nv.set_shader_parameter("boy", Vector2(W, H)); r.material = _nv; _v2.add_child(r)

var _an := {}
func _ust_ciz():
	var u := 1.0; var x := 36.0; var y := 32.0
	for i in 2:
		var g := T.Y9.get_string_size(_an.kod[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 34; if i == 1: x += 0
		_ust.draw_rect(Rect2(x, y, g, 52), _an.renk[i]); _ust.draw_string(T.Y9, Vector2(x + 17, y + 37), _an.kod[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, _an.yazi[i]); x += g
		if i == 0:
			var s := "%d - %d" % [_an.skor[0], _an.skor[1]]; var sg := T.Y9.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 36
			_ust.draw_rect(Rect2(x, y, sg, 52), Color(0.03, 0.045, 0.06, 0.92)); _ust.draw_string(T.Y9, Vector2(x + 18, y + 38), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE); x += sg
	var m := "%s  %d'" % [_an.ad if _an.ad != "" else "GOL", _an.dk]; var w := T.Y9.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x; var h: float = Medya.Kayit.H
	_ust.draw_rect(Rect2(36, h - 98, w + 118, 62), Color(0.03, 0.045, 0.06, 0.88)); _ust.draw_rect(Rect2(36, h - 98, 8, 62), Color("#ffd84a")); _ust.draw_string(T.Y9, Vector2(60, h - 55), "GOL", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#ffd84a")); _ust.draw_string(T.Y9, Vector2(132, h - 55), m, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)

# Klibi kaydeder; ilerleme(0..1). Dönen: dosya adı ("" başarısız)
func kaydet(an: Dictionary, ilerleme: Callable) -> String:
	if suruyor or not Medya.kayit_var() or an.kayit.size() < 20: return ""
	suruyor = true; _an = an
	if _v1 == null: _kur_vp()
	if ana.toren != null and ana.toren.aktif: ana.toren.bitis = Callable(); ana.toren.bitir()
	var eski: Array = ana._kayit; ana._kayit = an.kayit
	var hv: bool = ana.halka.visible; ana.halka.visible = false
	var son: float = an.kayit.size() - 1.0; var K: float = ana.KAYIT_HZ
	var canli := int(son / K * FPS); var dur := 8; var gecis := 32; var tb := maxf(0.0, son - 3.6 * K); var tn := int((son - tb) / (K * 0.5) * FPS); var bekle := 18
	var top_ := canli + dur + gecis / 2 + tn + bekle
	var yol := OS.get_user_data_dir() + "/klip.mp4"; var kay = Medya.Kayit.new(); kay.fps = FPS
	var ok: bool = kay.baslat(yol, _ses_karistir(top_, canli, canli + dur + gecis / 2), ana.ses.HZ)
	_nv.set_shader_parameter("semi", kay.semi)
	var tt: Vector3 = an.kayit[int(son)].t; var xs: float = signf(tt.x) if absf(tt.x) > 0.01 else 1.0; var zs: float = signf(tt.z) if absf(tt.z) > 0.01 else 1.0
	var kp := Vector3(clampf(an.kayit[0].t.x, -46, 46), 14.5, 39.0); var kb := Vector3(kp.x, 0, -2); var once := -1; var t0 := Time.get_ticks_msec()
	_v1.size = Vector2i(kay.W, kay.H); (_gec.material as ShaderMaterial).set_shader_parameter("r1", an.renk[an.gi]); (_gec.material as ShaderMaterial).set_shader_parameter("r2", an.yazi[an.gi])
	for i in top_:
		if not ok: break
		var kf: float; var gi := i - canli - dur
		if i < canli + dur + gecis / 2:
			kf = minf(son, float(i) / FPS * K); ana._kayit_kare(kf, once, 1.0)
			var tp: Vector3 = ana.top.position; var yk := clampf((tp.z - 18.0) / 16.0, 0.0, 1.0); var h := Vector3(clampf(tp.x, -46, 46), 0, clampf(tp.z, -30, 34))
			kp = kp.lerp(Vector3(h.x, 13.0 + yk * 5.5, 36.0 + yk * 5.0), 0.075); kb = kb.lerp(Vector3(h.x, 0, h.z * 0.8 - 2.0 + yk * 2.0), 0.09)
			_kam.position = kp; _kam.fov = 27.0 + yk * 3.0; _kam.look_at(kb)
		else:
			kf = minf(son, tb + float(i - canli - dur - gecis / 2) / FPS * K * 0.5); ana._kayit_kare(kf, once, 0.5)
			var A: Array = ana._tekrar_aci((kf - tb) / maxf(1.0, son - tb + 1.0), xs, zs, ana.top.position); _kam.position = A[0]; _kam.fov = A[2]; _kam.look_at(A[1])
		once = int(kf); _gec.visible = gi >= 0 and gi < gecis
		if _gec.visible: (_gec.material as ShaderMaterial).set_shader_parameter("p", float(gi) / gecis)
		_v1.render_target_update_mode = SubViewport.UPDATE_ONCE; _v2.render_target_update_mode = SubViewport.UPDATE_ONCE; _ust.queue_redraw()
		await RenderingServer.frame_post_draw
		var im: Image = _v2.get_texture().get_image(); if im == null: ok = false; break
		if im.get_format() != Image.FORMAT_RGBA8: im.convert(Image.FORMAT_RGBA8)
		ok = kay.kare(im.get_data())
		if i % 6 == 0: ilerleme.call(float(i) / top_)
		await get_tree().process_frame
	if ok: ok = kay.bitir()
	ana._kayit = eski; suruyor = false; ana.halka.visible = hv; _v1.render_target_update_mode = SubViewport.UPDATE_DISABLED; _v2.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("KLIP kare=%d ok=%s hata=%s sure=%.1f sn boyut=%d" % [top_, ok, kay.hata, (Time.get_ticks_msec() - t0) / 1000.0, FileAccess.get_file_as_bytes(yol).size() if FileAccess.file_exists(yol) else 0])
	if not ok: ana.hizmet.kayit("saha_grafik", "uyari", "golKlibi: " + kay.hata, {}); return ""
	var ad := "SAHA_gol_%s_%d_%s.mp4" % [_sade(an.ad), an.dk, Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_").substr(4, 9)]
	for d in [OS.get_system_dir(OS.SYSTEM_DIR_MOVIES), OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), OS.get_user_data_dir()]:
		if d != "" and DirAccess.copy_absolute(yol, d.path_join(ad)) == OK: DirAccess.remove_absolute(yol); return ad
	return ""

static func _sade(a: String) -> String:
	var o := ""; for c in a.replace("ı", "i").replace("ş", "s").replace("ğ", "g").replace("ç", "c").replace("ö", "o").replace("ü", "u").replace("İ", "I").replace("Ş", "S").replace("Ç", "C").replace("Ö", "O").replace("Ü", "U").replace("Ğ", "G"): if c.is_valid_identifier() or c.is_valid_int(): o += c
	return o if o != "" else "gol"

func _pcm(k: String) -> PackedByteArray:
	var w = ana.ses._b.get(k); return w.data if w is AudioStreamWAV and w.format == AudioStreamWAV.FORMAT_16_BITS and not w.stereo else PackedByteArray()

func _ses_karistir(kare: int, gol: int, tek: int) -> PackedByteArray:   # tribün uğultusu + golde ağ ve alkış + tekrarda kısık
	var hz: int = ana.ses.HZ; var n := int(float(kare) / FPS * hz); var o := PackedByteArray(); o.resize(n * 2); var tr := _pcm("tribun"); var al := _pcm("alkis_40"); var ag := _pcm("ag"); var g0 := int(float(gol) / FPS * hz); var g1 := int(float(tek) / FPS * hz); var sn := n - int(0.7 * hz)
	var tn := tr.size() / 2; var an := al.size() / 2; var gn := ag.size() / 2
	for i in n:
		var v := 0.0; var sol := 1.0 if i < sn else maxf(0.0, 1.0 - float(i - sn) / (0.7 * hz))
		if tn > 0: v += tr.decode_s16(i % tn * 2) * (0.75 if i < g1 else 0.5)
		var a := i - g0
		if a >= 0:
			if a < gn: v += ag.decode_s16(a * 2) * 0.8
			if a < an: v += al.decode_s16(a * 2) * 0.9
		var b := i - sn + int(0.2 * hz); if b >= 0 and b < gn: v += ag.decode_s16(b * 2) * 0.6
		o.encode_s16(i * 2, int(clampf(v * sol, -32000.0, 32000.0)))
	return o
