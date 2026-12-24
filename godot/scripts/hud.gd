# Dokunmatik kontroller ve skor tabelası. Çoklu dokunuş: sol yarıda serbest çubuk, sağda düğmeler.
extends Control

var joy := Vector2.ZERO
var sut_basili := false
var sut_sure := 0.0
var sut_birakti := -1.0      # bırakıldığı anda güç (0..1), okununca -1
var pas_bas := false
var pas_basili := false
var kos_basili := false
var degistir_bas := false
var yeniden_bas := false
var savunma := false

var skor := "EV  0 - 0  DEP"
var dakika := "0'"
var fps_metin := ""
var fps_goster := true
var oyuncu_metni := ""     # kontrol edilen oyuncu: "9 Ateş"
var veri_metni := ""       # veri durumu (test veritabanı / örnek / çevrimdışı)
var mesaj := ""
var kart_renk := Color.TRANSPARENT   # adım 8: hakemin gösterdiği kart (saha.html #kart, 1,3 sn)
var kart_sure := 0.0
var duraklat_simge := false
var kaleci := false
var hassas := 1.0            # adım 11: çubuk hassasiyeti (saha.html dokunmaHassas 0,5-2)
var saydam := 1.0            # düğme ve çubuk parlaklığı (dokSaydam 0,15-1)
var boyut := 1.0             # düğme boyutu (dokBoyut 0,7-1,5)          # kullanıcı kaleciyi yönetiyor (penaltı kurtarma)
var mesaj_sure := 0.0
var kond := -1.0             # adım 12b: kontrol edilen oyuncunun kondisyonu (-1: gizli)
var deg_hak := 5
var moral := "Normal"
var kamera_bas := false      # maç içi kamera düğmesi (saha.html kamBtn / V tuşu)
var etiket := {"sut": "ŞUT", "pas": "PAS", "mud": "MÜDAHALE", "kay": "KAY"}   # duruma göre: Baskı / Kaleci / Çalım / Ara pas
var mud_bas := false
var kay_bas := false
var sut_tur := "normal"      # şut düğmesinden bırakırken kaydırma: yukarı aşırtma, yana plase, aşağı kontrollü
var _sut_bas_yer := Vector2.ZERO
var _klv_once := {}
var duzen := {}              # dokDuzen: düğme kimliği → {x, y} ekran oranı (saha.html DOK_OGELER)
var duzen_modu := false      # Kontrol yerleşimini düzenle ekranı
var _duzen_tmp := {}
var _surukle := ""
signal duzen_bitti(kaydet: bool, veri: Dictionary)
const DUZEN_OGELER := ["stick", "sut", "pas", "kos", "mud", "kay"]      # maç içi kamera düğmesi (saha.html kamBtn / V tuşu)
var var_bant := ""          # adım 8d: VAR bandı (skorun altında)
var var_alt := ""
var var_renk := Color("#8b5cf6")
var var_ekran := false       # tekrar sırasında yayın çerçevesi
var ekran_etiket := "VAR · TEKRAR"
var pen_tablo := {}          # penaltı atışları tablosu: a, b (true/false listeleri), baslik, ev, dep
var egt_gorunur = null        # kontrol eğitimi: görünen düğmeler ("stick", "kos", "pas", "mud", "sut"); null = hepsi
var egt_vurgu := []          # nabızla vurgulanan yeni tuş
var skor_gizli := false      # eğitimde skorbord gizli
var tekrar_gizle := false    # gol tekrarında dokunmatik düğmeler gizli (Pas/Şut ile geçilir)

var _joy_id := -1
var _joy_merkez := Vector2.ZERO
var _joy_uc := Vector2.ZERO
var _dugme_id := {}          # dokunuş id → düğme adı
var _font: Font

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font

func _dugmeler() -> Dictionary:
	var D := _dugmeler_varsayilan()
	var Y: Dictionary = _duzen_tmp if duzen_modu else duzen
	for k in Y:
		if D.has(k) and Y[k] is Dictionary: D[k][0] = Vector2(float(Y[k].x) * size.x, float(Y[k].y) * size.y)
	if egt_gorunur is Array and not duzen_modu:
		for k in D.keys():
			if k != "yen" and not egt_gorunur.has(k): D.erase(k)
	return D

