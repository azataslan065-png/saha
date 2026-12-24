# Ana menü (adım 6) — saha.html kabuğu ile aynı düzen: alt sekmeler Lig · Arkadaş maçı · Takım · Antrenman · Ayarlar.
# Lig ve Arkadaş maçı şimdilik GİZLİ (saha.html SAHA_GIZLI_SAYFA ile aynı), kodda duruyor; gizliyken açılış sekmesi Takım.
extends Control
const KadroEsitleM = preload("res://scripts/kadro_esitle.gd")
const Nitelik = preload("res://scripts/nitelik.gd")

signal mac_baslat(tur: String)     # "serbest" | "rastgele"
signal cikis_istendi

const GIZLI := {"lig": true, "arkadas": true}
const VURGU := Color("#9be15d")
const VURGU2 := Color("#2fbf71")
const ZEMIN := Color("#0a1016")
const YUZEY := Color("#111a23")
const YUZEY2 := Color("#17222d")
const YUZEY3 := Color("#1f2d3a")
const METIN := Color("#f2f6f4")
const SOLUK := Color(0.95, 0.97, 0.96, 0.62)

var veri
var ayarlar
var sekme := "takim"
var takim_ad: Label
var alt_bilgi: Label
var para: Label
var icerik: MarginContainer
var sekme_dugme := {}

func kur(v, a):
	veri = v; ayarlar = a
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var perde := ColorRect.new(); perde.color = Color(ZEMIN, 0.9); perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(perde)
	var ana := VBoxContainer.new(); ana.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ana.add_theme_constant_override("separation", 0); add_child(ana)
	# üst çubuk
	var ust := PanelContainer.new(); ust.add_theme_stylebox_override("panel", _kutu(YUZEY, 0, Color(0, 0, 0, 0), 18, 10)); ana.add_child(ust)
	var uh := HBoxContainer.new(); uh.add_theme_constant_override("separation", 14); ust.add_child(uh)
	var serit := ColorRect.new(); serit.color = VURGU; serit.custom_minimum_size = Vector2(5, 40); uh.add_child(serit)
	var ad_k := VBoxContainer.new(); ad_k.add_theme_constant_override("separation", 0); ad_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL; uh.add_child(ad_k)
	takim_ad = _e("SAHA FUTBOL", 24, METIN); ad_k.add_child(takim_ad)
	alt_bilgi = _e("", 14, SOLUK); ad_k.add_child(alt_bilgi)
	var pk := PanelContainer.new(); pk.add_theme_stylebox_override("panel", _kutu(Color(VURGU, 0.14), 20, VURGU, 16, 6)); pk.size_flags_vertical = Control.SIZE_SHRINK_CENTER; uh.add_child(pk)
	para = _e("— SL", 18, VURGU); pk.add_child(para)
	# içerik
	icerik = MarginContainer.new(); icerik.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "top", "bottom"]: icerik.add_theme_constant_override("margin_" + k, 16)
	ana.add_child(icerik)
	# alt sekmeler
	var alt := PanelContainer.new(); alt.add_theme_stylebox_override("panel", _kutu(YUZEY, 0, Color(0, 0, 0, 0), 10, 8)); ana.add_child(alt)
	var ah := HBoxContainer.new(); ah.alignment = BoxContainer.ALIGNMENT_CENTER; ah.add_theme_constant_override("separation", 10); alt.add_child(ah)
	for s in [["lig", "Lig"], ["arkadas", "Arkadaş maçı"], ["takim", "Takım"], ["antrenman", "Antrenman"], ["ayarlar", "Ayarlar"]]:
		var b := Button.new(); b.text = s[1]; b.custom_minimum_size = Vector2(170, 46); b.toggle_mode = true
		b.visible = not GIZLI.get(s[0], false)
		b.pressed.connect(_ac.bind(s[0]))
		ah.add_child(b); sekme_dugme[s[0]] = b
	tazele()
	_ac(_ana_sekme())

func _ana_sekme() -> String:
	return "takim" if GIZLI.get("lig", false) else "lig"

func tazele():
	var t: Dictionary = veri.benim_takim()
	takim_ad.text = t.get("ad", "Takımın henüz yok") if not t.is_empty() else ("Merhaba " + String(veri.ad) if veri.ad != "" else "SAHA FUTBOL")
	alt_bilgi.text = "%s%s" % [String(veri.lig_adi), ("  ·  " + String(veri.ad)) if veri.ad != "" else ""]
	var sl = veri.kayit.get("para", null)
	para.text = ("%s SL" % _binlik(int(sl))) if sl != null else "— SL"
	if sekme != "": _ac(sekme)

func _binlik(n: int) -> String:
	var s := str(abs(n)); var o := ""
	while s.length() > 3: o = "." + s.substr(s.length() - 3) + o; s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + o

func _ac(ad: String):
	if GIZLI.get(ad, false) and not OS.get_cmdline_user_args().has("--gizli-ac"): ad = "takim"   # (--gizli-ac yalnız test)
	sekme = ad
	for k in sekme_dugme:
		var b: Button = sekme_dugme[k]; b.button_pressed = k == ad
		_dugme(b, Color(VURGU, 0.92) if k == ad else YUZEY2, VURGU if k == ad else Color(1, 1, 1, 0.12), Color("#06140b") if k == ad else METIN)
	if is_instance_valid(_ayar_kay): _ayar_y = _ayar_kay.scroll_vertical
	for c in icerik.get_children(): c.queue_free()
	match ad:
		"takim": icerik.add_child(_takim())
		"antrenman": icerik.add_child(_antrenman())
		"ayarlar": icerik.add_child(_ayarlar())
		"talimat": icerik.add_child(_talimat_sayfa())
		"geribildirim": icerik.add_child(_gb_sayfa())
		"kol": icerik.add_child(_kol_sayfa())
		"arkadas": icerik.add_child(_arkadas_sayfa())
		"lig": icerik.add_child(_lig_sayfa())
		_: icerik.add_child(_e("Bu bölüm şu an kapalı.", 18, SOLUK))

# ── Takım (adım 7a: kadro düzenleme anında yazılır — saha.html kadroYer/dizilisSec/kaptanYap) ──
const DIZILIS_ADLARI := ["4-4-2", "4-3-3", "5-3-2", "4-2-3-1", "4-3-2-1"]
var _secili := ""          # seçili oyuncu id'si ya da "bos:<yer>"
var _mesgul := false
var _bilgi: Label

var _alt := "kadro"
func _takim() -> Control:
	var dis := VBoxContainer.new(); dis.add_theme_constant_override("separation", 10)
	var ah := HBoxContainer.new(); ah.add_theme_constant_override("separation", 8); dis.add_child(ah)
	for a in [["kadro", "Kadro"], ["forma", "Forma"], ["transfer", "Transferler"]]:
		var b := Button.new(); b.text = a[1]; var sec: bool = _alt == a[0]
		_dugme(b, Color(VURGU2, 0.35) if sec else YUZEY, VURGU if sec else Color(1, 1, 1, 0.08), METIN, 16)
		b.pressed.connect(func(): _alt = a[0]; _secili = ""; _ac("takim")); ah.add_child(b)
	var ic: Control
	match _alt:
		"forma": ic = _forma_editor()
		"transfer": ic = _transfer()
		_: ic = _kadro()
	ic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dis.add_child(ic)
	return dis

func _kadro() -> Control:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	var duzen: bool = veri.kendi_kadro_var()
	# diziliş
	var dh := HBoxContainer.new(); dh.add_theme_constant_override("separation", 8); v.add_child(dh)
	var dl := _e("Diziliş", 17, SOLUK); dl.custom_minimum_size = Vector2(80, 0); dh.add_child(dl)
	var mevcut: String = veri.dizilis() if duzen else String(veri.benim_takim().get("dizilis", "4-4-2"))
	for d in DIZILIS_ADLARI:
		var b := Button.new(); b.text = d; b.disabled = not duzen
		_dugme(b, Color(VURGU, 0.9) if d == mevcut else YUZEY2, VURGU if d == mevcut else Color(1, 1, 1, 0.12), Color("#06140b") if d == mevcut else METIN, 16)
		b.pressed.connect(_dizilis_sec.bind(d)); dh.add_child(b)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h)
	if duzen:
		var ham: Dictionary = veri.kadro_ham()
		var yerler: Array = load("res://main.gd").dizilis_yerleri(mevcut)
		var ilk := []
		for i in 11:
			var bi: Dictionary = veri._oyuncu_bilgi(ham.ilk11[i])
			ilk.append({"id": ham.ilk11[i], "b": bi, "yer": yerler[i][0], "i": i})
		var yed: Array = ham.yedek.map(func(id): return {"id": id, "b": veri._oyuncu_bilgi(id), "yer": "", "i": -1})
		var dis: Array = ham.dis.map(func(id): return {"id": id, "b": veri._oyuncu_bilgi(id), "yer": "", "i": -1})
		h.add_child(_kadro_liste("İlk 11", ilk, "ilk"))
		h.add_child(_kadro_liste("Yedekler (%d/7)" % yed.size(), yed, "yed"))
		if dis.size() > 0: h.add_child(_kadro_liste("Kadro dışı (%d)" % dis.size(), dis, "dis"))
	else:
		var kadro: Array = veri.benim_kadrom()
		h.add_child(_liste("İlk 11", kadro.filter(func(p): return p.get("ilk11", false)), true))
		h.add_child(_liste("Yedekler", kadro.filter(func(p): return not p.get("ilk11", false)), false))
		if kadro.is_empty():
			for c in h.get_children(): c.queue_free()
			var bos := _e("Kadro okunamadı. İnternet bağlantını ve hesabını kontrol et; takımını SAHA'da seçtiysen burada görünür.", 17, SOLUK)
			bos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(bos)
	# eylem çubuğu
	var eh := HBoxContainer.new(); eh.add_theme_constant_override("separation", 10); v.add_child(eh)
	_bilgi = _e(_ipucu_metni() if duzen else "Kadronu düzenlemek için hesabınla giriş yap.", 15, SOLUK)
	_bilgi.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _bilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; eh.add_child(_bilgi)
	if duzen and _secili != "" and not _secili.begins_with("bos:"):
		var ham2: Dictionary = veri.kadro_ham()
		var ilkte: bool = ham2.ilk11.has(_secili)
		var yedekte: bool = ham2.yedek.has(_secili)
		var bi2: Dictionary = veri._oyuncu_bilgi(_secili)
		var hedefler := [["yedek", "Yedeğe al"]] if ilkte else ([["ilk11", "İlk 11'e al"], ["dis", "Kadro dışı"]] if yedekte else [["ilk11", "İlk 11'e al"], ["yedek", "Yedeğe al"]])
		for hd in hedefler:
			var b1 := Button.new(); b1.text = hd[1]; _dugme(b1, YUZEY2, VURGU, METIN, 16)
			b1.pressed.connect(_yer_degis.bind(_secili, hd[0])); eh.add_child(b1)
		var b2 := Button.new(); b2.text = "Bandı çıkar" if bi2.get("kaptan", false) else "Kaptan yap"; _dugme(b2, YUZEY2, Color("#e4b23c"), METIN, 16)
		b2.pressed.connect(_kaptan.bind(_secili)); eh.add_child(b2)
	return v

