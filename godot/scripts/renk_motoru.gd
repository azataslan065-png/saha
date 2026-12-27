# RENK ARAMA MOTORU (ortak.js searchColor / premiumizeColor / extractPaletteFromImage): 597 renk adı, sıfat + renk birleşimi, hex ve rgb
extends RefCounted
const SIFAT := {"koyu": -0.35, "dark": -0.35, "acik": 0.35, "light": 0.35, "parlak": 0.2, "bright": 0.2, "soluk": -0.15, "pale": 0.3, "pastel": 0.4, "derin": -0.25, "deep": -0.25}
static var _s := {}
static var _kat := []
static func _yukle():
	if not _s.is_empty(): return
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/renkler.json")); _kat = j.kat
	for k in j.sozluk: _s[duz(k)] = String(j.sozluk[k])
static func kategoriler() -> Array: _yukle(); return _kat
static func duz(q: String) -> String:
	q = q.replace("İ", "i̇").to_lower().strip_edges()
	for x in [["ı", "i"], ["ş", "s"], ["ğ", "g"], ["ü", "u"], ["ö", "o"], ["ç", "c"]]: q = q.replace(x[0], x[1])
	return q
static func rgb(h: String) -> Vector3:
	h = h.trim_prefix("#")
	if h.length() == 3: h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2]
	return Vector3(h.substr(0, 2).hex_to_int(), h.substr(2, 2).hex_to_int(), h.substr(4, 2).hex_to_int())
static func hex(v: Vector3) -> String: return "#%02x%02x%02x" % [int(clampf(floorf(v.x + 0.5), 0, 255)), int(clampf(floorf(v.y + 0.5), 0, 255)), int(clampf(floorf(v.z + 0.5), 0, 255))]
static func ara(q: String) -> String:   # "" = bulunamadı
	_yukle(); q = q.strip_edges(); if q == "": return ""
	var h := q.trim_prefix("#")
	if (h.length() == 3 or h.length() == 6) and h.is_valid_hex_number(): return hex(rgb(h))
	var re := RegEx.create_from_string("(?i)rgb\\(\\s*(\\d+)\\s*,\\s*(\\d+)\\s*,\\s*(\\d+)").search(q)
	if re: return hex(Vector3(int(re.get_string(1)), int(re.get_string(2)), int(re.get_string(3))))
	var n := duz(q); var kel := n.split(" ", false); var mod := 0.0; var tb := n
	if kel.size() > 1 and SIFAT.has(kel[0]): mod = SIFAT[kel[0]]; tb = " ".join(kel.slice(1))
	var v: String = _s.get(tb, _s.get(n, ""))
	if v == "": v = _birlesik(tb)
	if v == "":
		var en := 0
		for k in _s: if (tb.contains(k) or k.contains(tb)) and k.length() > en: en = k.length(); v = _s[k]
	if v == "": return ""
	if mod != 0.0: var c := rgb(v); v = hex(c + (Vector3(255, 255, 255) - c) * mod if mod >= 0.0 else c * (1.0 + mod))
	return v
static func _birlesik(q: String) -> String:   # "süt beyazı", "gece mavisi"
	var w := q.split(" ", false); if w.size() < 2: return ""
	var s: String = w[-1]
	for x in [["sonu", ""], ["ligi", ""]]: if s.ends_with(x[0]): s = s.trim_suffix(x[0]); break
	for x in [["beyazi", "beyaz"], ["mavisi", "mavi"], ["yesili", "yesil"], ["kirmizisi", "kirmizi"], ["moru", "mor"], ["sarisi", "sari"], ["pembesi", "pembe"], ["grisi", "gri"], ["turuncusu", "turuncu"], ["kahvesi", "kahve"]]:
		if s.ends_with(x[0]): s = s.trim_suffix(x[0]) + x[1]
	for x in ["rengi", "tonu"]: if s.ends_with(x): s = s.trim_suffix(x); break
	var t: String = _s.get(s, _s.get(w[-1], "")); if t == "": return ""
	var n: String = _s.get(" ".join(w.slice(0, w.size() - 1)), "")
	return hex(rgb(t).lerp(rgb(n), 0.35)) if n != "" else t
static func premium(h: String) -> String:
	if h == "": return h
	var c := rgb(h); var o := (c.x + c.y + c.z) / 3.0; return hex(Vector3(o, o, o) + (c - Vector3(o, o, o)) * 1.25 + Vector3(12, 6, 0))
static func gorselden(im: Image, n := 3) -> Array:   # baskın renkler: kaba kutulara sayım, birbirine yakın olanlar atlanır
	im = im.duplicate(); if im.is_compressed(): im.decompress()
	im.resize(64, 64, Image.INTERPOLATE_BILINEAR); im.convert(Image.FORMAT_RGBA8); var h := {}
	for y in 64:
		for x in 64:
			var c := im.get_pixel(x, y); if c.a < 0.5: continue
			var k := Vector3i(int(c.r * 7.99), int(c.g * 7.99), int(c.b * 7.99)); var e: Array = h.get(k, [0, Vector3.ZERO]); e[0] += 1; e[1] += Vector3(c.r, c.g, c.b) * 255.0; h[k] = e
	var l := h.values(); l.sort_custom(func(a, b): return a[0] > b[0]); var o := []
	for e in l:
		var v: Vector3 = e[1] / e[0]
		if o.all(func(z): return z.distance_to(v) > 60.0): o.append(v)
		if o.size() >= n: break
	return o.map(func(v): return hex(v))
