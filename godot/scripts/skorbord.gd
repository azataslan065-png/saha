extends Control
# SKORBORD v1.1.0 (AZAT, 1 Oca 2027): tek satır verev gövde; bütün etiketler gövdenin en soluna hizalı.
# Baskı grafiği, maç çizgisi, çizgideki simgeler ve seken top YOK (AZAT, 23:26-23:49: "onu da kaldır", "topu da kaldır").
# Gol ve değişiklik 7. öneriden (sayı yukarı yuvarlanır, çıkan ve giren yan yana), kart / VAR / uzatma 3. öneriden (verev şerit).
# Oyun yalnız hud alanlarını yazar (kod, skor_s, dakika, ek_metin, gol_bant, deg_bant, var_*); bu düğüm değişimi görüp oynatır.
const T := preload("res://scripts/tema.gd")
const EG := 0.262              # yatıklık: 1 birim yükseklikte kayma
const UST := 38.0; const KW := 68.0; const SW := 90.0; const TW := 76.0; const SH := 32.0
const KOYU := Color("#0b1118"); const KOYU2 := Color("#16212c"); const SARI := Color("#ffcf33"); const KIRMIZI := Color("#d8443a"); const YESIL := Color("#1f9d63"); const MOR := Color("#5b3fd1"); const CAM := Color("#0f8a8a")
const SURE := {"gol": 5.0, "kart": 3.2, "uzatma": 3.4}
var hud; var ana
var u := 1.0                   # birim: ekran yüksekliğine göre
var kuyruk := []               # sıradaki olaylar: gol, kart, uzatma
var e := {}                    # oynayan olay
var kirm := [0, 0]             # takımların kırmızı kartı (kod kutusunun köşesinde kalır)
var say := [{}, {}]            # dönen sayılar {es, ys, t, dus}
var _skor = null; var _renk := [KOYU2, KOYU2]; var _eski := [KOYU2, KOYU2]; var _rt := 9.0; var _kod := ["", ""]
var _deg := {}; var _var := {}; var _ek := ""; var _eka := 0.0; var _gir := 0.0; var _gb = null; var _oln := -1
var _ck: Control; var _sk: Control; var _st: Control   # skor penceresi, şerit penceresi (kırpar), şerit başlığı

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE; set_anchors_preset(PRESET_FULL_RECT)
	for a in 3:
		var c := Control.new(); c.mouse_filter = MOUSE_FILTER_IGNORE; c.clip_contents = a < 2; add_child(c)
		c.draw.connect([_skor_ciz, _serit_ciz, _baslik_ciz][a]); if a == 0: _ck = c
		elif a == 1: _sk = c
		else: _st = c

# ── yardımcılar ──
static func p01(t: float, a: float, b: float) -> float: return clampf((t - a) / (b - a), 0.0, 1.0)
static func io(x: float) -> float: return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3) / 2.0
static func ou(x: float) -> float: return 1.0 - pow(1.0 - x, 4)
static func buyuk(s: String) -> String: return s.replace("i", "İ").to_upper()
static func kisa_ad(s: String) -> String:   # uzun ad: A. SOYAD
	s = s.strip_edges(); var i := s.rfind(" "); return s if s.length() <= 14 or i < 1 else s[0] + ". " + s.substr(i + 1)
static func yazi_r(c: Color) -> Color: return KOYU if c.get_luminance() > 0.5 or c.r * 0.299 + c.g * 0.587 + c.b * 0.114 > 0.59 else Color.WHITE
func gen(s: String, b: float, f: Font = T.B8) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, int(round(b * u)))).x / u
# yatık parça: xa alt sol köşe (birim), y üst
func para(c: CanvasItem, xa: float, y: float, w: float, h: float, r: Color):
	if w <= 0.05 or h <= 0.05: return
	var s := EG * h; var n := PackedVector2Array([Vector2(xa + s, y) * u, Vector2(xa + s + w, y) * u, Vector2(xa + w, y + h) * u, Vector2(xa, y + h) * u])
	c.draw_colored_polygon(n, r); c.draw_line(n[3], n[0], r, 1.0, true); c.draw_line(n[1], n[2], r, 1.0, true)
