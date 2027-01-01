# Dokunmatik kontroller ve skor tabelası. Çoklu dokunuş: sol yarıda serbest çubuk, sağda düğmeler.
extends Control
const T := preload("res://scripts/tema.gd")
var ana                      # main (isim etiketleri, radar)
var kod := ["", ""]          # skorbord: takım kodları (boşsa metin skoru — antrenman)
var renk := [Color("#d8443a"), Color("#3d7fd4")]
var yazi := [Color.WHITE, Color.WHITE]
var skor_s := [0, 0]
var ek_metin := ""           # uzatma: +2
var gol_bant := {}           # {kod, renk, yazi, ad, dk, kk} — 5 sn (saha.html golBant)
var _gb_t := 0.0
var deg_bant := []           # sıradaki değişiklik bantları [{faz, ad, kod, renk, yazi, sira}] (saha.html degBant)
var _db_t := 0.0
var agirlik_acik := 0.0      # DENGE paneli açık kalma süresi
const AGIRLIK_SV := [["Kapan", "KAPAN", -6, 0, "Tüm takım geride, pres yok; alan kapatılır."], ["Savunma", "SAVUN", -6, 7, "Hat geride, topa en yakın iki oyuncu baskı yapar."],
	["Dengeli", "DENGE", 0, 7, "Orta blok, dengeli baskı."], ["Hücum", "HÜCUM", 7, 7, "Hat yukarıda, oyuncular rakip yarıda karşılar."], ["Tam pres", "PRES", 7, 13, "Hat yukarıda, geniş alanda topa koşarak önde baskı."]]
const AGIRLIK_RENK := ["#5ec8f0", "#7ee0a0", "#f0c14b", "#f39a4a", "#f05a4a"]

var joy := Vector2.ZERO
var sut_basili := false
var baski_basili := false      # kolda "topa baskı": şut gücünden ayrı (saha.html OYN.baski)
var sut_sure := 0.0
var sut_birakti := -1.0      # bırakıldığı anda güç (0..1), okununca -1
var pas_bas := false
var pas_basili := false
var kos_basili := false
var degistir_bas := false
var yeniden_bas := false
var gec_bas := false          # kol: töreni / tekrarı geç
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
var etiket := {"sut": "Şut", "pas": "Pas", "mud": "Müdahale", "kay": "Kay"}   # duruma göre: Baskı / Kaleci / Çalım / Ara pas
var mud_bas := false
var kay_bas := false
var uzun_bas := false         # uzun pas / orta (klavye T, kolda LT)
var sut_tur := "normal"      # şut düğmesinden bırakırken kaydırma: yukarı aşırtma, yana plase, aşağı kontrollü
var _sut_bas_yer := Vector2.ZERO
var _klv_once := {}
var duzen := {}              # dokDuzen: düğme kimliği → {x, y} ekran oranı (saha.html DOK_OGELER)
var duzen_modu := false      # Kontrol yerleşimini düzenle ekranı
var _duzen_tmp := {}
var _surukle := ""
signal duzen_bitti(kaydet: bool, veri: Dictionary)
const DUZEN_OGELER := ["stick", "sut", "pas", "kos", "mud", "kay"]      # maç içi kamera düğmesi (saha.html kamBtn / V tuşu)
var var_kutu := "VAR"
var var_bant := ""          # adım 8d: VAR bandı (skorun altında)
var var_alt := ""
var var_renk := Color("#8b5cf6")
var var_ekran := false       # tekrar sırasında yayın çerçevesi
var ag_cubuk := []          # çevrimiçi maçta bağlantı kalitesi [yöneten, konuk] 0-4 (skorbordun iki yanında)
var ekran_etiket := "VAR · TEKRAR"
var pen_tablo := {}          # penaltı atışları tablosu: a, b (true/false listeleri), baslik, ev, dep
var egt_gorunur = null        # kontrol eğitimi: görünen düğmeler ("stick", "kos", "pas", "mud", "sut"); null = hepsi
var egt_vurgu := []          # nabızla vurgulanan yeni tuş
var skor_gizli := false      # eğitimde skorbord gizli
var tekrar_gizle := false    # gol tekrarında dokunmatik düğmeler gizli (Pas/Şut ile geçilir)

var _joy_id := -1
var kaydir_acik := false     # duran top kullanılırken ekranın boş yeri sağa sola kaydırılır (kamera döner)
var kaydir := 0.0            # okunmamış kaydırma (ekran genişliğine oran)
var _kay_id := -1
var _joy_merkez := Vector2.ZERO
var _joy_uc := Vector2.ZERO
var _dugme_id := {}          # dokunuş id → düğme adı
var _font: Font

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = T.Y8

func _dugmeler() -> Dictionary:
	var D := _dugmeler_varsayilan()
	var Y: Dictionary = _duzen_tmp if duzen_modu else duzen
	for k in Y:
		if D.has(k) and Y[k] is Dictionary: D[k][0] = Vector2(float(Y[k].x) * size.x, float(Y[k].y) * size.y)
	if egt_gorunur is Array and not duzen_modu:
		for k in D.keys():
			if not egt_gorunur.has(k): D.erase(k)
	elif not duzen_modu and ana != null and ana._duran_bekliyor() and ana.duran_oyuncu != null and ana.duran_oyuncu == ana.kontrol and not ana.demo and ana.ag_rol != "konuk" and ana.ant_tur == "":   # kendi duran topun: yalnız işe yarayan düğmeler
		for k in (["kay", "mud", "kos", "pas"] if ana.duran_tur == "penalti" else ["kay", "mud", "kos"]): D.erase(k)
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
	var ks := "Atla" if kaleci else ""
	var kn := Color(1, 1, 1, 0.2)
	# [merkez, yarıçap, etiket, dolgu, kenar]
	return {
		"sut": [kap + Vector2(157, 69) * k, 43.0 * k, ks if ks != "" else String(E.get("sut", "Şut")), T.AC, Color(1, 1, 1, 0.0)],
		"kos": [kap + Vector2(152, 160) * k, 40.0 * k, "Koş", Color(0.07, 0.11, 0.09, 0.84), kn],
		"pas": [kap + Vector2(37, 81) * k, 37.0 * k, ks if ks != "" else String(E.get("pas", "Pas")), Color(0.07, 0.11, 0.09, 0.84), Color(T.AC, 0.7)],
		"mud": [kap + Vector2(46, 158) * k, 36.0 * k, String(E.get("mud", "Müdahale")), Color(0.07, 0.11, 0.09, 0.84), kn],
		"kay": [kap + Vector2(35, 11) * k, 31.0 * k, String(E.get("kay", "Kay")), Color(0.07, 0.11, 0.09, 0.84), kn],
	}

