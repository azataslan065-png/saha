# ARKADAŞ SAYFASI (saha.html sayArkadasCiz): solda oda işlemleri, sağda dereceli sıralama, mini turnuva ve arkadaş listesi; odadayken lobi
extends RefCounted
const T := preload("res://scripts/tema.gd")
const HAVA := [["gece", "Gece"], ["gunduz", "Gündüz"], ["yagmur", "Yağmur"], ["sisli", "Sis"], ["kar", "Kar"]]
static var alt := ""           # "": yok, "kur", "gir"
static var ekle := false
static var mesaj := ""
static var kod_metin := ""

static func _dug(M, m: String, yesil: bool, f: Callable, boy := 48.0, kapali := false) -> Button:
	var b := Button.new(); b.text = m; b.custom_minimum_size = Vector2(0, boy); b.disabled = kapali
	T.dugme_zemin(b, T.grad(17, 18, 9) if yesil and not kapali else T.kutu(T.S2, 17, T.BR, 18, 9), T.ACTX if yesil and not kapali else (T.MU if kapali else T.TX), 17, T.Y8)
	b.pressed.connect(func(): M.get_tree().call_group("ses", "tus"); f.call()); return b

static func _soluk(M, m: String, b := 15) -> Label:
	var l: Label = M._e(m, b, T.MU, T.Y5); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l

static func kur(M) -> Control:   # M: menu.gd
	var ana = M._main; var A = ana.arkadas; var kay: ScrollContainer = M._kaydir(); var v: VBoxContainer = kay.get_child(0)
	if not ana.oda_degisti.is_connected(M._oda_tazele): ana.oda_degisti.connect(M._oda_tazele)
	if not A.degisti.is_connected(M._ark_tazele): A.degisti.connect(M._ark_tazele)
	A.basla()
	v.add_child(M._e("Arkadaş maçı", 26, T.TX, T.Y9)); v.add_child(_soluk(M, "Lig dışı karşılaşma. Sonucu puan tablosuna yazılmaz."))
	if ana.oda_kod != "": _lobi(M, ana, A, v); return kay
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); v.add_child(h)
	var sol := VBoxContainer.new(); sol.custom_minimum_size.x = 430; sol.add_theme_constant_override("separation", 14); h.add_child(sol)
	var sag := VBoxContainer.new(); sag.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sag.add_theme_constant_override("separation", 14); h.add_child(sag)
	for x in [["kur", "Oda oluştur", "Ayarları seç, oda numaran çıksın", "arkadas"], ["gir", "Odaya gir", "Arkadaşının verdiği numarayı gir", "karistir"]]: sol.add_child(_buyuk(M, x))
	if alt == "kur": _kur_ekrani(M, ana, A, sol)
	elif alt == "gir": _gir_ekrani(M, ana, sol)
	_derece(M, A, sag); _turnuva(M, A, sag); _liste(M, A, sag)
	return kay

static func _buyuk(M, x: Array) -> Control:
	var b := Button.new(); b.custom_minimum_size = Vector2(0, 92); var on: bool = alt == x[0]
	T.dugme_zemin(b, T.kutu(Color(T.AC2, 0.2) if on else T.S, 25, Color(T.AC, 0.6) if on else T.BR, 20, 14), T.TX, 17)
	var hb := HBoxContainer.new(); hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); hb.offset_left = 20; hb.offset_right = -14; hb.add_theme_constant_override("separation", 18); hb.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(hb)
	hb.add_child(T.ikon_svg(x[3], 40, T.AC)); var vb := VBoxContainer.new(); vb.alignment = BoxContainer.ALIGNMENT_CENTER; vb.add_theme_constant_override("separation", 0); vb.mouse_filter = Control.MOUSE_FILTER_IGNORE; hb.add_child(vb)
	vb.add_child(M._e(x[1], 21, T.TX, T.Y9)); vb.add_child(M._e(x[2], 15, T.MU, T.Y5))
	b.pressed.connect(func(): M.get_tree().call_group("ses", "tus"); alt = "" if alt == x[0] else x[0]; mesaj = ""; M._ac("arkadas")); return b

