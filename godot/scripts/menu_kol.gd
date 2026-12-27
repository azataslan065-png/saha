# KONSOL KOLU AYARLARI (saha.html kolAtamaCiz): kol seçimi, canlı test, çubuk ve hareket, tuşlar, titreşim
extends RefCounted
const T = preload("res://scripts/tema.gd")
const AD := {"pas": "Kısa pas", "ara": "Ara pas (savunma arkasına)", "uzun": "Uzun pas / orta (havadan)", "sut": "Şut (basılı tut = güç; rakipteyken baskı)", "kos": "Koş (basılı tut)", "mud": "Müdahale", "kay": "Kayarak müdahale", "bsk": "Topa baskı (basılı tut)",
	"deg": "Oyuncu değiştir", "bec": "Çalım hareketi (Müdahale de yapar)", "asi": "Aşırtma şut (basılı tut)", "pla": "Plase şut (basılı tut)", "kal": "Kaleciyi öne çıkar (Pas da yapar)", "agw": "Takım ağırlığı (sırayla)", "kam": "Kamera açısı", "yen": "Duraklat / devam et", "gec": "Töreni / tekrarı geç",
	"menuSec": "Menüde seç", "menuGeri": "Menüde geri", "sekmeSol": "Önceki sekme", "sekmeSag": "Sonraki sekme"}
const GRUP := [["HÜCUM", ["pas", "ara", "uzun", "sut", "plase", "pla", "asi", "bec"]], ["SAVUNMA", ["mud", "kay", "bsk", "deg", "kal"]], ["GENEL", ["kos", "agw", "kam", "yen", "gec"]], ["MENÜ", ["menuSec", "menuGeri", "sekmeSol", "sekmeSag"]]]

class Canli extends Control:   # sol, sağ ve hareket çubuğu + basılan tuşlar
	var hud
	var alg := {}
	var bitti: Callable
	func _init(): custom_minimum_size = Vector2(0, 128)
	func _process(_d):
		queue_redraw(); if alg.is_empty(): return
		var no: int = hud.kol_no(); if no < 0 or Time.get_ticks_msec() - int(alg.t) > 15000: alg = {}; bitti.call({}); return
		var en := -1; var ev := 0.0
		for e in 10:
			if alg.adim == 2 and e == alg.x: continue
			var d: float = Input.get_joy_axis(no, e) - float(alg.taban[e]); if absf(d) > absf(ev): ev = d; en = e
		if alg.adim == 1.5: if absf(Input.get_joy_axis(no, alg.x) - float(alg.taban[alg.x])) < 0.3: alg.adim = 2; alg.t = Time.get_ticks_msec(); bitti.call(alg); return
		if en < 0 or absf(ev) < 0.7 or alg.adim == 1.5: return
		if alg.adim == 1: alg.x = en; alg.tx = ev < 0; alg.adim = 1.5; alg.t = Time.get_ticks_msec(); bitti.call(alg)
		else: var s := {"cubuk": "ozel", "ax": [alg.x, en], "tersX": alg.tx, "tersY": ev > 0}; alg = {}; bitti.call(s)
	func _draw():
		var no: int = hud.kol_no(); var ax := func(i): return Input.get_joy_axis(no, i) if no >= 0 else 0.0
		var L := [["Sol çubuk", Vector2(ax.call(0), ax.call(1))], ["Sağ çubuk", Vector2(ax.call(2), ax.call(3))], ["Hareket", hud.kol_hareket()]]
		for i in 3:
			var c := Vector2(70 + i * 130, 50); draw_circle(c, 42, Color(1, 1, 1, 0.05)); draw_arc(c, 42, 0, TAU, 48, T.AC if i == 2 else Color(1, 1, 1, 0.3), 2, true); draw_circle(c, 42 * float(hud.kol_hrk.olu), Color(1, 1, 1, 0.08)); draw_circle(c + (L[i][1] as Vector2).limit_length(1.0) * 34, 9, T.AC if i == 2 else T.TX, true, -1, true)
			draw_string(T.Y6, Vector2(c.x - 60, 114), L[i][0], HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color(T.TX, 0.7))
		var B := []; for i in range(0, 21) + [100, 101] + range(200, 220): if hud._kol_basili(i): B.append(hud.kol_tus_adi(i))
		draw_string(T.Y6, Vector2(430, 40), "Tuş testi:", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(T.TX, 0.7)); draw_string(T.Y9, Vector2(430, 70), " + ".join(B) if B.size() > 0 else "—", HORIZONTAL_ALIGNMENT_LEFT, size.x - 440, 21, T.AC)

