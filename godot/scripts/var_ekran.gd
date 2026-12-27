# ÜÇ BÖLMELİ VAR YAYINI (saha.html #varEkran): solda tekrar / ofsayt çizgisi, sağ üstte hakem monitörün başında, sağ altta VAR odası (dört canlı açı).
# Bütün düzen ekranın ortasındaki 16:9 çerçevede kurulur; zemin kırmızı ya da yöneticinin görseli (reklamPanolari/varArkaPlan).
extends CanvasLayer
const T := preload("res://scripts/tema.gd")
var ana
var acik := false
var etiket := "TEKRAR · YAVAŞ ÇEKİM"
var ark: Texture2D
var ark_renk := Color("#8c0b14")
var _c: Control
var _vp := []        # 0 ana, 1 hakem, 2-5 oda açıları
var _kam := []
var _sira := 0
var _xs := 1.0
var _zs := 1.0

func kur(a):
	ana = a; layer = 2; visible = false
	_c = Control.new(); _c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _c.mouse_filter = Control.MOUSE_FILTER_STOP; _c.draw.connect(_ciz); add_child(_c)

func _kur_vp():
	for i in 6:
		var v := SubViewport.new(); v.render_target_update_mode = SubViewport.UPDATE_DISABLED; v.world_3d = ana.get_viewport().world_3d; v.positional_shadow_atlas_size = 0; add_child(v)
		var k := Camera3D.new(); k.far = 400.0; k.fov = [40.0, 42.0, 40.0, 40.0, 40.0, 40.0][i]; v.add_child(k); k.current = true
		_vp.append(v); _kam.append(k)

func _cer() -> Rect2:
	var s := _c.size; var w := s.x; var h := w * 9.0 / 16.0
	if h > s.y: h = s.y; w = h * 16.0 / 9.0
	return Rect2((s.x - w) / 2.0, (s.y - h) / 2.0, w, h)

func _r(x: float, y: float, w: float, h: float) -> Rect2: var F := _cer(); return Rect2(F.position + F.size * Vector2(x, y), F.size * Vector2(w, h))