# joystick boşta gösterim yeri (yerleşimde taşınabilir)
func _stick_yer() -> Vector2:
	var Y: Dictionary = _duzen_tmp if duzen_modu else duzen
	if Y.get("stick") is Dictionary: return Vector2(float(Y.stick.x) * size.x, float(Y.stick.y) * size.y)
	return Vector2(150, size.y - 140 * clamp(size.y / 600.0, 0.8, 1.6))

func _dugmeler_varsayilan() -> Dictionary:
	var s := size
	var o: float = clamp(s.y / 600.0, 0.8, 1.6) * boyut
	var k: float = clamp(s.y / 400.0, 0.8, 2.4) * boyut      # saha.html CSS pikseli
	var kap := Vector2(s.x - 14.0 * k - 200.0 * k, s.y - 14.0 * k - 200.0 * k)   # #tbtns sol-üst köşe
	var E: Dictionary = etiket
	var ks := "ATLA" if kaleci else ""
	# [merkez, yarıçap, etiket, dolgu, kenar]
	return {
		"sut": [kap + Vector2(157, 69) * k, 43.0 * k, ks if ks != "" else String(E.get("sut", "ŞUT")), Color(0.247, 0.541, 0.271, 0.92), Color(1, 1, 1, 0.0)],
		"kos": [kap + Vector2(152, 160) * k, 40.0 * k, "KOŞ", Color(0.07, 0.11, 0.09, 0.84), Color(1, 1, 1, 0.22)],
		"pas": [kap + Vector2(37, 81) * k, 37.0 * k, ks if ks != "" else String(E.get("pas", "PAS")), Color(0.07, 0.11, 0.09, 0.84), Color(0.247, 0.541, 0.271, 0.75)],
		"mud": [kap + Vector2(46, 158) * k, 36.0 * k, String(E.get("mud", "MÜDAHALE")), Color(0.07, 0.11, 0.09, 0.84), Color(1, 1, 1, 0.22)],
		"kay": [kap + Vector2(35, 11) * k, 31.0 * k, String(E.get("kay", "KAY")), Color(0.07, 0.11, 0.09, 0.84), Color(1, 1, 1, 0.22)],
		"yen": [Vector2(s.x - 40 * o, 38 * o), 22 * o, "II" if duraklat_simge else "⟲", Color(0.08, 0.1, 0.12, 0.6), Color(0.6, 0.6, 0.65, 0.9)],
		"kam": [Vector2(s.x - 92 * o, 38 * o), 22 * o, "KAM", Color(0.08, 0.1, 0.12, 0.6), Color(0.6, 0.6, 0.65, 0.9)],
	}

func _input(e):
	if duzen_modu:
		_duzen_input(e); return
	if e is InputEventScreenTouch:
		if e.pressed:
			var hangi := _dugme_bul(e.position)
			if hangi != "":
				_dugme_id[e.index] = hangi
				if hangi == "sut": _sut_bas_yer = e.position
				_bas(hangi, true)
			elif _stick_bolgesi(e.position) and _joy_id == -1:
				_joy_id = e.index; _joy_merkez = e.position; _joy_uc = e.position; joy = Vector2.ZERO
		else:
			if e.index == _joy_id:
				_joy_id = -1; joy = Vector2.ZERO
			if _dugme_id.has(e.index):
				if _dugme_id[e.index] == "sut":   # saha.html ŞUT TÜRÜ: yukarı = aşırtma, aşağı = kontrollü, yana = plase
					var dd: Vector2 = e.position - _sut_bas_yer
					var es: float = 30.0 * clamp(size.y / 400.0, 0.8, 2.4)
					sut_tur = "asirtma" if (dd.y < -es and abs(dd.y) > abs(dd.x)) else ("kontrollu" if (dd.y > es and abs(dd.y) > abs(dd.x)) else ("plase" if abs(dd.x) > es else "normal"))
				_bas(_dugme_id[e.index], false); _dugme_id.erase(e.index)
		queue_redraw()
	elif e is InputEventScreenDrag:
		if e.index == _joy_id:
			var r: float = 70.0 * clamp(size.y / 600.0, 0.8, 1.6) * boyut
			var d: Vector2 = e.position - _joy_merkez
			if d.length() > r: _joy_merkez = e.position - d.normalized() * r; d = d.normalized() * r
			_joy_uc = e.position
			var mx: float = r / clamp(hassas, 0.5, 2.0)   # yüksek hassasiyet: küçük hareketle tam hız
			joy = (d / mx).limit_length(1.0)
			queue_redraw()