func _ipucu_metni() -> String:
	if _secili == "": return "Bir oyuncuya dokun; sonra diğer listeden bir oyuncuya ya da boş yere dokunarak yer değiştir."
	if _secili.begins_with("bos:"): return "Boş yer seçildi: yedeklerden bir oyuncuya dokun."
	return String(veri._oyuncu_bilgi(_secili).get("ad", "")) + " seçildi: yer değiştireceği oyuncuya dokun."

func _kadro_liste(baslik: String, liste: Array, tur: String) -> Control:
	var ilk := tur == "ilk"
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 14, Color(1, 1, 1, 0.06), 12, 10))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.size_flags_stretch_ratio = 1.5 if ilk else 1.0
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); p.add_child(v)
	v.add_child(_e(baslik, 17, VURGU))
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(kay)
	var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 3); kay.add_child(l)
	for x in liste:
		var bi: Dictionary = x.b
		var anahtar: String = x.id if bi.size() > 0 else "bos:%d" % x.i
		var sec := _secili == anahtar
		var b := Button.new(); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size = Vector2(0, 34)
		b.text = ("%-4s  %s%s" % [x.yer, ("%s  " % bi.no) if bi.get("no", "") != "" else "", bi.get("ad", "— boş —")]) if ilk else ("%s%s" % [("%s  " % bi.no) if bi.get("no", "") != "" else "", bi.get("ad", "")])
		if bi.get("kaptan", false): b.text += "  (K)"
		var h = veri.havuz.get(x.id) if bi.size() > 0 else null
		if bi.size() > 0 and not (h is Dictionary): b.text += "   · %s · %d" % [bi.mevki, bi.guc]
		elif bi.size() > 0: b.text += "   · %s" % bi.mevki
		_dugme(b, Color(VURGU, 0.22) if sec else (YUZEY2 if bi.size() > 0 else Color(YUZEY2, 0.4)), VURGU if sec else Color(1, 1, 1, 0.06), METIN if bi.size() > 0 else SOLUK, 15)
		b.pressed.connect(_dokun.bind(anahtar, tur, x.i))
		if h is Dictionary:   # saha.html _kdKart: etkin güç (gelişim, yer uyumu, form) + form oku + gelişim artısı
			var fb: Array = Nitelik.form_bilgi(x.id, h)
			var yer := String(x.get("yer", "")) if ilk else ""
			var uy: float = Nitelik.uyum(String(h.get("mevki", "")), yer) if yer != "" else 1.0
			var gb: int = Nitelik.gelisim_bonus(h, veri.gelisim_ayar)
			var sag := HBoxContainer.new(); sag.add_theme_constant_override("separation", 5); sag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			sag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); sag.offset_right = -12; sag.alignment = BoxContainer.ALIGNMENT_END
			if gb > 0: var gl := _e("+%d" % gb, 12, Color("#7dd3a0")); gl.tooltip_text = "Gelişim"; sag.add_child(gl)
			var gg := _e(str(Nitelik.kart_guc(x.id, h, veri.gelisim_ayar, yer)), 16, Color("#ffb35c") if uy < 1.0 else VURGU2); sag.add_child(gg)
			var fl := _e(String(fb[1]), 16, Color(String(fb[3]))); fl.tooltip_text = String(fb[4]); sag.add_child(fl)
			for c in sag.get_children(): c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(sag)
		l.add_child(b)
	return p

func _liste_turu(anahtar: String, ham: Dictionary) -> String:
	if anahtar.begins_with("bos:") or ham.ilk11.has(anahtar): return "ilk"
	if ham.yedek.has(anahtar): return "yed"
	return "dis"

# saha.html kadroYer: iki farklı listeden iki dokunuş = yer değiştirme
func _dokun(anahtar: String, tur: String, yer: int):
	if _mesgul: return
	if _secili == "" or _secili == anahtar: _secili = "" if _secili == anahtar else anahtar; _ac("takim"); return
	var ham: Dictionary = veri.kadro_ham()
	var ta := _liste_turu(_secili, ham)
	if ta == tur: _secili = anahtar; _ac("takim"); return
	var ilk11: Array = ham.ilk11.duplicate(); var yedek: Array = ham.yedek.duplicate()
	var ilk_k := ""; var yed_k := ""; var dis_k := ""
	for x in [[_secili, ta], [anahtar, tur]]:
		match x[1]:
			"ilk": ilk_k = x[0]
			"yed": yed_k = x[0]
			_: dis_k = x[0]
	if ilk_k != "":
		var i: int = int(ilk_k.substr(4)) if ilk_k.begins_with("bos:") else ilk11.find(ilk_k)
		var cikan: String = ilk11[i]
		var giren := yed_k if yed_k != "" else dis_k
		ilk11[i] = giren
		if yed_k != "":
			var yi := yedek.find(yed_k)
			if cikan != "": yedek[yi] = cikan
			else: yedek.remove_at(yi)
		elif cikan != "" and yedek.size() < 7: yedek.append(cikan)   # kadro dışından giren: çıkan yedeğe (yer yoksa kadro dışına)
	else:   # yedek ↔ kadro dışı
		yedek[yedek.find(yed_k)] = dis_k
	_secili = ""
	await _kadro_kaydet(ilk11, yedek)

func _yer_degis(id: String, hedef: String):
	var ham: Dictionary = veri.kadro_ham()
	var ilk11: Array = ham.ilk11.map(func(x): return "" if x == id else x)
	var yedek: Array = ham.yedek.filter(func(x): return x != id)
	if hedef == "ilk11":
		var bos := ilk11.find("")
		if bos < 0: _bilgi.text = "İlk 11 dolu — önce birini yedeğe al."; return
		ilk11[bos] = id
	elif hedef == "dis":
		pass   # yedekten çıkarıldı, kadro dışında kalır
	else:
		if yedek.size() >= 7: _bilgi.text = "Yedek kulübesi dolu (7 kişi)."; return
		yedek.append(id)
	_secili = ""
	await _kadro_kaydet(ilk11, yedek)

func _kadro_kaydet(ilk11: Array, yedek: Array):
	_mesgul = true; _bilgi.text = "Kaydediliyor…"
	var ok: bool = await veri.kadro_yaz(ilk11, yedek)
	_mesgul = false
	_ac("takim")
	if not ok: _bilgi.text = "Kadro kaydedilemedi (bağlantı ya da izin sorunu)."

func _dizilis_sec(d: String):
	if _mesgul: return
	_mesgul = true
	var ok: bool = await veri.dizilis_yaz(d)
	_mesgul = false; _ac("takim")
	if not ok: _bilgi.text = "Diziliş kaydedilemedi."

func _kaptan(id: String):
	if _mesgul: return
	_mesgul = true
	var ok: bool = await veri.kaptan_yaz(id)
	_mesgul = false; _ac("takim")
	if not ok: _bilgi.text = "Kaptan kaydedilemedi."

func _liste(baslik: String, liste: Array, genis: bool) -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 14, Color(1, 1, 1, 0.06), 14, 12))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.size_flags_stretch_ratio = 1.6 if genis else 1.0
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 4); p.add_child(v)
	v.add_child(_e(baslik, 18, VURGU))
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(kay)
	var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 3); kay.add_child(l)
	for o in liste:
		var s := HBoxContainer.new(); s.add_theme_constant_override("separation", 10)
		var no := _e(String(o.get("no", "")), 16, VURGU); no.custom_minimum_size = Vector2(30, 0); s.add_child(no)
		var ad := _e(String(o.get("ad", "")) + ("  (K)" if o.get("kaptan", false) else ""), 16, METIN); ad.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ad.clip_text = true; s.add_child(ad)
		s.add_child(_e(String(o.get("mevki", "")), 14, SOLUK))
		if o.has("guc"): var g := _e(str(o.guc), 15, VURGU2); g.custom_minimum_size = Vector2(34, 0); g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; s.add_child(g)
		l.add_child(s)
	return p

# ── Forma (adım 7b): saha.html forma editörü — iç saha/deplasman, ana + ikinci renk, şort, 6 desen; sahaFormalar/<takım> ──
const FORMA_DESEN := [["duz", "Düz"], ["dikey", "Dikey çizgili"], ["yatay", "Yatay çizgili"], ["yarim", "Yarım"], ["bant", "Göğüs bandı"], ["capraz", "Çapraz şerit"]]
const FORMA_HAZIR := ["#d8443a", "#b3161b", "#f2c230", "#f08c1e", "#2f9e6b", "#0f5c3a", "#3d7fd4", "#123a7a", "#6b3fa0", "#111318", "#f4f4f2", "#8a1538", "#41c7e0", "#9aa3ad"]
var _forma := {}
var _palet: Control

func _forma_editor() -> Control:
	if _forma.is_empty(): _forma = veri.forma_taslak()
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	if _forma.is_empty():
		v.add_child(_e("Forma tasarlamak için önce takımının atanması gerekiyor.", 17, SOLUK)); return v
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); h.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(h)
	for yan in [["ic", "İç saha"], ["dep", "Deplasman"]]: h.add_child(_forma_kart(yan[0], yan[1]))
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10); v.add_child(alt)
	_bilgi = _e("Renge dokun, paletten seç. Kaydedince maçta, tribünde ve Puan Tablosu'nda bu forma kullanılır.", 14, SOLUK)
	_bilgi.size_flags_horizontal = Control.SIZE_EXPAND_FILL; _bilgi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; alt.add_child(_bilgi)
	if _forma.get("kayitli", false):
		var sif := Button.new(); sif.text = "Lig renklerine dön"; _dugme(sif, YUZEY2, Color(1, 1, 1, 0.25), METIN, 16); sif.pressed.connect(_forma_sifirla); alt.add_child(sif)
	var kay := Button.new(); kay.text = "Kaydet"; _dugme(kay, Color(VURGU, 0.92), VURGU, Color("#06140b"), 16); kay.pressed.connect(_forma_kaydet); alt.add_child(kay)
	return v

func _forma_kart(yan: String, baslik: String) -> Control:
	var f: Dictionary = _forma[yan]
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 14, Color(1, 1, 1, 0.06), 12, 10)); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); p.add_child(h)
	var on := FormaCiz.new(); on.f = f; on.custom_minimum_size = Vector2(120, 150); h.add_child(on)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	v.add_child(_e(baslik, 17, VURGU))
	for alan in [["a", "Ana renk"], ["b", "İkinci renk"], ["sort", "Şort"]]:
		var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 8); v.add_child(r)
		var l := _e(alan[1], 15, METIN); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; r.add_child(l)
		var sw := Button.new(); sw.custom_minimum_size = Vector2(58, 30)
		_dugme(sw, Color.html(f[alan[0]]), Color(1, 1, 1, 0.5), METIN, 12)
		sw.pressed.connect(_palet_ac.bind(yan, alan[0], baslik + " · " + alan[1])); r.add_child(sw)
	var ak := HFlowContainer.new(); ak.add_theme_constant_override("h_separation", 6); ak.add_theme_constant_override("v_separation", 6); v.add_child(ak)
	for d in FORMA_DESEN:
		var b := Button.new(); b.text = d[1]; var sec: bool = f.desen == d[0]
		_dugme(b, Color(VURGU, 0.9) if sec else YUZEY2, VURGU if sec else Color(1, 1, 1, 0.1), Color("#06140b") if sec else METIN, 13)
		b.pressed.connect(func(): _forma[yan]["desen"] = d[0]; _ac("takim")); ak.add_child(b)
	return p