# sağ üst çubuk (saha.html baskiBtn 103×40 · kamBtn 46×40 · ayarBtn 46×40)
func _ust_yerler() -> Dictionary:
	var k: float = _olc()
	var W := size.x
	var r := {"yen": Rect2(W - 46 * k, 0, 46 * k, 40 * k), "kam": Rect2(W - 92 * k, 0, 46 * k, 40 * k)}
	if kod[0] != "": r["agr"] = Rect2(W - 195 * k, 0, 103 * k, 40 * k)
	return r

func _olc() -> float: return clamp(size.y / 412.0, 0.8, 2.4)

func _agr_panel() -> Rect2:
	var k := _olc(); return Rect2(size.x - 6 * k - 262 * k, 46 * k, 262 * k, 96 * k)

func agirlik_seviye() -> int:
	var a := int(ana.ayarlar.al("agirlik", 0)); var b := int(ana.ayarlar.al("baski", 7))
	for i in 5: if AGIRLIK_SV[i][2] == a and AGIRLIK_SV[i][3] == b: return i
	return 3 if a > 0 else (1 if a < 0 else 2)

func agirlik_sec(i: int):
	ana.ayarlar.yaz("agirlik", AGIRLIK_SV[i][2]); ana.ayarlar.yaz("baski", AGIRLIK_SV[i][3]); agirlik_acik = 1.4; goster("Takım ağırlığı: " + String(AGIRLIK_SV[i][0]), 0.9)

# KAMERA DÜĞMESİ yalnız bilerek: kısa dokunuş, parmak düğmede kalkarsa ve o sırada pas/şut düğmesi basılı değilse (oyunda parmak kenarı
# değince açı değişip kaydoluyordu)
var _kam_dok := []
func _ust_dokun(p: Vector2, parmak := 0) -> bool:
	if agirlik_acik > 0.0:
		var pr := _agr_panel()
		if pr.has_point(p): agirlik_sec(clampi(int((p.x - pr.position.x) / (pr.size.x / 5.0)), 0, 4)); return true
	var Y := _ust_yerler()
	for a in Y:
		if Y[a].has_point(p):
			get_tree().call_group("ses", "tus")
			if a == "agr": agirlik_acik = 0.0 if agirlik_acik > 0.0 else 6.0
			elif a == "kam": agirlik_acik = 0.0; _kam_dok = [parmak, Time.get_ticks_msec(), p]
			else: agirlik_acik = 0.0; _bas(a, true)
			return true
	agirlik_acik = 0.0
	return false

# (28 Ara) KÖK NEDEN: hud gizliyken de dokunuş alıyordu; törendeki "Geç" düğmesi üstteki kamera/duraklat düğmelerinin üstüne bindiği için
# açı kendiliğinden değişiyordu. Maç düğmeleri yalnız maç ekranı gerçekten öndeyken basılır.
func acik_mi() -> bool:
	if not is_visible_in_tree() or get_tree().paused: return false
	if ana == null: return true
	if not ana.oyun_acik or (ana.toren != null and ana.toren.aktif) or (ana.oncesi != null and ana.oncesi.acik): return false
	return (ana.mac_katman == null or not ana.mac_katman.visible) and not (ana.durum in ["devre", "bitti"])
# Parmak kalkmadan ekran değişirse (duraklatma, tören, devre arası, uygulamadan çıkma) hiçbir düğme ve çubuk basılı kalmaz
func birak():
	_joy_id = -1; _kay_id = -1; kaydir = 0.0; joy = Vector2.ZERO; _dugme_id = {}; _kam_dok = []; pas_basili = false; kos_basili = false; sut_basili = false; baski_basili = false; _baski_sut = false; sut_birakti = -1.0; sut_tur = "normal"
	pas_bas = false; mud_bas = false; kay_bas = false; uzun_bas = false; degistir_bas = false; kamera_bas = false; yeniden_bas = false; gec_bas = false
func _notification(w):
	if w == NOTIFICATION_PAUSED or w == NOTIFICATION_VISIBILITY_CHANGED or w == NOTIFICATION_APPLICATION_FOCUS_OUT: birak()

func _input(e):
	if duzen_modu:
		_duzen_input(e); return
	if e is InputEventScreenTouch and e.pressed and not acik_mi(): return
	if e is InputEventScreenTouch:
		if e.pressed: kol_modu = false
		if e.pressed:
			if not tekrar_gizle and not var_ekran and _ust_dokun(e.position, e.index): queue_redraw(); return   # tekrarda üst çubuk çizilmez
			var hangi := _dugme_bul(e.position)
			if hangi != "":
				_dugme_id[e.index] = hangi
				if hangi == "sut": _sut_bas_yer = e.position
				_bas(hangi, true)
			elif kaydir_acik and e.position.distance_to(_stick_yer()) > 110.0 * clamp(size.y / 600.0, 0.8, 1.6) * boyut:   # çubuğun kendisi dışında her boş yer
				if _kay_id == -1: _kay_id = e.index
			elif _stick_bolgesi(e.position) and _joy_id == -1:
				_joy_id = e.index; _joy_merkez = e.position; _joy_uc = e.position; joy = Vector2.ZERO
		else:
			if _kam_dok.size() > 0 and _kam_dok[0] == e.index:
				if Time.get_ticks_msec() - _kam_dok[1] < 450 and e.position.distance_to(_kam_dok[2]) < size.y * 0.06 and _dugme_id.is_empty(): kamera_bas = true
				_kam_dok = []
			if e.index == _kay_id: _kay_id = -1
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
		if e.index == _kay_id: kaydir += e.relative.x / maxf(1.0, size.x)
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