func yaz(c: CanvasItem, s: String, x: float, cy: float, b: float, r: Color, hiza := 0, enf := 0.0, f: Font = T.B8):
	if s == "" or r.a <= 0.01: return
	var g := gen(s, b, f); if enf > 0.0 and g > enf: b *= enf / g; g = gen(s, b, f)
	c.draw_string(f, Vector2(x - (g * 0.5 if hiza == 1 else (g if hiza == 2 else 0.0)), cy + b * 0.352) * u, s, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(1, int(round(b * u))), r)
func ok(c: CanvasItem, x: float, cy: float, b: float, yukari: bool, r: Color):
	var d := -1.0 if yukari else 1.0; c.draw_colored_polygon(PackedVector2Array([Vector2(x - b, cy - d * b * 0.55) * u, Vector2(x + b, cy - d * b * 0.55) * u, Vector2(x, cy + d * b * 0.75) * u]), r)
func kartcik(c: CanvasItem, x: float, cy: float, h: float, r: Color): var w := h * 0.66; c.draw_rect(Rect2(Vector2(x - w / 2 - 0.7, cy - h / 2 - 0.7) * u, Vector2(w + 1.4, h + 1.4) * u), Color(0, 0, 0, 0.6)); c.draw_rect(Rect2(Vector2(x - w / 2, cy - h / 2) * u, Vector2(w, h) * u), r)

# ── oyundan gelenler ──
func sifirla(): kuyruk = []; e = {}; kirm = [0, 0]; say = [{}, {}]; _skor = null; _deg = {}; _var = {}; _ek = ""; _eka = 0.0; _gir = 0.0; _gb = null; _oln = -1; _eski = [KOYU2, KOYU2]; _renk = [KOYU2, KOYU2]
func kart(renk: Color, tk: int, ad: String, no: String, kirmizi: bool):
	_kat({"k": "kart", "tk": tk, "ad": ad, "no": no, "kir": kirmizi, "r": KIRMIZI if kirmizi else SARI}); if _konuk() and kirmizi: kirm[tk] += 1
func _kat(x: Dictionary): x["t"] = 0.0; if kuyruk.size() < 6: kuyruk.append(x)
func _konuk() -> bool: return ana != null and ana.ag_rol == "konuk"
func _dk() -> float: var p: PackedStringArray = String(hud.dakika).split(":"); return float(p[0]) + (float(p[1]) / 60.0 if p.size() > 1 else 0.0)
func _kirmizilar():   # yöneten / tek kişilik: maçın olay listesinden (VAR kararı ve yarım maçta devam kendiliğinden doğru kalır)
	var L: Array = ana.olaylar; var n: int = L.size() * 1000 + (hash(String(L[-1].type)) % 997 if L.size() > 0 else 0); if n == _oln: return
	_oln = n; kirm = [0, 0]
	for o in L: if String(o.type) in ["red", "yellow2red"]: kirm[0 if String(o.get("team", "home")) == "home" else 1] += 1
func gorunur() -> bool: return not hud.skor_gizli and not hud.tekrar_gizle