static func _kur_ekrani(M, ana, A, ust):
	var k: VBoxContainer = M._ayar_kart("Maç ayarları", ust); k.add_child(M._ayar_satir("Maç süresi", "Arkadaş maçı süresini yönetici belirler", M._e("%d dk" % int(ana.veri.mod_suresi("arkadas")), 19, T.AC, T.Y9)))
	k.add_child(M._e("Hava durumu", 17, T.TX, T.Y8)); var g := GridContainer.new(); g.columns = 3; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); k.add_child(g)
	for x in HAVA: var c: Button = M._cip(x[1], A.oda_ayar.hava == x[0], func(): A.oda_ayar.hava = x[0]; M._ac("arkadas"), 112); g.add_child(c)
	k.add_child(M._ayar_satir("Dereceli maç", "Sonuç iki oyuncunun da derece puanını değiştirir (ELO)", _dug(M, "Açık" if A.oda_ayar.dereceli else "Kapalı", A.oda_ayar.dereceli, func(): A.oda_ayar.dereceli = not A.oda_ayar.dereceli; M._ac("arkadas"))))
	if mesaj != "": k.add_child(M._e(mesaj, 15, Color("#f0a8a2")))
	k.add_child(_dug(M, "Odayı oluştur", true, func():
		if not ana.veri.askida().is_empty(): mesaj = "Hesabın SAHA'da askıda"; M._ac("arkadas"); return
		var kod: String = await ana.oda_olustur(); mesaj = "" if kod != "" else "Oda oluşturulamadı"; M._ac("arkadas"), 54.0))

static func _gir_ekrani(M, ana, ust):
	var k: VBoxContainer = M._ayar_kart("Oda numarası", ust); var le := _girdi("Saha-1234", 200); k.add_child(le)
	var f := func(): mesaj = "Oda aranıyor…"; ana._bildir(mesaj); var hata: String = await ana.oda_gir(kod_ayikla(le.text)); mesaj = hata; M._ac("arkadas")
	le.text_submitted.connect(func(_t): f.call()); k.add_child(_dug(M, "Odaya gir", true, f, 54.0)); if mesaj != "": k.add_child(M._e(mesaj, 15, Color("#f0a8a2")))

static func kod_ayikla(t: String) -> String:   # numara, "Saha-1234" ya da yapıştırılan davet bağlantısı
	var r := RegEx.create_from_string("(?i)(?:oda=|^\\s*|\\s)(?:saha-)?(\\d{4})\\b").search(t); return "Saha-" + r.get_string(1) if r else t.strip_edges()

static func _girdi(yer: String, en_cok: int) -> LineEdit:
	var le := LineEdit.new(); le.placeholder_text = yer; le.max_length = en_cok; le.alignment = HORIZONTAL_ALIGNMENT_CENTER; le.custom_minimum_size = Vector2(160, 52); le.size_flags_horizontal = Control.SIZE_EXPAND_FILL; le.add_theme_font_size_override("font_size", 20); le.add_theme_stylebox_override("normal", T.kutu(T.S2, 17, T.BR, 16, 8)); le.add_theme_stylebox_override("focus", T.kutu(T.S2, 17, T.AC, 16, 8)); return le

static func _lobi(M, ana, A, v):
	var od: Dictionary = ana.oda_veri if ana.oda_veri is Dictionary else {}; var kn: bool = od.get("konuk") != null; var k: VBoxContainer = M._ayar_kart("Oda numarası", v)
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 16); k.add_child(hb); var kl: Label = M._e(ana.oda_kod, 40, T.AC, T.Y9); kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_child(kl)
	if ana.oda_sahibim and not kn: hb.add_child(_dug(M, "Davet bağlantısını paylaş", false, func(): A.paylas("oda", ana.oda_kod)))
	var o := HBoxContainer.new(); o.add_theme_constant_override("separation", 12); k.add_child(o)
	for x in [[String(od.get("sahipAd", "…")), "Odayı kuran · Hazır", true], [String(od.get("konukAd", "")) if kn else "Rakip bekleniyor…", "Odaya girdi · Hazır" if kn else "Bekliyor · numarayı arkadaşına söyle ya da davet et", kn]]:
		var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.add_theme_stylebox_override("panel", T.kutu(T.S2, 20, Color(T.AC, 0.5) if x[2] else T.BR, 20, 14)); o.add_child(p); var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", 0); p.add_child(pv); pv.add_child(M._e(x[0], 21, T.TX if x[2] else T.MU, T.Y8)); pv.add_child(M._e(x[1], 14, T.MU, T.Y5))
	var hv := String(od.get("hava", "gece")); for q in HAVA: if q[0] == hv: hv = q[1]
	k.add_child(_soluk(M, "%d dk · %s · %s" % [int(od.get("sureDk", 6)), hv, ("Turnuva maçı · " + String(od.turnuva.get("tid", "") if od.turnuva is Dictionary else "")) if od.get("turnuva") != null else ("Dereceli" if od.get("dereceli", true) else "Derecesiz")], 16))
	var d := HBoxContainer.new(); d.add_theme_constant_override("separation", 12); k.add_child(d)
	if ana.oda_sahibim: var b := _dug(M, "Maçı başlat" if kn else "Rakip bekleniyor", true, func(): ana.oda_baslat(), 56.0, not kn); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; d.add_child(b)
	else: var l := _soluk(M, "Oda sahibinin maçı başlatması bekleniyor…", 17); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; d.add_child(l)
	d.add_child(_dug(M, "Odayı kapat" if ana.oda_sahibim else "Odadan çık", false, func(): ana.oda_cik(); M._ac("arkadas"), 56.0))
	if ana.oda_sahibim and not kn: _liste(M, A, v)