func _palet_ac(yan: String, alan: String, baslik: String):
	if _palet: _palet.queue_free()
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(cc); _palet = cc
	var perde := ColorRect.new(); perde.color = Color(0, 0, 0, 0.55); perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cc.add_child(perde)
	perde.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: cc.queue_free(); _palet = null)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 16, Color(VURGU, 0.5), 18, 14)); cc.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	v.add_child(_e(baslik, 18, VURGU))
	var g := GridContainer.new(); g.columns = 7; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); v.add_child(g)
	for hx in FORMA_HAZIR:
		var b := Button.new(); b.custom_minimum_size = Vector2(46, 40); _dugme(b, Color.html(hx), Color(1, 1, 1, 0.35) if hx != _forma[yan][alan] else VURGU, METIN, 12)
		b.pressed.connect(_renk_sec.bind(yan, alan, hx)); g.add_child(b)
	var alt := HBoxContainer.new(); alt.add_theme_constant_override("separation", 10); v.add_child(alt)
	alt.add_child(_e("Serbest seç", 15, METIN))
	var serbest := ColorPickerButton.new(); serbest.color = Color.html(_forma[yan][alan]); serbest.edit_alpha = false
	serbest.custom_minimum_size = Vector2(90, 40); serbest.popup_closed.connect(func(): _renk_sec(yan, alan, "#" + serbest.color.to_html(false)))
	alt.add_child(serbest)
	var vaz := Button.new(); vaz.text = "Vazgeç"; _dugme(vaz, YUZEY2, Color(1, 1, 1, 0.25), METIN, 15); vaz.pressed.connect(func(): cc.queue_free(); _palet = null); alt.add_child(vaz)

func _renk_sec(yan: String, alan: String, hx: String):
	_forma[yan][alan] = hx.to_lower()
	if _palet: _palet.queue_free(); _palet = null
	_ac("takim")

func _forma_kaydet():
	if _mesgul: return
	_mesgul = true; _bilgi.text = "Kaydediliyor…"
	var ic: Dictionary = _forma.ic.duplicate(); var dep: Dictionary = _forma.dep.duplicate()
	var ok: bool = await veri.forma_yaz(ic, dep)
	_mesgul = false
	if ok: _forma = {}
	_ac("takim")
	_bilgi.text = "Forma kaydedildi." if ok else "Forma kaydedilemedi (bağlantı ya da izin sorunu)."

func _forma_sifirla():
	if _mesgul: return
	_mesgul = true
	var ok: bool = await veri.forma_sil()
	_mesgul = false; _forma = {}
	_ac("takim")
	_bilgi.text = "Lig renklerine dönüldü." if ok else "Sıfırlanamadı."

# Forma önizlemesi: forma + şort, seçilen desen ikinci renkle
class FormaCiz extends Control:
	var f := {}
	const GOVDE := [Vector2(30, 10), Vector2(42, 6), Vector2(50, 12), Vector2(58, 6), Vector2(70, 10), Vector2(92, 28), Vector2(80, 42), Vector2(72, 36), Vector2(72, 92), Vector2(28, 92), Vector2(28, 36), Vector2(20, 42), Vector2(8, 28)]
	const SORT := [Vector2(29, 94), Vector2(71, 94), Vector2(74, 120), Vector2(53, 120), Vector2(50, 108), Vector2(47, 120), Vector2(26, 120)]
	func _desen_parcalari(d: String) -> Array:
		var p := []
		match d:
			"dikey": for x in range(0, 100, 12): p.append(PackedVector2Array([Vector2(x + 3, 0), Vector2(x + 9, 0), Vector2(x + 9, 100), Vector2(x + 3, 100)]))
			"yatay": for y in range(8, 100, 14): p.append(PackedVector2Array([Vector2(0, y), Vector2(100, y), Vector2(100, y + 7), Vector2(0, y + 7)]))
			"yarim": p.append(PackedVector2Array([Vector2(50, 0), Vector2(100, 0), Vector2(100, 100), Vector2(50, 100)]))
			"bant": p.append(PackedVector2Array([Vector2(0, 38), Vector2(100, 38), Vector2(100, 49), Vector2(0, 49)]))
			"capraz": p.append(PackedVector2Array([Vector2(22, 84), Vector2(36, 92), Vector2(80, 30), Vector2(66, 22)]))
		return p
	func _draw():
		if f.is_empty(): return
		var o: float = min(size.x / 100.0, size.y / 122.0)
		var kay := Vector2((size.x - 100 * o) / 2.0, (size.y - 122 * o) / 2.0)
		var tr := func(arr):
			var c := PackedVector2Array()
			for v in arr: c.append(kay + v * o)
			return c
		var govde := PackedVector2Array(GOVDE)
		draw_colored_polygon(tr.call(SORT), Color.html(f.sort))
		draw_colored_polygon(tr.call(govde), Color.html(f.a))
		for parca in _desen_parcalari(f.desen):
			for kesit in Geometry2D.intersect_polygons(parca, govde): draw_colored_polygon(tr.call(kesit), Color.html(f.b))
		var cizgi: PackedVector2Array = tr.call(govde); cizgi.append(cizgi[0])
		draw_polyline(cizgi, Color(0, 0, 0, 0.45), 1.5, true)

# ── Transferler (adım 7c-1) — saha.html _transferHtml: Satın al · Oyuncularını sat · Piyasa ──
var _tr_alt := "al"
var _trs := {"g": "", "yeter": false, "ara": "", "sira": "guc"}
var _piyasa := []
var _piyasa_ts := 0.0

func _transfer() -> Control:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8)
	var ah := HBoxContainer.new(); ah.add_theme_constant_override("separation", 8); v.add_child(ah)
	for a in [["al", "Satın al"], ["sat", "Oyuncularını sat"], ["piyasa", "Piyasa"]]:
		var b := Button.new(); b.text = a[1]; var sec: bool = _tr_alt == a[0]
		_dugme(b, Color(VURGU, 0.9) if sec else YUZEY2, VURGU if sec else Color(1, 1, 1, 0.1), Color("#06140b") if sec else METIN, 15)
		b.pressed.connect(func(): _tr_alt = a[0]; _ac("takim")); ah.add_child(b)
	if not veri.kendi_kadro_var():
		v.add_child(_e("Transfer için hesabınla giriş yapmalısın.", 16, SOLUK)); return v
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(kay)
	var l := VBoxContainer.new(); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.add_theme_constant_override("separation", 6); kay.add_child(l)
	match _tr_alt:
		"al": _tr_al(l, v)
		"sat": _tr_sat(l)
		_: _tr_piyasa(l)
	_bilgi = _e("", 14, SOLUK); v.add_child(_bilgi)
	return v

func _satir(metin: String, alt: String, rozet: String, dugme: String, f: Callable, aktif := true, rozet_renk := METIN) -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY2, 10, Color(1, 1, 1, 0.05), 12, 6))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); p.add_child(h)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 0); h.add_child(v)
	var a := _e(metin, 16, METIN); a.clip_text = true; v.add_child(a)
	if alt != "": var al := _e(alt, 13, SOLUK); al.clip_text = true; v.add_child(al)
	if rozet != "": var r := _e(rozet, 15, rozet_renk); r.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(r)
	if dugme != "":
		var b := Button.new(); b.text = dugme; b.disabled = not aktif; b.custom_minimum_size = Vector2(110, 38); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_dugme(b, Color(VURGU, 0.9) if aktif else YUZEY3, VURGU if aktif else Color(1, 1, 1, 0.1), Color("#06140b") if aktif else SOLUK, 15)
		if aktif: b.pressed.connect(f)
		h.add_child(b)
	return p

func _kart_bas(m: String) -> Label: return _e(m, 16, VURGU)

func _tr_al(l: VBoxContainer, dis: VBoxContainer):
	# süzgeç (saha.html _trSuzgecHtml)
	var sz := HBoxContainer.new(); sz.add_theme_constant_override("separation", 6); dis.add_child(sz); dis.move_child(sz, 1)
	for g in [["", "Tümü"], ["0", "KL"], ["1", "DEF"], ["2", "OS"], ["3", "FV"]]:
		var b := Button.new(); b.text = g[1]; var sec: bool = _trs.g == g[0]
		_dugme(b, Color(VURGU2, 0.35) if sec else YUZEY, VURGU if sec else Color(1, 1, 1, 0.08), METIN, 14)
		b.pressed.connect(func(): _trs.g = g[0]; _ac("takim")); sz.add_child(b)
	var y := Button.new(); y.text = "Param yeter"; _dugme(y, Color(VURGU2, 0.35) if _trs.yeter else YUZEY, VURGU if _trs.yeter else Color(1, 1, 1, 0.08), METIN, 14)
	y.pressed.connect(func(): _trs.yeter = not _trs.yeter; _ac("takim")); sz.add_child(y)
	var ara := LineEdit.new(); ara.placeholder_text = "Oyuncu ara"; ara.text = _trs.ara; ara.custom_minimum_size = Vector2(160, 0); ara.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ara.text_submitted.connect(func(t): _trs.ara = t; _ac("takim")); sz.add_child(ara)
	var sr := OptionButton.new()
	for x in [["guc", "Güce göre"], ["ucuz", "Ucuzdan pahalıya"], ["pahali", "Pahalıdan ucuza"], ["ad", "Ada göre"]]: sr.add_item(x[1]); sr.set_item_metadata(sr.item_count - 1, x[0])
	for i in sr.item_count: if sr.get_item_metadata(i) == _trs.sira: sr.select(i)
	sr.item_selected.connect(func(i): _trs.sira = sr.get_item_metadata(i); _ac("takim")); sz.add_child(sr)
	var para := float(veri.kayit.get("para", 0))
	var ids: Array = veri.havuz.keys().filter(func(id): var o = veri.havuz[id]; return o is Dictionary and (o.get("sahip") == null or String(o.sahip) == "") and o.get("satista", false))
	var q: String = veri.tr_kucuk(_trs.ara.strip_edges())
	var liste: Array = ids.filter(func(id):
		var o: Dictionary = veri.havuz[id]
		if _trs.g != "" and str(KadroEsitleM.mevki_grup(o.get("mevki", ""))) != _trs.g: return false
		if q != "" and not veri.tr_kucuk(String(o.get("ad", ""))).contains(q): return false
		if _trs.yeter and float(o.get("fiyat", 0)) > para: return false
		return true)
	var H: Dictionary = veri.havuz
	match _trs.sira:
		"ucuz": liste.sort_custom(func(a, b): return float(H[a].get("fiyat", 0)) < float(H[b].get("fiyat", 0)))
		"pahali": liste.sort_custom(func(a, b): return float(H[a].get("fiyat", 0)) > float(H[b].get("fiyat", 0)))
		"ad": liste.sort_custom(func(a, b): return String(H[a].get("ad", "")).naturalnocasecmp_to(String(H[b].get("ad", ""))) < 0)
		_: liste.sort_custom(func(a, b): return float(H[a].get("guc", 0)) > float(H[b].get("guc", 0)))
	l.add_child(_kart_bas("Satıştaki oyuncular · %d/%d · Kasan: %s SL" % [liste.size(), ids.size(), _binlik(int(para))]))
	if ids.is_empty(): l.add_child(_e("Şu an satışta oyuncu yok. (Havuzda okunan kayıt: %d)" % veri.havuz.size(), 15, SOLUK)); return
	if liste.is_empty(): l.add_child(_e("Süzgece uyan oyuncu yok.", 15, SOLUK)); return
	for id in liste:
		var o: Dictionary = H[id]
		if veri.artirma_aktif(o):   # saha.html _artirmaSatirHtml
			var t = o.artirma.get("teklif"); var benim: bool = t is Dictionary and String(t.get("u", "")) == veri.profil
			var mn: float = veri.artirma_min(o); var yeter_a: bool = para >= mn and veri.simdi_ms() < float(o.artirma.bitis)
			var ust_t := ("En yüksek: %s · %s SL%s" % [String(t.get("ad", "")).substr(0, 22), _binlik(int(t.get("tutar", 0))), " (sen)" if benim else ""]) if t is Dictionary else ("Başlangıç: %s SL" % _binlik(int(o.artirma.get("bas", 0))))
			l.add_child(_satir(String(o.get("ad", "")) + "   ⚖ Açık artırma", "%s · güç %d · kalan %s · %s" % [o.get("mevki", ""), int(o.get("guc", 0)), veri.artirma_kalan(o), ust_t], "",
				"Önde" if benim else ("Teklif %s" % _binlik(int(mn)) if yeter_a else "Yetersiz"), _teklif_sor.bind(id), yeter_a and not benim)); continue
		var fiyat := float(o.get("fiyat", 0))
		var yeter := para >= fiyat
		l.add_child(_satir(String(o.get("ad", "")), "%s · güç %d%s" % [o.get("mevki", ""), int(o.get("guc", 0)), (" · %d maç" % int(o.macSayisi)) if float(o.get("macSayisi", 0)) > 0 else ""],
			"%s SL" % _binlik(int(fiyat)), "Al" if yeter else "Yetersiz", _al_sor.bind(id), yeter))