var _baski_sut := false      # Şut düğmesi "Baskı" iken basıldı
var rakip_topta := false     # top rakibin ayağında: düğme yakında "Şut" yazsa da basış müdahaledir, top kazanılınca şuta dönmez
func baski_dugmesi() -> bool: return rakip_topta or String(etiket.get("sut", "")) == "Baskı"
func _bas(ad: String, basili: bool):
	if basili and not acik_mi(): return
	match ad:
		"sut":
			# BASKI / ŞUT (1 Oca, AZAT: "Baskı tuşu ile top alınınca şut düğmesi aktif oluyor, bırakınca şut çekiyor"): basış neyle başladıysa onunla biter
			# (saha.html sutBas / sutBirak, OYN.baski). Topa baskıyla başlayan basış top kazanılsa da şuta dönmez; şut için yeniden basılır.
			if basili:
				if baski_dugmesi(): baski_basili = true; _baski_sut = true; sut_basili = false
				else: sut_basili = true; sut_sure = 0.0
			elif _baski_sut: baski_basili = false; _baski_sut = false; sut_tur = "normal"
			elif sut_basili:
				if not savunma and _kol_once.get("deg", false): sut_tur = "asirtma"   # LB + şut
				sut_basili = false; sut_birakti = clamp(sut_sure / 0.9, 0.08, 1.0)
		"asi", "pla":   # aşırtma / plase şut: basılı tut, bırakınca vurulur
			if basili: _bas("sut", true)
			elif sut_basili: sut_tur = "asirtma" if ad == "asi" else "plase"; _bas("sut", false)
		"bsk":   # topa baskı: yalnız top rakipteyken; bırakınca şut çekmez
			baski_basili = basili and savunma
		"ara": if basili and not savunma: kay_bas = true
		"bec": if basili and not savunma: mud_bas = true
		"kal": if basili and savunma: pas_bas = true
		"gec": if basili: gec_bas = true
		"agw": if basili: agirlik_sec((agirlik_seviye() + 1) % 5)
		"pas":
			pas_basili = basili
			if basili: pas_bas = true
		"kos": kos_basili = basili
		"deg": if basili: degistir_bas = true
		"yen": if basili: yeniden_bas = true
		"kam": if basili: kamera_bas = true
		"mud": if basili: mud_bas = true
		"kay": if basili: kay_bas = true
		"uzun": if basili: uzun_bas = true

# KLAVYE (saha.html TUS_VARSAYILAN / AYAR.tuslar): Ayarlar > Klavye tuşları'ndan değişir; ok tuşları her zaman yön
const TUS_VARSAYILAN := {"yukari": KEY_W, "asagi": KEY_S, "sol": KEY_A, "sag": KEY_D, "kos": KEY_SHIFT, "sut": KEY_SPACE, "pas": KEY_E, "araPas": KEY_R, "uzunPas": KEY_T, "mudahale": KEY_F, "kay": KEY_C, "degistir": KEY_Q, "kamera": KEY_V, "beceri": KEY_X, "asirtma": KEY_G, "plase": KEY_B, "kaleci": KEY_Z}
const EYLEM := {"pas": "pas", "araPas": "ara", "uzunPas": "uzun", "mudahale": "mud", "kay": "kay", "degistir": "deg", "kamera": "kam", "beceri": "bec", "kaleci": "kal", "kos": "kos", "sut": "sut", "asirtma": "asi", "plase": "pla"}
var tuslar := {}
var tus_dinle := Callable()   # atama ekranı: basılan ilk tuş buraya gider
func tus(k: String) -> int: return int(tuslar.get(k, TUS_VARSAYILAN.get(k, 0)))
func _unhandled_key_input(e):
	if tus_dinle.is_valid() and e.pressed and not e.echo: var f := tus_dinle; tus_dinle = Callable(); get_viewport().set_input_as_handled(); f.call(e.physical_keycode if e.physical_keycode != 0 else e.keycode)
func klavye(dt: float):
	if get_viewport().gui_get_focus_owner() is LineEdit or tus_dinle.is_valid(): return
	var b1 := func(k: String, ok: int) -> float: return float(Input.is_physical_key_pressed(tus(k)) or Input.is_physical_key_pressed(ok))
	var k := Vector2(b1.call("sag", KEY_RIGHT) - b1.call("sol", KEY_LEFT), b1.call("asagi", KEY_DOWN) - b1.call("yukari", KEY_UP))
	if _joy_id == -1 and k != Vector2.ZERO: joy = k.normalized()
	elif _joy_id == -1: joy = Vector2.ZERO
	_kol(dt)
	if sut_basili: sut_sure += dt
	for t in EYLEM:
		var b := Input.is_physical_key_pressed(tus(t))
		if b != _klv_once.get(t, false): _klv_once[t] = b; _bas(EYLEM[t], b)

func _process(dt):
	if size != get_viewport_rect().size: size = get_viewport_rect().size
	klavye(dt)
	if mesaj_sure > 0.0:
		mesaj_sure -= dt
		if mesaj_sure <= 0.0: mesaj = ""
	kart_sure = max(0.0, kart_sure - dt)
	agirlik_acik = max(0.0, agirlik_acik - dt)
	if not gol_bant.is_empty():
		_gb_t += dt
		if _gb_t > 5.4: gol_bant = {}
	if not deg_bant.is_empty():
		_db_t += dt
		var bek: bool = ana.degs != null and ana.degs.suruyor() and (deg_bant.size() == 2 if ana.degs.aktif() else false)   # sahne sürerken bant sahneyle birlikte ilerler
		if (_db_t > 2.0 and not bek) or (deg_bant.size() == 2 and ana.degs != null and ana.degs.faz == "gir"): deg_bant.pop_front(); _db_t = 0.0
	queue_redraw()

func kart(renk: Color):
	kart_renk = renk; kart_sure = 1.3

# Maç sürerken olay yazısı gösterilmez (saha.html SAHA_OLAY_YAZI = false); antrenmanda ve zorunlu bildirimde görünür
var mesaj_zorla := false
func goster(m: String, s := 2.0, zorla := false):
	mesaj = m; mesaj_sure = s; mesaj_zorla = zorla

# Düğme: koyu dikey geçiş; Şut yeşil gradyan
func _yuvarlak(m: Vector2, r: float, vurgu: bool, basili: bool, a: float, kenar: Color):
	draw_circle(m + Vector2(0, 5), r + 3, Color(0, 0, 0, 0.16 * a), true, -1, true)
	var p := PackedVector2Array(); var c := PackedColorArray(); var c1 := Color("#a8ea6a") if vurgu else Color(0.10, 0.14, 0.19, 0.74); var c2 := Color("#7fd048") if vurgu else Color(0.045, 0.07, 0.10, 0.80)
	if basili: c1 = c1.lightened(0.25); c2 = c2.lightened(0.2)
	for i in 48:
		var n := Vector2.from_angle(i * TAU / 48.0); p.append(m + n * r); var q := c1.lerp(c2, clampf((n.x * 0.5 + n.y * 0.866) * 0.5 + 0.5, 0, 1)); q.a *= a; c.append(q)
	draw_polygon(p, c)
	draw_arc(m, r - 0.5, 0, TAU, 56, Color(kenar if kenar.a > 0.0 else c1, (kenar.a if kenar.a > 0.0 else 1.0) * a), 2.0, true)

func _yuv_kutu(r: Rect2, z: Color, yc: float, kenar := Color(0, 0, 0, 0)):
	var st := StyleBoxFlat.new(); st.bg_color = z; st.set_corner_radius_all(int(yc)); st.border_color = kenar; st.set_border_width_all(1 if kenar.a > 0.0 else 0); draw_style_box(st, r)

func _gen(f: Font, m: String, b: int) -> float: return f.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, b).x