func _process(dt: float):
	if hud == null or ana == null: return
	u = hud._olc() * 0.70   # AZAT 2 Oca: eski tabelanın boyu (gövde 218 birim; eskisi 225)
	if hud.kod != _kod:   # yeni maç ya da takım
		if hud.kod[0] == "" or _kod[0] == "" or hud.kod[0] != _kod[0] or hud.kod[1] != _kod[1]: sifirla()
		_kod = hud.kod.duplicate()
	_gir = move_toward(_gir, 1.0 if gorunur() else 0.0, dt / 0.4) if gorunur() else 0.0
	_rt += dt; _eka = move_toward(_eka, 1.0 if hud.ek_metin != "" else 0.0, dt / 0.45)
	if _kod[0] != "": _oku(dt)
	_var_oku(dt)
	if _var.is_empty() and _deg.is_empty():
		if e.is_empty() and not kuyruk.is_empty(): e = kuyruk.pop_front()
		if not e.is_empty() and not gorunur():   # tekrar sırasında gövde gizli: gol şeridi biter, kart ve uzatma bekleyip sonra görünür
			if e.k == "gol": e = {}
		elif not e.is_empty():
			e.t += dt
			if e.t >= SURE[e.k]: e = {}
	elif not e.is_empty(): e = {}   # VAR ya da değişiklik girerse o an gösterilen şerit bırakılır
	queue_redraw(); _yerlestir(); _ck.queue_redraw(); _sk.queue_redraw(); _st.queue_redraw()
func _oku(dt: float):
	if hud.renk[0] != _renk[0] or hud.renk[1] != _renk[1]: _eski = _renk.duplicate(); _renk = [hud.renk[0], hud.renk[1]]; _rt = 0.0
	if not _konuk(): _kirmizilar()
	for i in 2:
		if not say[i].is_empty(): say[i].t += dt; if say[i].t > 4.6: say[i] = {}
	var s := [int(hud.skor_s[0]), int(hud.skor_s[1])]
	if _skor == null or absi(s[0] - _skor[0]) + absi(s[1] - _skor[1]) > 1: _skor = s; say = [{}, {}]   # ilk okuma, yeni maç, devam: animasyonsuz
	elif s != _skor:
		var i := 0 if s[0] != _skor[0] else 1; var art: bool = s[i] > _skor[i]
		say[i] = {"es": _skor[i], "t": 0.0, "dus": not art}; _skor = s
		if art: _kat({"k": "gol", "tk": i, "ds": _dks()})
	if String(hud.ek_metin) != _ek: if _ek == "" and _gir > 0.5: _kat({"k": "uzatma", "ek": String(hud.ek_metin)})
	_ek = String(hud.ek_metin)
	# değişiklik: hud.deg_bant sahneyle birlikte ilerler (cik → gir), şerit onu izler
	var D: Array = hud.deg_bant
	if D.is_empty():
		if not _deg.is_empty():
			_deg.kap += dt
			if _deg.kap > 0.45: _deg = {}
	else:
		var f: Dictionary = D[0]; var tk := 0 if f.kod == hud.kod[0] and f.renk == hud.renk[0] else 1
		if f.faz == "cik" and (_deg.is_empty() or _deg.cik != f.ad or _deg.gt >= 0.0):
			_deg = {"cik": String(f.ad), "gir": "", "tk": tk, "t": 0.0, "gt": -1.0, "kap": 0.0}
		elif f.faz == "gir" and _deg.is_empty(): _deg = {"cik": "", "gir": "", "tk": tk, "t": 0.0, "gt": -1.0, "kap": 0.0}
		if f.faz == "gir" and _deg.gt < 0.0: _deg.gir = String(f.ad); _deg.gt = 0.0
		_deg.t += dt; if _deg.gt >= 0.0: _deg.gt += dt