func _al_sor(id: String):
	var o: Dictionary = veri.havuz[id]
	var fiyat := float(o.get("fiyat", 0)); var para := float(veri.kayit.get("para", 0))
	var kayip: int = veri.katilim_kaybi(fiyat, o.get("guc"))
	var ok: bool = await _onay("Sözleşme · " + String(o.get("ad", "")), [["Mevki · güç", "%s · %d" % [o.get("mevki", ""), int(o.get("guc", 0))]], ["Bonservis bedeli", "%s SL" % _binlik(int(fiyat))],
		["Takıma katılınca değeri", "%s SL (-%d)" % [_binlik(int(max(0.0, fiyat - kayip))), int(min(kayip, fiyat))]], ["Bakiyen (imzadan sonra)", "%s SL" % _binlik(int(para - fiyat))],
		["Oynadığı maç", ("%d maç" % int(o.macSayisi)) if float(o.get("macSayisi", 0)) > 0 else "henüz yok"]],
		"Değeri, takımında oynadıkça performansına göre yükselir ya da düşer. Bu oyuncuyla sözleşme imzalansın mı?", "Evet")
	if ok: await _islem(veri.satin_al(id))

func _tr_sat(l: VBoxContainer):
	var H: Dictionary = veri.havuz; var P: String = veri.profil
	var benim: Array = H.keys().filter(func(id): return H[id] is Dictionary and String(H[id].get("sahip", "")) == P and not H[id].get("baslangic", false))
	var bas: Array = H.keys().filter(func(id): return H[id] is Dictionary and String(H[id].get("sahip", "")) == P and H[id].get("baslangic", false))
	if benim.is_empty() and bas.is_empty(): l.add_child(_e("Kadronda oyuncu yok.", 15, SOLUK)); return
	var satista: Array = benim.filter(func(id): return not veri.satis_ilani(H[id]).is_empty())
	var bosta: Array = benim.filter(func(id): return veri.satis_ilani(H[id]).is_empty())
	if satista.size() > 0:
		l.add_child(_kart_bas("Satışta"))
		for id in satista:
			var il: Dictionary = veri.satis_ilani(H[id])
			l.add_child(_satir(String(H[id].get("ad", "")), "%s içinde satılacak · %s SL" % [_sure_bicim(il.kalan), _binlik(int(il.fiyat))], "", "İptal", _iptal.bind(id)))
	if (bosta.size() > 0 or bas.size() > 0) and veri.satis_kilitli():
		var k := _e("Oyuncu satışı kapalı: kadronda %d oyuncu var; maça çıkmak için en az %d oyuncu (11 ilk + 7 yedek) gerekir. Yeni oyuncu aldıkça satış yeniden açılır." % [veri.kalan_oyuncu(), veri.KADRO_EN_AZ], 14, Color("#f5c26b"))
		k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_child(k)
	var kilit: bool = veri.satis_kilitli()
	if bosta.size() > 0:
		l.add_child(_kart_bas("Satılabilir oyuncular"))
		bosta.sort_custom(func(a, b): return veri.satis_degeri(H[a]) > veri.satis_degeri(H[b]))
		for id in bosta:
			var o: Dictionary = H[id]; var f: int = veri.satis_degeri(o); var mac := int(o.get("macSayisi", 0))
			var fark := f - int(o.get("alisFiyat", 0))
			l.add_child(_satir(String(o.get("ad", "")), "%s · güç %d · alış %s SL · %s" % [o.get("mevki", ""), int(o.get("guc", 0)), _binlik(int(o.get("alisFiyat", 0))), ("%d maç, ortalama %.1f" % [mac, float(o.get("puanToplam", 0)) / mac]) if mac > 0 else "hiç maç oynamadı"],
				"%s SL" % _binlik(f), "Satışa çıkar", _sat_sor.bind(id), not kilit, Color("#a8e0b4") if fark > 0 else (Color("#f0a8a2") if fark < 0 else METIN)))
		l.add_child(_e("Fiyatı sen belirlemezsin: değer, oyuncunun maç performansından hesaplanır.", 13, SOLUK))
	if bas.size() > 0:
		l.add_child(_kart_bas("Başlangıç kadrosu"))
		bas.sort_custom(func(a, b): return float(H[a].get("guc", 0)) > float(H[b].get("guc", 0)))
		for id in bas:
			l.add_child(_satir(String(H[id].get("ad", "")), "%s · güç %d" % [H[id].get("mevki", ""), int(H[id].get("guc", 0))], "0 SL", "Çıkar", _sat_sor.bind(id), not kilit))
		l.add_child(_e("Başlangıç oyuncuları SL kazandırmaz; çıkarma işlemi anında yapılır, geri sayım yoktur.", 13, SOLUK))

# saha.html artirmaTeklif penceresi
func _teklif_sor(id: String):
	var o: Dictionary = veri.havuz[id]
	var mn: float = veri.artirma_min(o); var para := float(veri.kayit.get("para", 0))
	var ek := VBoxContainer.new(); ek.add_theme_constant_override("separation", 4)
	ek.add_child(_e("TEKLİF VEREN TAKIMLAR", 13, SOLUK))
	var tl: Array = veri.artirma_teklifciler(o)
	if tl.is_empty(): ek.add_child(_e("Henüz teklif yok", 14, SOLUK))
	for i in min(tl.size(), 8):
		var x: Dictionary = tl[i]
		ek.add_child(_e("%s%d. %s%s · %s SL" % ["★ " if i == 0 else "   ", i + 1, x.ad, " (sen)" if x.u == veri.profil else "", _binlik(int(x.tutar))], 14, Color("#f2c230") if i == 0 else METIN))
	var sp := SpinBox.new(); sp.min_value = mn; sp.max_value = max(mn, para); sp.step = max(1.0, float(o.artirma.get("adim", 1))); sp.value = mn; sp.suffix = "SL"
	sp.custom_minimum_size = Vector2(0, 42); ek.add_child(sp)
	var ok: bool = await _onay("⚖ Açık artırma · " + String(o.get("ad", "")), [["En az teklif", "%s SL" % _binlik(int(mn))], ["Kalan süre", veri.artirma_kalan(o)], ["Bakiyen", "%s SL" % _binlik(int(para))]],
		"Süre bitince en yüksek teklifi veren oyuncuyu alır; bedel o an bakiyesinden düşer.", "Teklif ver", false, ek)
	if ok: await _islem(veri.artirma_teklif(id, sp.value))

func _sure_bicim(ms: float) -> String:
	var sn := int(max(0.0, ms) / 1000.0)
	return "%d:%02d:%02d" % [sn / 3600, (sn % 3600) / 60, sn % 60]

func _sat_sor(id: String):
	var o: Dictionary = veri.havuz[id]
	if o.get("baslangic", false):
		var ilk: bool = veri.kadro_ham().ilk11.has(id)
		if await _onay("Kadrodan çıkar · " + String(o.get("ad", "")), [["Değer", "0 SL (başlangıç kadrosu)"]],
			"Başlangıç kadrosundan geldiği için SL kazandırmaz. İşlem anında yapılır, geri alınamaz." + (" Oyuncu ilk 11'inde: yeri boş kalır." if ilk else ""), "Çıkar", true):
			await _islem(veri.baslangic_cikar(id))
		return
	var f: int = veri.satis_degeri(o)
	if await _onay("Satışa çıkar · " + String(o.get("ad", "")), [["Satış değeri", "%s SL" % _binlik(f)], ["Alış fiyatı", "%s SL" % _binlik(int(o.get("alisFiyat", 0)))],
		["Oynadığı maç", ("%d maç" % int(o.macSayisi)) if float(o.get("macSayisi", 0)) > 0 else "hiç oynamadı"]], "1 saat içinde satılır; o süre içinde iptal edebilirsin. Bu oyuncu satışa çıkarılsın mı?", "Satışa çıkar"):
		await _islem(veri.satisa_cikar(id))

func _iptal(id: String): await _islem(veri.satis_iptal(id))

func _islem(s) -> void:
	_mesgul = true
	if _bilgi: _bilgi.text = "İşleniyor…"
	var r: Dictionary = await s
	_mesgul = false
	tazele()
	if _bilgi: _bilgi.text = r.mesaj

func _tr_piyasa(l: VBoxContainer):
	if Time.get_unix_time_from_system() - _piyasa_ts > 20.0:
		_piyasa_ts = Time.get_unix_time_from_system()
		_piyasa_yukle()
	var L: Array = _piyasa; var hafta: float = veri.simdi_ms() - 7 * 864e5
	var pahali = L.filter(func(x): return x.get("tur") == "alis" and float(x.ts) > hafta)
	pahali.sort_custom(func(a, b): return float(a.get("tutar", 0)) > float(b.get("tutar", 0)))
	var karli = L.filter(func(x): return x.get("tur") == "satis" and float(x.ts) > hafta and float(x.get("alis", 0)) > 0)
	karli.sort_custom(func(a, b): return float(a.tutar) - float(a.alis) > float(b.tutar) - float(b.alis))
	var ust := HBoxContainer.new(); ust.add_theme_constant_override("separation", 10); l.add_child(ust)
	for k in [["Haftanın en pahalı transferi", pahali, false], ["Haftanın en kârlı satışı", karli, true]]:
		var x = k[1][0] if k[1].size() > 0 else null
		var c := _satir(k[0], ("%s · %s SL · %s" % [x.get("oyuncu", ""), _binlik(int(x.tutar)) if not k[2] else "+" + _binlik(int(float(x.tutar) - float(x.alis))), x.get("kim", "")]) if x != null else "Bu hafta henüz yok", "", "", Callable())
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ust.add_child(c)
	var H: Dictionary = veri.havuz
	var deger := []
	for id in H:
		var o = H[id]
		if o is Dictionary and String(o.get("sahip", "")) != "" and float(o.get("alisFiyat", 0)) > 0:
			var d: int = veri.satis_degeri(o) - int(o.alisFiyat)
			if d > 0: deger.append([o, d])
	deger.sort_custom(func(a, b): return a[1] > b[1])
	if deger.size() > 0:
		l.add_child(_kart_bas("En çok değer kazananlar"))
		for x in deger.slice(0, 5): l.add_child(_satir(String(x[0].get("ad", "")), "%s · alış %s SL" % [x[0].get("mevki", ""), _binlik(int(x[0].alisFiyat))], "+%s SL" % _binlik(x[1]), "", Callable(), true, Color("#a8e0b4")))
	l.add_child(_kart_bas("Son hareketler"))
	if L.is_empty(): l.add_child(_e("Henüz transfer hareketi yok." if _piyasa_ts > 0 else "Yükleniyor…", 15, SOLUK))
	for x in L.slice(0, 30):
		var al: bool = x.get("tur") == "alis"
		l.add_child(_satir("%s %s: %s" % [x.get("kim", ""), "aldı" if al else "sattı", x.get("oyuncu", "")], "%s%s · %s" % [x.get("mevki", ""), (" · güç %d" % int(x.guc)) if float(x.get("guc", 0)) > 0 else "", _once(float(x.ts))], "%s SL" % _binlik(int(x.get("tutar", 0))), "", Callable(), true, Color("#a8e0b4") if al else Color("#f0a8a2")))