static func _derece(M, A, ust):
	var k: VBoxContainer = M._ayar_kart("Dereceli sıralama", ust); var d = M.veri.kayit.get("dereceli", {}); d = d if d is Dictionary else {}; var kd: Array = A.kademe(d.get("puan", 1000))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); k.add_child(h); h.add_child(M._e(kd[1], 32, Color(kd[2]), T.Y9))
	for x in [["%d puan" % int(d.get("puan", 1000)), 19, T.TX, T.Y8], ["%d maç · %dG %dB %dM" % [int(d.get("mac", 0)), int(d.get("g", 0)), int(d.get("b", 0)), int(d.get("m", 0))], 15, T.MU, T.Y5]]: var l: Label = M._e(x[0], x[1], x[2], x[3]); l.size_flags_vertical = Control.SIZE_SHRINK_END; h.add_child(l)
	k.add_child(_soluk(M, "Arkadaş odasında \"Dereceli maç\" açıkken oynanan maçlar sayılır."))
	if A.sira == null: k.add_child(_dug(M, "Sıralamayı göster", false, func(): A.siralama_yukle())); return
	if A.sira.is_empty(): k.add_child(_soluk(M, "Henüz dereceli maç oynanmadı."))
	for i in A.sira.size():
		var x: Array = A.sira[i]; var kk: Array = A.kademe(x[2].get("puan", 1000)); var s := HBoxContainer.new(); s.add_theme_constant_override("separation", 12); k.add_child(s); var n: Label = M._e(str(i + 1), 17, T.MU, T.Y8); n.custom_minimum_size.x = 30; s.add_child(n)
		var a: Label = M._e(x[1], 17, T.AC if x[0] == A.ben() else T.TX, T.Y7); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; a.clip_text = true; s.add_child(a); s.add_child(M._e(kk[1], 15, Color(kk[2]), T.Y8)); s.add_child(M._e(str(int(x[2].get("puan", 1000))), 18, T.TX, T.Y9)); s.add_child(M._e("%dG %dB %dM" % [int(x[2].get("g", 0)), int(x[2].get("b", 0)), int(x[2].get("m", 0))], 14, T.MU, T.Y5))

static func turnuva_ayikla(t: String) -> String:   # "T-1234" ya da yapıştırılan davet bağlantısı
	var r := RegEx.create_from_string("(?i)\\bT-?(\\d{4})\\b").search(t.uri_decode()); return "T-" + r.get_string(1) if r else t.strip_edges()

static func _turnuva(M, A, ust):
	var rz = M.veri.kayit.get("turnuvaRozet", {}); var n: int = rz.size() if rz is Dictionary else 0; var k: VBoxContainer = M._ayar_kart("Mini turnuva" + (" · %d şampiyonluk" % n if n > 0 else ""), ust)
	k.add_child(_soluk(M, "Arkadaşlarınla 4 ya da 8 kişilik eleme turnuvası. Kazanan rozet alır."))
	if A.trn_id != "": k.add_child(_dug(M, "Turnuvam: %s ›" % A.trn_id, true, func(): turnuva_ac(M, A)))
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); k.add_child(h)
	for b in [4, 8]: var d := _dug(M, "%d kişilik kur" % b, false, func(): await A.trn_kur(b); if A.trn_id != "": turnuva_ac(M, A)); d.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(d)
	var h2 := HBoxContainer.new(); h2.add_theme_constant_override("separation", 10); k.add_child(h2); var le := _girdi("T-1234", 200); le.text = kod_metin; le.text_changed.connect(func(t): kod_metin = t); h2.add_child(le)
	h2.add_child(_dug(M, "Katıl", false, func(): var once: String = A.trn_id; await A.trn_katil(turnuva_ayikla(le.text)); if A.trn_id != "" and A.trn_id != once: kod_metin = ""; turnuva_ac(M, A)))

