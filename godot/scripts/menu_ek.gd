# Menü ekleri (saha.html ile aynı pencereler): hesap hareketleri, yönetici/sezon/karar bildirimleri, durum ve askı şeridi, rakip analizi, açık maçlar,
# sezon ödülleri, oyuncu karşılaştırma, forma numarası, forma seçimi, renk arama, klavye tuşları, kol ayarları, geri bildirim yanıtı
extends RefCounted
const T = preload("res://scripts/tema.gd")
const Nitelik = preload("res://scripts/nitelik.gd")
const KE = preload("res://scripts/kadro_esitle.gd")
const TX := T.TX
const RenkMotoru = preload("res://scripts/renk_motoru.gd")
const SOL := Color(0.886, 0.925, 0.91, 0.7)
var m
var v
func _init(menu): m = menu; v = menu.veri

func bin(n) -> String: return m._binlik(int(round(float(n))))
func yz(t: String, b := 16, r: Color = TX, f: Font = null, sar := false) -> Label:
	var l := T.yazi(t, b, r, f if f else T.Y6); if sar: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
func orta(l: Label) -> Label: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; return l
func gen(c: Control) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return c
func hb(ara := 10) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", ara); return h
func vb(ara := 6) -> VBoxContainer: var h := VBoxContainer.new(); h.add_theme_constant_override("separation", ara); return h
func kutu(ic: Control, z := Color(1, 1, 1, 0.05), k := Color(1, 1, 1, 0.1), yc := 15, x := 14, y := 10) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", T.kutu(z, yc, k, x, y)); p.add_child(ic); return p
const AY := ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
static func tarih(ts, kisa := true) -> String:   # Türkiye saati
	var d := Time.get_datetime_dict_from_unix_time(int(float(ts) / 1000.0) + 10800)
	return ("%02d %s %02d:%02d" % [d.day, AY[d.month - 1], d.hour, d.minute]) if kisa else ("%02d.%02d %02d:%02d" % [d.day, d.month, d.hour, d.minute])
func sozluk(k) -> Dictionary: var x = v.kayit.get(k, {}); return x if x is Dictionary else {}

# ── HESAP HAREKETLERİ (sahaParaHareketleri): SL düğmesine dokununca ──
const TUR := {"lig": "Lig maçı", "arkadas": "Arkadaş maçı", "ai": "Yapay zekâ maçı", "basarim": "Başarım ödülü", "gunluk": "Günlük giriş ödülü", "gorev": "Görev ödülü", "sezon": "Sezon sonu ödülü"}
const SONUC := {"galibiyet": "Galibiyet", "beraberlik": "Beraberlik", "maglubiyet": "Mağlubiyet"}
func hareketler() -> Array:
	var H := []
	for x in sozluk("kazancKayit").values():
		if x is Dictionary and x.get("ts"): H.append({"ts": float(x.ts), "t": float(x.get("tutar", 0)), "ad": TUR.get(String(x.get("tur", "")), String(x.get("tur", "Kazanç"))), "det": SONUC.get(String(x.get("sonuc", "")), String(x.get("sonuc", ""))), "geri": bool(x.get("geriAlindi", false))})
	for x in sozluk("harcamaKayit").values():
		if x is Dictionary and x.get("ts"): var s: bool = x.get("tur") == "satis"; H.append({"ts": float(x.ts), "t": (1.0 if s else -1.0) * float(x.get("tutar", 0)), "ad": "Oyuncu satışı" if s else "Oyuncu alımı", "det": String(x.get("oyuncu", "")), "geri": false})
	for x in sozluk("paraGecmis").values():
		if x is Dictionary and x.get("ts"):
			var f := float(x.get("sonra", 0)) - float(x.get("once", 0)); H.append({"ts": float(x.ts), "t": f, "ad": "Yönetici düzenlemesi", "det": String(x.get("not", "")) + ((" · bakiye %s SL olarak ayarlandı" % bin(x.get("sonra", 0))) if f == 0.0 else ""), "geri": false})
	H.sort_custom(func(a, b): return a.ts > b.ts); return H
func para_ac():
	var P: Array = m._pencere("Hesap hareketleri", 640, "para"); var g: VBoxContainer = P[1]; var H := hareketler(); var ay: float = v.simdi_ms() - 30.0 * 864e5; var gel := 0.0; var gid := 0.0
	for x in H:
		if x.ts < ay or x.geri: continue
		if x.t > 0: gel += x.t
		else: gid -= x.t
	g.add_child(orta(yz("Bakiye", 15, SOL))); g.add_child(orta(yz("%s SL" % bin(v.kayit.get("para", 0)), 34, TX, T.Y9)))
	var h := hb(8); g.add_child(h); var net := gel - gid
	for x in [["Gelir", "+" + bin(gel), Color("#4ade80")], ["Gider", "−" + bin(gid), Color("#f87171")], ["Net", ("+" if net >= 0 else "−") + bin(absf(net)), Color("#4ade80") if net >= 0 else Color("#f87171")]]:
		var k := vb(0); k.add_child(orta(yz(x[0], 14, SOL))); k.add_child(orta(yz(x[1], 20, x[2], T.Y9))); h.add_child(gen(kutu(k)))
	g.add_child(orta(yz("Son 30 gün", 14, Color(TX, 0.6))))
	if H.is_empty(): g.add_child(orta(yz("Henüz işlem yok. Lig, arkadaş ve yapay zekâ maçları, görevler ve oyuncu satışları burada görünür.", 17, SOL, null, true)))
	for x in H.slice(0, 60):
		var s := hb(12); var k := vb(0); s.add_child(gen(k)); k.add_child(yz(x.ad, 17, TX, T.Y8)); k.add_child(yz(((x.det + " · ") if x.det != "" else "") + tarih(x.ts) + (" · yönetici geri aldı" if x.geri else ""), 15, Color("#fbbf24") if x.geri else SOL, T.Y5, true))
		var r := Color("#9aa4b1") if x.geri else (Color("#4ade80") if x.t > 0 else (Color("#f87171") if x.t < 0 else Color("#cbd5e1"))); var t := yz(("+" if x.t > 0 else ("−" if x.t < 0 else "")) + bin(absf(x.t)), 18, r, T.Y9); t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; s.add_child(t)
		if x.geri: t.draw.connect(func(): t.draw_line(Vector2(0, t.size.y * 0.54), Vector2(t.size.x, t.size.y * 0.54), r, 2.0))   # geri alınan tutarın üstü çizili
		g.add_child(kutu(s, Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.08)))

# ── BİLDİRİMLER: yönetici bakiye düzenlemesi, sezon sonu ödülü, şüpheli sonuç kararı (her biri bir kez) ──
var _sup := false
func bildirimler():
	if v.profil == "" or v.kayit.is_empty(): return
	var A = m.ayarlar; var sira := 0
	var an: String = "paraGor_" + v.profil; var son := float(A.al(an, 0)); var L := sozluk("paraGecmis").values().filter(func(x): return x is Dictionary and x.get("ts")); L.sort_custom(func(a, b): return float(a.ts) < float(b.ts))
	if not L.is_empty():
		if son > 0.0:
			for x in L.filter(func(q): return float(q.ts) > son).slice(-3):
				var f := float(x.get("sonra", 0)) - float(x.get("once", 0))
				var t := "Yönetici hesabına +%s SL gönderdi" % bin(f) if f > 0 else ("Yönetici hesabından %s SL düştü" % bin(-f) if f < 0 else "Yönetici bakiyeni %s SL olarak ayarladı" % bin(x.get("sonra", 0)))
				_sonra(0.2, t + " · Bakiye: %s SL" % bin(x.get("sonra", 0)) + ((" · " + String(x.not)) if x.get("not") else "")); sira += 1
		if son != float(L[-1].ts): A.yaz(an, float(L[-1].ts))
	var a2: String = "sezonGor_" + v.profil; var g = A.al(a2, false); var ilk: bool = not (g is Dictionary); g = {} if ilk else g.duplicate(); var deg := ilk
	for lig in sozluk("sezonOdul"):
		var x = sozluk("sezonOdul")[lig]; if not (x is Dictionary) or g.has(lig): continue
		g[lig] = 1; deg = true
		if ilk and v.simdi_ms() - float(x.get("ts", 0)) > 864e5: continue
		_sonra(1.5, "Sezon sonu ödülü · %s · +%s SL" % [String(x.get("lig", "")), bin(x.get("tutar", 0))]); sira += 1
	if deg: A.yaz(a2, g)
	_karar()