static func kur(m) -> Control:
	var hud = m._main.hud; var H: Dictionary = hud.kol_hrk; var kay: ScrollContainer = m._kaydir(); var v: VBoxContainer = kay.get_child(0)
	var yaz := func(k: String, d): var h: Dictionary = (m.ayarlar.al("kolHareket", {}) as Dictionary).duplicate(); h[k] = d; m.ayarlar.yaz("kolHareket", h); m._ac("kol")
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 14); v.add_child(ust); ust.add_child(m._dug("‹ Ayarlar", func(): hud.kol_dinle = ""; m._ac("ayarlar"), true)); ust.add_child(T.yazi("Konsol kolu", 21, T.TX, T.Y9))
	var L := Input.get_connected_joypads(); var k1: VBoxContainer = m._ayar_kart("Kol", v)
	if L.is_empty(): k1.add_child(T.yazi("Kol görünmüyor. Kolu bağla ve herhangi bir tuşuna bas.", 16, Color(T.TX, 0.7), T.Y5))
	for i in L:
		var ad := Input.get_joy_name(i); var sec: bool = H.kolSec == ad; k1.add_child(m._ayar_satir(ad, "Seçili" if sec else ("Kullanılıyor" if i == hud.kol_no() else "Hazır"), m._hap("Otomatik" if sec else "Bunu kullan", sec, func(): yaz.call("kolSec", "" if sec else ad))))
	var k2: VBoxContainer = m._ayar_kart("Canlı test", v); var c := Canli.new(); c.hud = hud; k2.add_child(c)
	var k3: VBoxContainer = m._ayar_kart("Çubuk ve hareket", v)
	var seg := func(k: String, S: Array) -> Control:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6)
		for x in S: h.add_child(m._hap(x[1], H[k] == x[0], func(): yaz.call(k, x[0])))
		return h
	var ac := func(k: String) -> Control: return m._hap("Açık" if H[k] else "Kapalı", H[k], func(): yaz.call(k, not H[k]))
	k3.add_child(m._ayar_satir("Hareket çubuğu", "Otomatik: hangisi itilirse", seg.call("cubuk", [["oto", "Otomatik"], ["sol", "Sol"], ["sag", "Sağ"], ["ozel", "Özel"]])))
	var ab: Button = m._hap("Çubuğu algıla", false, func(): pass); k3.add_child(m._ayar_satir("Çubuk tanınmıyor mu?", ("Özel: eksen %d / %d" % [int(H.ax[0]), int(H.ax[1])]) if H.cubuk == "ozel" else "Kolun eksenlerini kendisinden öğren", ab))
	ab.pressed.connect(func():
		if hud.kol_no() < 0: m._bildir("Önce kolu bağla ve bir tuşuna bas"); return
		var tb := []; for e in 10: tb.append(Input.get_joy_axis(hud.kol_no(), e))
		c.alg = {"adim": 1, "taban": tb, "t": Time.get_ticks_msec()}; ab.text = "Hareket çubuğunu SAĞA it ve tut…")
	c.bitti = func(a: Dictionary):
		if a.has("cubuk"):
			var h: Dictionary = (m.ayarlar.al("kolHareket", {}) as Dictionary).duplicate(); h.merge(a, true); m.ayarlar.yaz("kolHareket", h); m._bildir("Çubuk tanındı: eksen %d / %d" % a.ax); m._ac("kol")
		elif a.has("adim"): ab.text = "Çubuğu bırak…" if a.adim == 1.5 else "Şimdi çubuğu YUKARI it ve tut…"
		else: ab.text = "Çubuğu algıla"
	k3.add_child(m._ayar_satir("Yatay yönü ters çevir", "", ac.call("tersX"))); k3.add_child(m._ayar_satir("Dikey yönü ters çevir", "", ac.call("tersY")))
	k3.add_child(_kayan(m, "Ölü bölge", "Çubuğun tepki vermediği orta alan", 3, 40, 1, roundi(float(H.olu) * 100), "olu"))
	k3.add_child(m._ayar_satir("Tepki", "Hassas: küçük itişte yavaş, ince ayar", seg.call("egri", [["dogrusal", "Doğrusal"], ["hassas", "Hassas"]])))
	k3.add_child(m._ayar_satir("Çubuk sonuna kadar itilince koş", "", ac.call("kosUc"))); k3.add_child(m._ayar_satir("Yön tuşlarıyla hareket", "", ac.call("yon")))
	var k4: VBoxContainer = m._ayar_kart("Tuşlar", v); k4.add_child(T.yazi("Bir karta dokun, sonra koldaki tuşa bas (tetik ve yön tuşları da olur).", 15, Color(T.TX, 0.7), T.Y5))
	for G in GRUP:
		k4.add_child(T.yazi(G[0], 14, Color(T.TX, 0.6), T.Y9)); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 8); k4.add_child(g)
		for e in G[1]:
			if not AD.has(e): continue
			var din: bool = hud.kol_dinle == e; var b := Button.new(); b.custom_minimum_size = Vector2(0, 58); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; T.dugme_zemin(b, T.kutu(Color("#f5c542", 0.18) if din else T.S2, 16, Color("#f5c542") if din else T.BR, 14, 6), T.TX, 15)
			var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 16; h.offset_right = -14; h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h); var l := T.yazi(AD[e], 16, T.TX, T.Y6); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; h.add_child(l); h.add_child(T.yazi("Bir tuşa bas…" if din else hud.kol_tus_adi(hud.kol_harita.get(e, -1)), 16, Color("#f5c542") if din else T.AC, T.Y9))
			b.pressed.connect(func(): hud._kol_dinle_once.clear(); hud.kol_dinle = e; m._ac("kol")); g.add_child(b)
	var k5: VBoxContainer = m._ayar_kart("Titreşim", v); k5.add_child(m._ayar_satir("Titreşim", "", ac.call("titresim"))); k5.add_child(_kayan(m, "Güç", "", 10, 100, 5, roundi(float(H.titGuc) * 100), "titGuc")); k5.add_child(m._ayar_satir("Titreşimi dene", "", m._hap("Dene", false, func(): hud.titret(350, 0.7))))
	var alt: Button = m._dug("Varsayılana dön", func(): m.ayarlar.yaz("kolTus", {}); m.ayarlar.yaz("kolHareket", {}); m._ac("kol"), true); v.add_child(alt)
	for x in hud.kol_atandi.get_connections(): hud.kol_atandi.disconnect(x.callable)
	hud.kol_atandi.connect(func(e: String, t: int): _ata(m, hud, e, t))
	return kay