func _piyasa_yukle():
	_piyasa = await veri.piyasa_oku()
	if sekme == "takim" and _alt == "transfer" and _tr_alt == "piyasa": _ac("takim")

func _once(ts: float) -> String:
	var d: float = max(0.0, veri.simdi_ms() - ts) / 1000.0
	if d < 60: return "az önce"
	if d < 3600: return "%d dk önce" % int(d / 60)
	if d < 86400: return "%d sa önce" % int(d / 3600)
	return "%d gün önce" % int(d / 86400)

# Onay penceresi (saha.html sahaSoru): başlık, bilgi satırları, soru, evet/hayır → bool
signal _onay_sonuc(v: bool)
func _onay(baslik: String, satirlar: Array, soru: String, evet: String, tehlikeli := false, ek: Control = null) -> bool:
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(cc)
	var perde := ColorRect.new(); perde.color = Color(0, 0, 0, 0.6); perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cc.add_child(perde)
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 16, Color("#f0a8a2") if tehlikeli else Color(VURGU, 0.5), 20, 16)); p.custom_minimum_size = Vector2(420, 0); cc.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	v.add_child(_e(baslik, 19, VURGU))
	for s2 in satirlar:
		var h := HBoxContainer.new(); v.add_child(h)
		var a := _e(s2[0], 15, SOLUK); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); h.add_child(_e(s2[1], 15, METIN))
	if ek != null: v.add_child(ek)
	var q := _e(soru, 14, METIN); q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; q.custom_minimum_size = Vector2(380, 0); v.add_child(q)
	var dh := HBoxContainer.new(); dh.add_theme_constant_override("separation", 10); dh.alignment = BoxContainer.ALIGNMENT_END; v.add_child(dh)
	var hy := Button.new(); hy.text = "Vazgeç"; _dugme(hy, YUZEY2, Color(1, 1, 1, 0.25), METIN, 16); dh.add_child(hy)
	var ev := Button.new(); ev.text = evet; _dugme(ev, Color("#d8443a") if tehlikeli else Color(VURGU, 0.92), Color("#d8443a") if tehlikeli else VURGU, METIN if tehlikeli else Color("#06140b"), 16); dh.add_child(ev)
	hy.pressed.connect(func(): emit_signal("_onay_sonuc", false))
	ev.pressed.connect(func(): emit_signal("_onay_sonuc", true))
	set_meta("onay_acik", cc)
	var r: bool = await _onay_sonuc
	cc.queue_free(); remove_meta("onay_acik")
	return r

# ── Antrenman (saha.html ile aynı sıra; çalışmayanlar sonraki adımlarda açılır) ──
func _antrenman() -> Control:
	var kay := ScrollContainer.new(); kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	var maclar := HBoxContainer.new(); maclar.add_theme_constant_override("separation", 12); v.add_child(maclar)
	maclar.add_child(_kart("Rastgele maç", "Ligden rastgele bir rakiple maç", true, func(): emit_signal("mac_baslat", "rastgele")))
	maclar.add_child(_kart("Serbest maç", "Kendi 11'inle, antrenman takımına karşı", true, func(): emit_signal("mac_baslat", "serbest")))
	v.add_child(_kart("Kontrol eğitimi", "Adım adım hareket, koşu, pas, çalım, şut, aşırtma, duran top", true, func(): emit_signal("mac_baslat", "ant:egitim")))
	# saha.html ANTRENMANLAR / ANT_GRUPLAR (açıklamalar aynen); açık olanlar çalışır, diğerleri sonraki adımlarda
	var A := {"sut": ["Şut", "Kaleciyle karşı karşıya, ceza sahası çevresinden"], "serbest": ["Serbest vuruş", "Baraj kurulu, farklı mesafelerden"],
		"korner": ["Korner", "Köşe vuruşu ve ceza sahasında toplanma"], "penalti": ["Penaltı vuruşu", "Noktadan, kaleciye karşı"], "kurtaris": ["Penaltı kurtarma", "Kaleyi sen korursun"],
		"hedefSut": ["Şut isabeti", "Kalede beliren hedefi vur; 10 şutluk seride puan topla"], "kafa": ["Kafa vuruşu", "Kanattan gelen ortaya zamanında kafa vur; 10 ortada gol say"],
		"savunma": ["Savunma", "Topla gelen rakibi ceza sahasına girmeden durdur"], "pasAlis": ["Pas isabeti", "Parlayan takım arkadaşına doğru pas; isabet ve süre puanı"],
		"slalom": ["Top sürme slalomu", "Kapılardan topla geç; en iyi süren kaydedilir"], "kapiAvi": ["Kapı avı", "Sırayla beliren 8 kapıdan topla geç; süre yarışı"],
		"hizSurus": ["Hızlı top sürme", "Koridordan çıkmadan topla 45 m depar; süre yarışı"], "topKoruma": ["Topu koru", "Karedeki rakibe topu 20 saniye kaptırma"]}
	var ACIK := ["sut", "serbest", "korner", "penalti", "kurtaris", "hedefSut", "kafa", "savunma", "pasAlis", "slalom", "kapiAvi", "hizSurus", "topKoruma"]
	for grup in [["Beceri", ["sut", "hedefSut", "kafa", "pasAlis", "savunma"]], ["Top sürme", ["slalom", "kapiAvi", "hizSurus", "topKoruma"]], ["Duran toplar", ["serbest", "korner", "penalti", "kurtaris"]]]:
		v.add_child(_e(grup[0], 18, VURGU))
		var ak := HFlowContainer.new(); ak.add_theme_constant_override("h_separation", 10); ak.add_theme_constant_override("v_separation", 10); v.add_child(ak)
		for m in grup[1]:
			var ac: bool = ACIK.has(m)
			ak.add_child(_kart(A[m][0], A[m][1] if ac else "yakında", ac, (func(): emit_signal("mac_baslat", "ant:" + m)) if ac else Callable(), 250))
	return kay

func _kart(baslik: String, alt: String, acik: bool, f: Callable, gen := 0.0) -> Control:
	var b := Button.new(); b.custom_minimum_size = Vector2(gen, 74); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL if gen == 0.0 else Control.SIZE_SHRINK_BEGIN
	b.text = baslik + "\n" + alt; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.disabled = not acik
	_dugme(b, Color(VURGU2, 0.22) if acik else YUZEY2, VURGU if acik else Color(1, 1, 1, 0.08), METIN if acik else SOLUK, 16)
	if acik: b.pressed.connect(f)
	return b

# ── Ayarlar (temel; tam liste 11. adımda) ──
# AYARLAR (saha.html sayAyarCiz): Ses · Maç · Dokunmatik kontroller · Görüntü · Hesap. Yalnız Godot sürümünde etkisi olan ayarlar;
# hava, VAR, gol tekrarı, beraberlikte penaltı ve oyuncu talimatları o özellikler gelince eklenir.
const ZORLUK := [[0.9, "Kolay"], [1.0, "Normal"], [1.12, "Zor"]]
const PEN_SECENEK := [["kapali", "Kapalı"], ["arkadas", "Arkadaş maçında"], ["rastgele", "Rastgele / hızlı maçta"], ["hepsi", "İkisinde de"]]
const KAMERA_MODLAR := [["yayin", "Yayın"], ["yakin", "Yakın"], ["arkadan", "Arkadan"], ["kus", "Kuşbakışı"]]
const AGIRLIK := [[-6, "Savunma"], [0, "Dengeli"], [7, "Hücum"]]
const BASKI := [[0, "Düşük"], [7, "Orta"], [13, "Yüksek"]]
const YARDIM := [["tam", "Tam"], ["yari", "Yarı"], ["manuel", "Manuel"]]
const YARDIM_ACIK := {"tam": "Pas ve şut hedefe yönlendirilir", "yari": "Pas yardımlı, şut senin yönünde", "manuel": "Pas da şut da tamamen senin yönünde"}
const SIKLIK := [["az", "Az"], ["normal", "Normal"], ["cok", "Çok"]]
const YAZI_OLCEK := [[0.9, "Küçük"], [1.0, "Normal"], [1.15, "Büyük"], [1.3, "Çok büyük"]]
const FORMA_SEC := [["", "Otomatik"], ["ev", "İç saha"], ["dep", "Deplasman"]]