func _sonra(sn: float, t: String): m.get_tree().create_timer(sn).timeout.connect(func(): if is_instance_valid(m): m._bildir(t))
func _karar():
	if _sup or (m._main and m._main.oyun_acik): return
	var an: String = "supheliGor_" + v.profil; var g: Dictionary = m.ayarlar.al(an, {}); var K := sozluk("supheliKarar"); var L := K.keys().filter(func(id): return K[id] is Dictionary and K[id].get("ts") and float(g.get(id, 0)) != float(K[id].ts))
	if L.is_empty(): return
	L.sort_custom(func(a, b): return float(K[a].ts) < float(K[b].ts)); var id: String = L[0]; var x: Dictionary = K[id]; _sup = true
	var P: Array = m._pencere(String(x.get("baslik", "Yönetici kararı")), 560, "terazi"); P[1].add_child(yz(String(x.get("metin", "")), 18, TX, T.Y5, true))
	if float(x.get("tutar", 0)) > 0: P[1].add_child(yz("−%s SL" % bin(x.tutar), 20, Color("#ff8a80"), T.Y9))
	P[1].add_child(m._dug("Tamam", P[2]))
	P[0].tree_exited.connect(func(): _sup = false; if is_instance_valid(m) and m.is_inside_tree(): g = g.duplicate(); g[id] = float(x.ts); m.ayarlar.yaz(an, g); _karar.call_deferred())

# ── DURUM ŞERİDİ (shellDurumCiz) + ASKI (askiSeritKontrol) ──
func durum_metni() -> String:
	if v.durum == "ornek" or OS.get_cmdline_user_args().has("--ornek"): return ""
	if v.durum == "cevrimdisi" and v.hata_tur == "kimlik": return "Bağlantı kimliği alınamadı - Firebase konsolunda Anonim giriş kapalı olabilir. Mağaza ve kadro yüklenemez."
	if v.hata_tur == "okuma": return "Veri okunamıyor. Kurallarda oyuncuHavuzu ve kullanicilar dalları tanımlı mı?"
	if v.durum == "cevrimdisi" and v.hata_tur.begins_with("giris:"): return "Giriş hatası: " + v.hata_tur.substr(6)
	if v.durum == "cevrimdisi": return "Bağlantı kurulamadı - lig, transfer ve kayıt çalışmaz."
	if v.durum == "baglaniyor": return "Bağlanılıyor…"
	if v.kayit.is_empty() and not v.kayit_yuklendi: return "Hesap bilgisi okunuyor…"
	if String(v.kayit.get("takimId", "")) == "": return "Henüz bir takımın yok. Lig sekmesinden takımını seç."
	match String(v.kayit.get("durum", "")):
		"": return "Takım kaydın tamamlanıyor…"
		"onayli": return ""
		"reddedildi": return "Bu takım için başka bir kullanıcının başvurusu onaylandı. Takımını değiştirmek için yöneticiyle iletişime geç."
	return "Hesabın yönetici onayı bekliyor. Onaylanınca maçların Lig sekmesinde görünür."
var _bekle := 0
func serit(k: VBoxContainer):
	for c in k.get_children(): c.queue_free()
	var a: Dictionary = v.askida()
	if not a.is_empty():
		var h := vb(0); h.add_child(yz("Hesabın SAHA'da askıya alındı · " + ((tarih(a.bitis, false) + "'e kadar") if float(a.get("bitis", 0)) > 0 else "süresiz") + ((" · " + String(a.not)) if a.get("not") else ""), 17, Color.WHITE, T.Y8, true)); h.add_child(yz("Maç ve transfer kapalı; antrenman açık.", 15, Color(1, 1, 1, 0.8)))
		k.add_child(kutu(h, Color(0.6, 0.13, 0.11, 0.92), Color(1, 0.5, 0.45, 0.4), 0, 24, 9))
	var t := durum_metni(); if t == "": _bekle = 0; return
	var s := hb(12); s.add_child(gen(yz(t, 16, Color("#f5d58a"), T.Y6, true)))
	if t.ends_with("…") or v.durum == "cevrimdisi":
		if _bekle == 0: _bekle = Time.get_ticks_msec()
		if Time.get_ticks_msec() - _bekle > 10000 or v.durum == "cevrimdisi":
			var b := Button.new(); b.text = "Tekrar dene"; T.dugme_zemin(b, T.kutu(Color(1, 1, 1, 0.1), 14, Color(1, 1, 1, 0.25), 16, 7), TX, 15); b.pressed.connect(func(): _bekle = 0; b.disabled = true; b.text = "Deneniyor…"; await v.baslat(); await v.kayit_oku(); if is_instance_valid(m): m.tazele()); s.add_child(b)
		else: m.get_tree().create_timer(10.5).timeout.connect(func(): if is_instance_valid(k) and is_instance_valid(m): serit(k))
	k.add_child(kutu(s, Color(0.96, 0.76, 0.28, 0.1), Color(0.96, 0.76, 0.28, 0.25), 0, 24, 8))

# ── RAKİBİ İNCELE (rakipAnalizAc) ──
func _oy(x: Dictionary) -> Dictionary:
	var id := String(x.get("havuzId", "")); var o = v.havuz.get(id) if id != "" else null
	if not (o is Dictionary):
		for k in v.havuz: if v.havuz[k] is Dictionary and v.tr_kucuk(String(v.havuz[k].get("ad", ""))) == v.tr_kucuk(String(x.get("name", ""))): o = v.havuz[k]; break
	var mv := String(x.get("yerKod", "")); if mv == "": mv = String(x.get("position", "")); if mv == "" and o is Dictionary: mv = String(o.get("mevki", ""))
	return {"ad": String(x.get("name", "")), "mevki": kod(mv), "o": o if o is Dictionary else null, "guc": int(round(float(o.get("guc", 0)))) if o is Dictionary else -1, "st": String(x.get("status", ""))}
static func kod(t: String) -> String:
	var o := ""
	for c in t: if not c.is_valid_int(): o += c
	return {"GK": "KL", "CB": "STP", "RB": "SĞB", "LB": "SLB", "CM": "OOS", "RM": "SĞK", "LM": "SLK", "ST": "SF", "RW": "SĞA", "LW": "SLA"}.get(o, o)