func ac(et: String):
	if acik: etiket = et; return
	if _vp.is_empty(): _kur_vp()
	acik = true; visible = true; etiket = et
	var b: Vector3 = ana.top.position; _xs = sign(b.x) if absf(b.x) > 0.1 else 1.0; _zs = sign(b.z) if absf(b.z) > 0.1 else 1.0
	var q: String = ana.ayarlar.al("kalite", "orta"); var o: float = {"dusuk": 0.6, "orta": 0.8, "yuksek": 1.0, "ultra": 1.0}[q] * _c.get_viewport().get_screen_transform().get_scale().x
	var A := _r(0, 0, 0.63, 0.62).size * o; var B := _r(0, 0, 0.285, 0.29).size * o
	for i in 6:
		_vp[i].size = Vector2i(A if i == 0 else (B if i == 1 else B * 0.36)).max(Vector2i(48, 32)); _vp[i].msaa_3d = ana.get_viewport().msaa_3d if i < 2 else Viewport.MSAA_DISABLED
		_vp[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS if i < 2 else SubViewport.UPDATE_ONCE

func kapat():
	if not acik: return
	acik = false; visible = false
	for v in _vp: v.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _process(_dt):
	if not acik: return
	_kam[0].global_transform = ana.kamera.global_transform; _kam[0].fov = ana.kamera.fov
	var hp: Vector3 = ana.hakem.position; var mp := Vector3(4.5, 0, 36.6); var d := hp - mp; d.y = 0; d = d.normalized() if d.length() > 0.05 else Vector3(0, 0, -1)
	_kam[1].position = Vector3(hp.x + d.x * 2.8 - d.z * 1.5, 1.9, hp.z + d.z * 2.8 + d.x * 1.5); _kam[1].look_at(Vector3((hp.x + mp.x) / 2, 1.35, (hp.z + mp.z) / 2))
	var b: Vector3 = ana.top.position   # oda açıları: her karede biri yenilenir (zayıf cihazda yük yarıya iner)
	var P := [[Vector3(_xs * 61.5, 8, b.z * 0.4), 0.6], [Vector3(b.x - _xs * 6, 34, -50), 0.0], [Vector3(b.x + _xs * 8, 3.2, b.z + _zs * 9), 0.9], [Vector3(b.x - _xs * 3.2, 1.5, b.z - _zs * 2.6), 0.8]]
	_sira = (_sira + 1) % 4
	_kam[2 + _sira].position = P[_sira][0]; _kam[2 + _sira].look_at(Vector3(b.x, P[_sira][1], b.z)); _vp[2 + _sira].render_target_update_mode = SubViewport.UPDATE_ONCE
	_c.queue_redraw()

func _yaz(m: String, p: Vector2, fs: int, zemin: Color, renk: Color, orta := 0.0):   # etiket; orta > 0: bu genişlikte şerit
	var g := T.Y8.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var w := orta if orta > 0.0 else g + fs
	_c.draw_rect(Rect2(p, Vector2(w, fs * 1.55)), zemin); _c.draw_string(T.Y8, p + Vector2((w - g) / 2.0, fs * 1.13), m, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, renk)

func _ciz():
	var F := _cer(); var u := F.size.y / 600.0
	_c.draw_rect(Rect2(Vector2.ZERO, _c.size), ark_renk)
	if ark != null:
		var ts := ark.get_size(); var k := maxf(F.size.x / ts.x, F.size.y / ts.y); var ks := F.size / k; _c.draw_texture_rect_region(ark, F, Rect2((ts - ks) / 2.0, ks))
	else:
		for i in 7: _c.draw_colored_polygon(PackedVector2Array([Vector2(i * 240 - 90, 0) * u, Vector2(i * 240 + 20, 0) * u, Vector2(i * 240 - 220, 600) * u, Vector2(i * 240 - 330, 600) * u]), Color(1, 1, 1, 0.035))
	# başlık: ev [VAR İNCELEMESİ] – deplasman
	var fs := int(24 * u); var x := F.end.x - F.size.x * 0.03; var y := F.position.y + F.size.y * 0.095
	var dn := "– " + String(ana.dep_tam).replace("i", "İ").to_upper(); var en := String(ana.ev_tam).replace("i", "İ").to_upper();
	x -= T.Y9.get_string_size(dn, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; _c.draw_string(T.Y9, Vector2(x, y), dn, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	var vs := int(18 * u); var vw := T.Y9.get_string_size("VAR İNCELEMESİ", HORIZONTAL_ALIGNMENT_LEFT, -1, vs).x + 20 * u; x -= vw + 12 * u
	_c.draw_rect(Rect2(x, y - 24 * u, vw, 32 * u), Color.WHITE); _c.draw_string(T.Y9, Vector2(x + 10 * u, y - 2 * u), "VAR İNCELEMESİ", HORIZONTAL_ALIGNMENT_LEFT, -1, vs, Color("#8c0b14"))
	x -= T.Y9.get_string_size(en, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12 * u; _c.draw_string(T.Y9, Vector2(x, y), en, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	var A := _r(0.03, 0.16, 0.63, 0.62); var B := _r(0.685, 0.16, 0.285, 0.29); var O := _r(0.685, 0.49, 0.285, 0.29); var es := int(14 * u)
	for r in [A, B, O]: _c.draw_rect(r.grow(2.0 * u), Color(1, 1, 1, 0.9))
	_c.draw_texture_rect(_vp[0].get_texture(), A, false); _c.draw_texture_rect(_vp[1].get_texture(), B, false)
	_yaz(etiket, A.position, es, Color("#e2a32b"), Color("#151515")); _yaz("HAKEM · SAHA KENARI MONİTÖRÜ", Vector2(B.position.x, B.end.y - es * 1.55), es, Color(1, 1, 1, 0.92), Color("#111111"), B.size.x)
	# VAR odası
	_c.draw_rect(O, Color("#11161d")); var m := O.size.x / 420.0; var o := O.position; var oy := O.size.y / 250.0
	for i in 6: _c.draw_rect(Rect2(o + Vector2(i * 74 * m, 0), Vector2(2 * m, O.size.y * 0.55)), Color(1, 1, 1, 0.06))
	for e in [[4, 150, 40, 150, 90, "TERS AÇI"], [2, 40, 70, 90, 56, "ARKA"], [3, 318, 70, 90, 56, "TAKTİK"], [5, 70, 140, 64, 40, "YAKIN"], [0, 160, 150, 64, 40, "TEKRAR"], [3, 250, 150, 64, 40, "GENİŞ"]]:
		var r := Rect2(o + Vector2(e[1] * m, e[2] * oy), Vector2(e[3] * m, e[4] * oy)); _c.draw_rect(r.grow(3 * m), Color.BLACK); _c.draw_texture_rect(_vp[e[0]].get_texture(), r, false); _c.draw_rect(r, Color(0.47, 0.75, 1.0, 0.08))
		_c.draw_string(T.Y8, r.position + Vector2(3, 8.5 * u), e[5], HORIZONTAL_ALIGNMENT_LEFT, -1, int(8 * u), Color.WHITE)
	_c.draw_rect(Rect2(o + Vector2(0, O.size.y * 0.78), Vector2(O.size.x, O.size.y * 0.22)), Color("#2b323c"))
	for p in [[95, 200], [190, 205], [285, 205], [370, 200]]:
		_c.draw_circle(o + Vector2(p[0] * m, (p[1] - 22) * oy), 13 * m, Color("#0a0d11"), true, -1, true); _c.draw_rect(Rect2(o + Vector2((p[0] - 20) * m, (p[1] - 10) * oy), Vector2(40 * m, 40 * oy)).intersection(O), Color("#0a0d11"))
	_yaz("VAR ODASI", Vector2(O.position.x, O.end.y - es * 1.55), es, Color.WHITE, Color("#111111"), O.size.x)
	# karar bandı
	if ana.hud.var_bant != "":
		var bs := int(24 * u); var as_ := int(16 * u); var bw := maxf(T.Y9.get_string_size(ana.hud.var_bant, HORIZONTAL_ALIGNMENT_LEFT, -1, bs).x, T.Y7.get_string_size(ana.hud.var_alt, HORIZONTAL_ALIGNMENT_LEFT, -1, as_).x) + 110 * u
		var br := Rect2(F.position.x + F.size.x * 0.03, F.position.y + F.size.y * 0.83, bw, 68 * u); _c.draw_rect(br, Color(0.04, 0.05, 0.08, 0.92)); _c.draw_rect(Rect2(br.position, Vector2(74 * u, br.size.y)), ana.hud.var_renk)
		_c.draw_string(T.Y9, br.position + Vector2(0, 43 * u), "VAR", HORIZONTAL_ALIGNMENT_CENTER, 74 * u, int(23 * u), Color.WHITE)
		_c.draw_string(T.Y9, br.position + Vector2(88 * u, 31 * u), ana.hud.var_bant, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, Color.WHITE); _c.draw_string(T.Y7, br.position + Vector2(88 * u, 55 * u), ana.hud.var_alt, HORIZONTAL_ALIGNMENT_LEFT, -1, as_, Color(1, 1, 1, 0.75))