# SKORBORD (saha.html #board): kod | skor | kod | süre; değişiklikte bant, golde altında gol bandı
func _tabela() -> Rect2:
	var k := _olc() * 0.98; var h := 38.0 * k; var y0 := 0.0
	var cam: Rect2
	if kod[0] == "":   # antrenman: metin
		var f1 := int(20 * k); cam = Rect2(0, 0, _gen(T.B7, skor, f1) + 28 * k + (_gen(T.B7, dakika, f1) + 12 * k if dakika != "" else 0.0), h)
		if skor.strip_edges() == "": return Rect2(0, 0, 10, h)
		_yuv_kutu(cam, Color(0.035, 0.055, 0.08, 0.88), 9 * k, Color(1, 1, 1, 0.12))
		draw_string(T.B7, Vector2(14 * k, h * 0.5 + f1 * 0.36), skor, HORIZONTAL_ALIGNMENT_LEFT, -1, f1, Color.WHITE)
		if dakika != "": draw_string(T.B7, Vector2(cam.size.x - 14 * k - _gen(T.B7, dakika, f1), h * 0.5 + f1 * 0.36), dakika, HORIZONTAL_ALIGNMENT_LEFT, -1, f1, Color("#f0c14b"))
		return cam
	var fk := int(18 * k); var fs := int(26 * k); var ft := int(18 * k)
	var kw := [_gen(T.B8, kod[0], fk) + 22 * k, _gen(T.B8, kod[1], fk) + 22 * k]
	var sm := "%d - %d" % skor_s; var sw := _gen(T.B8, sm, fs) + 22 * k + (34 * k if ag_cubuk.size() == 2 else 0.0); var tw := maxf(_gen(T.B7, dakika, ft), 34 * k) + 18 * k + (_gen(T.B7, ek_metin, int(20 * k)) + 6 * k if ek_metin != "" else 0.0)
	cam = Rect2(0, 0, 8 * k + kw[0] + sw + kw[1] + 8 * k + tw, h)
	draw_circle(Vector2(-100, -100), 1, Color.WHITE)
	_yuv_kutu(cam, Color(0.035, 0.055, 0.08, 0.88), 9 * k, Color(1, 1, 1, 0.12))
	var x := 4 * k; var by := h * 0.5
	for i in 2:
		if i == 1: x += sw + 4 * k
		_yuv_kutu(Rect2(x, 4 * k, kw[i], h - 8 * k), renk[i], 6 * k); draw_string(T.B8, Vector2(x + 11 * k, by + fk * 0.36), kod[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fk, yazi[i]); x += kw[i]
	if ag_cubuk.size() == 2:   # şebeke çubukları (odaAgCubuk): solda odayı kuranın, sağda konuğun kendi ölçümü
		for i in 2:
			var sv := int(ag_cubuk[i]); var ax: float = 4 * k + kw[0] + 5 * k if i == 0 else 4 * k + kw[0] + sw - 17 * k
			for j in 4:
				var bh: float = (4.0 + 3.0 * j) * k; var rk := Color(1, 1, 1, 0.22)
				if sv == 0: rk = Color(0.9, 0.325, 0.24, 0.5 if Time.get_ticks_msec() % 1000 < 500 else 0.15)
				elif j < sv: rk = Color("#34d27b") if sv >= 3 else (Color("#f0c14b") if sv == 2 else Color("#e5533d"))
				draw_rect(Rect2(ax + j * 3.6 * k, by + 7 * k - bh, 2.4 * k, bh), rk)
	draw_string(T.B8, Vector2(4 * k + kw[0] + 2 * k, by + fs * 0.36), sm, HORIZONTAL_ALIGNMENT_CENTER, sw, fs, Color.WHITE)
	x += 4 * k; draw_line(Vector2(x, 8 * k), Vector2(x, h - 8 * k), Color(1, 1, 1, 0.14), 1.0)
	draw_string(T.B7, Vector2(x + 9 * k, by + ft * 0.36), dakika, HORIZONTAL_ALIGNMENT_LEFT, -1, ft, Color(1, 1, 1, 0.92))
	if ek_metin != "": draw_string(T.B7, Vector2(x + 14 * k + _gen(T.B7, dakika, ft), by + ft * 0.36), ek_metin, HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * k), Color("#f0c14b"))
	if not deg_bant.is_empty():
		var d: Dictionary = deg_bant[0]; var gir: bool = d.faz == "gir"; var fa := int(19 * k); var fe := int(11.5 * k)
		var ad := String(d.ad).replace("i", "İ").to_upper(); var dg := maxf(cam.size.x, _gen(T.B8, d.kod, fk) + _gen(T.B8, ad, fa) + 80 * k + _gen(T.B7, d.sira, int(14 * k)))
		var ka := clampf(_db_t / 0.3, 0.0, 1.0)
		var dr := Rect2(0, 0, dg * ka, h); _yuv_kutu(dr, Color("#0d1216"), 9 * k, Color(1, 1, 1, 0.12))
		if ka >= 1.0:
			var dk: float = _gen(T.B8, d.kod, fk) + 18 * k; _yuv_kutu(Rect2(4 * k, 4 * k, dk, h - 8 * k), d.renk, 6 * k); draw_string(T.B8, Vector2(13 * k, by + fk * 0.36), d.kod, HORIZONTAL_ALIGNMENT_LEFT, -1, fk, d.yazi)
			draw_rect(Rect2(dk + 8 * k, 4 * k, 24 * k, h - 8 * k), Color("#2fae7a") if gir else Color("#d8443a"))
			var uc := Vector2(dk + 20 * k, by); var u := -5.0 * k if gir else 5.0 * k; draw_colored_polygon(PackedVector2Array([uc + Vector2(-6 * k, -u), uc + Vector2(6 * k, -u), uc + Vector2(0, u)]), Color.WHITE)
			draw_string(T.B7, Vector2(dk + 40 * k, by - 5 * k), "OYUNA GİRİYOR" if gir else "OYUNDAN ÇIKIYOR", HORIZONTAL_ALIGNMENT_LEFT, -1, fe, Color(1, 1, 1, 0.65)); draw_string(T.B8, Vector2(dk + 40 * k, by + 11 * k), ad, HORIZONTAL_ALIGNMENT_LEFT, -1, fa, Color.WHITE)
			if d.sira != "": draw_string(T.B7, Vector2(0, by + 4 * k), d.sira, HORIZONTAL_ALIGNMENT_RIGHT, dg - 9 * k, int(14 * k), Color(1, 1, 1, 0.7))
	if not gol_bant.is_empty():
		var g: Dictionary = gol_bant; var ac := clampf(_gb_t / 0.4, 0.0, 1.0) * clampf((5.4 - _gb_t) / 0.35, 0.0, 1.0); var gh := 36.0 * k; var gy := h + 4 * k
		var ga := (String(g.ad) if g.ad != "" else "Gol").replace("i", "İ").to_upper(); var f3 := int(20 * k); var gk: float = _gen(T.B8, g.kod, fk) + 24 * k; var dks := "%d'" % g.dk
		var gw := maxf(cam.size.x, gk + 36 * k + maxf(_gen(T.B8, ga, f3), 70 * k) + 24 * k + _gen(T.B7, dks, int(16 * k)) + 20 * k)
		_yuv_kutu(Rect2(0, gy, gw, gh * ac), Color("#0d1216"), 9 * k, Color(1, 1, 1, 0.12))
		if ac > 0.95:
			_yuv_kutu(Rect2(0, gy, gk, gh), g.renk, 9 * k); draw_string(T.B8, Vector2(12 * k, gy + gh * 0.5 + fk * 0.36), g.kod, HORIZONTAL_ALIGNMENT_LEFT, -1, fk, g.yazi)
			draw_char(T.IKON, Vector2(gk + 9 * k, gy + gh * 0.5 + 7 * k), String.chr(0xe95d), int(17 * k), Color.WHITE)
			draw_string(T.B7, Vector2(gk + 36 * k, gy + 13 * k), "KENDİ KALESİNE" if g.kk else "GOL", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color("#f0c14b")); draw_string(T.B8, Vector2(gk + 36 * k, gy + 29 * k), ga, HORIZONTAL_ALIGNMENT_LEFT, -1, f3, Color.WHITE)
			draw_string(T.B7, Vector2(0, gy + gh * 0.5 + 4.5 * k), dks, HORIZONTAL_ALIGNMENT_RIGHT, gw - 14 * k, int(16 * k), Color(1, 1, 1, 0.75))
	return cam