func _dugme_bul(p: Vector2) -> String:
	var D := _dugmeler()
	for k in D:
		if p.distance_to(D[k][0]) < D[k][1] * 1.25: return k
	return ""

func _bas(ad: String, basili: bool):
	match ad:
		"sut":
			if basili: sut_basili = true; sut_sure = 0.0
			elif sut_basili: sut_basili = false; sut_birakti = clamp(sut_sure / 0.9, 0.08, 1.0)
		"pas":
			pas_basili = basili
			if basili: pas_bas = true
		"kos": kos_basili = basili
		"deg": if basili: degistir_bas = true
		"yen": if basili: yeniden_bas = true
		"kam": if basili: kamera_bas = true
		"mud": if basili: mud_bas = true
		"kay": if basili: kay_bas = true

# Masaüstünde denemek için klavye (WASD/oklar, Boşluk şut, J pas, Shift koş, Q değiş)
func klavye(dt: float):
	var k := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if _joy_id == -1 and k != Vector2.ZERO: joy = k.normalized()
	elif _joy_id == -1: joy = Vector2.ZERO
	_kol(dt)
	var sp := Input.is_physical_key_pressed(KEY_SPACE)
	if sp and not sut_basili: sut_basili = true; sut_sure = 0.0; set_meta("klv", true)
	elif not sp and sut_basili and has_meta("klv"): remove_meta("klv"); sut_basili = false; sut_birakti = clamp(sut_sure / 0.9, 0.08, 1.0)
	if sut_basili: sut_sure += dt
	# diğer tuşlar (saha.html klavye: J pas, Shift koş, Q değiştir, K müdahale/çalım, L kay/ara pas)
	for t in [[KEY_J, "pas"], [KEY_Q, "deg"], [KEY_K, "mud"], [KEY_L, "kay"], [KEY_SHIFT, "kos"]]:
		var b: bool = Input.is_physical_key_pressed(t[0])
		if b != _klv_once.get(t[1], false):
			_klv_once[t[1]] = b
			_bas(t[1], b)

func _process(dt):
	if size != get_viewport_rect().size: size = get_viewport_rect().size
	klavye(dt)
	if mesaj_sure > 0.0:
		mesaj_sure -= dt
		if mesaj_sure <= 0.0: mesaj = ""
	kart_sure = max(0.0, kart_sure - dt)
	queue_redraw()

func kart(renk: Color):
	kart_renk = renk; kart_sure = 1.3

func goster(m: String, s := 2.0):
	mesaj = m; mesaj_sure = s