var _ayar_kay: ScrollContainer
var _ayar_y := 0
func _ayarlar() -> Control:
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_ayar_kay = kay
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kay.add_child(v)
	kay.scroll_vertical = _ayar_y
	(func(): if is_instance_valid(kay): kay.scroll_vertical = _ayar_y).call_deferred()
	var iki := HBoxContainer.new(); iki.add_theme_constant_override("separation", 12); v.add_child(iki)
	var sol := VBoxContainer.new(); sol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sol.add_theme_constant_override("separation", 12); iki.add_child(sol)
	var sag := VBoxContainer.new(); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sag.add_theme_constant_override("separation", 12); iki.add_child(sag)
	var ses_k := _ayar_kart("Ses", sol)
	ses_k.add_child(_ac_kapa("Ses", "Bütün sesler", "ses", true))
	ses_k.add_child(_kayan("Genel düzey", "Bütün seslerin ana düzeyi", "sesSeviye", 0, 100, 5, 70))
	ses_k.add_child(_kayan("Oyun efektleri", "Düdük, vuruş, tribün, tezahürat", "sesEfekt", 0, 100, 5, 100))
	ses_k.add_child(_ac_kapa("Spiker ve yorumcu", "Maçı sesli anlatır ve yorumlar", "spiker", true))
	ses_k.add_child(_dongu("Anlatım sıklığı", "Ne kadar sık konuşsunlar", "spkSiklik", SIKLIK, "normal"))
	ses_k.add_child(_ac_kapa("Yorumcu", "Spiker konuşur, yorumcu ayrıca açılıp kapanır", "yorumcu", true))
	ses_k.add_child(_kayan("Spiker sesi", "Spiker ve yorumcunun düzeyi", "sesSpiker", 0, 100, 5, 100))
	ses_k.add_child(_kayan("Menü tuş sesi", "Menülerde düğmeye dokunma sesi", "sesTus", 0, 100, 5, 100))
	ses_k.add_child(_ac_kapa("Arka plan müziği", "Menülerde çalar, maçta susar", "muzik", true))
	ses_k.add_child(_kayan("Müzik sesi", "Arka plan müziğinin düzeyi", "sesMuzik", 0, 100, 5, 100))
	var mac_k := _ayar_kart("Maç", sag)
	mac_k.add_child(_dongu("Zorluk", "Rakip hızı ve isabeti", "zor", ZORLUK, 1.0))
	mac_k.add_child(_dongu("Kamera", "Maçtaki görüş açısı", "kamera", KAMERA_MODLAR, "yayin"))
	var yd: String = ayarlar.al("yardim", "yari")
	mac_k.add_child(_dongu("Kontrol yardımı", YARDIM_ACIK.get(yd, ""), "yardim", YARDIM, "yari"))
	mac_k.add_child(_dongu("Rakip dizilişi", "Yapay zekâ rakibin", "dizB", [["", "Takımın kendi"], ["4-4-2", "4-4-2"], ["5-3-2", "5-3-2"], ["4-3-3", "4-3-3"], ["4-2-3-1", "4-2-3-1"], ["4-3-2-1", "4-3-2-1"]], ""))
	mac_k.add_child(_dongu("Takım ağırlığı", "Takımın saha üzerindeki yeri", "agirlik", AGIRLIK, 0))
	mac_k.add_child(_dongu("Başlangıç baskısı", "İkinci oyuncunun topa basmaya geldiği mesafe", "baski", BASKI, 7))
	mac_k.add_child(_dongu("Kendi forman", "Yalnızca senin ekranında", "formaBen", FORMA_SEC, ""))
	mac_k.add_child(_dongu("Rakip forması", "Yalnızca senin ekranında", "formaRakip", FORMA_SEC, ""))
	var dk := ""
	if ayarlar.al("dinamikZor", false) and _main and _main.has_method("dinamik_kat"):
		var k: float = _main.dinamik_kat()
		dk = " · şu an " + ("+%%%d güçlü" % int(round((k - 1.0) * 100)) if k > 1.0 else ("-%%%d zayıf" % int(round((1.0 - k) * 100)) if k < 1.0 else "nötr"))
	mac_k.add_child(_ac_kapa("Dinamik zorluk", "Rakip son 5 sonucuna göre ayarlanır" + dk, "dinamikZor", false))
	mac_k.add_child(_ac_kapa("VAR", "Gol, penaltı, kırmızı kart ve kaçırılan ihlalleri inceler", "var", true))
	var tl = ayarlar.al("talimat", {})
	var tn: int = tl.size() if tl is Dictionary else 0
	var tb := Button.new(); tb.text = ("%d talimat" % tn) if tn > 0 else "Düzenle"; tb.custom_minimum_size = Vector2(110, 40)
	_dugme(tb, YUZEY2, Color(1, 1, 1, 0.12), METIN, 15); tb.pressed.connect(func(): _ac("talimat"))
	mac_k.add_child(_ayar_satir("Oyuncu talimatları", "Bek bindirsin, forvet derine insin… (dizilişteki sıraya göre)", tb))
	mac_k.add_child(_dongu("Penaltı atışları", "Lig dışı maç berabere biterse", "penAtis", PEN_SECENEK, "kapali"))
	mac_k.add_child(_ac_kapa("Gol tekrarı", "Golden sonra yavaş çekim tekrar (Pas ya da Şut ile geçilir)", "tekrar", true))
	var dok_k := _ayar_kart("Dokunmatik kontroller", sol)
	dok_k.add_child(_kayan("Tuş hassasiyeti", "Yüksek değer, küçük hareketle tam hız", "dokunmaHassas", 50, 200, 10, 100, 100.0))
	dok_k.add_child(_kayan("Parlaklık", "Joystick ve düğmelerin görünürlüğü", "dokSaydam", 15, 100, 5, 100, 100.0))
	dok_k.add_child(_kayan("Boyut", "Joystick ve düğmelerin büyüklüğü", "dokBoyut", 70, 150, 5, 100, 100.0))
	var yb := Button.new(); yb.text = "Kontrol yerleşimini düzenle"; yb.custom_minimum_size = Vector2(0, 42)
	_dugme(yb, YUZEY2, Color(1, 1, 1, 0.18), METIN, 15); yb.pressed.connect(func(): if _main: _main.kontrol_duzen_ac())
	dok_k.add_child(yb)
	var kol := _e("Konsol kolu: sol çubuk hareket · A pas · B şut · RB koş · LB oyuncu değiştir · Start duraklat", 13, SOLUK)
	kol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dok_k.add_child(kol)
	var kb := Button.new(); kb.text = "Kol tuşlarını ata"; kb.custom_minimum_size = Vector2(0, 42)
	_dugme(kb, YUZEY2, Color(1, 1, 1, 0.18), METIN, 15); kb.pressed.connect(func(): _ac("kol"))
	dok_k.add_child(kb)
	var gor_k := _ayar_kart("Görüntü", sag)
	gor_k.add_child(_dongu("Hava", "Gökyüzü, ışık ve yağış", "hava", [["gunduz", "Gündüz"], ["aksam", "Akşam üstü"], ["gece", "Gece"], ["sisli", "Sisli"], ["yagmur", "Yağmurlu"], ["kar", "Karlı"]], "gece"))
	gor_k.add_child(_ac_kapa("Hava değişimi", "Bazı maçlarda hava maç içinde yavaş yavaş değişir; spiker önceden haber verir", "havaDegisim", true))
	gor_k.add_child(_dongu("Grafik", "Gölge ve kenar yumuşatma kalitesi", "kalite", [["dusuk", "Düşük"], ["orta", "Orta"], ["yuksek", "Yüksek"]], "orta"))
	gor_k.add_child(_dongu("Yazı boyutu", "Menülerdeki yazıların büyüklüğü (maç ekranı etkilenmez)", "yaziOlcek", YAZI_OLCEK, 1.0))
	gor_k.add_child(_ac_kapa("Radar", "Alt ortadaki mini saha", "radar", false))
	gor_k.add_child(_ac_kapa("FPS göstergesi", "Saniyedeki kare sayısı", "fps", true))
	var hes_k := _ayar_kart("Hesap", sag)
	var hes := HBoxContainer.new(); hes_k.add_child(hes)
	var hl := _e("Hesap: " + (String(veri.ad) if veri.ad != "" else "—"), 17, METIN); hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hes.add_child(hl)
	var c := Button.new(); c.text = "Çıkış yap"; _dugme(c, YUZEY2, Color(1, 1, 1, 0.25), METIN); c.pressed.connect(func(): emit_signal("cikis_istendi")); hes.add_child(c)
	var gbb := Button.new(); gbb.text = "Geri bildirim gönder"; gbb.custom_minimum_size = Vector2(0, 42)
	_dugme(gbb, YUZEY2, Color(1, 1, 1, 0.18), METIN, 15); gbb.pressed.connect(func(): _ac("geribildirim")); hes_k.add_child(gbb)
	return kay

var _main = null   # main.gd (dinamik zorluk önizlemesi için)

func _ayar_kart(baslik: String, ust: Control) -> VBoxContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY, 16, Color(1, 1, 1, 0.08), 16, 12)); ust.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	v.add_child(_e(baslik, 18, VURGU))
	return v

func _ayar_satir(et: String, alt: String, sag: Control) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
	var sv := VBoxContainer.new(); sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sv.add_theme_constant_override("separation", 0); h.add_child(sv)
	sv.add_child(_e(et, 16, METIN))
	if alt != "":
		var a := _e(alt, 12, SOLUK); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sv.add_child(a)
	sag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(sag)
	return h

func _ac_kapa(et: String, alt: String, k: String, vars: bool) -> Control:
	var acik: bool = ayarlar.al(k, vars)
	var b := Button.new(); b.text = "Açık" if acik else "Kapalı"; b.custom_minimum_size = Vector2(110, 40)
	_dugme(b, Color(VURGU, 0.9) if acik else YUZEY2, VURGU if acik else Color(1, 1, 1, 0.12), Color("#06140b") if acik else METIN, 15)
	b.pressed.connect(func(): ayarlar.yaz(k, not acik); _ac("ayarlar"))
	return _ayar_satir(et, alt, b)

func _dongu(et: String, alt: String, k: String, secenekler: Array, vars) -> Control:
	var deger = ayarlar.al(k, vars)
	var i := 0
	for j in secenekler.size():
		if str(secenekler[j][0]) == str(deger): i = j
	var b := Button.new(); b.text = String(secenekler[i][1]); b.custom_minimum_size = Vector2(130, 40)
	_dugme(b, YUZEY2, Color(1, 1, 1, 0.18), METIN, 15)
	b.pressed.connect(func(): ayarlar.yaz(k, secenekler[(i + 1) % secenekler.size()][0]); _ac("ayarlar"))
	return _ayar_satir(et, alt, b)

func _kayan(et: String, alt: String, k: String, en_az: int, en_cok: int, adim: int, vars: int, bolen := 1.0) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); h.custom_minimum_size = Vector2(220, 0)
	var sl := HSlider.new(); sl.min_value = en_az; sl.max_value = en_cok; sl.step = adim; sl.custom_minimum_size = Vector2(150, 32)
	sl.value = float(ayarlar.al(k, vars / bolen if bolen != 1.0 else vars)) * bolen
	h.add_child(sl)
	var d := _e("%%%d" % int(sl.value), 15, METIN); d.custom_minimum_size = Vector2(52, 0); h.add_child(d)
	sl.value_changed.connect(func(x): d.text = "%%%d" % int(x))
	sl.drag_ended.connect(func(_c): ayarlar.yaz(k, (sl.value / bolen) if bolen != 1.0 else int(sl.value)))
	return _ayar_satir(et, alt, h)

func _anahtar(etiket: String, anahtar: String, varsayilan: bool) -> Control:
	var c := CheckButton.new(); c.text = etiket; c.button_pressed = ayarlar.al(anahtar, varsayilan)
	c.add_theme_font_size_override("font_size", 17); c.add_theme_color_override("font_color", METIN); c.add_theme_color_override("font_pressed_color", METIN)
	c.toggled.connect(func(d): ayarlar.yaz(anahtar, d))
	return c

# ── yardımcılar ──
func _e(m: String, b: int, r: Color) -> Label:
	var l := Label.new(); l.text = m; l.add_theme_font_size_override("font_size", int(round(b * float(ayarlar.al("yaziOlcek", 1.0)))) if ayarlar else b); l.add_theme_color_override("font_color", r); return l

func _kutu(z: Color, yc: int, kenar: Color, yat: int, dik: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = z; s.set_corner_radius_all(yc); s.border_color = kenar; s.set_border_width_all(1 if kenar.a > 0 else 0)
	s.content_margin_left = yat; s.content_margin_right = yat; s.content_margin_top = dik; s.content_margin_bottom = dik
	return s

func _dugme(b: Button, z: Color, kenar: Color, yazi: Color, boyut := 17):
	for d in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var s := _kutu(z.lightened(0.06) if d in ["pressed", "hover_pressed"] else z, 12, kenar, 14, 8); s.set_border_width_all(2 if kenar.a > 0.3 else 1)
		b.add_theme_stylebox_override(d, s)
	for k in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, yazi)
	b.add_theme_font_size_override("font_size", int(round(boyut * float(ayarlar.al("yaziOlcek", 1.0)))) if ayarlar else boyut)
	if not b.has_meta("tus"): b.set_meta("tus", true); b.pressed.connect(func(): get_tree().call_group("ses", "tus"))