func _ust_ciz():
	var k := _olc(); var Y := _ust_yerler(); var sol: float = Y.kam.position.x if not Y.has("agr") else Y.agr.position.x
	var st := StyleBoxFlat.new(); st.bg_color = Color(0.035, 0.055, 0.08, 0.88); st.corner_radius_bottom_left = int(14 * k); st.border_color = Color(1, 1, 1, 0.12); st.border_width_left = 1; st.border_width_bottom = 1; draw_style_box(st, Rect2(sol, 0, size.x - sol, 40 * k))
	for a in ["yen", "kam"]:
		var r: Rect2 = Y[a]; if a == "kam" and Y.has("agr") or a == "yen": draw_line(r.position, r.position + Vector2(0, r.size.y), Color(1, 1, 1, 0.12), 1.0)
		var ch := String.chr(0xe90e if a == "yen" else 0xe977); var f := int(16 * k); draw_string(T.IKON, r.position + Vector2(0, r.size.y * 0.5 + f * 0.4), ch, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, f, Color.WHITE)
	if Y.has("agr"):
		var sv := agirlik_seviye(); var rk := Color(AGIRLIK_RENK[sv]); var x: float = Y.agr.position.x + 14 * k
		for i in 5: draw_rect(Rect2(x + i * 6 * k, 28 * k - (4 + i * 3) * k, 4 * k, (4 + i * 3) * k), rk if i <= sv else Color(1, 1, 1, 0.2))
		draw_string(T.B7, Vector2(x + 36 * k, 23 * k), AGIRLIK_SV[sv][1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color(1, 1, 1, 0.85))
		if agirlik_acik > 0.0:
			var p := _agr_panel(); _yuv_kutu(p, Color(0.05, 0.075, 0.105, 0.97), 12 * k, Color(1, 1, 1, 0.16)); draw_string(T.B7, p.position + Vector2(11 * k, 17 * k), "TAKIM AĞIRLIĞI", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.5 * k), Color(1, 1, 1, 0.6))
			var w := (p.size.x - 14 * k) / 5.0
			for i in 5:
				var c := Rect2(p.position.x + 7 * k + i * w, p.position.y + 22 * k, w - 3 * k, 50 * k); if i == sv: _yuv_kutu(c, Color(1, 1, 1, 0.08), 8 * k, Color(1, 1, 1, 0.35))
				var bh := (6 + i * 5) * k; draw_rect(Rect2(c.get_center().x - 6 * k, c.position.y + 33 * k - bh, 12 * k, bh), rk if i <= sv else Color(1, 1, 1, 0.22)); draw_string(T.Y7, Vector2(c.position.x, c.end.y - 5 * k), AGIRLIK_SV[i][0], HORIZONTAL_ALIGNMENT_CENTER, c.size.x, int(11.5 * k), Color(1, 1, 1, 0.85))
			draw_string(T.Y6, p.position + Vector2(10 * k, 88 * k), AGIRLIK_SV[sv][4], HORIZONTAL_ALIGNMENT_LEFT, p.size.x - 16 * k, int(16 * k), Color(1, 1, 1, 0.65))

# Oyuncu adı etiketleri: başın üstünde koyu hap + takım renginde küçük üçgen; uzaklaştıkça küçülür
func _dugme_simge(k: String, ad: String) -> String:
	if ad == "Atla": return "kurtaris"
	if ad == "Çalım": return "karistir"
	if ad in ["Uzun", "Orta", "Aşırt", "Ara pas", "Uzun pas"]: return "serbest"
	match k:
		"sut": return "baski" if ad == "Baskı" else ("hizSurus" if ad == "Zıpla" else "sut")
		"pas": return "karistir" if ad in ["Değiştir", "Oyuncu"] else ("kurtaris" if ad == "Kaleci" else "pasAlis")
		"kos": return "hizSurus"
		"mud": return "savunma"
	return "kay"