func _dks() -> String: var k: int = ana.mac_ek_dakika() if not _konuk() else 0; return "%d+%d'" % [90 if _dk() > 60.0 else 45, k] if k > 0 else "%d'" % (int(_dk()) + 1)
func _var_oku(dt: float):
	if hud.var_bant == "":
		if not _var.is_empty():
			_var.kap += dt
			if _var.kap > 0.45: _var = {}
	else:
		var ofs: bool = hud.var_kutu == ""; var bas := String(hud.var_bant) if ofs else String(hud.var_kutu); var m := String(hud.var_alt) if ofs else buyuk(String(hud.var_bant)); var al := "" if ofs else String(hud.var_alt)
		var r: Color = KOYU if ofs or hud.var_renk.b > maxf(hud.var_renk.r, hud.var_renk.g) else (KIRMIZI if hud.var_renk.r > hud.var_renk.g else YESIL)
		if _var.is_empty() or _var.kap > 0.0: _var = {"b": bas, "br": KIRMIZI if ofs else MOR, "m": m, "em": m, "a": al, "r": r, "er": r, "t": 0.0, "dt": 9.0, "kap": 0.0, "w": gen(m, 21.0) + 36.0}
		elif _var.m != m or _var.r != r: _var.em = _var.m; _var.er = _var.r; _var.m = m; _var.r = r; _var.dt = 0.0; _var.b = bas
		_var.a = al; _var.t += dt; _var.dt += dt; _var.w = lerpf(_var.w, maxf(gen(m, 21.0) + 36.0, gen(_var.em, 21.0) + 36.0 if _var.dt < 0.4 else 0.0), 1.0 - exp(-dt * 12.0))

# ── yerleşim ──
var X0 := 8.0; var Y0 := 7.0
func _sw() -> float: return SW + (34.0 if hud.ag_cubuk.size() == 2 else 0.0)
func _w() -> float: return KW * 2 + _sw() + TW + 30.0 * io(_eka)
func _serit_y() -> float: return Y0 + (UST + 5.0 if gorunur() and _var_govde() else 0.0)
func _var_govde() -> bool: return _gir > 0.0
func _yerlestir():
	var o := -(1.0 - ou(_gir)) * 60.0; var ax := X0 + o + KW
	_ck.position = Vector2(ax + 3.0, Y0) * u; _ck.size = Vector2(_sw() + EG * UST - 6.0, UST) * u
	_sk.position = Vector2(X0 + EG * SH, _serit_y()) * u; _sk.size = Vector2(620.0, SH + 30.0) * u
	_st.position = Vector2(X0, _serit_y()) * u