static func _liste(M, A, ust):
	var L: Array = A.arkadaslar(); L.sort_custom(func(a, b): return int(A.cevrimici_mi(a)) > int(A.cevrimici_mi(b)) if A.cevrimici_mi(a) != A.cevrimici_mi(b) else A.adi(a) < A.adi(b))
	var k: VBoxContainer = M._ayar_kart("Arkadaşlarım · %d çevrimiçi" % L.filter(A.cevrimici_mi).size(), ust)
	for u in A.gelen: k.add_child(_satir(M, A, u, "seni arkadaş olarak eklemek istiyor", [["Kabul et", true, func(): A.istek_yanit(u, true)], ["✕", false, func(): A.istek_yanit(u, false)]], Color(T.AC2, 0.16)))
	if L.is_empty(): k.add_child(_soluk(M, "Henüz arkadaşın yok. Aşağıdan ekle."))
	for u in L: var on: bool = A.cevrimici_mi(u); k.add_child(_satir(M, A, u, "Çevrimiçi" if on else "Çevrimdışı", [["Davet et", on, func(): A.davet_et(u), not on], ["✕", false, func(): A.cikar(u)]]))
	k.add_child(_dug(M, "Kapat" if ekle else "+ Arkadaş ekle", false, func(): ekle = not ekle; M._ac("arkadas")))
	if ekle:
		var ad: Array = A.adaylar(); if ad.is_empty(): k.add_child(_soluk(M, "Eklenecek oyuncu yok."))
		for u in ad: k.add_child(_satir(M, A, u, "Çevrimiçi" if A.cevrimici_mi(u) else "Çevrimdışı", [["İstek gönderildi", false, func(): pass, true]] if A.giden(u) else [["+ İstek gönder", true, func(): A.istek_gonder(u)]]))

static func _satir(M, A, u: String, alt_: String, D: Array, zemin := Color(0, 0, 0, 0)) -> Control:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(zemin if zemin.a > 0 else T.S2, 18, T.BR, 16, 8)); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); p.add_child(h)
	var n := Panel.new(); n.custom_minimum_size = Vector2(14, 14); n.size_flags_vertical = Control.SIZE_SHRINK_CENTER; n.add_theme_stylebox_override("panel", T.kutu(Color("#34d27b") if A.cevrimici_mi(u) else Color("#5b6672"), 7, Color(0, 0, 0, 0), 0, 0)); h.add_child(n)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", -3); h.add_child(v); var a: Label = M._e(A.adi(u), 19, T.TX, T.Y8); a.clip_text = true; v.add_child(a); v.add_child(M._e(alt_, 14, T.MU, T.Y5))
	for d in D: h.add_child(_dug(M, d[0], d[1], d[2], 44.0, d.size() > 3 and d[3]))
	return p

# ── turnuva penceresi (#trnIc): canlı yenilenir ──
static func turnuva_ac(M, A):
	var P: Array = M._pencere("Mini turnuva", 860); var ic: VBoxContainer = P[1]; var ciz := func(): if is_instance_valid(ic): _trn_ciz(M, A, ic, P)
	A.degisti.connect(ciz); ic.tree_exited.connect(func(): if A.degisti.is_connected(ciz): A.degisti.disconnect(ciz)); ciz.call()