func _draw():
	var o: float = clamp(size.y / 600.0, 0.8, 1.6)
	# skor tabelası
	var fs := int(20 * o)
	var gen := _font.get_string_size(skor, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(Vector2(18, 14) * o, Vector2(gen + 24 * o + 60 * o, 36 * o))
	if not skor_gizli:
		draw_rect(r, Color(0.04, 0.06, 0.09, 0.82))
		draw_rect(Rect2(r.position, Vector2(5 * o, r.size.y)), Color(0.61, 0.88, 0.36))
		draw_string(_font, r.position + Vector2(14 * o, 25 * o), skor, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.95, 0.97, 0.96))
		draw_string(_font, r.position + Vector2(gen + 24 * o, 25 * o), dakika, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.61, 0.88, 0.36))
	# VAR bandı ve tekrar çerçevesi (saha.html varBand / yayın ekranı)
	if var_ekran:
		var c := Color("#d8443a")
		var k := 4.0 * o
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, k)), c); draw_rect(Rect2(Vector2(0, size.y - k), Vector2(size.x, k)), c)
		draw_rect(Rect2(Vector2.ZERO, Vector2(k, size.y)), c); draw_rect(Rect2(Vector2(size.x - k, 0), Vector2(k, size.y)), c)
		var et := ekran_etiket
		var ew := _font.get_string_size(et, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * o)).x
		draw_rect(Rect2(Vector2(size.x - ew - 40 * o, 70 * o), Vector2(ew + 22 * o, 26 * o)), c)
		draw_string(_font, Vector2(size.x - ew - 29 * o, 88 * o), et, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * o), Color.WHITE)
	if var_bant != "":
		var bs := int(18 * o); var as_ := int(13 * o)
		var bw: float = max(_font.get_string_size(var_bant, HORIZONTAL_ALIGNMENT_LEFT, -1, bs).x, _font.get_string_size(var_alt, HORIZONTAL_ALIGNMENT_LEFT, -1, as_).x) + 86 * o
		var br := Rect2(Vector2((size.x - bw) * 0.5, 62 * o), Vector2(bw, 52 * o))
		draw_rect(br, Color(0.04, 0.05, 0.08, 0.9))
		draw_rect(Rect2(br.position, Vector2(56 * o, br.size.y)), var_renk)
		draw_string(_font, br.position + Vector2(8 * o, 33 * o), "VAR", HORIZONTAL_ALIGNMENT_CENTER, 40 * o, int(17 * o), Color.WHITE)
		draw_string(_font, br.position + Vector2(68 * o, 23 * o), var_bant, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, Color.WHITE)
		draw_string(_font, br.position + Vector2(68 * o, 42 * o), var_alt, HORIZONTAL_ALIGNMENT_LEFT, -1, as_, Color(1, 1, 1, 0.72))
	# penaltı atışları tablosu (saha.html penTablo): ekranın üstünde ortada
	if not pen_tablo.is_empty():
		var n: int = max(5, max(pen_tablo.a.size(), pen_tablo.b.size()))
		var hs := int(14 * o); var ad_w := 92 * o; var top_w := 22 * o
		var pw: float = ad_w + n * top_w + 50 * o
		var pr := Rect2(Vector2((size.x - pw) * 0.5, 120 * o), Vector2(pw, 86 * o))
		draw_rect(pr, Color(0.04, 0.05, 0.08, 0.88))
		draw_string(_font, pr.position + Vector2(0, 20 * o), String(pen_tablo.baslik), HORIZONTAL_ALIGNMENT_CENTER, pw, int(15 * o), Color(0.61, 0.88, 0.36))
		for satir in 2:
			var l: Array = pen_tablo.a if satir == 0 else pen_tablo.b
			var y: float = pr.position.y + (44 + satir * 28) * o
			draw_string(_font, Vector2(pr.position.x + 10 * o, y), String(pen_tablo.ev if satir == 0 else pen_tablo.dep).substr(0, 9), HORIZONTAL_ALIGNMENT_LEFT, ad_w - 14 * o, hs, Color.WHITE)
			for i in n:
				var c := Vector2(pr.position.x + ad_w + i * top_w + 8 * o, y - 5 * o)
				if i < l.size(): draw_circle(c, 7 * o, Color("#2fae7a") if l[i] else Color("#d8443a"))
				else: draw_arc(c, 7 * o, 0, TAU, 20, Color(1, 1, 1, 0.35), 1.5 * o, true)
			draw_string(_font, Vector2(pr.position.x + pw - 30 * o, y), str(l.count(true)), HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * o), Color.WHITE)
	# veri durumu (tabelanın altında, küçük)
	if veri_metni != "":
		draw_string(_font, r.position + Vector2(4 * o, r.size.y + 18 * o), veri_metni, HORIZONTAL_ALIGNMENT_LEFT, -1, int(12 * o), Color(1, 1, 1, 0.6))
	# kontrol edilen oyuncu (sol altta, çubuğun üstünde)
	if oyuncu_metni != "" and var_bant == "" and not tekrar_gizle:
		var os := int(17 * o)
		var ow := _font.get_string_size(oyuncu_metni, HORIZONTAL_ALIGNMENT_LEFT, -1, os).x
		var orr := Rect2(Vector2(18 * o, size.y - 250 * o), Vector2(ow + 22 * o, 28 * o))
		draw_rect(orr, Color(0.04, 0.06, 0.09, 0.7))
		draw_rect(Rect2(orr.position, Vector2(4 * o, orr.size.y)), Color(1.0, 0.85, 0.15))
		draw_string(_font, orr.position + Vector2(12 * o, 20 * o), oyuncu_metni, HORIZONTAL_ALIGNMENT_LEFT, -1, os, Color(1, 1, 1))
	# kondisyon kutusu (oyuncu adının üstünde)
	if kond >= 0.0 and var_bant == "" and not tekrar_gizle:
		var kr := Rect2(Vector2(18 * o, size.y - 318 * o), Vector2(150 * o, 62 * o))
		draw_rect(kr, Color(0.04, 0.06, 0.09, 0.66))
		var ks := int(11 * o)
		draw_string(_font, kr.position + Vector2(9 * o, 15 * o), "KONDİSYON", HORIZONTAL_ALIGNMENT_LEFT, -1, ks, Color(1, 1, 1, 0.75))
		draw_string(_font, kr.position + Vector2(9 * o, 15 * o), str(int(round(kond))), HORIZONTAL_ALIGNMENT_RIGHT, kr.size.x - 18 * o, ks, Color(1, 1, 1, 0.9))
		var bar := Rect2(kr.position + Vector2(9 * o, 21 * o), Vector2(kr.size.x - 18 * o, 4 * o))
		draw_rect(bar, Color(1, 1, 1, 0.14))
		var kc := Color("#2fae7a") if kond > 75.0 else (Color("#e4b23c") if kond > 62.0 else Color("#d8443a"))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clamp(kond / 100.0, 0.0, 1.0), bar.size.y)), kc)
		draw_string(_font, kr.position + Vector2(9 * o, 40 * o), "DEĞİŞİKLİK %d" % deg_hak, HORIZONTAL_ALIGNMENT_LEFT, -1, ks, Color(1, 1, 1, 0.6))
		var mr := Color("#7ee08a") if moral.begins_with("Y") else (Color("#f0a8a2") if moral.begins_with("D") else Color(0.9, 0.93, 0.96))
		draw_string(_font, kr.position + Vector2(9 * o, 55 * o), "MORAL", HORIZONTAL_ALIGNMENT_LEFT, -1, ks, Color(1, 1, 1, 0.75))
		draw_string(_font, kr.position + Vector2(58 * o, 55 * o), moral, HORIZONTAL_ALIGNMENT_LEFT, -1, ks, mr)
	# FPS
	if fps_goster: draw_string(_font, Vector2(size.x - 240 * o, 44 * o), fps_metin, HORIZONTAL_ALIGNMENT_RIGHT, 110 * o, int(15 * o), Color(1, 1, 1, 0.8))
	# mesaj
	if mesaj != "":
		var ms := int(54 * o)
		var w := _font.get_string_size(mesaj, HORIZONTAL_ALIGNMENT_LEFT, -1, ms).x
		var p := Vector2((size.x - w) / 2.0, size.y * 0.36)
		draw_string_outline(_font, p, mesaj, HORIZONTAL_ALIGNMENT_LEFT, -1, ms, int(8 * o), Color(0, 0, 0, 0.6))
		draw_string(_font, p, mesaj, HORIZONTAL_ALIGNMENT_LEFT, -1, ms, Color(1, 1, 1))
	# kart
	if kart_sure > 0.0:
		var a: float = clamp(kart_sure / 0.3, 0.0, 1.0)
		var kr := Rect2(Vector2(size.x / 2.0 - 34 * o, size.y * 0.46 - 48 * o), Vector2(68 * o, 96 * o))
		draw_rect(Rect2(kr.position + Vector2(4, 5) * o, kr.size), Color(0, 0, 0, 0.35 * a))
		draw_rect(kr, Color(kart_renk.r, kart_renk.g, kart_renk.b, a))
	if duzen_modu:   # düzenleme ekranı: karartma + başlık + alt düğmeler
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
		draw_string(_font, Vector2(0, 70 * o), "Joystick ve düğmeleri parmağınla sürükleyerek yerleştir", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(17 * o), Color.WHITE)
		for b in _duzen_alt():
			draw_rect(b[0], Color(0.61, 0.88, 0.36) if b[1] == "kaydet" else Color(0.12, 0.15, 0.18))
			draw_string(_font, b[0].position + Vector2(0, b[0].size.y * 0.64), b[2], HORIZONTAL_ALIGNMENT_CENTER, b[0].size.x, int(16 * o), Color("#06140b") if b[1] == "kaydet" else Color.WHITE)
	if var_bant != "" or tekrar_gizle: return   # VAR incelemesinde ve gol tekrarında dokunmatik kontroller gizli
	# çubuk
	var sy: float = clamp(saydam, 0.15, 1.0)
	var stick_gor: bool = not (egt_gorunur is Array) or egt_gorunur.has("stick") or duzen_modu
	if not stick_gor: pass
	elif _joy_id != -1:
		var jr := 70.0 * o * boyut
		draw_circle(_joy_merkez, jr, Color(1, 1, 1, 0.10 * sy))
		draw_arc(_joy_merkez, jr, 0, TAU, 48, Color(1, 1, 1, 0.35 * sy), 2.0 * o, true)
		draw_circle(_joy_merkez + joy * jr, 30 * o * boyut, Color(1, 1, 1, 0.45 * sy))
	else:
		var c := _stick_yer()
		draw_arc(c, 70 * o * boyut, 0, TAU, 48, Color(1, 1, 1, (0.5 if duzen_modu else 0.16) * sy), 2.0 * o, true)
		if duzen_modu: draw_string(_font, c + Vector2(-40 * o, 5 * o), "JOYSTICK", HORIZONTAL_ALIGNMENT_CENTER, 80 * o, int(13 * o), Color(1, 1, 1, 0.8))
	# düğmeler
	var D := _dugmeler()
	for k in D:
		var d = D[k]
		var basili: bool = (k == "sut" and sut_basili) or (k == "pas" and pas_basili) or (k == "kos" and kos_basili)
		var a2: float = 1.0 if k == "yen" or k == "kam" else sy
		var dolgu: Color = d[3]; var kenar: Color = d[4]
		if basili: dolgu = dolgu.lightened(0.25)
		draw_circle(d[0], d[1], Color(dolgu.r, dolgu.g, dolgu.b, dolgu.a * a2))
		if kenar.a > 0.0: draw_arc(d[0], d[1], 0, TAU, 48, Color(kenar.r, kenar.g, kenar.b, kenar.a * a2), 1.5 * o, true)
		var ls := int(d[1] * 0.9) if k == "yen" else (int(d[1] * 0.5) if k == "kam" else int(clamp(d[1] * 0.36, 10.0, 22.0) * (0.82 if String(d[2]).length() > 6 else 1.0)))
		var lw := _font.get_string_size(d[2], HORIZONTAL_ALIGNMENT_LEFT, -1, ls).x
		draw_string(_font, d[0] + Vector2(-lw / 2.0, ls * 0.36), d[2], HORIZONTAL_ALIGNMENT_LEFT, -1, ls, Color(1, 1, 1, 0.95 * a2))
		if egt_vurgu.has(k):   # eğitimde yeni tuş: nabız halkası
			var nb: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
			draw_arc(d[0], d[1] + (6.0 + 6.0 * nb) * o, 0, TAU, 48, Color(0.49, 0.88, 0.54, 0.9 - 0.5 * nb), 4 * o, true)
		if k == "sut" and sut_basili:   # güç çubuğu
			var g: float = clamp(sut_sure / 0.9, 0.0, 1.0)
			draw_arc(d[0], d[1] + 8 * o, -PI / 2, -PI / 2 + TAU * g, 48, Color(1, 0.85, 0.2), 6 * o, true)