func _draw():
	if hud == null or _gir <= 0.0: return
	var H := UST; var x := X0 - (1.0 - ou(_gir)) * 60.0; var y := Y0; var al := ou(_gir); modulate.a = 1.0
	if _kod[0] == "":   # antrenman ve serbest çalışma: metin
		if String(hud.skor).strip_edges() == "": return
		var g := gen(hud.skor, 19.0, T.B7); var d := gen(hud.dakika, 19.0, T.B7) + 14.0 if hud.dakika != "" else 0.0
		para(self, x, y, g + d + 34.0, 34.0, Color(KOYU, 0.94 * al)); yaz(self, hud.skor, x + 21.0, y + 17.0, 19.0, Color(1, 1, 1, al), 0, 0.0, T.B7); yaz(self, hud.dakika, x + 33.0 + g, y + 17.0, 19.0, Color(SARI, al), 0, 0.0, T.B7); return
	var w := _w(); var sw := _sw(); var xu := x; var m := y + UST * 0.5; var ort := EG * UST * 0.5
	para(self, x, y + 2.5, w, H, Color(0, 0, 0, 0.26 * al)); para(self, x, y, w, H, Color(KOYU, al)); para(self, xu + KW, y, sw, UST, Color(KOYU2, al))
	for i in 2:
		var bx := xu + (KW + sw if i == 1 else 0.0); var q := io(p01(_rt, 0.9 if i == 1 and _eski[0] != KOYU2 else 0.15 * i, 1.5 if i == 1 and _eski[0] != KOYU2 else 0.6 + 0.15 * i)); var c: Color = _renk[i] if q > 0.5 else _eski[i]
		para(self, bx, y, KW, UST, Color(_eski[i], al)); para(self, bx, y, KW * q, UST, Color(_renk[i], al))
		if q > 0.0 and q < 1.0: para(self, bx + minf(KW * q, KW - 4.0), y, 4.0, UST, Color(1, 1, 1, al))
		if c.r * 0.299 + c.g * 0.587 + c.b * 0.114 < 0.19:   # koyu forma gövdede kaybolmasın
			var s := EG * UST; draw_polyline(PackedVector2Array([Vector2(bx + s + 1, y + 1) * u, Vector2(bx + s + KW - 1.5, y + 1) * u, Vector2(bx + KW - 1, y + UST - 1) * u, Vector2(bx + 1.5, y + UST - 1) * u, Vector2(bx + s + 1, y + 1) * u]), Color(1, 1, 1, 0.38 * al), maxf(1.0, u), true)
		yaz(self, _kod[i], bx + KW * 0.5 + ort, m, 25.0, Color(hud.yazi[i] if q > 0.5 else Color.WHITE, al), 1, KW - 16.0)
		for k in mini(3, kirm[i]): kartcik(self, bx + KW - 1.0 - k * 6.5 + EG * (UST - 8.0) - 6.0, y + 7.0, 7.5, KIRMIZI)
	if hud.ag_cubuk.size() == 2:   # bağlantı çubukları: solda odayı kuran, sağda konuk
		for i in 2:
			var sv := int(hud.ag_cubuk[i]); var ax := xu + KW + (10.0 if i == 0 else sw - 12.0) + (ort if i == 0 else ort - 8.0)
			for j in 4:
				var bh := 3.5 + 2.8 * j; var rk := Color(1, 1, 1, 0.22)
				if sv == 0: rk = Color(0.9, 0.325, 0.24, 0.5 if Time.get_ticks_msec() % 1000 < 500 else 0.15)
				elif j < sv: rk = Color("#34d27b") if sv >= 3 else (Color("#f0c14b") if sv == 2 else Color("#e5533d"))
				draw_rect(Rect2(Vector2(ax + j * 3.4, m + 6.0 - bh) * u, Vector2(2.3, bh) * u), Color(rk, rk.a * al))
	var tx := xu + KW * 2 + sw; yaz(self, hud.dakika, tx + TW * 0.5 + ort - 2.0 * _eka, m, 20.0, Color(0.93, 0.95, 0.96, al), 1, 0.0, T.B7)
	if _eka > 0.01: yaz(self, hud.ek_metin if hud.ek_metin != "" else _ek, tx + TW + 11.0 + ort, m, 17.0, Color(Color("#5fe0dc"), _eka * al), 1)

func _skor_ciz():   # kırpılan pencere: sayı yukarı yuvarlanır, VAR iptalinde geri döner
	if _gir <= 0.0 or _kod[0] == "" or _skor == null: return
	var al := ou(_gir); var mx := _ck.size.x / u * 0.5; var cy := UST * 0.5
	_ck.draw_rect(Rect2(Vector2(mx - 4.0, cy - 1.3) * u, Vector2(8.0, 2.6) * u), Color(1, 1, 1, 0.45 * al))
	for i in 2:
		var x := mx + (23.0 if i == 1 else -23.0); var S: Dictionary = say[i]; var b := 32.0 if _skor[i] < 10 else 27.0
		if S.is_empty(): yaz(_ck, str(_skor[i]), x, cy, b, Color(1, 1, 1, al), 1); continue
		var bas: float = 0.15; var q := io(p01(S.t, bas, bas + 0.45)); var yon := 1.0 if S.dus else -1.0; var r := Color("#ff7a6e") if S.dus else SARI
		var c := Color.WHITE.lerp(r, p01(S.t, bas - 0.1, bas) * (1.0 - p01(S.t, 4.0, 4.5))); c.a = al; var bb := b * (1.0 + 0.14 * exp(-maxf(0.0, S.t - bas - 0.3) * 6.0) * (1.0 if S.t > bas + 0.3 else 0.0))
		if q < 1.0: yaz(_ck, str(S.es), x, cy + yon * q * UST, b, c, 1)
		if q > 0.0: yaz(_ck, str(_skor[i]), x, cy - yon * (1.0 - q) * UST, bb, c, 1)