func analiz(mac_id: String):
	var mc: Dictionary = v.fikstur.get(mac_id, {}); var ben := String(v.kayit.get("takimId", "")); var rid := String(mc.get("awayId") if String(mc.get("homeId", "")) == ben else mc.get("homeId", "")); var t = v.ham_takimlar.get(rid, {}); if not (t is Dictionary): t = {}
	var kd = t.get("squad", {}); if not (kd is Dictionary): kd = {}
	var al := func(k): return v._dizi(kd.get(k, [])).filter(func(x): return x is Dictionary and String(x.get("name", "")) != "").map(_oy)
	var ilk: Array = al.call("starting"); var yed: Array = al.call("bench"); var G := ilk.filter(func(x): return x.guc >= 0); var top_ := 0; for x in G: top_ += x.guc
	var dz := String(t.get("formation", "")); var P: Array = m._pencere(String(t.get("name", "Rakip")), 1120); var g: VBoxContainer = P[1]
	var bl := hb(12); g.add_child(bl); bl.add_child(m._logo(rid, 40)); bl.add_child(yz(dz + ((" · ilk 11 güç ort. %d" % int(round(float(top_) / G.size()))) if G.size() > 0 else ""), 16, SOL)); bl.get_child(1).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var L: Array = v.fikstur.values().filter(func(x): return x is Dictionary and x.get("played", false) and (String(x.get("homeId", "")) == rid or String(x.get("awayId", "")) == rid)); L.sort_custom(func(a, b): return float(a.get("week", 0)) > float(b.get("week", 0)))
	var ag := 0; var yg := 0; for x in L: var ev: bool = String(x.homeId) == rid; ag += int(x.get("homeGoals" if ev else "awayGoals", 0)); yg += int(x.get("awayGoals" if ev else "homeGoals", 0))
	var eks := (ilk + yed).filter(func(x): return x.st in ["suspended", "injured", "cards"])
	var h := hb(20); g.add_child(h)
	if ilk.is_empty(): h.add_child(gen(yz("Kadro bilgisi yok.", 17, SOL)))
	else: h.add_child(_saha(ilk, dz))
	var s := vb(8); h.add_child(gen(s)); var ih := hb(8); s.add_child(ih); var n := float(maxi(L.size(), 1))
	for x in [[str(L.size()), "Maç"], ["%.1f" % (ag / n) if L.size() > 0 else "—", "Attığı / maç"], ["%.1f" % (yg / n) if L.size() > 0 else "—", "Yediği / maç"], [str(eks.size()), "Eksik"]]: var k := vb(0); k.add_child(orta(yz(x[0], 21, TX, T.Y9))); k.add_child(orta(yz(x[1], 13, SOL))); ih.add_child(gen(kutu(k, T.S2, T.BR, 14, 6, 8)))
	s.add_child(yz("Son maçları", 16, SOL, T.Y8))
	if L.is_empty(): s.add_child(yz("Henüz maç oynamadı.", 16, SOL))
	else:
		var sh := hb(7); s.add_child(sh)
		for x in L.slice(0, 5):
			var ev: bool = String(x.homeId) == rid; var a := int(x.get("homeGoals" if ev else "awayGoals", 0)); var b := int(x.get("awayGoals" if ev else "homeGoals", 0)); var r := "G" if a > b else ("M" if a < b else "B"); var kv := vb(0)
			kv.add_child(orta(yz("%s  %d-%d" % [r, a, b], 17, Color.WHITE, T.Y9))); kv.add_child(orta(yz(v.takim_adi(String(x.awayId if ev else x.homeId)).left(3).to_upper(), 12, Color(1, 1, 1, 0.75)))); sh.add_child(kutu(kv, {"G": Color("#2fae7a"), "B": Color("#75818c"), "M": Color("#c9352b")}[r], Color(0, 0, 0, 0), 11, 10, 5))
	var yl := G.duplicate(); yl.sort_custom(func(a, b): return a.guc > b.guc)
	for blok in [["En güçlü oyuncuları", yl.slice(0, 3)], ["Cezalı / sakat", eks], ["Yedekler", yed]]:
		if blok[1].is_empty(): continue
		s.add_child(yz(blok[0], 16, SOL, T.Y8))
		for x in blok[1]:
			var r2 := hb(11); if x.o: r2.add_child(m._avatar(x.o, 36))
			var kk := int(v.guncel_kond(x.o)) if x.o else 100; var q := vb(0); r2.add_child(gen(q)); q.add_child(yz(x.ad, 16, TX, T.Y8)); q.add_child(yz((x.mevki if x.mevki != "" else "—") + (" · kondisyon %d" % kk if kk < 95 else "") + ({"injured": " · sakat", "cards": " · kart cezalı", "suspended": " · cezalı"}.get(x.st, "")), 14, Color("#f5a3a0") if x.st in ["injured", "cards", "suspended"] else SOL))
			r2.add_child(yz(str(x.guc) if x.guc >= 0 else "—", 19, T.AC, T.Y9)); s.add_child(kutu(r2, T.S2, T.BR, 13, 12, 6))