static func _kayan(m, et: String, alt: String, a: int, b: int, ad: int, d: int, k: String) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); var s := HSlider.new(); s.min_value = a; s.max_value = b; s.step = ad; s.value = d; s.custom_minimum_size = Vector2(240, 40); var l := T.yazi("%%%d" % d, 17, T.AC, T.Y9); l.custom_minimum_size.x = 56
	s.value_changed.connect(func(x): l.text = "%%%d" % int(x); var y: Dictionary = (m.ayarlar.al("kolHareket", {}) as Dictionary).duplicate(); y[k] = x / 100.0; m.ayarlar.yaz("kolHareket", y)); h.add_child(s); h.add_child(l); return m._ayar_satir(et, alt, h)
static func _ata(m, hud, e: String, t: int):   # aynı gruptaki başka işte olan tuş onunla yer değiştirir
	var K: Dictionary = hud.kol_harita.duplicate(); var gr: bool = e in hud.KOL_MENU; var eski: int = K.get(e, -1)
	for x in K: if x != e and (x in hud.KOL_MENU) == gr and int(K[x]) == t: K[x] = eski
	K[e] = t; m.ayarlar.yaz("kolTus", K); if m.sekme == "kol": m._ac("kol")

static func ozet(m, k: VBoxContainer):   # Ayarlar > Konsol kolu kartı: bağlı kol, tuş özeti, hareket (sayAyarCiz)
	var hud = m._main.hud; var H: Dictionary = hud.kol_hrk; var no: int = hud.kol_no(); var y := func(t: String, b: int, r: Color, f = T.Y6): var l := T.yazi(t, b, r, f); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; k.add_child(l)
	y.call(("Bağlı: " + Input.get_joy_name(no)) if no >= 0 and not Input.get_connected_joypads().is_empty() else "Kol görünmüyor. Kolu bağla ve herhangi bir tuşuna bas.", 16, T.AC if no >= 0 else Color(T.TX, 0.7))
	for G in GRUP.slice(0, 3):
		y.call(G[0], 14, Color(T.TX, 0.55), T.Y8); var f := HFlowContainer.new(); f.add_theme_constant_override("h_separation", 8); f.add_theme_constant_override("v_separation", 6); k.add_child(f)
		for a in G[1]:
			if not hud.kol_harita.has(a) or int(hud.kol_harita[a]) < 0: continue
			var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(Color(1, 1, 1, 0.05), 11, T.BR, 11, 5)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 7); p.add_child(h); h.add_child(T.yazi(String(AD.get(a, a)).get_slice(" (", 0), 14, Color(T.TX, 0.7), T.Y5)); h.add_child(T.yazi(hud.kol_tus_adi(int(hud.kol_harita[a])), 15, T.AC, T.Y9)); f.add_child(p)
	y.call("HAREKET", 14, Color(T.TX, 0.55), T.Y8)
	y.call("%s · ölü bölge %%%d · tepki %s%s · titreşim %s" % [{"oto": "Otomatik çubuk", "sol": "Sol çubuk", "sag": "Sağ çubuk", "ozel": "Özel çubuk (eksen %d / %d)" % [int(H.ax[0]), int(H.ax[1])]}.get(String(H.cubuk), "Otomatik çubuk"), roundi(float(H.olu) * 100), "hassas" if String(H.get("egri", "")) == "hassas" else "doğrusal",
		(" · ters: " + "+".join((["yatay"] if H.get("tersX", false) else []) + (["dikey"] if H.get("tersY", false) else []))) if H.get("tersX", false) or H.get("tersY", false) else "", ("%%%d" % roundi(float(H.get("titGuc", 1.0)) * 100)) if H.get("titresim", true) else "kapalı"], 15, Color(T.TX, 0.8), T.Y5)
	k.add_child(m._dug("Kol ayarları ve tuş ataması", func(): m._ac("kol"), true))
	y.call("Kol bağlıyken dokunmatik kontroller gizlenir. Oyuncu çubukla hareket etmiyorsa ayarlarda \"Canlı test\" ile çubuğu kontrol et, gerekirse \"Çubuğu algıla\".", 14, Color(T.TX, 0.55), T.Y5)