# KONSOL KOLU (varsayılan eşleme): sol çubuk hareket, A pas, B şut (basılı tut: güç), RB koş, LB oyuncu değiştir, Start duraklat
var _kol_once := {}
func _kol(_dt: float):
	if Input.get_connected_joypads().is_empty(): return
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if _joy_id == -1 and j.length() > 0.2: joy = j.limit_length(1.0); set_meta("kol_joy", true)
	elif _joy_id == -1 and has_meta("kol_joy"): joy = Vector2.ZERO; remove_meta("kol_joy")
	if kol_dinle != "":   # tuş atama: yeni basılan ilk tuş / tetik
		for i in KOL_TUSLAR:
			var b2 := _kol_basili(i)
			if b2 and not _kol_dinle_once.get(i, false):
				var e2 := kol_dinle; kol_dinle = ""
				emit_signal("kol_atandi", e2, i); _kol_dinle_once.clear(); return
			_kol_dinle_once[i] = b2
		return
	for ey in kol_harita:
		var b := _kol_basili(int(kol_harita[ey]))
		if b != _kol_once.get(ey, false):
			_kol_once[ey] = b
			_bas(ey, b)

# Kol tuş ataması (saha.html KOL_EYLEMLER / KOL_VARSAYILAN; Godot tuş numaraları; 100 = LT, 101 = RT tetikleri)
const KOL_VARSAYILAN := {"pas": JOY_BUTTON_A, "sut": JOY_BUTTON_B, "mud": JOY_BUTTON_X, "kay": JOY_BUTTON_Y, "deg": JOY_BUTTON_LEFT_SHOULDER, "kos": 101, "yen": JOY_BUTTON_START, "kam": JOY_BUTTON_BACK}
const KOL_TUSLAR := [0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13, 14, 100, 101]
const KOL_TUS_ADI := {0: "A / ✕", 1: "B / ○", 2: "X / □", 3: "Y / △", 4: "Back / Select", 6: "Start", 7: "Sol çubuk (L3)", 8: "Sağ çubuk (R3)",
	9: "LB / L1", 10: "RB / R1", 11: "Yukarı", 12: "Aşağı", 13: "Sol", 14: "Sağ", 100: "LT / L2", 101: "RT / R2"}