func _isimler():   # öncelik: kontrol ettiğin, topu olan, sonra yakından uzağa; üst üste binen isim yazılmaz, baraj ve nişan alınan kaleci yazılmaz
	if ana == null or ana.kamera == null or not ana.oyun_acik: return
	var cam: Camera3D = ana.kamera; var f := 1.0 / tan(deg_to_rad(cam.fov) * 0.5) * size.y * 0.5; var L := []; var dolu: Array[Rect2] = []
	var brj: Array = ana.get_meta("baraj", []); var nisan: bool = ana.dh != null and not ana.dh.H.is_empty() and ana.dh.H.get("kale", false)
	for o in ana.oyuncular:
		if o.dis or not o.visible or o.ad == "" or o in brj or (nisan and o.mevki == "K" and o.takim == -1): continue
		var p: Vector3 = o.global_position + Vector3(0, 2.12, 0)
		if cam.is_position_behind(p): continue
		var d := cam.global_position.distance_to(p); L.append([d - (1000.0 if o == ana.kontrol else (500.0 if ana.top.sahip == o else 0.0)), d, o, p])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for x in L:
		var o = x[2]; var b := int(clampf(f / x[1] * 0.36, 6.0, 15.0 * _olc())); var e := cam.unproject_position(x[3]); var bu: bool = o == ana.kontrol
		if e.x < -40 or e.x > size.x + 40 or e.y < 0 or e.y > size.y: continue
		var ps := String(o.ad).strip_edges().split(" ", false); var ad: String = ps[ps.size() - 1]; if o.mevki == "K" and ps.size() > 1: ad = ps[0].substr(0, 1) + ". " + ad
		if bu: b = int(b * 1.2)
		var w := _gen(T.Y7, ad, b); var r := Rect2(e.x - w / 2 - 2, e.y - b * 1.1, w + 4, b * 1.25); var u := b * 0.32
		if bu or not dolu.any(func(q): return q.intersects(r)):
			dolu.append(r); var yp := Vector2(e.x - w / 2, e.y - b * 0.18); draw_string_outline(T.Y7, yp, ad, HORIZONTAL_ALIGNMENT_LEFT, -1, b, maxi(3, int(b * 0.34)), Color(0.02, 0.04, 0.06, 0.72)); draw_string(T.Y7, yp, ad, HORIZONTAL_ALIGNMENT_LEFT, -1, b, Color(1, 1, 1, 1.0 if bu else 0.88))
		draw_colored_polygon(PackedVector2Array([Vector2(e.x - u, e.y + b * 0.35), Vector2(e.x + u, e.y + b * 0.35), Vector2(e.x, e.y + b * 0.8)]), renk[0 if o.takim == 1 else 1])

# RADAR (saha.html #radar 186×120, altta ortada)
func _radar_ciz():
	if ana == null or not ana.oyun_acik or not ana.ayarlar.al("radar", true) or not duraklat_simge or ana.ant_tur != "" or kaydir_acik: return
	var k := _olc(); var W := 146.0 * k; var H := 94.0 * k; var r := Rect2((size.x - W) / 2, size.y - H - 10 * k, W, H); var pd := 5.0 * k
	_yuv_kutu(r, Color(0.03, 0.055, 0.08, 0.46), 8 * k)
	var ic := r.grow(-pd); draw_rect(ic, Color(1, 1, 1, 0.28), false, 1.2); draw_line(Vector2(r.get_center().x, ic.position.y), Vector2(r.get_center().x, ic.end.y), Color(1, 1, 1, 0.35), 1.4); draw_arc(r.get_center(), 12 * k, 0, TAU, 32, Color(1, 1, 1, 0.35), 1.4, true)
	var yer := func(v: Vector3) -> Vector2: return ic.position + Vector2(clampf((v.x + 52.5) / 105.0, 0, 1) * ic.size.x, clampf((v.z + 34.0) / 68.0, 0, 1) * ic.size.y)
	for o in ana.oyuncular:
		if not o.dis: draw_circle(yer.call(o.position), (2.2 if o.mevki == "K" else 2.6) * k, Color("#e8564c") if o.takim == 1 else Color("#5a97e8"), true, -1, true)
	if ana.kontrol != null: draw_arc(yer.call(ana.kontrol.position), 4.6 * k, 0, TAU, 24, Color("#6fd3ff"), 1.4 * k, true)
	draw_circle(yer.call(ana.top.position), 2.1 * k, Color.WHITE, true, -1, true)