class Saha extends Control:   # rakibin dizilişi: çim, çizgiler, oyuncu kartları
	var L := []; var foto := {}
	func _init(): custom_minimum_size = Vector2(440, 380)
	func _draw():
		var s := size; draw_style_box(T.kutu(Color("#1f6b35"), 20, Color(1, 1, 1, 0.25), 0, 0), Rect2(Vector2.ZERO, s))
		for i in 4: draw_rect(Rect2(6, s.y * (0.125 + 0.25 * i), s.x - 12, s.y * 0.125), Color(1, 1, 1, 0.035))
		var c := Color(1, 1, 1, 0.32); draw_line(Vector2(6, s.y / 2), Vector2(s.x - 6, s.y / 2), c, 2); draw_arc(s / 2, 52, 0, TAU, 48, c, 2, true); draw_circle(s / 2, 4, c)
		for y in [0.0, 1.0]: draw_rect(Rect2(s.x * 0.24, (s.y - 74) * y, s.x * 0.52, 74), c, false, 2)
		if L.is_empty(): return
		var P := L.map(func(x): return Vector2(x[0] * s.x, x[1] * s.y)); var KB := Vector2(74, 62)
		for a in P.size(): P[a] = P[a].clamp(KB / 2 + Vector2(2, 2), s - KB / 2 - Vector2(2, 2))   # kart sahanın dışına taşmaz
		for tur in 40:   # değen kartlar ayrılır (saha.html kdYerlesimDuzelt)
			var var_mi := false
			for a in P.size(): for b in range(a + 1, P.size()):
				var d: Vector2 = P[b] - P[a]; var ox := KB.x + 3 - absf(d.x); var oy := KB.y + 3 - absf(d.y)
				if ox <= 0.01 or oy <= 0.01: continue
				var_mi = true; var k := Vector2((signf(d.x) if d.x != 0.0 else 1.0) * ox / 2.0, 0) if ox < oy else Vector2(0, (signf(d.y) if d.y != 0.0 else 1.0) * oy / 2.0)
				P[a] = (P[a] - k).clamp(KB / 2 + Vector2(2, 2), s - KB / 2 - Vector2(2, 2)); P[b] = (P[b] + k).clamp(KB / 2 + Vector2(2, 2), s - KB / 2 - Vector2(2, 2))
			if not var_mi: break
		for i in L.size():
			var x: Array = L[i]; var r := Rect2(P[i] - KB / 2, KB); draw_style_box(T.kutu(Color("#101a17", 0.94), 11, x[4], 0, 0), r)
			draw_string(T.Y8, r.position + Vector2(6, 16), x[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, x[4]); draw_string(T.Y9, r.position + Vector2(0, 17), x[3], HORIZONTAL_ALIGNMENT_RIGHT, 69, 14, Color.WHITE)
			var m := r.position + Vector2(37, 31); draw_circle(m, 12, Color("#16201d"), true, -1, true)
			if foto.get(i) != null: T.Avatar.foto_daire(self, m, 11, foto[i])
			else: draw_string(T.Y9, m + Vector2(-14, 4), x[7], HORIZONTAL_ALIGNMENT_CENTER, 28, 12, Color.WHITE)
			draw_arc(m, 12, 0, TAU, 30, x[4], 2, true)
			var af := 13
			while af > 8 and T.Y7.get_string_size(x[5], HORIZONTAL_ALIGNMENT_LEFT, -1, af).x > 68: af -= 1
			draw_string(T.Y7, r.position + Vector2(3, 56), x[5], HORIZONTAL_ALIGNMENT_CENTER, 68, af, Color.WHITE)
			if x[6] != null: draw_circle(r.position + Vector2(70, 4), 7, x[6], true, -1, true)
	func foto_al(hizmet, i: int, u: String):
		var t: Texture2D = await hizmet.gorsel_al(u)
		if t != null and is_inside_tree(): foto[i] = t; queue_redraw()
func _saha(ilk: Array, dz: String) -> Control:
	var S := Saha.new(); var Y: Array = m._main.dizilis_yerleri(dz) if m._main else []; var KR: Array = KE.SAHA_SLOT[dz] if KE.SAHA_SLOT.has(dz) else KE.SAHA_SLOT["4-4-2"]
	var kalan := ilk.duplicate(); var yer := []; yer.resize(11)
	for tur in 3:
		for i in 11:
			if yer[i] != null: continue
			for j in kalan.size():
				var k := kod(KR[i]); var x: Dictionary = kalan[j]
				if tur == 2 or (tur == 0 and x.mevki == k) or (tur == 1 and x.mevki != "" and KE.mevki_grup(x.mevki) == KE.mevki_grup(k)): yer[i] = x; kalan.remove_at(j); break
	for i in 11:
		var p: Vector3 = Y[i][2]; var x = yer[i]; var k: String = (x.mevki if x and x.mevki != "" else kod(KR[i])); var ps: PackedStringArray = String(x.ad).split(" ", false) if x else PackedStringArray()
		S.L.append([clampf(0.5 + p.z / 34.0 * 0.5, 0.1, 0.9), 0.93 if i == 0 else clampf(0.80 - (p.x + 38.0) / 38.0 * 0.68, 0.08, 0.82), k, str(x.guc) if x and x.guc >= 0 else "–", T.GRUP[KE.mevki_grup(k)], ps[-1] if ps.size() > 0 else "–", (Color("#f0a13a") if x.st == "injured" else (Color("#f0c14b") if x.st == "cards" else Color("#e5534b"))) if x != null and x.st in ["suspended", "cards", "injured"] else null, T.buyuk((ps[-1] if ps.size() > 0 else "?").left(1))])
		if x != null and x.o is Dictionary and x.o.get("foto") and m._main: S.foto_al.bind(m._main.hizmet, i, String(x.o.foto)).call_deferred()
	return S

# ── Lig sayfası ekleri: açık maçlar, sezon ödülleri, alt bilgi satırı, son karşılaşma ──
func acik_maclar(k: VBoxContainer):
	var ids: Array = v.fikstur.keys().filter(func(id): var x = v.fikstur[id]; return x is Dictionary and not x.get("played", false) and x.get("sahaOnayli", false) and not v.takim_sahipleri.has(String(x.get("homeId", ""))) and not v.takim_sahipleri.has(String(x.get("awayId", ""))))
	if ids.is_empty(): return
	ids.sort_custom(func(a, b): return float(v.fikstur[a].get("week", 0)) < float(v.fikstur[b].get("week", 0)))
	var c: VBoxContainer = m._ayar_kart("Açık maçlar", k); c.add_child(yz("Yöneticinin canlıya aldığı, takımları sahipsiz maçlar. İki gerçek kullanıcı oynar: ilk giren ev sahibini, ikinci giren deplasmanı yönetir.", 15, SOL, T.Y5, true))
	for id in ids:
		var x: Dictionary = v.fikstur[id]; var bas: bool = x.get("isLive", false) and x.get("sahaOynayan") and String(x.sahaOynayan) != v.profil and v.simdi_ms() - maxf(float(x.get("sahaCanliTs", 0)), float(x.get("ballTs", 0))) < 60000.0
		var h := hb(12); var s := vb(0); h.add_child(gen(s)); s.add_child(yz(v.takim_adi(String(x.homeId)) + " - " + v.takim_adi(String(x.awayId)), 17, TX, T.Y8)); s.add_child(yz(((("%d. Hafta" % int(x.week)) if x.get("week") else "") + ((" · " + String(x.date)) if x.get("date") else "")), 14, SOL))
		if bas: h.add_child(yz("Oynanıyor", 15, Color("#ff8a80"), T.Y8))
		else:
			var b: Button = m._dug("Maça gir" if x.get("isLive", false) else "Oyna", func(): m._lig_mesaj = await m._main.lig_lobi_gir(id); m._ac("lig")); h.add_child(b)
		c.add_child(kutu(h, T.S2, T.BR, 16, 16, 9))
func lig_satiri(k: VBoxContainer):
	var o: int = v.fikstur.values().filter(func(x): return x is Dictionary and x.get("sahaOnayli", false)).size()
	k.add_child(orta(yz("Lig: %s · %d maç · %d onaylı%s" % [v.lig_adi if v.lig_adi != "" else (v.lig_id if v.lig_id != "" else "—"), v.fikstur.size(), o, "\nFikstür boş görünüyor - yönetici SAHA tarafında mı çalışıyor?" if v.fikstur.is_empty() else ""], 14, Color(TX, 0.45))))
var _lig_adlari := {}
var _lig_ad_okundu := false
func _lig_adlari_yukle():   # sahaVeri/leaguesMeta: biten sezonların adları
	_lig_ad_okundu = true; var M = await v._oku("sahaVeri/leaguesMeta"); if not (M is Dictionary): return
	for i in M: if M[i] is Dictionary and (M[i].get("name") or M[i].get("seasonName")): _lig_adlari[i] = String(M[i].get("name") if M[i].get("name") else M[i].seasonName); _lig_adlari[v._temiz_anahtar(i)] = _lig_adlari[i]
	if is_instance_valid(m) and m.sekme == "lig": m._ac("lig")
func takim_guc(tid: String) -> int:   # _tkGuc: ilk 11 güç ortalaması; -1 bilinmiyor
	var L := []
	if String(v.kayit.get("takimId", "")) == tid and v.kendi_kadro_var():
		for id in v.kadro_ham().ilk11: if id != "" and v.havuz.get(id) is Dictionary: L.append(int(v.havuz[id].get("guc", 0)) + Nitelik.gelisim_bonus(v.havuz[id], v.gelisim_ayar))
	else:
		var t = v.ham_takimlar.get(tid, {}); var kd = t.get("squad", {}) if t is Dictionary else {}
		for x in v._dizi(kd.get("starting", []) if kd is Dictionary else []): if x is Dictionary and String(x.get("name", "")) != "": var o := _oy(x); if o.guc >= 0: L.append(o.guc)
	return int(round(L.reduce(func(a, b): return a + b, 0.0) / L.size())) if L.size() > 0 else -1
static func ond(x) -> String: var f := float(x) if x != null else 0.0; return str(int(f)) if f == floorf(f) else ("%.2f" % f).rstrip("0")
func sezon_odulleri(k: VBoxContainer):
	if not _lig_ad_okundu: _lig_adlari_yukle()
	var G := sozluk("sezonOdul"); var L := G.keys().filter(func(x): return G[x] is Dictionary); if L.is_empty(): return
	L.sort_custom(func(a, b): return float(G[a].get("ts", 0)) > float(G[b].get("ts", 0))); k.add_child(yz("Sezon ödüllerim", 17, Color(TX, 0.75), T.Y8))
	for id in L:
		var x: Dictionary = G[id]; var ad := String(x.get("lig", "")); var kl: bool = ad == "" or ad == id or (ad.length() >= 8 and not ad.contains(" ") and RegEx.create_from_string("\\d").search(ad) != null)
		if kl: ad = v.lig_adi if (v.lig_id in [id, ad] and v.lig_adi != "") else String(_lig_adlari.get(id, _lig_adlari.get(ad, "Sezon")))
		var h := hb(12); var s := vb(0); h.add_child(gen(s)); s.add_child(yz(ad, 18, TX, T.Y8)); s.add_child(yz(" · ".join(v._dizi(x.get("kalem", [])).map(func(y): return String(y.get("ad", "")) if y is Dictionary else "")), 15, SOL, T.Y5, true)); h.add_child(yz("+" + bin(x.get("tutar", 0)), 20, T.PARA, T.Y9)); k.add_child(kutu(h, T.S2, T.BR, 18, 18, 11))
func son_karsilasma(a: String, b: String) -> String:
	var L: Array = v.fikstur.values().filter(func(x): return x is Dictionary and x.get("played", false) and ((String(x.homeId) == a and String(x.awayId) == b) or (String(x.homeId) == b and String(x.awayId) == a))); if L.is_empty(): return ""
	L.sort_custom(func(p, q): return float(p.get("week", 0)) > float(q.get("week", 0))); var x: Dictionary = L[0]
	return " · Son karşılaşma: %s %d-%d %s" % [_kod(String(x.homeId)), int(x.get("homeGoals", 0)), int(x.get("awayGoals", 0)), _kod(String(x.awayId))]
func _kod(tid: String) -> String: return m._main._kisa(v.takim_adi(tid)) if m._main else v.takim_adi(tid).left(3).to_upper()

# ── TRANSFER: karşılaştırma ve diğer teklifler ──
func karsilastir(id: String):
	var H: Dictionary = v.havuz; var o: Dictionary = H[id]; var gr: int = KE.mevki_grup(o.get("mevki", "")); var B := H.keys().filter(func(k): return H[k] is Dictionary and String(H[k].get("sahip", "")) == v.profil and KE.mevki_grup(H[k].get("mevki", "")) == gr); B.sort_custom(func(a, b): return float(H[a].get("guc", 0)) > float(H[b].get("guc", 0)))
	var b = H[B[0]] if not B.is_empty() else null; var P: Array = m._pencere("Karşılaştır", 620, "terazi"); var g: VBoxContainer = P[1]; var h := hb(12); g.add_child(h)
	for x in [[o, "Satışta"], [b, "Kadrondaki en iyi " + ["kaleci", "defans", "orta saha", "forvet"][gr]]]:
		var k := vb(3); h.add_child(gen(k))
		if x[0] == null: k.alignment = BoxContainer.ALIGNMENT_CENTER; k.add_child(orta(yz("Kadronda bu hatta oyuncu yok", 16, SOL, null, true))); continue
		k.add_child(m._avatar(x[0], 78)); k.add_child(orta(yz(String(x[0].get("ad", "")), 19, TX, T.Y9))); k.add_child(orta(yz(x[1], 14, SOL)))
	var ort := func(x): return ("%.1f" % (float(x.get("puanToplam", 0)) / float(x.macSayisi))) if float(x.get("macSayisi", 0)) > 0 else ""
	for s in [["Güç", str(int(o.get("guc", 0))), str(int(b.get("guc", 0))) if b else ""], ["Mevki", kod(String(o.get("mevki", ""))), kod(String(b.get("mevki", ""))) if b else ""], ["Maç", str(int(o.get("macSayisi", 0))), str(int(b.get("macSayisi", 0))) if b else ""], ["Ort. puan", ort.call(o), ort.call(b) if b else ""], ["Değer (SL)", str(int(o.get("fiyat", 0))), str(v.satis_degeri(b)) if b else ""]]:
		var r := hb(8); var iyi: int = 0 if not (s[1].is_valid_float() and s[2].is_valid_float()) else signi(int((float(s[1]) - float(s[2])) * 100))
		for q in [[s[1], iyi > 0], [s[0], null], [s[2], iyi < 0]]: r.add_child(gen(orta(yz(q[0] if q[0] != "" else "—", 18 if q[1] != null else 15, (T.AC if q[1] else TX) if q[1] != null else SOL, T.Y9 if q[1] != null else T.Y6))))
		g.add_child(kutu(r, Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.07), 12, 12, 7))
	if b: var f := int(o.get("guc", 0)) - int(b.get("guc", 0)); g.add_child(orta(yz("Kadronu güçlendirir: +%d güç" % f if f > 0 else ("Aynı güçte" if f == 0 else "Kadrondaki oyuncudan %d güç zayıf" % -f), 16, T.AC if f > 0 else SOL)))
	g.add_child(m._dug("Kapat", P[2], true))