# ── OYUNCU TALİMATLARI (saha.html talimatAc / talimatListeHtml): grup başına seçenekler, dizilişteki sıraya uygulanır ──
const TALIMATLAR := {
	1: [["", "Dengeli"], ["bindir", "Hücuma bindirsin"], ["geride", "Geride kalsın"]],
	2: [["", "Dengeli"], ["kutuya", "Ceza sahasına girsin"], ["geride", "Geride kalsın"]],
	3: [["", "Dengeli"], ["derin", "Derine insin"], ["arkaya", "Savunma arkasına koşsun"]],
}
func _talimat_sayfa() -> Control:
	var KE = preload("res://scripts/kadro_esitle.gd")
	var diz: String = veri.dizilis() if veri.kendi_kadro_var() else String(ayarlar.al("diz", "4-4-2"))
	var sl: Array = KE.SAHA_SLOT.get(diz, KE.SAHA_SLOT["4-4-2"])
	var adlar := []
	if veri.kendi_kadro_var():
		var h: Dictionary = veri.kadro_ham()
		for id in h.ilk11: adlar.append(String(veri.havuz.get(id, {}).get("ad", "")) if id != "" else "")
	var T = ayarlar.al("talimat", {})
	if not (T is Dictionary): T = {}
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	var ust := HBoxContainer.new(); v.add_child(ust)
	var geri := Button.new(); geri.text = "‹ Ayarlar"; _dugme(geri, YUZEY2, Color(1, 1, 1, 0.12), METIN, 15); geri.pressed.connect(func(): _ac("ayarlar")); ust.add_child(geri)
	var bl := _e("   Oyuncu talimatları · Diziliş: %s" % diz, 17, METIN); ust.add_child(bl)
	for G in [[1, "Savunma"], [2, "Orta saha"], [3, "Hücum"]]:
		var kart := _ayar_kart(G[1], v)
		for i in range(1, sl.size()):
			if KE.mevki_grup(sl[i]) != G[0]: continue
			var ad: String = adlar[i] if i < adlar.size() and adlar[i] != "" else "Oyuncu %d" % i
			var soy: String = ad.split(" ")[-1] if ad.strip_edges() != "" else ad
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); kart.add_child(h)
			var et := _e("%s  %s" % [KE.rakamsiz(String(sl[i])), soy], 15, METIN); et.custom_minimum_size.x = 170; h.add_child(et)
			for t in TALIMATLAR[G[0]]:
				var b := Button.new(); b.text = t[1]; var sec: bool = String(T.get(str(i), "")) == t[0]
				_dugme(b, Color(VURGU, 0.9) if sec else YUZEY2, VURGU if sec else Color(1, 1, 1, 0.12), Color("#06140b") if sec else METIN, 14)
				b.pressed.connect(_talimat_sec.bind(i, t[0]))
				h.add_child(b)
	return kay

func _talimat_sec(i: int, deger: String):
	var T = ayarlar.al("talimat", {})
	T = T.duplicate() if T is Dictionary else {}
	if deger != "": T[str(i)] = deger
	else: T.erase(str(i))
	ayarlar.yaz("talimat", T)
	_ac("talimat")

# ── GERİ BİLDİRİM SAYFASI (ortak.js SahaDestek.geriBildirim ile aynı alanlar: Konu, Mesaj, Geri bildirimlerim) ──
var _gb_tur := "bug"
var _gb_metin := ""
var _gb_liste = null
func _gb_sayfa() -> Control:
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	var ust := HBoxContainer.new(); v.add_child(ust)
	var geri := Button.new(); geri.text = "‹ Ayarlar"; _dugme(geri, YUZEY2, Color(1, 1, 1, 0.12), METIN, 15); geri.pressed.connect(func(): _ac("ayarlar")); ust.add_child(geri)
	ust.add_child(_e("   Geri Bildirim Gönder", 17, METIN))
	var k := _ayar_kart("Konu", v)
	var a := _e("Bir hata mı buldun, yoksa bir öneri mi var? Yaz; yönetici gönderdiğini görüp inceler, yanıtı burada görünür.", 13, SOLUK)
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; k.add_child(a)
	var th := HBoxContainer.new(); th.add_theme_constant_override("separation", 8); k.add_child(th)
	for t in [["bug", "Hata"], ["suggestion", "Öneri"], ["other", "Diğer"]]:
		var b := Button.new(); b.text = t[1]; var sec: bool = _gb_tur == t[0]
		_dugme(b, Color(VURGU, 0.9) if sec else YUZEY2, VURGU if sec else Color(1, 1, 1, 0.12), Color("#06140b") if sec else METIN, 15)
		b.pressed.connect(func(): _gb_tur = t[0]; _ac("geribildirim"))
		th.add_child(b)
	var mk := _ayar_kart("Mesajın", v)
	var te := TextEdit.new(); te.custom_minimum_size = Vector2(0, 130); te.placeholder_text = "Ne oldu, ne görmek istersin..."; te.text = _gb_metin
	te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	te.text_changed.connect(func(): _gb_metin = te.text.substr(0, 1500))
	mk.add_child(te)
	var gon := Button.new(); gon.text = "Gönder"; gon.custom_minimum_size = Vector2(0, 44)
	_dugme(gon, Color(VURGU, 0.9), VURGU, Color("#06140b"), 16)
	gon.pressed.connect(_gb_gonder.bind(gon))
	mk.add_child(gon)
	var gk := _ayar_kart("Geri bildirimlerim", v)
	if _gb_liste == null:
		gk.add_child(_e("Yükleniyor…", 14, SOLUK))
		_gb_yukle()
	elif _gb_liste.is_empty():
		gk.add_child(_e("Henüz geri bildirim göndermedin.", 14, SOLUK))
	else:
		for x in _gb_liste.slice(0, 20):
			var tur_ad: String = {"bug": "Hata", "suggestion": "Öneri"}.get(String(x.get("type", "")), "Diğer")
			var tarih := Time.get_datetime_string_from_unix_time(int(float(x.get("ts", 0)) / 1000.0) + 3 * 3600).replace("T", " ").substr(0, 16)
			var l := _e("%s · %s\n%s" % [tur_ad, tarih, String(x.get("text", ""))], 14, METIN); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; gk.add_child(l)
			var y = x.get("adminReply")
			if y is Dictionary and String(y.get("text", "")) != "":
				var yl := _e("Yönetici: " + String(y.text), 14, VURGU); yl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; gk.add_child(yl)
			gk.add_child(HSeparator.new())
	return kay

func _gb_yukle():
	var l = await veri.geri_bildirimlerim()
	_gb_liste = l
	if sekme == "geribildirim": _ac("geribildirim")

func _gb_gonder(b: Button):
	var m := _gb_metin.strip_edges()
	if m.length() < 3:
		b.text = "Önce mesajını yaz"; return
	b.disabled = true; b.text = "Gönderiliyor…"
	var ok: bool = await veri.geri_bildirim_gonder(_gb_tur, m)
	if ok:
		_gb_metin = ""; _gb_liste = null
		_ac("geribildirim")
	else:
		b.disabled = false; b.text = "Gönderilemedi · bağlantıyı kontrol edip yeniden dene"

# ── KOL TUŞ ATAMASI (saha.html kolAtamaEkran): eyleme dokun → koldaki bir tuşa bas ──
const KOL_EYLEMLER := [["pas", "Pas (rakip kalemize yakınken: kaleciyi öne çıkar)"], ["sut", "Şut (basılı tut = güç; rakipteyken baskı)"], ["kos", "Koş (basılı tut)"],
	["mud", "Müdahale (top bizdeyken çalım)"], ["kay", "Kayarak müdahale (top bizdeyken ara pas)"],
	["deg", "Oyuncu değiştir"], ["yen", "Duraklat / devam et"], ["kam", "Kamera açısı"]]
var _kol_dinlenen := ""
func _kol_sayfa() -> Control:
	var hud = _main.hud if _main else null
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	var ust := HBoxContainer.new(); v.add_child(ust)
	var geri := Button.new(); geri.text = "‹ Ayarlar"; _dugme(geri, YUZEY2, Color(1, 1, 1, 0.12), METIN, 15)
	geri.pressed.connect(func(): _kol_dinlenen = ""; if hud: hud.kol_dinle = ""; _ac("ayarlar")); ust.add_child(geri)
	ust.add_child(_e("   Kol tuş ataması", 17, METIN))
	var k := _ayar_kart("Maç", v)
	var bagli: bool = not Input.get_connected_joypads().is_empty()
	var dl := _e(("Kol bağlı: " + Input.get_joy_name(0)) if bagli else "Kol bağlı değil — bağlayıp bir tuşa bas.", 13, SOLUK)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; k.add_child(dl)
	k.add_child(_e("Hareket: sol çubuk", 13, SOLUK))
	for e in KOL_EYLEMLER:
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 44); b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var dinle: bool = _kol_dinlenen == e[0]
		var tus: String = "Bir tuşa bas…" if dinle else (hud.kol_tus_adi(hud.kol_harita.get(e[0], -1)) if hud else "—")
		b.text = "%s      [ %s ]" % [e[1], tus]
		_dugme(b, Color("#f5c542", 0.2) if dinle else YUZEY2, Color("#f5c542") if dinle else Color(1, 1, 1, 0.12), METIN, 15)
		b.pressed.connect(_kol_dinle_bas.bind(e[0]))
		k.add_child(b)
	var sf := Button.new(); sf.text = "Varsayılana dön"; sf.custom_minimum_size = Vector2(0, 42)
	_dugme(sf, YUZEY2, Color(1, 1, 1, 0.18), METIN, 15); sf.pressed.connect(func(): ayarlar.yaz("kolTus", {}); _ac("kol"))
	k.add_child(sf)
	if hud and not hud.kol_atandi.is_connected(_kol_atandi): hud.kol_atandi.connect(_kol_atandi)
	return kay

func _kol_dinle_bas(eylem: String):
	_kol_dinlenen = eylem
	if _main: _main.hud.kol_dinle = eylem
	_ac("kol")

func _kol_atandi(eylem: String, tus: int):
	_kol_dinlenen = ""
	var T = ayarlar.al("kolTus", {})
	T = T.duplicate() if T is Dictionary else {}
	for k in T.keys():   # aynı tuş başka eylemdeyse oradan kaldırılır (çakışma olmasın)
		if int(T[k]) == tus and k != eylem: T.erase(k)
	var hv: Dictionary = _main.hud.KOL_VARSAYILAN
	for k in hv:
		if k != eylem and int(hv[k]) == tus and not T.has(k): T[k] = -1
	T[eylem] = tus
	ayarlar.yaz("kolTus", T)
	if sekme == "kol": _ac("kol")