func _draw():
	var o: float = clamp(size.y / 600.0, 0.8, 1.6)
	if not duzen_modu and not tekrar_gizle and not var_ekran: _isimler(); _radar_ciz()
	var r := _tabela() if not skor_gizli and not tekrar_gizle else Rect2(Vector2(18, 14) * o, Vector2(10, 36 * o))
	if not tekrar_gizle and not var_ekran and not duzen_modu: _ust_ciz()
	# VAR bandı ve tekrar çerçevesi (saha.html varBand / yayın ekranı)
	if var_ekran:
		pass   # tekrarda yazı / çerçeve yok (AZAT, 25 Ara)
	if var_bant != "":
		var bs := int(18 * o); var as_ := int(13 * o)
		var bw: float = max(_font.get_string_size(var_bant, HORIZONTAL_ALIGNMENT_LEFT, -1, bs).x, _font.get_string_size(var_alt, HORIZONTAL_ALIGNMENT_LEFT, -1, as_).x) + 86 * o
		var br := Rect2(Vector2((size.x - bw) * 0.5, 62 * o), Vector2(bw, 52 * o))
		_yuv_kutu(br, Color(0.035, 0.055, 0.08, 0.94), 9 * o, Color(1, 1, 1, 0.12))
		_yuv_kutu(Rect2(br.position, Vector2(56 * o, br.size.y)), var_renk, 9 * o)
		draw_string(_font, br.position + Vector2(8 * o, 33 * o), var_kutu, HORIZONTAL_ALIGNMENT_CENTER, 40 * o, int(17 * o), Color.WHITE)
		draw_string(_font, br.position + Vector2(68 * o, 23 * o), var_bant, HORIZONTAL_ALIGNMENT_LEFT, -1, bs, Color.WHITE)
		draw_string(_font, br.position + Vector2(68 * o, 42 * o), var_alt, HORIZONTAL_ALIGNMENT_LEFT, -1, as_, Color(1, 1, 1, 0.72))
	# penaltı atışları tablosu (saha.html penTablo): ekranın üstünde ortada
	if not pen_tablo.is_empty():
		var n: int = max(5, max(pen_tablo.a.size(), pen_tablo.b.size()))
		var hs := int(14 * o); var ad_w := 92 * o; var top_w := 22 * o
		var pw: float = ad_w + n * top_w + 50 * o
		var pr := Rect2(Vector2((size.x - pw) * 0.5, 120 * o), Vector2(pw, 86 * o))
		_yuv_kutu(pr, Color(0.035, 0.055, 0.08, 0.92), 9 * o, Color(1, 1, 1, 0.12))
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
	if fps_goster and not tekrar_gizle: draw_string(_font, Vector2(size.x - 420 * _olc() / 1.4 - 60, 24 * o), fps_metin, HORIZONTAL_ALIGNMENT_RIGHT, 110 * o, int(13 * o), Color(1, 1, 1, 0.7))
	# mesaj
	if mesaj != "" and (kod[0] == "" or mesaj_zorla):
		var ms := int((54 if mesaj.length() < 24 else 30) * o)   # uzun ipucu oyunu kapatmaz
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
	if kol_modu and not duzen_modu: return   # kolla oynanıyor: dokunmatik düğmeler gizli, ekrana dokununca geri gelir
	if var_bant != "" or tekrar_gizle: return   # VAR incelemesinde ve gol tekrarında dokunmatik kontroller gizli
	# çubuk
	var sy: float = clamp(saydam, 0.15, 1.0)
	var stick_gor: bool = not (egt_gorunur is Array) or egt_gorunur.has("stick") or duzen_modu
	if not stick_gor: pass
	else:
		var c: Vector2 = _joy_merkez if _joy_id != -1 else _stick_yer(); var jr: float = 61.0 * _olc() * boyut; var bos: float = 1.0 if _joy_id != -1 or duzen_modu else 0.8
		draw_circle(c, jr, Color(0.04, 0.08, 0.06, 0.34 * sy * bos), true, -1, true); draw_arc(c, jr, 0, TAU, 56, Color(1, 1, 1, 0.24 * sy), 1.5, true)
		draw_circle(c + (joy * jr * 0.8 if _joy_id != -1 else Vector2.ZERO), 25.0 * _olc() * boyut, Color(1, 1, 1, 0.42 * sy * bos), true, -1, true)
		if duzen_modu: draw_string(_font, c + Vector2(-60 * o, jr + 20 * o), "JOYSTICK", HORIZONTAL_ALIGNMENT_CENTER, 120 * o, int(13 * o), Color(1, 1, 1, 0.8))
	# düğmeler
	var D := _dugmeler()
	for k in D:
		var d = D[k]
		var basili: bool = (k == "sut" and (sut_basili or baski_basili)) or (k == "pas" and pas_basili) or (k == "kos" and kos_basili)
		var a2: float = sy
		_yuvarlak(d[0], d[1], k == "sut", basili, a2, d[4])
		if k == "kos" and kond >= 0.0 and kond < 99.0:   # koşu gücü halkası (saha.html --kos)
			draw_arc(d[0], d[1] - 3, -PI / 2, -PI / 2 + TAU * clampf((kond - 25.0) / 75.0, 0.02, 1.0), 48, Color("#9be15d") if kond > 70.0 else (Color("#e4b23c") if kond > 45.0 else Color("#d8443a")), 4.0, true)
		# simge üstte, adı altında: uzaktan simge, öğrenirken yazı okunur
		var yr := Color(T.ACTX if k == "sut" else Color.WHITE, 0.96 * a2); var ls := int(d[1] * 0.50); var ad_: String = d[2]; var lw := _gen(T.B7, ad_, ls); if lw > d[1] * 1.62: ls = int(ls * d[1] * 1.62 / lw); lw = d[1] * 1.62
		var sb: float = d[1] * 0.74; draw_texture_rect(T.svg(_dugme_simge(k, ad_), 44), Rect2(d[0] + Vector2(-sb / 2.0, -d[1] * 0.66), Vector2(sb, sb)), false, yr)
		draw_string(T.B7, d[0] + Vector2(-lw / 2.0, d[1] * 0.50), ad_, HORIZONTAL_ALIGNMENT_LEFT, -1, ls, yr)
		if egt_vurgu.has(k):   # eğitimde yeni tuş: nabız halkası
			var nb: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
			draw_arc(d[0], d[1] + (6.0 + 6.0 * nb) * o, 0, TAU, 48, Color(0.49, 0.88, 0.54, 0.9 - 0.5 * nb), 4 * o, true)
		if k == "sut" and sut_basili:   # güç çubuğu
			var g: float = clamp(sut_sure / 0.9, 0.0, 1.0)
			draw_arc(d[0], d[1] + 8 * o, -PI / 2, -PI / 2 + TAU * g, 48, Color(1, 0.85, 0.2), 6 * o, true)

# KONSOL KOLU (saha.html KOL_EYLEMLER / kolHareket): her olay ayrı atanır; çubuk, ölü bölge, tepki, titreşim Ayarlar > Konsol kolu ayarları'nda
const KOL_VARSAYILAN := {"pas": JOY_BUTTON_A, "sut": JOY_BUTTON_B, "mud": JOY_BUTTON_X, "kay": JOY_BUTTON_Y, "deg": JOY_BUTTON_LEFT_SHOULDER, "ara": JOY_BUTTON_RIGHT_SHOULDER, "uzun": 100, "kos": 101, "gec": JOY_BUTTON_BACK, "yen": JOY_BUTTON_START,
	"agw": JOY_BUTTON_RIGHT_STICK, "bsk": JOY_BUTTON_LEFT_STICK, "bec": -1, "asi": -1, "pla": -1, "kal": -1, "kam": -1, "menuSec": JOY_BUTTON_A, "menuGeri": JOY_BUTTON_B, "sekmeSol": JOY_BUTTON_LEFT_SHOULDER, "sekmeSag": JOY_BUTTON_RIGHT_SHOULDER}
const KOL_MENU := ["menuSec", "menuGeri", "sekmeSol", "sekmeSag"]
const KOL_TUS_ADI := {0: "A / ✕", 1: "B / ○", 2: "X / □", 3: "Y / △", 4: "Back / Select", 5: "Home / PS", 6: "Start / Options", 7: "Sol çubuk (bas)", 8: "Sağ çubuk (bas)",
	9: "LB / L1", 10: "RB / R1", 11: "Yön ↑", 12: "Yön ↓", 13: "Yön ←", 14: "Yön →", 100: "LT / L2", 101: "RT / R2"}
const KOL_HRK := {"cubuk": "oto", "ax": [0, 1], "tersX": false, "tersY": false, "yon": true, "olu": 0.15, "egri": "dogrusal", "kosUc": false, "titresim": true, "titGuc": 0.7, "kolSec": ""}
var kol_harita := KOL_VARSAYILAN.duplicate()
var kol_hrk := KOL_HRK.duplicate()
var kol_dinle := ""
var _kol_dinle_once := {}
var _kol_once := {}
var _kol_uc := false
var kol_modu := false
signal kol_atandi(eylem: String, tus: int)
func kol_no() -> int:   # seçilen kol, yoksa ilk bağlı kol
	var L := Input.get_connected_joypads()
	if L.is_empty(): return 0 if has_meta("kol_test") else -1
	for i in L: if String(kol_hrk.kolSec) != "" and Input.get_joy_name(i) == String(kol_hrk.kolSec): return i
	return kol_son if L.has(kol_son) else L[0]