func teklifciler(o: Dictionary) -> Array:
	var a: Dictionary = o.get("artirma", {}); var en := {}; var G = a.get("gecmis", {}); var L: Array = (G.values() if G is Dictionary else []) + ([a.teklif] if a.get("teklif") is Dictionary else [])
	for t in L:
		if t is Dictionary and t.get("u") and (not en.has(t.u) or float(t.get("tutar", 0)) >= float(en[t.u].get("tutar", 0))): en[t.u] = t
	var o2 := en.values(); o2.sort_custom(func(x, y): return float(x.get("tutar", 0)) > float(y.get("tutar", 0)) if x.get("tutar") != y.get("tutar") else float(x.get("ts", 0)) < float(y.get("ts", 0))); return o2
func diger_teklif(o: Dictionary) -> String:
	var L := teklifciler(o); if L.size() < 2: return ""
	return "\nDiğer teklifler: " + " · ".join(L.slice(1, 4).map(func(x): return "%s %d" % [String(x.get("ad", "Takım")).left(16), int(x.get("tutar", 0))])) + (" …" if L.size() > 4 else "")
func teklif_listesi(g: VBoxContainer, o: Dictionary):
	var L := teklifciler(o); if L.is_empty(): g.add_child(orta(yz("Henüz teklif yok", 16, SOL))); return
	var sen := func(x): return "  (sen)" if String(x.get("u", "")) == v.profil else ""
	var k := vb(0); k.add_child(yz("EN YÜKSEK TEKLİF", 14, Color("#f2c230"), T.Y9)); var h := hb(8); k.add_child(h); h.add_child(gen(yz(String(L[0].get("ad", "Takım")) + sen.call(L[0]), 19, TX, T.Y8))); h.add_child(yz("%s SL" % bin(L[0].get("tutar", 0)), 21, Color("#f2c230"), T.Y9)); g.add_child(kutu(k, Color(0.95, 0.76, 0.19, 0.14), Color(0.95, 0.76, 0.19, 0.5), 17, 16, 11))
	if L.size() > 1: g.add_child(yz("TEKLİF VEREN DİĞER TAKIMLAR · %d" % (L.size() - 1), 14, Color(TX, 0.6), T.Y9))
	for i in range(1, mini(L.size(), 20)): var r := hb(10); r.add_child(yz(str(i + 1), 16, SOL, T.Y9)); r.add_child(gen(yz(String(L[i].get("ad", "Takım")) + sen.call(L[i]), 17, TX, T.Y7))); r.add_child(yz("%s SL" % bin(L[i].get("tutar", 0)), 17, TX, T.Y8)); g.add_child(kutu(r, Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.08), 13, 13, 7))
	if L.size() > 20: g.add_child(orta(yz("+%d takım daha" % (L.size() - 20), 14, SOL)))