# ── ARKADAŞ MAÇI (saha.html odaKurEkrani / odaGirEkrani): oda kur → numarayı arkadaşına söyle; ya da numarayla gir ──
var _oda_mesaj := ""
func _arkadas_sayfa() -> Control:
	var M = _main
	var kay := ScrollContainer.new(); kay.size_flags_vertical = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	if M and not M.oda_degisti.is_connected(_oda_tazele): M.oda_degisti.connect(_oda_tazele)
	if M == null or M.oda_kod == "":
		var k := _ayar_kart("Oda kur", v)
		var a := _e("Bir oda kur, oda numarasını arkadaşına söyle. O girince maçı başlatırsın.", 14, SOLUK); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; k.add_child(a)
		var kb := Button.new(); kb.text = "Oda kur"; kb.custom_minimum_size = Vector2(0, 46); _dugme(kb, Color(VURGU, 0.9), VURGU, Color("#06140b"), 16)
		kb.pressed.connect(func(): kb.disabled = true; var kod: String = await M.oda_olustur(); _oda_mesaj = "" if kod != "" else "Oda oluşturulamadı"; _ac("arkadas"))
		k.add_child(kb)
		var g := _ayar_kart("Odaya gir", v)
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); g.add_child(h)
		var le := LineEdit.new(); le.placeholder_text = "Oda numarası (ör. 1234)"; le.custom_minimum_size = Vector2(240, 44); le.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(le)
		var gb := Button.new(); gb.text = "Gir"; gb.custom_minimum_size = Vector2(110, 44); _dugme(gb, YUZEY2, Color(1, 1, 1, 0.18), METIN, 16); h.add_child(gb)
		gb.pressed.connect(func(): _oda_mesaj = "Oda aranıyor…"; var hata: String = await M.oda_gir(le.text); _oda_mesaj = hata; _ac("arkadas"))
		if _oda_mesaj != "": g.add_child(_e(_oda_mesaj, 14, Color("#d8443a") if _oda_mesaj != "Oda aranıyor…" else SOLUK))
		return kay
	var od = M.oda_veri if M.oda_veri is Dictionary else {}
	var k2 := _ayar_kart("Oda " + M.oda_kod.trim_prefix("Saha-"), v)
	var t1 := _e("%s  (oda sahibi)" % String(od.get("sahipAd", "…")), 17, METIN); k2.add_child(t1)
	var var_k: bool = od.get("konuk") != null
	k2.add_child(_e(("%s  (rakip)" % String(od.get("konukAd", ""))) if var_k else "Rakip bekleniyor… Oda numarasını arkadaşına söyle.", 17 if var_k else 14, METIN if var_k else SOLUK))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 10); k2.add_child(hb)
	if M.oda_sahibim:
		var bb := Button.new(); bb.text = "Maçı başlat"; bb.custom_minimum_size = Vector2(200, 46); bb.disabled = not var_k
		_dugme(bb, Color(VURGU, 0.9) if var_k else YUZEY2, VURGU, Color("#06140b") if var_k else SOLUK, 16); bb.pressed.connect(func(): M.oda_baslat()); hb.add_child(bb)
	else:
		hb.add_child(_e("Oda sahibinin maçı başlatması bekleniyor…", 14, SOLUK))
	var cb := Button.new(); cb.text = "Odadan çık"; cb.custom_minimum_size = Vector2(160, 46); _dugme(cb, YUZEY2, Color(1, 1, 1, 0.25), METIN, 15)
	cb.pressed.connect(func(): M.oda_cik(); _ac("arkadas")); hb.add_child(cb)
	return kay

func _oda_tazele(_v):
	if sekme == "arkadas": _ac("arkadas")

# ── Lig (saha.html ligSayfaHtml: kulüp özeti solda; sıradaki maç büyük kart + sonraki maçlar sağda; lobi bekleme kartı) ──
var _lig_mesaj := ""
var _lig_yuklendi := false
var _lig_yukleniyor := false
func _lig_sayfa() -> Control:
	var M = _main
	if M and not M.oda_degisti.is_connected(_lig_oda_tazele): M.oda_degisti.connect(_lig_oda_tazele)
	if not _lig_yuklendi:
		_lig_yuklendi = true
		_lig_yukle()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tablo: Array = veri.puan_tablosu()
	var sira := {}
	for x in tablo: sira[x.id] = x
	var ben_id := String(veri.kayit.get("takimId", ""))
	# sol: kulüp özeti
	var sol := _ayar_kart(veri.takim_adi(ben_id) if ben_id != "" else "Takımın yok", h); sol.get_parent().custom_minimum_size = Vector2(300, 0)
	if ben_id != "" and sira.has(ben_id):
		var b: Dictionary = sira[ben_id]
		var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 18); g.add_theme_constant_override("v_separation", 6); sol.add_child(g)
		for p in [["Sıra", ("%d." % b.sira) if b.O > 0 else "—"], ["Puan", str(b.P)], ["G-B-M", "%d-%d-%d" % [b.G, b.B, b.M]], ["Averaj", ("+" if b.AG - b.YG > 0 else "") + str(b.AG - b.YG)]]:
			g.add_child(_e(p[1], 22, METIN)); g.add_child(_e(p[0], 14, SOLUK))
		sol.add_child(_form_satir(b.form))
	else:
		var a := _e("Yönetici seni bir takıma atayınca lig maçların burada görünür. Sahipsiz takımların onaylı maçlarını oynayabilirsin.", 14, SOLUK)
		a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sol.add_child(a)
	# sağ
	var kay := ScrollContainer.new(); kay.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kay.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; h.add_child(kay)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 10); kay.add_child(v)
	if M and M.has_meta("lig_lobi"):
		var mid := String(M.get_meta("lig_lobi"))
		var m: Dictionary = veri.fikstur.get(mid, {})
		var od = M.oda_veri if M.oda_veri is Dictionary else {}
		var k := _ayar_kart("Maç odası · " + veri.takim_adi(String(m.get("homeId", ""))) + " – " + veri.takim_adi(String(m.get("awayId", ""))), v)
		var var_k: bool = od.get("konuk") != null
		k.add_child(_e(("Rakip geldi: %s · maç başlıyor…" % String(od.get("konukAd" if M.oda_sahibim else "sahipAd", ""))) if (var_k or not M.oda_sahibim) else "Rakip bekleniyor… Rakip maça girince maç kendiliğinden başlar.", 15, METIN if var_k else SOLUK))
		var cb := Button.new(); cb.text = "Bekleme odasından çık"; cb.custom_minimum_size = Vector2(0, 44); _dugme(cb, YUZEY2, Color(1, 1, 1, 0.25), METIN, 15)
		cb.pressed.connect(func(): M.oda_cik(); _ac("lig")); k.add_child(cb)
		return h
	var kalan: Array = veri.kalan_maclarim()
	if kalan.is_empty():
		v.add_child(_e("Fikstür yükleniyor…" if _lig_yukleniyor else "Şu an sırada bekleyen maçın yok.", 16, SOLUK))
	else:
		v.add_child(_e("Sıradaki maç", 16, SOLUK))
		v.add_child(_mac_kart(kalan[0], true, sira))
		if kalan.size() > 1:
			v.add_child(_e("Sonraki maçlar  %d" % (kalan.size() - 1), 16, SOLUK))
			for id in kalan.slice(1): v.add_child(_mac_kart(id, false, sira))
	if _lig_mesaj != "": v.add_child(_e(_lig_mesaj, 14, Color("#d8443a")))
	return h

func _lig_yukle():
	_lig_yukleniyor = true
	await veri.fikstur_tazele()
	_lig_yukleniyor = false
	if sekme == "lig": _ac("lig")

func _lig_oda_tazele(_v):
	if sekme == "lig": _ac("lig")

func _form_satir(f: Array) -> Control:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 4)
	for x in f:
		var p := PanelContainer.new(); p.custom_minimum_size = Vector2(24, 24)
		p.add_theme_stylebox_override("panel", _kutu({"G": Color("#2fbf71"), "B": Color("#8a96a3"), "M": Color("#d8443a")}[x], 6, Color(0, 0, 0, 0), 4, 2))
		var l := _e(x, 13, Color.WHITE); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(l); h.add_child(p)
	return h

func _mac_kart(id: String, buyuk: bool, sira: Dictionary) -> Control:
	var m: Dictionary = veri.fikstur[id]
	var ben_id := String(veri.kayit.get("takimId", ""))
	var ben_home := String(m.get("homeId", "")) == ben_id
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _kutu(YUZEY if buyuk else YUZEY2, 16 if buyuk else 12, Color("#d8443a") if m.get("isLive", false) else Color(1, 1, 1, 0.08), 16, 12 if buyuk else 8))
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); p.add_child(v)
	var ust := ", ".join([("%d. Hafta" % int(m.week)) if m.get("week") else "", String(m.get("date", "")), String(m.get("time", ""))].filter(func(x): return x != "")).replace(", ", " · ")
	var oyna: Button = null
	if m.get("isLive", false) or m.get("sahaOnayli", false):
		oyna = Button.new(); oyna.text = "Maça gir" if m.get("isLive", false) else "Oyna"; oyna.custom_minimum_size = Vector2(130, 44)
		_dugme(oyna, Color("#d8443a") if m.get("isLive", false) else Color(VURGU, 0.9), VURGU, Color.WHITE if m.get("isLive", false) else Color("#06140b"), 16)
		oyna.pressed.connect(func():
			oyna.disabled = true; _lig_mesaj = ""
			var hata: String = await _main.lig_lobi_gir(id)
			_lig_mesaj = hata; _ac("lig"))
	if not buyuk:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
		var rid := String(m.awayId if ben_home else m.homeId)
		h.add_child(_e(str(int(m.week)) if m.get("week") else "–", 20, VURGU))
		var sv := VBoxContainer.new(); sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sv.add_theme_constant_override("separation", 0); h.add_child(sv)
		sv.add_child(_e(veri.takim_adi(rid), 16, METIN))
		sv.add_child(_e(((String(m.get("date", "")) + " · ") if m.get("date") else "") + ("İç saha" if ben_home else "Deplasman"), 12, SOLUK))
		if oyna: oyna.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(oyna)
		return p
	var uh := HBoxContainer.new(); v.add_child(uh)
	var ul := _e(ust if ust != "" else "Tarih belirtilmedi", 13, SOLUK); ul.size_flags_horizontal = Control.SIZE_EXPAND_FILL; uh.add_child(ul)
	uh.add_child(_e("İç saha" if ben_home else "Deplasman", 13, VURGU))
	var kh := HBoxContainer.new(); kh.add_theme_constant_override("separation", 10); v.add_child(kh)
	for i in 3:
		if i == 1:
			var vs := _e("CANLI" if m.get("isLive", false) else "VS", 22, Color("#d8443a") if m.get("isLive", false) else SOLUK); vs.custom_minimum_size = Vector2(70, 0)
			vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER; kh.add_child(vs); continue
		var tid := String(m.homeId if i == 0 else m.awayId)
		var tv := VBoxContainer.new(); tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tv.alignment = BoxContainer.ALIGNMENT_CENTER; kh.add_child(tv)
		var ad := _e(veri.takim_adi(tid), 19, VURGU if tid == ben_id else METIN); ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tv.add_child(ad)
		var s2 = sira.get(tid)
		var al := _e(("%d. sıra · %d puan" % [s2.sira, s2.P]) if s2 and s2.O > 0 else "henüz maç yok", 12, SOLUK); al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tv.add_child(al)
		if s2:
			var fs := _form_satir(s2.form); fs.alignment = BoxContainer.ALIGNMENT_CENTER; tv.add_child(fs)
	var eh := HBoxContainer.new(); eh.alignment = BoxContainer.ALIGNMENT_END; v.add_child(eh)
	if oyna: eh.add_child(oyna)
	else: eh.add_child(_e("Yönetici onayı bekleniyor", 14, SOLUK))
	return p
