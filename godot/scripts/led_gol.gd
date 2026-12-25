# TRİBÜN BANDI GOL ANİMASYONU (saha.html ledGol): önce "MÜKEMMEL BİR GOL - TAKIM", sonra golcünün fotoğrafı ve adı. Arka planda yöneticinin
# videosu (sahaGorunum/golAnim/{stat}.video) ya da takım renginde nabız. Yazı da yöneticiden gelebilir (golAnim/{stat}.yazi).
extends Control
const T := preload("res://scripts/tema.gd")
var renk := Color.RED
var renk2 := Color.WHITE
var yazi := "MÜKEMMEL BİR GOL"
var ad := ""
var takim := ""
var foto: Texture2D
var akis            # medya.gd Akis
var f1 := 5.0
var f2 := 5.0
var t := -1.0

func basla(): t = 0.0; queue_redraw()
func _sigdir(m: String, en: float, boy: int) -> int:
	while boy > 14 and T.Y9.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > en: boy -= 2
	return boy
func _yaz(m: String, x: float, y: float, b: int, r: Color):   # x: orta, y: dikey orta
	var g := T.Y9.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, b).x; var p := Vector2(x - g / 2.0, y + b * 0.36)
	draw_string_outline(T.Y9, p, m, HORIZONTAL_ALIGNMENT_LEFT, -1, b, 6, Color(0, 0, 0, 0.6 * r.a)); draw_string(T.Y9, p, m, HORIZONTAL_ALIGNMENT_LEFT, -1, b, r)
func _draw():
	if t < 0.0: return
	var w := size.x; var h := size.y; var z := t
	if akis != null and akis.doku != null:
		var ts: Vector2 = akis.doku.get_size(); var k := maxf(w / ts.x, h / ts.y); var ks := Vector2(w, h) / k; draw_texture_rect_region(akis.doku, Rect2(0, 0, w, h), Rect2((ts - ks) / 2.0, ks)); draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.28))
	else:
		draw_rect(Rect2(0, 0, w, h), renk); draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.18 + (0.5 + 0.5 * sin(z * 8.0)) * 0.22)); var ky := fmod(z * 90.0, 48.0); var x := -48.0
		while x < w + 48.0: draw_colored_polygon(PackedVector2Array([Vector2(x + ky, 0), Vector2(x + ky + 15, 0), Vector2(x + ky - 7, h), Vector2(x + ky - 22, h)]), Color(renk2, 0.28)); x += 48.0
	draw_rect(Rect2(0, 0, w, 4), renk2); draw_rect(Rect2(0, h - 4, w, 4), renk2)
	if t < f1:
		var gr := minf(1.0, t / 0.6); var m := yazi + (" - " + takim if takim != "" else ""); var b := int(_sigdir(m, w - 50, int(h * 0.5)) * (1.0 + 0.04 * sin(z * 10.0)))
		_yaz(m, w / 2.0 + (1.0 - gr) * w, h / 2.0, b, Color.WHITE if int(z * 4.0) % 2 == 1 else Color("#ffe27a"))
	else:
		var e := 1.0 - pow(1.0 - minf(1.0, (t - f1) / 0.6), 3.0); var fs := h - 14.0; var bs := 15.0; var a := ad if ad != "" else "GOOOL!"; var alt := "GOL" + (" · " + takim if takim != "" else ""); var fv := foto != null
		var am := w - 70 - (fs + bs if fv else 0.0); var b2 := _sigdir(a, am, int(h * 0.46)); var mg := maxf(T.Y9.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, b2).x, minf(am, T.Y9.get_string_size(alt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.2)).x)); var gx := (w - (fs + bs if fv else 0.0) - mg) / 2.0
		if fv:
			var m := Vector2(gx + fs / 2.0 - (1.0 - e) * 60.0, h / 2.0); var P := PackedVector2Array(); var U := PackedVector2Array(); var o := foto.get_size(); var kk := minf(o.x, o.y)
			for i in 40: var v := Vector2.from_angle(TAU * i / 40.0); P.append(m + v * fs / 2.0); U.append((Vector2(o.x / 2.0, kk / 2.0) + v * kk / 2.0) / o)
			draw_circle(m, fs / 2.0 + 2.5, Color(renk2, e), true, -1, true); draw_colored_polygon(P, Color(1, 1, 1, e), U, foto)
		var tx := gx + (fs + bs if fv else 0.0) + mg / 2.0 + (1.0 - e) * 80.0; _yaz(a, tx, h * 0.42, b2, Color(1, 1, 1, e)); _yaz(alt, tx, h * 0.8, int(h * 0.2), Color(1.0, 0.886, 0.478, e))
	draw_rect(Rect2(0, 0, 5, h), Color(0, 0, 0, 0.55)); draw_rect(Rect2(w - 5, 0, 5, h), Color(0, 0, 0, 0.55))
	for i in 18: draw_rect(Rect2(fmod(i * 48.0 + z * 130.0 * (1 + i % 3), w), fposmod(i * 18.0 + sin(z * 5.0 + i) * 13.0 + 20.0, h), 2, 2), Color(1, 0.94, 0.7, 0.35 + 0.6 * absf(sin(z * 12.0 + i))))