# ── FORMA NUMARASI (formaNoAta) ──
func no_satiri(id: String) -> Control:
	var o: Dictionary = v.havuz[id]; var e := LineEdit.new(); e.placeholder_text = "no"; e.max_length = 2; e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER; e.custom_minimum_size = Vector2(78, 50); e.alignment = HORIZONTAL_ALIGNMENT_CENTER; e.add_theme_font_size_override("font_size", 21); var n := gecerli_no(o); e.text = str(n) if n > 0 else ""
	for d in ["normal", "focus"]: e.add_theme_stylebox_override(d, T.kutu(T.S3, 14, T.AC if d == "focus" else T.BR, 8, 4))
	var h := hb(10); h.add_child(gen(yz("Forma numarası", 17, TX, T.Y7))); h.add_child(yz("#", 21, SOL, T.Y9)); h.add_child(e)
	var bitti := [false]; var yap := func(_t = ""): if not bitti[0] and e.text.strip_edges() != (str(gecerli_no(o)) if gecerli_no(o) > 0 else ""): bitti[0] = true; await no_ata(id, e.text.strip_edges()); bitti[0] = false; if is_instance_valid(e): var k := gecerli_no(v.havuz[id]); e.text = str(k) if k > 0 else ""
	e.text_submitted.connect(yap); e.focus_exited.connect(yap); return h
func gecerli_no(o: Dictionary) -> int:
	var f = o.get("formaNo"); return int(f.get("n", 0)) if f is Dictionary and String(f.get("u", "")) == v.profil else 0
func no_ata(id: String, t: String):
	var o: Dictionary = v.havuz[id]; var n := int(t) if t.is_valid_int() else 0
	if t != "" and (n < 1 or n > 99): m._bildir("Forma numarası 1-99 arası olmalı"); return
	if n > 0:
		for k in v.havuz: var x = v.havuz[k]; if k != id and x is Dictionary and String(x.get("sahip", "")) == v.profil and gecerli_no(x) == n: m._bildir("#%d numarası %s oyuncusunda" % [n, x.get("ad", "")]); return
	var d = {"n": n, "u": v.profil} if n > 0 else null
	if not await v._yaz("oyuncuHavuzu/%s/formaNo" % id, d, HTTPClient.METHOD_PUT if d != null else HTTPClient.METHOD_DELETE): m._bildir("Kaydedilemedi: bağlantı ya da izin sorunu"); return
	if d != null: o["formaNo"] = d
	else: o.erase("formaNo")
	m._bildir("%s artık #%d" % [o.get("ad", ""), n] if n > 0 else "Forma numarası otomatiğe döndü"); v.kadro_tabloya_yaz_zamanla(); if m.sekme == "takim": m._ac("takim")

# ── FORMA SEÇİMİ (formaSecAc): yalnızca bu cihazda ──
func forma_sec(mac_id := ""):
	var P: Array = m._pencere("Forma seçimi", 860); var ic := vb(12); P[1].add_child(ic); _forma_ic(ic, mac_id); P[1].add_child(m._dug("Tamam", func(): P[2].call(); if m.sekme == "ayarlar": m._ac("ayarlar")))
func _forma_on(k: Array, b: float) -> Control:
	var h := func(c): return "#" + (c as Color).to_html(false)
	var f = m.FormaCiz.new(); f.f = {"a": h.call(k[0]), "b": h.call(k[1]), "sort": h.call(k[2]), "desen": k[3]}; f.custom_minimum_size = Vector2(b, b * 1.22); return f
func _forma_ic(k: VBoxContainer, mac_id: String):
	for c in k.get_children(): c.queue_free()
	var ben := String(v.kayit.get("takimId", "")); var mc: Dictionary = v.fikstur.get(mac_id, {}); var rid := String(mc.get("awayId", "") if String(mc.get("homeId", "")) == ben else mc.get("homeId", "")); var A = null; var B = null
	for t in v.takimlar:
		if t.id == ben: A = t
		elif t.id == rid: B = t
	if B == null: for t in v.takimlar: if t.id != ben: B = t; break
	if A == null and v.takimlar.size() > 0: A = v.takimlar[0]
	var sec := func(t, k2): return [t.dep, t.get("dep2", Color.BLACK), t.sort_dep, t.get("dep_desen", "duz")] if k2 == "dep" else [t.ic, t.get("ic2", Color.WHITE), t.sort, t.get("ic_desen", "duz")]
	var fb := String(m.ayarlar.al("formaBen", "")); var fr := String(m.ayarlar.al("formaRakip", "")); if A == null or B == null: k.add_child(yz("Takım bilgisi okunamadı.", 16, SOL)); return
	var KA: Array = sec.call(A, fb); var oto := fr if fr != "" else ("dep" if m._main._renk_farki(B.ic, KA[0]) < 0.35 else "ev"); var KB: Array = sec.call(B, oto)
	var ust := hb(24); ust.alignment = BoxContainer.ALIGNMENT_CENTER; k.add_child(ust)
	for x in [[KA, "Sen"], null, [KB, "Rakip"]]:
		if x == null: var vs := yz("vs", 20, SOL, T.Y8); vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER; ust.add_child(vs); continue
		var q := vb(3); q.add_child(_forma_on(x[0], 74.0)); q.add_child(orta(yz(x[1], 16, TX, T.Y8))); ust.add_child(q)
	var iki := hb(18); k.add_child(iki); var eksik := false
	for x in [["formaBen", "Kendi forman", A, fb], ["formaRakip", "Rakip forması", B, fr]]:
		var s := vb(7); iki.add_child(gen(s)); s.add_child(yz(x[1], 16, SOL, T.Y8)); var h := hb(8); s.add_child(h)
		for o in [["", "Otomatik"], ["ev", "İç saha"], ["dep", "Deplasman"]]:
			var b := Button.new(); b.custom_minimum_size = Vector2(118, 104); var on: bool = x[3] == o[0]; T.dugme_zemin(b, T.kutu(Color(T.AC, 0.18) if on else T.S2, 17, T.AC if on else T.BR, 6, 6), TX, 15); var bv := vb(2); bv.alignment = BoxContainer.ALIGNMENT_CENTER; bv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); bv.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(bv)
			if o[0] != "" and not x[2].get("kit_" + o[0], true): b.disabled = true; b.modulate.a = 0.45; eksik = true
			if o[0] == "": bv.add_child(orta(yz("Oto", 22, TX, T.Y9)))
			else: var f: Array = sec.call(x[2], o[0]); var fo = _forma_on(f, 48.0); fo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; fo.mouse_filter = Control.MOUSE_FILTER_IGNORE; bv.add_child(fo)
			bv.add_child(orta(yz(o[1], 14, TX if on else SOL))); b.pressed.connect(func(): m.ayarlar.yaz(x[0], o[0]); _forma_ic(k, mac_id)); h.add_child(gen(b))
	if eksik: k.add_child(yz("Forması tanımlı olmayan takımda yalnızca Otomatik seçilebilir.", 15, SOL, T.Y5, true))
	if m._main._renk_farki(KA[0], KB[0]) < 0.24: k.add_child(yz("İki forma çok benziyor; sahada ayırt etmek zor olabilir.", 16, Color("#f5c26b"), null, true))
	k.add_child(yz("Yalnızca senin ekranında geçerli. İzleyiciler ve Puan Tablosu takımların gerçek formalarını görür.", 15, SOL, T.Y5, true))

