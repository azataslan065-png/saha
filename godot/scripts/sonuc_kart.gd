# SONUÇ GÖRSELİ (saha.html macSonucGorsel): 1080×1080 paylaşım kartı — saha çizgileri, takım renkleri, tür/hafta, skor, penaltılar, golcüler, maçın oyuncusu
extends Control
const T = preload("res://scripts/tema.gd")
const W := 1080.0
var v := {}
func _yz(m: String, x: float, y: float, b: int, r: Color, f: Font):   # ortalı yazı (y: dikey orta)
	draw_string(f, Vector2(x - T.gen(f, m, b) / 2.0, y + b * 0.36), m, HORIZONTAL_ALIGNMENT_LEFT, -1, b, r)
func _serit(renk: Color, sag: bool):
	var a := Color(renk, 0.55); var z := Color(renk, 0.0); var x0 := W if sag else 0.0; var x1 := W - 420.0 if sag else 420.0
	draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, W), Vector2(x0, W)]), PackedColorArray([a, z, z, a]))
func _draw():
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(W, 0), Vector2(W, W), Vector2(0, W)]), PackedColorArray([Color("#0b1a12"), Color("#0b1a12"), Color("#06100b"), Color("#06100b")]))
	var c := Color(1, 1, 1, 0.06); draw_rect(Rect2(60, 60, W - 120, W - 120), c, false, 6); draw_line(Vector2(60, W / 2), Vector2(W - 60, W / 2), c, 6); draw_arc(Vector2(W / 2, W / 2), 150, 0, TAU, 96, c, 6, true)
	_serit(Color(String(v.evRenk)), false); _serit(Color(String(v.depRenk)), true)
	_yz(String({"lig": "LİG MAÇI", "arkadas": "ARKADAŞ MAÇI", "ai": "YAPAY ZEKÂ MAÇI"}.get(v.tur, "MAÇ")) + ((" · %d. HAFTA" % int(v.hafta)) if v.tur == "lig" and v.get("hafta") else "") + " · MAÇ SONU", W / 2, 140, 34, Color(1, 1, 1, 0.7), T.Y7)
	for x in [[v.ev, W / 4 + 10], [v.dep, W * 0.75 - 10]]:
		var b := 58
		while T.gen(T.Y8, String(x[0]), b) > 420.0 and b > 26: b -= 2
		_yz(String(x[0]), x[1], 300, b, Color.WHITE, T.Y8)
	_yz("%d - %d" % [v.evSkor, v.depSkor], W / 2, 500, 250, Color.WHITE, T.Y9)
	if v.has("pen"): _yz("Penaltılar %d - %d" % [v.pen[0], v.pen[1]], W / 2, 640, 40, Color("#f2c230"), T.Y8)
	for x in [[v.evGol, W / 4 + 10], [v.depGol, W * 0.75 - 10]]:
		for i in mini(x[0].size(), 6): _yz(String(x[0][i]), x[1], 720 + i * 46, 34, Color(1, 1, 1, 0.88), T.Y6)
	if v.has("mvp"): _yz("Maçın oyuncusu: %s (%.1f)" % [v.mvp.ad, float(v.mvp.p)], W / 2, 970, 38, Color("#f2c230"), T.Y8)
	var d := Time.get_datetime_dict_from_system(); _yz("SAHA · %02d.%02d.%04d%s" % [d.day, d.month, d.year, (" · " + String(v.sahip)) if String(v.sahip) != "" else ""], W / 2, 1030, 26, Color(1, 1, 1, 0.45), T.Y6)
static func uret(ust: Node, veri_: Dictionary) -> Image:
	var vp := SubViewport.new(); vp.size = Vector2i(1080, 1080); vp.disable_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; ust.add_child(vp)
	var k = load("res://scripts/sonuc_kart.gd").new(); k.v = veri_; k.size = Vector2(W, W); vp.add_child(k)
	await ust.get_tree().process_frame; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image(); vp.queue_free(); return im