var kol_harita := KOL_VARSAYILAN.duplicate()
var kol_dinle := ""
var _kol_dinle_once := {}
signal kol_atandi(eylem: String, tus: int)
func _kol_basili(i: int) -> bool:
	if i < 0: return false
	if i == 100: return Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.5
	if i == 101: return Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	return Input.is_joy_button_pressed(0, i)

static func kol_tus_adi(i) -> String:
	return KOL_TUS_ADI.get(int(i), "Tuş %d" % int(i)) if i != null and int(i) >= 0 else "—"


# ── KONTROL YERLEŞİMİ DÜZENLEME (saha.html dokDuzenAc) ──
func duzen_ac():
	_duzen_tmp = duzen.duplicate(true); duzen_modu = true; _surukle = ""; queue_redraw()

func _duzen_alt() -> Array:
	var o: float = clamp(size.y / 600.0, 0.8, 1.6)
	var w := 150.0 * o; var h := 44.0 * o; var y := size.y * 0.5 - h * 0.5
	var x0 := size.x * 0.5 - (w * 3 + 20 * o) * 0.5
	return [[Rect2(Vector2(x0, y), Vector2(w, h)), "sifirla", "Sıfırla"], [Rect2(Vector2(x0 + w + 10 * o, y), Vector2(w, h)), "vazgec", "Vazgeç"],
		[Rect2(Vector2(x0 + 2 * (w + 10 * o), y), Vector2(w, h)), "kaydet", "Kaydet"]]