# ── RENK ARAMA MOTORU (sahaRenkSec) ──
func renk_ara(baslik: String, mevcut: String, secildi: Callable):
	var R := RenkMotoru; var P: Array = m._pencere("Renk Arama Motoru", 720); var g: VBoxContainer = P[1]; var D := {"kat": "all", "prem": false, "son": mevcut}
	g.add_child(yz(baslik + " · renk adı (\"süt beyazı\", \"petrol yeşili\"), hex ya da rgb yaz, veya hazır tonlara dokun.", 15, SOL, T.Y5, true))
	var e := LineEdit.new(); e.placeholder_text = "bordo, gece mavisi, altın, #7c3aed..."; e.text = mevcut; e.custom_minimum_size = Vector2(0, 54); e.add_theme_font_size_override("font_size", 19)
	for d in ["normal", "focus"]: e.add_theme_stylebox_override(d, T.kutu(T.S2, 15, T.AC if d == "focus" else T.BR, 18, 6))
	g.add_child(e); var kf := HFlowContainer.new(); kf.add_theme_constant_override("h_separation", 7); kf.add_theme_constant_override("v_separation", 7); g.add_child(kf)
	var tf := HFlowContainer.new(); tf.add_theme_constant_override("h_separation", 8); tf.add_theme_constant_override("v_separation", 8); g.add_child(tf)
	var bitir := func(h: String): P[2].call(); secildi.call(h)
	var pr := CheckBox.new(); pr.text = " Premium ton  ·  daha doygun, ışıltılı görünüm"; pr.add_theme_font_size_override("font_size", 16); g.add_child(pr); var sn := vb(8); g.add_child(sn)
	var F := {}
	F["ton"] = func():
		for c in tf.get_children(): c.queue_free()
		var L := []
		for c in R.kategoriler():
			if D.kat == "all": L.append_array((c.get("samples", []) as Array).slice(0, 4))
			elif c.id == D.kat: L = c.get("samples", [])
		for ad in L:
			var h: String = R.ara(ad); if h == "": continue
			if D.prem: h = R.premium(h)
			var b := Button.new(); b.tooltip_text = ad; b.custom_minimum_size = Vector2(50, 46); T.dugme_zemin(b, T.kutu(Color.html(h), 13, Color(1, 1, 1, 0.3), 0, 0), TX, 12); b.pressed.connect(func(): bitir.call(h)); tf.add_child(b)
	F["ara"] = func():
		F.ton.call()
		for c in sn.get_children(): c.queue_free()
		var h: String = R.ara(e.text)
		if h == "": sn.add_child(yz("Renk bulunamadı. Farklı bir ad deneyin, kategori seçin ya da hex girin (#7c3aed).", 16, SOL, null, true)); D.son = ""; return
		if D.prem: h = R.premium(h)
		D.son = h; var c := hb(14); sn.add_child(c); var on := Panel.new(); on.custom_minimum_size = Vector2(130, 60); var oz := T.kutu(Color.html(h), 16, Color(1, 1, 1, 0.3), 0, 0); if D.prem: oz.shadow_color = Color(Color.html(h), 0.6); oz.shadow_size = 14
		on.add_theme_stylebox_override("panel", oz); c.add_child(on); var k := vb(0); k.alignment = BoxContainer.ALIGNMENT_CENTER; c.add_child(gen(k)); var q: Vector3 = R.rgb(h); k.add_child(yz(h.to_upper(), 20, TX, T.Y9)); k.add_child(yz("rgb(%d, %d, %d)" % [q.x, q.y, q.z], 15, SOL)); c.add_child(m._dug("Bu rengi uygula", func(): bitir.call(h)))
	F["kat"] = func():
		for c in kf.get_children(): c.queue_free()
		for c in R.kategoriler(): kf.add_child(m._cip(String(c.label), D.kat == c.id, func(): D.kat = c.id; F.kat.call(); F.ton.call()))
	F.kat.call(); F.ara.call(); e.text_changed.connect(func(_t): F.ara.call()); e.text_submitted.connect(func(_t): if D.son != "": bitir.call(D.son)); pr.toggled.connect(func(x): D.prem = x; F.ara.call())
	var alt := hb(10); g.add_child(alt); alt.add_child(gen(m._dug("Vazgeç", P[2], true))); var cp := ColorPickerButton.new(); cp.text = "Serbest seç"; cp.custom_minimum_size = Vector2(0, 56); cp.edit_alpha = false; cp.color = Color.html(mevcut) if Color.html_is_valid(mevcut) else Color("#d8443a"); cp.color_changed.connect(func(_c): cp.set_meta("degisti", true)); cp.popup_closed.connect(func(): if cp.has_meta("degisti"): bitir.call("#" + cp.color.to_html(false))); alt.add_child(gen(cp))
func galeriden(yan: String):   # görselden baskın üç renk (formaGaleridenRenk)
	DisplayServer.file_dialog_show("Görsel seç", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(["*.png,*.jpg,*.jpeg,*.webp;Görseller;image/png,image/jpeg,image/webp"]), func(ok: bool, L: PackedStringArray, _i): if ok and L.size() > 0: _galeri_oku.call_deferred(yan, L[0]))
func _galeri_oku(yan: String, yol: String):
	var t: Texture2D = v._gorsel_coz(FileAccess.get_file_as_bytes(yol)); if t == null: m._bildir("Görsel okunamadı"); return
	var P: Array = RenkMotoru.gorselden(t.get_image()); if P.is_empty(): m._bildir("Görselden renk çıkarılamadı"); return
	var K: Dictionary = m._forma[yan]; K.a = P[0]; K.b = P[1 % P.size()]; K.sort = P[2 % P.size()]; if K.get("desen", "duz") == "duz" and P.size() > 1: K.desen = "dikey"
	m._ac("takim"); m._bildir("Galeriden %d renk uygulandı" % P.size())

# ── KLAVYE TUŞLARI ──
const TUSLAR := [["yukari", "Yukarı"], ["asagi", "Aşağı"], ["sol", "Sol"], ["sag", "Sağ"], ["kos", "Koş"], ["sut", "Şut (basılı tut)"], ["pas", "Pas"], ["araPas", "Ara pası"], ["uzunPas", "Uzun pas"], ["mudahale", "Top kapma"], ["kay", "Kayarak müdahale"], ["degistir", "Oyuncu değiştir"], ["kamera", "Kamera"], ["beceri", "Çalım hareketi"], ["asirtma", "Aşırtma şut (basılı tut)"], ["plase", "Plase şut (basılı tut)"], ["kaleci", "Kaleciyi öne çıkar"]]
const YASAK := [KEY_P, KEY_ESCAPE, KEY_H, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER]
static func tus_adi(k: int) -> String: return {KEY_SPACE: "Boşluk", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_CAPSLOCK: "Caps"}.get(k, OS.get_keycode_string(k))
func klavye(k: VBoxContainer):
	var c: VBoxContainer = m._ayar_kart("Klavye tuşları", k); c.add_child(yz("Değiştirmek için eyleme dokun, sonra yeni tuşa bas (Esc vazgeçer). Ok tuşları her zaman yön olarak da çalışır.", 15, SOL, T.Y5, true)); var hud = m._main.hud
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 8); c.add_child(g)
	for t in TUSLAR:
		var h := hb(8); h.add_child(gen(yz(t[1], 16, TX, T.Y7, true))); var b := Button.new(); b.custom_minimum_size = Vector2(96, 46); b.text = tus_adi(hud.tus(t[0])); T.dugme_zemin(b, T.kutu(T.S3, 14, T.BR, 12, 6), TX, 16); b.pressed.connect(func(): b.text = "Bir tuşa bas…"; hud.tus_dinle = func(kod: int): _tus_ata(t[0], kod)); h.add_child(b); g.add_child(gen(kutu(h, T.S2, T.BR, 16, 13, 8)))
	c.add_child(m._dug("↺ Varsayılana dön", func(): m.ayarlar.yaz("tuslar", {}); m._ac("ayarlar"); m._bildir("Tuşlar varsayılana döndü"), true))