var kol_son := -1          # en son tuşuna basılan / çubuğu oynatılan kol
func kol_hareket() -> Vector2:   # hareket çubuğu: seçim, ters yön, ölü bölge ve tepki uygulanmış
	var no := kol_no(); if no < 0: return Vector2.ZERO
	var al := func(a: int, b: int): return Vector2(Input.get_joy_axis(no, a), Input.get_joy_axis(no, b))
	var h := kol_hrk; var j: Vector2 = al.call(0, 1)
	match String(h.cubuk):
		"sag": j = al.call(2, 3)
		"ozel": j = al.call(int(h.ax[0]), int(h.ax[1]))
		"oto": var j2: Vector2 = al.call(2, 3); if j2.length() > j.length() and j.length() < float(h.olu): j = j2
	if h.tersX: j.x = -j.x
	if h.tersY: j.y = -j.y
	var u := j.length(); var o := float(h.olu)
	if u <= o: j = Vector2.ZERO
	else: var g := clampf((u - o) / maxf(0.05, 0.95 - o), 0.0, 1.0); j = j / u * (g * g * 0.65 + g * 0.35 if h.egri == "hassas" else g)
	if h.yon and j == Vector2.ZERO: j = Vector2(float(Input.is_joy_button_pressed(no, 14)) - float(Input.is_joy_button_pressed(no, 13)), float(Input.is_joy_button_pressed(no, 12)) - float(Input.is_joy_button_pressed(no, 11))).limit_length(1.0)
	return j
func _kol(_dt: float):
	if kol_no() < 0: return
	if kol_dinle != "":   # tuş atama: yeni basılan ilk tuş / tetik / eksen
		var T2 := range(0, 21) + [100, 101] + range(200, 220)
		if _kol_dinle_once.is_empty():
			for i in T2: _kol_dinle_once[i] = _kol_basili(i)
			return
		for i in T2:
			var b2 := _kol_basili(i)
			if b2 and not _kol_dinle_once.get(i, false):
				var e2 := kol_dinle; kol_dinle = ""; _kol_dinle_once.clear()
				for ey in kol_harita: _kol_once[ey] = _kol_basili(int(kol_harita[ey]))
				emit_signal("kol_atandi", e2, i); return
			_kol_dinle_once[i] = b2
		return
	var j := kol_hareket()
	if _joy_id == -1 and j != Vector2.ZERO: kol_modu = true; joy = j; set_meta("kol_joy", true)
	elif _joy_id == -1 and has_meta("kol_joy"): joy = Vector2.ZERO; remove_meta("kol_joy")
	var uc: bool = kol_hrk.kosUc and j.length() > 0.94
	if uc != _kol_uc: _kol_uc = uc; _bas("kos", uc or _kol_once.get("kos", false))
	for ey in kol_harita:
		if ey in KOL_MENU: continue
		var b := _kol_basili(int(kol_harita[ey]))
		if b != _kol_once.get(ey, false):
			_kol_once[ey] = b; if b: kol_modu = true
			_bas(ey, b)
func _kol_basili(i: int) -> bool:   # 100/101 tetikler, 200+ eksen (çift: +, tek: −)
	var no := kol_no(); if i < 0 or no < 0: return false
	if i == 100: return Input.get_joy_axis(no, JOY_AXIS_TRIGGER_LEFT) > 0.5
	if i == 101: return Input.get_joy_axis(no, JOY_AXIS_TRIGGER_RIGHT) > 0.5
	if i >= 200: var e := (i - 200) / 2; return e not in [0, 1, 4, 5] and Input.get_joy_axis(no, e) * (1.0 if i % 2 == 0 else -1.0) > 0.7
	return Input.is_joy_button_pressed(no, i)
func titret(ms: float, guc := 0.6):
	if kol_no() >= 0 and kol_hrk.titresim: var g := minf(1.0, guc * float(kol_hrk.titGuc) / 0.7); Input.start_joy_vibration(kol_no(), g * 0.6, g, ms / 1000.0)

static func kol_tus_adi(i) -> String:
	if i == null or int(i) < 0: return "—"
	if int(i) >= 200: return "Eksen %d %s" % [(int(i) - 200) / 2, "−" if int(i) % 2 else "+"]
	return KOL_TUS_ADI.get(int(i), "Tuş %d" % int(i))


# ── KONTROL YERLEŞİMİ DÜZENLEME (saha.html dokDuzenAc) ──
func duzen_ac():
	_duzen_tmp = duzen.duplicate(true); duzen_modu = true; _surukle = ""; queue_redraw()

func duzen_vazgec(): duzen_modu = false; emit_signal("duzen_bitti", false, {})
func _duzen_alt() -> Array:
	var o: float = clamp(size.y / 600.0, 0.8, 1.6)
	var w := 150.0 * o; var h := 44.0 * o; var y := size.y * 0.5 - h * 0.5
	var x0 := size.x * 0.5 - (w * 3 + 20 * o) * 0.5
	return [[Rect2(Vector2(x0, y), Vector2(w, h)), "sifirla", "Sıfırla"], [Rect2(Vector2(x0 + w + 10 * o, y), Vector2(w, h)), "vazgec", "Vazgeç"],
		[Rect2(Vector2(x0 + 2 * (w + 10 * o), y), Vector2(w, h)), "kaydet", "Kaydet"]] + _duzen_kay(o, y - h - 12 * o)
func _duzen_kay(o: float, y: float) -> Array:   # Parlaklık ve Boyut: − / + (saha.html dokDuzenEkran kaydırıcıları)
	var L := []; var x := size.x * 0.5 - 235.0 * o
	for a in [["par", "Parlaklık", saydam], ["boy", "Boyut", boyut]]:
		L.append([Rect2(x, y, 44 * o, 44 * o), a[0] + "-", "−"]); L.append([Rect2(x + 48 * o, y, 128 * o, 44 * o), "", "%s %%%d" % [a[1], roundi(a[2] * 100)]]); L.append([Rect2(x + 180 * o, y, 44 * o, 44 * o), a[0] + "+", "+"]); x += 246.0 * o
	return L

func _duzen_input(e):
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		var p: Vector2 = e.position
		if e.pressed:
			for b in _duzen_alt():
				if b[0].has_point(p):
					match b[1]:
						"par-", "par+": ana.ayarlar.yaz("dokSaydam", clampf(saydam + (0.05 if b[1] == "par+" else -0.05), 0.15, 1.0))
						"boy-", "boy+": ana.ayarlar.yaz("dokBoyut", clampf(boyut + (0.05 if b[1] == "boy+" else -0.05), 0.7, 1.5))
						"sifirla": _duzen_tmp = {}; ana.ayarlar.yaz("dokSaydam", 1.0); ana.ayarlar.yaz("dokBoyut", 1.0)
						"vazgec": duzen_vazgec()
						"kaydet": duzen_modu = false; duzen = _duzen_tmp.duplicate(true); emit_signal("duzen_bitti", true, duzen)
					queue_redraw(); return
			var D := _dugmeler()
			_surukle = ""
			for k in D:
				if k in DUZEN_OGELER and p.distance_to(D[k][0]) < D[k][1] * 1.3: _surukle = k
			if _surukle == "" and p.distance_to(_stick_yer()) < 61.0 * _olc() * boyut * 1.4: _surukle = "stick"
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