func _duzen_input(e):
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		var p: Vector2 = e.position
		if e.pressed:
			for b in _duzen_alt():
				if b[0].has_point(p):
					match b[1]:
						"sifirla": _duzen_tmp = {}
						"vazgec": duzen_modu = false; emit_signal("duzen_bitti", false, {})
						"kaydet": duzen_modu = false; duzen = _duzen_tmp.duplicate(true); emit_signal("duzen_bitti", true, duzen)
					queue_redraw(); return
			var D := _dugmeler()
			_surukle = ""
			for k in D:
				if k in DUZEN_OGELER and p.distance_to(D[k][0]) < D[k][1] * 1.3: _surukle = k
			if _surukle == "" and p.distance_to(_stick_yer()) < 80.0: _surukle = "stick"
		else:
			_surukle = ""
	elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and _surukle != "":
		var q: Vector2 = e.position
		_duzen_tmp[_surukle] = {"x": clamp(q.x / size.x, 0.04, 0.96), "y": clamp(q.y / size.y, 0.12, 0.96)}
		queue_redraw()

# joystick dokunma bölgesi: yeri taşındıysa çevresi (geniş), yoksa ekranın sol yarısı
func _stick_bolgesi(p: Vector2) -> bool:
	if duzen.get("stick") is Dictionary: return p.distance_to(_stick_yer()) < 150.0 * clamp(size.y / 600.0, 0.8, 1.6) * boyut
	return p.x < size.x * 0.5