func _tus_ata(ey: String, kod2: int):
	var hud = m._main.hud
	if kod2 != KEY_ESCAPE:
		if kod2 in YASAK: m._bildir(tus_adi(kod2) + " ayrılmış bir tuş")
		else:
			var T2: Dictionary = hud.TUS_VARSAYILAN.duplicate(); T2.merge(m.ayarlar.al("tuslar", {}), true); var eski: int = T2[ey]
			for x in T2: if x != ey and int(T2[x]) == kod2: T2[x] = eski
			T2[ey] = kod2; m.ayarlar.yaz("tuslar", T2)
	if m.sekme == "ayarlar": m._ac("ayarlar")

# ── GERİ BİLDİRİM YANITI: yönetici yanıtlayınca bir kez haber verilir ──
var _gb_dedi := {}
func gb_yanit(sessiz := false):
	var L: Array = await v.geri_bildirimlerim(); if not is_instance_valid(m): return
	m._gb_liste = L; var g: Dictionary = m.ayarlar.al("gbGor_" + v.profil, {}); var Y := L.filter(func(x): return x.get("adminReply") is Dictionary and x.adminReply.get("ts") and not g.has(_gb_an(x)))
	Y = Y.filter(func(x): return not _gb_dedi.has(_gb_an(x))); if Y.is_empty(): return
	for x in Y: _gb_dedi[_gb_an(x)] = 1
	if sessiz and m.sekme == "geribildirim": m._ac("geribildirim")
	m._bildir("Geri bildirimine yanıt geldi: \"%s\" · Ayarlar > Geri bildirim" % String(Y[0].adminReply.get("text", "")).left(70))
func gb_goruldu():
	if not (m._gb_liste is Array): return
	var g: Dictionary = (m.ayarlar.al("gbGor_" + v.profil, {}) as Dictionary).duplicate(); var n := g.size()
	for x in m._gb_liste: if x.get("adminReply") is Dictionary and x.adminReply.get("ts"): g[_gb_an(x)] = 1
	if g.size() != n: m.ayarlar.yaz("gbGor_" + v.profil, g)
func _gb_an(x: Dictionary) -> String: return "%s_%s" % [str(x.get("ts", 0)), str(x.adminReply.get("ts", 0))]
func gb_yeni() -> int:
	if not (m._gb_liste is Array): return 0
	var g: Dictionary = m.ayarlar.al("gbGor_" + v.profil, {}); return m._gb_liste.filter(func(x): return x.get("adminReply") is Dictionary and x.adminReply.get("ts") and not g.has(_gb_an(x))).size()
# fotoğraf / video ekleme (SahaDestek yukle): fotoğraf 900 piksele küçültülür, video en fazla 50 MB
var gb_ek := {}
var gb_yuk := 0
var gb_on: Texture2D
var gb_boy := 0
func gb_ekler(k: VBoxContainer):
	var h := hb(10); k.add_child(h)
	for x in [["photo", "Fotoğraf ekle", "Fotoğraf eklendi ✕", ["*.png,*.jpg,*.jpeg,*.webp,*.bmp,*.gif,*.heic,*.heif,*.avif;Görseller;image/*"]], ["video", "Video ekle", "Video eklendi ✕", ["*.mp4,*.webm,*.mov,*.3gp;Videolar;video/*"]]]:
		h.add_child(gen(m._dug(x[2] if gb_ek.has(x[0]) else x[1], func():
			if gb_ek.has(x[0]): gb_ek.erase(x[0]); m._ac("geribildirim"); return
			DisplayServer.file_dialog_show(x[1], "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, PackedStringArray(x[3]), func(ok: bool, L: PackedStringArray, _i): if ok and L.size() > 0: _gb_yukle.call_deferred(x[0], L[0])), not gb_ek.has(x[0]))))
	if gb_on != null and (gb_yuk > 0 or gb_ek.has("photo")): var on := TextureRect.new(); on.texture = gb_on; on.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; on.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT; on.custom_minimum_size = Vector2(0, 130); k.add_child(on)   # gönderilecek fotoğrafın önizlemesi
	if gb_yuk > 0: k.add_child(yz("Dosya yükleniyor… (%.1f MB)" % (gb_boy / 1048576.0), 15, Color("#f5c26b")))
func _video_sn(b: PackedByteArray) -> float:   # MP4/MOV/3GP mvhd kutusundan süre; bulunamazsa 0
	var im := PackedByteArray([0x6d, 0x76, 0x68, 0x64]); var i := b.find(0x6d)
	while i >= 0 and i < b.size() - 40:
		if b.slice(i, i + 4) == im:
			var u := func(k: int) -> float: return float((b[k] << 24) | (b[k + 1] << 16) | (b[k + 2] << 8) | b[k + 3])
			var y: bool = b[i + 4] == 1; var ol: float = u.call(i + (24 if y else 16)); var sr: float = u.call(i + 32) if y else u.call(i + 20)
			return sr / ol if ol > 0.0 else 0.0
		i = b.find(0x6d, i + 1)
	return 0.0
func _gb_yukle(tur: String, yol: String):
	var b := FileAccess.get_file_as_bytes(yol); var uz := "jpg"; var mime := "image/jpeg"
	if b.is_empty(): m._bildir("Dosya okunamadı"); return
	if tur == "photo":
		var t: Texture2D = v._gorsel_coz(b); if t == null: t = v._gorsel_coz(preload("res://scripts/paylas.gd").gorsel_cevir(yol))
		if t == null: m._bildir("Fotoğraf açılamadı; JPEG ya da PNG dene"); return
		var im := t.get_image(); if im.is_compressed(): im.decompress()
		var o := minf(1.0, 900.0 / maxf(im.get_width(), im.get_height())); im.resize(int(im.get_width() * o), int(im.get_height() * o), Image.INTERPOLATE_LANCZOS); im.convert(Image.FORMAT_RGB8); b = im.save_jpg_to_buffer(0.78); gb_on = ImageTexture.create_from_image(im)
	else:
		if b.size() > 50 * 1048576: m._bildir("Video en fazla 50 MB olabilir"); return
		if _video_sn(b) > 180.0: m._bildir("Video en fazla 3 dakika olabilir"); return
		uz = yol.get_extension().to_lower() if yol.get_extension().length() in [3, 4] else "mp4"; mime = {"webm": "video/webm", "mov": "video/quicktime", "3gp": "video/3gpp"}.get(uz, "video/mp4")
	gb_yuk += 1; gb_boy = b.size(); if m.sekme == "geribildirim": m._ac("geribildirim")
	var u: String = await v.dosya_yukle(b, "feedback/saha_" + v._temiz_anahtar(v.profil), uz, mime); gb_yuk -= 1
	if u != "": gb_ek[tur] = u
	else: m._bildir(("Fotoğraf" if tur == "photo" else "Video") + " yüklenemedi: " + v.son_yukleme_hata)
	if m.sekme == "geribildirim": m._ac("geribildirim")