# ── şerit: başlık + panel(ler), hepsi gövdenin soluna hizalı; paneller başlığın altından kayarak çıkar ──
# [başlık yazısı, başlık rengi, başlık açıklığı, [ {w, r, ac, ciz: Callable} … ], alt yazı]
func _serit() -> Dictionary:
	if not _var.is_empty():
		var k: float = 1.0 - p01(_var.kap, 0.0, 0.25); return {"b": _var.b, "br": _var.br, "bac": ou(p01(_var.t, 0.0, 0.3)) * (1.0 - io(p01(_var.kap, 0.2, 0.45))), "L": [{"w": _var.w, "r": KOYU, "ac": ou(p01(_var.t, 0.2, 0.7)) * io(k), "t": "var"}], "alt": _var.a}
	if not _deg.is_empty():
		var k2: float = 1.0 - p01(_deg.kap, 0.0, 0.3); var L := []
		if _deg.cik != "": L.append({"w": minf(gen(buyuk(kisa_ad(_deg.cik)), 21.0), 150.0) + 44.0, "r": Color("#4a2021"), "ac": ou(p01(_deg.t, 0.2, 0.7)) * io(k2), "t": "cik"})
		if _deg.gir != "": L.append({"w": minf(gen(buyuk(kisa_ad(_deg.gir)), 21.0), 150.0) + 46.0, "r": Color("#17452f"), "ac": ou(p01(_deg.gt, 0.0 if _deg.cik != "" else 0.2, 0.6)) * io(k2), "t": "gir"})
		return {"b": _kod[_deg.tk], "br": hud.renk[_deg.tk], "by": hud.yazi[_deg.tk], "bac": ou(p01(_deg.t, 0.0, 0.3)) * (1.0 - io(p01(_deg.kap, 0.22, 0.45))), "L": L, "alt": ""}
	if e.is_empty(): return {}
	var s: float = SURE[e.k]; var g0 := 0.25 if e.k == "gol" else 0.0; var t: float = e.t - g0; if t <= 0.0: return {}
	var son := s - g0; var X := {"b": "GOL", "br": KOYU, "bac": ou(p01(t, 0.0, 0.3)) * (1.0 - io(p01(t, son - 0.25, son))), "alt": ""}; var ac := ou(p01(t, 0.2, 0.7)) * (1.0 - io(p01(t, son - 0.5, son - 0.2)))
	match String(e.k):
		"gol":
			var gb: Dictionary = hud.gol_bant; if not gb.is_empty() and hud._gb_t < 5.0: e["ad"] = String(gb.ad); e["kk"] = bool(gb.kk)
			X.br = hud.renk[e.tk]; X["by"] = hud.yazi[e.tk]; var ad := buyuk(kisa_ad(String(e.get("ad", "")))); if ad == "": ad = _kod[e.tk]
			var sg: String = ("K.K.  " if e.get("kk", false) else "") + String(e.ds); X["L"] = [{"w": minf(gen(ad, 23.0), 190.0) + gen(sg, 18.0, T.B7) + 52.0, "r": KOYU, "ac": ac, "t": "gol", "ad": ad, "sg": sg}]
		"kart":
			X.b = "KIRMIZI KART" if e.kir else "SARI KART"; X.br = e.r; var ad := (buyuk(kisa_ad(String(e.ad))) + "  " + String(e.no)).strip_edges(); if ad == "": ad = _kod[e.tk] if _kod[0] != "" else ""
			X["L"] = [{"w": minf(gen(ad, 23.0), 190.0) + 44.0, "r": KOYU, "ac": ac, "t": "kart", "ad": ad}] if ad != "" else []
		_: X.b = "UZATMA"; X.br = CAM; var ad := String(e.ek) + " DAKİKA"; X["L"] = [{"w": gen(ad, 23.0) + 38.0, "r": KOYU, "ac": ac, "t": "uz", "ad": ad}]
	return X