static func _trn_ciz(M, A, v: VBoxContainer, P: Array):
	for c in v.get_children(): v.remove_child(c); c.queue_free()
	var t = A.trn
	if t == null: v.add_child(_soluk(M, "Yükleniyor…" if A.trn_id != "" else "Turnuva bulunamadı (silinmiş olabilir).", 17)); return
	var by := int(t.get("boyut", 4)); var U: Array = t.oyuncular.keys(); var ben: String = A.ben(); var du := String(t.get("durum", "")); var sahip: bool = String(t.get("sahip", "")) == ben
	var b1: Label = M._e(String(t.get("ad", "Turnuva")), 24, T.TX, T.Y9); b1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(b1); var b2: Label = M._e("Kod %s · %d kişilik · %s" % [A.trn_id, by, {"kayit": "Kayıt açık", "surer": "Sürüyor", "bitti": "Bitti"}.get(du, "")], 16, T.MU, T.Y6); b2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(b2)
	if du == "bitti" and t.get("sampiyon") != null: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(Color("#ecbb52"), 20, Color(0, 0, 0, 0), 16, 12)); var l: Label = M._e("Şampiyon\n" + A.trn_ad(t.sampiyon), 22, Color("#1b1404"), T.Y9); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(l); v.add_child(p)
	if du == "kayit":
		var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); v.add_child(g)
		for i in maxi(by, U.size()): var dolu: bool = i < U.size(); var p := PanelContainer.new(); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.add_theme_stylebox_override("panel", T.kutu(T.S2 if dolu else Color(0, 0, 0, 0), 15, T.BR, 14, 11)); var l: Label = M._e((A.trn_ad(U[i]) + (" · kurucu" if String(U[i]) == String(t.get("sahip", "")) else "")) if dolu else "Boş yer", 17, T.TX if dolu else T.MU, T.Y8 if dolu else T.Y5); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(l); g.add_child(p)
		v.add_child(_dug(M, "Daveti paylaş", false, func(): A.paylas("turnuva", A.trn_id)))
		if sahip: v.add_child(_dug(M, "Kuraları çek" if U.size() >= by else "Oyuncular bekleniyor (%d/%d)" % [U.size(), by], true, func(): A.trn_kura(), 52.0, U.size() < by))
	else:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); v.add_child(h); var TL: Array = A.liste(t.get("tur"))
		for n in TL.size():
			var kol := VBoxContainer.new(); kol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; kol.alignment = BoxContainer.ALIGNMENT_CENTER; kol.add_theme_constant_override("separation", 10); h.add_child(kol); var kl := by >> n; var bl: Label = M._e("Final" if kl <= 2 else ("Yarı final" if kl <= 4 else "Çeyrek final"), 14, T.MU, T.Y9); bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; kol.add_child(bl)
			for m in A.liste(TL[n]):
				if not (m is Dictionary): continue
				var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(T.S2, 14, T.BR, 0, 0)); kol.add_child(p); var pv := VBoxContainer.new(); pv.add_theme_constant_override("separation", 0); p.add_child(pv); var sk := String(m.get("skor", "")).split("-"); var pk := String(m.get("pen", "")).split("-")
				for q in 2:
					var u := String(m.a if q == 0 else m.b); var kz: bool = String(m.get("kazanan", "")) == u; var sp := PanelContainer.new(); sp.add_theme_stylebox_override("panel", T.kutu(Color(T.AC2, 0.24) if kz else Color(0, 0, 0, 0), 14, Color(0, 0, 0, 0), 14, 8)); pv.add_child(sp); var sh := HBoxContainer.new(); sp.add_child(sh)
					var a: Label = M._e(A.trn_ad(u), 17, T.AC if u == ben else T.TX, T.Y8 if kz else T.Y6); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; a.clip_text = true; sh.add_child(a)
					if sk.size() == 2: sh.add_child(M._e(sk[q] + (" (%s)" % pk[q] if pk.size() == 2 else ""), 17, T.TX, T.Y9))
		if du == "surer":
			var r := int(t.get("aktifTur", 0)); var L: Array = A.liste(TL[r]) if r < TL.size() else []; var mi := -1
			for i in L.size(): if L[i] is Dictionary and L[i].get("kazanan") == null and ben in [String(L[i].a), String(L[i].b)]: mi = i
			if mi >= 0:
				var m: Dictionary = L[mi]; var l: Label = M._e("Sıradaki maçın: " + A.trn_ad(m.b if String(m.a) == ben else m.a) + ("\nÖnceki maç berabere bitti, yeniden oynanacak" if m.get("berabere") != null else ""), 18, T.TX, T.Y7); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
				if m.get("oda") == null: v.add_child(_dug(M, "Maç odası kur ve davet et", true, func(): A.trn_oda(r, mi, m); M._pencere_kapat(P), 54.0))
				elif M._main.oda_kod == String(m.oda): v.add_child(_dug(M, "Odaya git (%s)" % m.oda, true, func(): M._pencere_kapat(P); M._ac("arkadas"), 54.0))
				else: v.add_child(_dug(M, "Maça katıl (%s)" % m.oda, true, func(): M._pencere_kapat(P); var hh: String = await M._main.oda_gir(String(m.oda)); if hh != "": M._main._bildir(hh); M._ac("arkadas"), 54.0))
			elif ben in U: var l: Label = M._e("Diğer maçların bitmesi bekleniyor.", 17, T.MU, T.Y6); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l)
	if sahip and du != "surer": v.add_child(_dug(M, "Turnuvayı sil", false, func(): A.trn_sil(); M._pencere_kapat(P)))
	elif du == "kayit" and ben in U: v.add_child(_dug(M, "Turnuvadan ayrıl", false, func(): A.trn_ayril(); M._pencere_kapat(P)))