func _bw(s: Dictionary) -> float: return gen(buyuk(s.b), 21.0) + 30.0
func _serit_goster() -> bool: return not _var.is_empty() or gorunur()

func _serit_ciz():
	var s := _serit(); if s.is_empty() or not _serit_goster(): return
	var c := _sk; var ox := -EG * SH; var cy := SH * 0.5; var ort := EG * SH * 0.5; var bw := _bw(s) * float(s.bac); var x := ox + bw + 2.5; var P := []
	for l in s.L: P.append([x - (float(l.w) + 2.5) * (1.0 - float(l.ac)), l]); x += (float(l.w) + 2.5) * float(l.ac)
	P.reverse()
	for q in P:
		var l: Dictionary = q[1]; if l.ac <= 0.001: continue
		var px: float = q[0]; var w: float = l.w; para(c, px, 0.0, w, SH, l.r); var tx := px + 17.0 + ort
		match String(l.t):
			"gol": yaz(c, l.ad, tx, cy, 23.0, Color.WHITE, 0, 190.0); yaz(c, l.sg, px + w - 12.0 + ort, cy, 18.0, Color(1, 1, 1, 0.75), 2, 0.0, T.B7)
			"kart": yaz(c, l.ad, tx, cy, 23.0, Color.WHITE, 0, 190.0); if _kod[0] != "": para(c, px + w - 5.0, 0.0, 5.0, SH, hud.renk[e.tk])
			"uz": yaz(c, l.ad, tx, cy, 23.0, Color.WHITE)
			"cik", "gir": var g: bool = l.t == "gir"; ok(c, px + 17.0 + ort, cy, 6.0, g, Color("#4be096") if g else Color("#ff7a6e")); yaz(c, buyuk(kisa_ad(_deg[l.t])), px + 29.0 + ort, cy, 21.0, Color(1, 1, 1, 1.0 if g else 0.84), 0, 150.0)
			"var":
				var d := io(p01(_var.dt, 0.0, 0.4)); para(c, px, 0.0, w, SH, _var.er); para(c, px, 0.0, w * d, SH, _var.r)
				yaz(c, _var.em, px + 17.0 + ort, cy, 21.0, Color(1, 1, 1, 1.0 - p01(d, 0.0, 0.45)))
				if d < 1.0: para(c, px + w * d - 3.0, 0.0, 3.0, SH, Color(1, 1, 1, 0.9 * sin(d * PI)))
				yaz(c, _var.m, px + 17.0 + ort + 10.0 * (1.0 - d), cy, 21.0, Color(1, 1, 1, p01(d, 0.55, 1.0)))

func _baslik_ciz():
	var s := _serit(); if s.is_empty() or not _serit_goster() or s.bac <= 0.001: return
	var bw := _bw(s) * float(s.bac); para(_st, 0.0, 0.0, bw, SH, s.br); var yr: Color = s.get("by", yazi_r(s.br)); yaz(_st, buyuk(s.b), bw * 0.5 + EG * SH * 0.5, SH * 0.5, 21.0, Color(yr, p01(s.bac, 0.75, 1.0)), 1)
	if String(s.alt) != "" and not _var.is_empty():   # VAR açıklaması: şeridin altında, aynı sol kenarda ince satır
		var aa: float = ou(p01(_var.t, 0.45, 0.9)) * (1.0 - io(p01(_var.kap, 0.0, 0.2))); var ay := SH + 3.0; var aw := (gen(s.alt, 15.5, T.B7) + 26.0) * aa
		para(_st, 0.0, ay, aw, 22.0, Color(KOYU, 0.9 * minf(1.0, aa * 4.0))); yaz(_st, s.alt, 15.5, ay + 11.0, 15.5, Color(1, 1, 1, 0.86 * p01(aa, 0.75, 1.0)), 0, 0.0, T.B7)
