# ARKADAŞ BÖLÜMÜ (saha.html): çevrimiçi durum, arkadaşlık isteği, tek dokunuş davet, rövanş, mini turnuva, dereceli maç.
# Veri yolları eski oyunla aynı: sahaCevrimici, kullanicilar/{uid}/arkadaslar, sahaArkIstek, sahaArkYanit, sahaDavet, sahaTurnuva, .../dereceli.
# Sekme gizliyken (menu.gd GIZLI) hiçbir dinleyici açılmaz.
extends Node
const T := preload("res://scripts/tema.gd")
const KADEME := [[1500, "Elmas", "#67e8f9"], [1300, "Platin", "#a5b4fc"], [1100, "Altın", "#facc15"], [900, "Gümüş", "#cbd5e1"], [-1000000, "Bronz", "#d97706"]]
const AYAR_TRN := "user://turnuva.txt"
const GUN30 := 30.0 * 864e5
signal degisti
var ana
var veri
var cevrimici := {}
var ad_ := {}
var gelen := {}
var davet = null
var oda_ayar := {"hava": "gece", "dereceli": true}
var trn_id := ""
var trn = null
var sira = null            # dereceli sıralama listesi
var _d := []
var _td = null
var _kat: CanvasLayer
var _serit: PanelContainer

func kur(a): ana = a; veri = a.veri; name = "Arkadas"

func acik() -> bool: return ana.menu != null and (not ana.menu.GIZLI.get("arkadas", false) or OS.get_cmdline_user_args().has("--gizli-ac"))
func ben() -> String: return veri.profil
func benim_ad() -> String: return String(veri.kayit.get("ad", "Oyuncu"))

func basla():
	if not _d.is_empty() or not acik() or ben() == "" or veri.durum != "hazir": return
	ana._ag_kur()
	_dinle("sahaCevrimici", func(v): cevrimici = v if v is Dictionary else {}; _yay())
	_dinle("sahaDavet/" + ben(), _davet_al); _dinle("sahaArkIstek/" + ben(), _istek_al); _dinle("sahaArkYanit/" + ben(), _yanit_al)
	if FileAccess.file_exists(AYAR_TRN): trn_ac(FileAccess.get_file_as_string(AYAR_TRN).strip_edges())
	adlari_yukle()

func durdur():
	for x in _d: x.durdur()
	_d = []; if _td: _td.durdur(); _td = null
	cevrimici = {}; gelen = {}; davet = null; trn = null; trn_id = ""; _serit_ciz()

func _dinle(y: String, f: Callable): var d = ana.canli.dinle(y); d.degisti.connect(f); _d.append(d)
var _yay_t := false
func _yay():   # aynı karedeki değişimler tek yenileme
	if _yay_t: return
	_yay_t = true; await get_tree().create_timer(0.15).timeout; _yay_t = false; emit_signal("degisti"); _serit_ciz()

func cevrimici_mi(u: String) -> bool: var c = cevrimici.get(u); return c is Dictionary and veri.simdi_ms() - float(c.get("ts", 0)) < 180000.0
func arkadaslar() -> Array:
	var a = veri.kayit.get("arkadaslar", {}); return a.keys().filter(func(u): return a[u] and u != ben()) if a is Dictionary else []
func adi(u: String) -> String:
	var c = cevrimici.get(u); return String(c.get("ad", ad_.get(u, "Oyuncu"))) if c is Dictionary else String(ad_.get(u, "…"))
func giden(u: String) -> bool:
	var g = veri.kayit.get("arkIstekGiden", {}); return g is Dictionary and g.has(u) and veri.simdi_ms() - float(g[u]) < GUN30
func adaylar() -> Array:
	var b := arkadaslar(); var l := []
	for u in veri.takim_sahipleri.values() + cevrimici.keys(): if u is String and u != "" and u != ben() and not u in l and not u in b: l.append(u)
	l.sort_custom(func(x, y): return int(cevrimici_mi(x)) > int(cevrimici_mi(y))); return l
func adlari_yukle():
	for u in arkadaslar() + veri.takim_sahipleri.values():
		if u is String and u != "" and u != ben() and not ad_.has(u): var a = await veri._oku("kullanicilar/%s/ad" % u); ad_[u] = String(a) if a is String else "Oyuncu"
	_yay()

# ── arkadaşlık isteği ──
func _istek_al(v):
	gelen = {}
	if v is Dictionary:
		for u in v:
			if not (v[u] is Dictionary): continue
			if veri.simdi_ms() - float(v[u].get("ts", 0)) > GUN30 or u in arkadaslar(): ana.canli.sil("sahaArkIstek/%s/%s" % [ben(), u]); continue
			gelen[u] = v[u]; if not ad_.has(u): ad_[u] = String(v[u].get("ad", "Oyuncu"))
			if giden(u): istek_yanit(u, true)   # karşılıklı istek: doğrudan arkadaş
	_yay()
func _yanit_al(v):
	if not (v is Dictionary): return
	for u in v:
		ana.canli.sil("sahaArkYanit/%s/%s" % [ben(), u])
		if v[u] is Dictionary and v[u].get("kabul", false): _ark_yerel(u); ad_[u] = String(v[u].get("ad", ad_.get(u, "Oyuncu"))); _mac_sonra("%s arkadaşlık isteğini kabul etti" % ad_[u])
	_yay()
func _mac_sonra(t: String):   # maçtayken bildirim maçtan sonraya kalır
	while ana.oyun_acik: await get_tree().create_timer(2.0).timeout
	ana._bildir(t)
func _ark_yerel(u: String):
	var a = veri.kayit.get("arkadaslar", {}); a = a if a is Dictionary else {}; a[u] = true; veri.kayit["arkadaslar"] = a
	var g = veri.kayit.get("arkIstekGiden", {}); if g is Dictionary: g.erase(u)
func istek_gonder(u: String):
	if gelen.has(u): istek_yanit(u, true); return
	var s: float = veri.simdi_ms()
	if await veri._guncelle({"sahaArkIstek/%s/%s" % [u, ben()]: {"ad": benim_ad(), "ts": {".sv": "timestamp"}}, "kullanicilar/%s/arkIstekGiden/%s" % [ben(), u]: s}):
		var g = veri.kayit.get("arkIstekGiden", {}); g = g if g is Dictionary else {}; g[u] = s; veri.kayit["arkIstekGiden"] = g; ana._bildir("%s kişisine arkadaşlık isteği gönderildi" % adi(u))
	else: ana._bildir("İstek gönderilemedi")
	_yay()
func istek_yanit(u: String, kabul: bool):
	var v = gelen.get(u, {}); gelen.erase(u); _yay()
	if kabul:
		var g := {"kullanicilar/%s/arkadaslar/%s" % [ben(), u]: true, "kullanicilar/%s/arkadaslar/%s" % [u, ben()]: true, "kullanicilar/%s/arkIstekGiden/%s" % [ben(), u]: null, "kullanicilar/%s/arkIstekGiden/%s" % [u, ben()]: null, "sahaArkYanit/%s/%s" % [u, ben()]: {"ad": benim_ad(), "kabul": true, "ts": {".sv": "timestamp"}}}
		if not await veri._guncelle(g): ana._bildir("Kabul edilemedi"); return
		_ark_yerel(u); ana._bildir("%s ile artık arkadaşsınız" % String(v.get("ad", adi(u))))
	ana.canli.sil("sahaArkIstek/%s/%s" % [ben(), u]); _yay()
func cikar(u: String):
	if not await ana.menu._onay("Arkadaşı çıkar", [], adi(u) + " listeden çıkarılsın mı?", "Çıkar", true): return
	if await veri._yaz("kullanicilar/%s/arkadaslar/%s" % [ben(), u], null, HTTPClient.METHOD_DELETE): var a = veri.kayit.get("arkadaslar", {}); if a is Dictionary: a.erase(u)
	_yay()

# ── davet ──
func davet_et(u: String):
	if ana.oda_kod != "" and not ana.oda_sahibim: ana._bildir("Başka bir odadasın; önce çık"); return
	if ana.oda_kod != "" and ana.oda_veri is Dictionary and ana.oda_veri.get("konuk") != null: ana._bildir("Odanda zaten bir rakip var"); return
	var k: String = ana.oda_kod if ana.oda_kod != "" else await ana.oda_olustur()
	if k == "": ana._bildir("Oda oluşturulamadı"); return
	var ok: bool = await veri._yaz("sahaDavet/%s/%s" % [u, ben()], {"ad": benim_ad(), "oda": k, "ts": {".sv": "timestamp"}})
	ana._bildir("%s davet edildi · oda %s" % [adi(u), k.trim_prefix("Saha-")] if ok else "Davet gönderilemedi")
	if ana.menu.sekme == "arkadas": ana.menu._ac("arkadas")
func _davet_al(v):
	davet = null
	if v is Dictionary:
		for u in v:
			if not (v[u] is Dictionary) or String(v[u].get("oda", "")) == "": continue
			if veri.simdi_ms() - float(v[u].get("ts", 0)) > 600000.0: ana.canli.sil("sahaDavet/%s/%s" % [ben(), u]); continue
			davet = {"kim": u, "ad": String(v[u].get("ad", "Bir arkadaşın")), "oda": String(v[u].oda), "lig": v[u].get("lig")}
	_yay()
func davet_yanit(evet: bool):
	var d = davet; davet = null; _serit_ciz()
	if d == null: return
	ana.canli.sil("sahaDavet/%s/%s" % [ben(), d.kim])
	if not evet: return
	if not veri.askida().is_empty(): ana._bildir("Hesabın SAHA'da askıda"); return
	if ana.oda_kod != "": ana.oda_cik()
	if d.lig != null:
		var hl: String = await ana.lig_lobi_gir(String(d.lig)); ana.menu._ac("lig")
		if hl != "": ana._bildir(hl)
	else:
		var h: String = await ana.oda_gir(d.oda)
		ana.menu._ac("arkadas"); ana._bildir(h if h != "" else "Odaya girdin")
const LINK := "https://azataslan065-png.github.io/saha/test/saha.html?%s=%s"   # tarayıcıda SAHA doğrudan odaya / turnuvaya girer (davetLinkIsle)
func paylas(tur: String, kod: String):
	var m := ("SAHA mini turnuvama katıl! Turnuva: " if tur == "turnuva" else "SAHA'da benimle maç yap! Oda: ") + kod + " " + LINK % [tur, kod.uri_encode()]
	DisplayServer.clipboard_set(m); ana._bildir("Bağlantı kopyalandı")
	if not preload("res://scripts/paylas.gd").metin(m): OS.shell_open("https://wa.me/?text=" + m.uri_encode())

# Bildirim şeridi (#davetSerit mavi, #arkIstekSerit yeşil): maçtayken gizli, menüye dönünce çıkar
func _serit_ciz():
	if _serit: _serit.queue_free(); _serit = null
	var uy: String = "" if gelen.is_empty() else String(gelen.keys()[0])
	if ana.menu == null or not ana.menu_katman.visible or ana.oyun_acik or (davet == null and uy == ""): return
	if _kat == null: _kat = CanvasLayer.new(); _kat.layer = 9; add_child(_kat)
	var mavi: bool = davet != null; _serit = PanelContainer.new(); var z := T.kutu(Color("#17375a") if mavi else Color("#12452e"), 18, Color("#3d8ee8") if mavi else Color("#34d27b"), 18, 8, 0.4); _serit.add_theme_stylebox_override("panel", z); _kat.add_child(_serit)
	_serit.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); _serit.offset_top = 10; _serit.grow_horizontal = Control.GROW_DIRECTION_BOTH; _serit.custom_minimum_size.x = 780
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); _serit.add_child(h)
	var m: String = (davet.ad + (" lig maçında seni bekliyor" if davet.lig != null else " seni arkadaş maçına davet ediyor")) if mavi else String(gelen[uy].get("ad", "Bir oyuncu")) + " sana arkadaşlık isteği gönderdi"
	var l := T.yazi(m, 18, Color.WHITE, T.Y7); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.clip_text = true; l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS; h.add_child(l)
	for x in [["Katıl" if mavi else "Kabul et", true], ["Reddet", false]]:
		var b := Button.new(); b.text = x[0]; T.dugme_zemin(b, T.kutu(Color.WHITE if x[1] else Color(1, 1, 1, 0.12), 13, Color(0, 0, 0, 0), 20, 10), Color("#0a1a10") if x[1] else Color.WHITE, 17, T.Y9); h.add_child(b)
		b.pressed.connect(func(): get_tree().call_group("ses", "tus"); davet_yanit(x[1]) if mavi else istek_yanit(uy, x[1]))

# ── dereceli (ELO, K = 32) ──
static func kademe(p) -> Array:
	for k in KADEME: if float(p) >= k[0]: return k
	return KADEME[-1]
func dereceli_mac_sonu(an: String, ben_: int, rak: int):
	var o = ana.ag_oda; if not (o is Dictionary) or o.get("dereceli", true) == false or o.get("turnuva") != null or o.get("lig") != null: return
	var ru := String(o.get("konuk" if ana.ag_rol == "host" else "sahip", "")); if ru == "" or ru == ben(): return
	an = veri._temiz_anahtar(an); var r = await veri._oku("kullanicilar/%s/dereceli" % ru); r = r if r is Dictionary else {}
	var rp: float = float(r.onceki) if String(r.get("son", "")) == an and r.get("onceki") != null else float(r.get("puan", 1000)); var s := 1.0 if ben_ > rak else (0.5 if ben_ == rak else 0.0)
	var t: Array = await veri.islem("kullanicilar/%s/dereceli" % ben(), func(c):
		c = c if c is Dictionary else {}
		if String(c.get("son", "")) == an: return null
		var bp := float(c.get("puan", 1000)); var e := 1.0 / (1.0 + pow(10.0, (rp - bp) / 400.0))
		return {"puan": maxi(100, roundi(bp + 32.0 * (s - e))), "onceki": bp, "mac": int(c.get("mac", 0)) + 1, "g": int(c.get("g", 0)) + int(s == 1.0), "b": int(c.get("b", 0)) + int(s == 0.5), "m": int(c.get("m", 0)) + int(s == 0.0), "son": an, "ts": {".sv": "timestamp"}})
	if not t[0]: return
	veri.kayit["dereceli"] = t[1]; var f := int(t[1].puan) - int(t[1].onceki); ana.hud.goster("Derece: %d (%s%d) · %s" % [t[1].puan, "+" if f >= 0 else "", f, kademe(t[1].puan)[1]], 3.2, true)
	if ana.has_meta("ag_test"): print("DERECE ", ben(), " ", t[1].puan, " fark ", f)
func siralama_yukle():
	var v = await veri._oku("kullanicilar"); var L := []
	if v is Dictionary:
		for u in v: if v[u] is Dictionary and v[u].get("dereceli") is Dictionary and int(v[u].dereceli.get("mac", 0)) > 0: L.append([u, String(v[u].get("ad", "Oyuncu")), v[u].dereceli])
	L.sort_custom(func(a, b): return float(a[2].get("puan", 0)) > float(b[2].get("puan", 0))); sira = L.slice(0, 50); _yay()

# ── mini turnuva ──
static func liste(x) -> Array:
	if x is Array: return x
	if not (x is Dictionary): return []
	var k: Array = x.keys(); k.sort_custom(func(a, b): return int(a) < int(b)); return k.map(func(i): return x[i])
func trn_ad(u) -> String: var o = trn.get("oyuncular", {}).get(String(u)) if trn is Dictionary and trn.get("oyuncular") is Dictionary else null; return String(o.get("ad", "Oyuncu")) if o is Dictionary else "—"
func trn_ac(kod: String):
	if kod == "": return
	if trn_id != kod:
		if _td: _td.durdur()
		trn_id = kod; trn = null; _td = ana.canli.dinle("sahaTurnuva/" + kod)
		_td.degisti.connect(func(v):
			trn = v if v is Dictionary and v.has("oyuncular") else null
			if v == null: _trn_unut()
			elif trn != null and trn.get("durum") == "bitti" and String(trn.get("sampiyon", "")) == ben():
				var rz = veri.kayit.get("turnuvaRozet", {}); rz = rz if rz is Dictionary else {}
				if not rz.has(trn_id): rz[trn_id] = {"ad": String(trn.get("ad", "Turnuva")), "boyut": trn.get("boyut", 4), "ts": veri.simdi_ms()}; veri.kayit["turnuvaRozet"] = rz; veri._yaz("kullanicilar/%s/turnuvaRozet/%s" % [ben(), trn_id], rz[trn_id])
			_yay())
	var f := FileAccess.open(AYAR_TRN, FileAccess.WRITE); if f: f.store_string(kod)
func _trn_unut():
	if FileAccess.file_exists(AYAR_TRN): DirAccess.remove_absolute(AYAR_TRN)
	if _td: _td.durdur(); _td = null
	trn_id = ""; trn = null; _yay()
func trn_kur(boyut: int):
	for d in 6:
		var kod := "T-%d" % randi_range(1000, 9999)
		var t: Array = await veri.islem("sahaTurnuva/" + kod, func(c): return null if c != null else {"ad": benim_ad() + " Kupası", "sahip": ben(), "boyut": boyut, "durum": "kayit", "ts": {".sv": "timestamp"}, "oyuncular": {ben(): {"ad": benim_ad(), "ts": veri.simdi_ms()}}})
		if t[0]: trn_ac(kod); return
	ana._bildir("Turnuva kurulamadı")
func trn_katil(kod: String):
	kod = kod.strip_edges().to_upper(); if kod.is_valid_int(): kod = "T-" + kod
	if not (kod.length() == 6 and kod.begins_with("T-") and kod.substr(2).is_valid_int()): ana._bildir("Turnuva kodu T-1234 biçiminde olmalı"); return
	var neden := ["Turnuvaya katılınamadı"]
	var t: Array = await veri.islem("sahaTurnuva/" + kod, func(c):
		if not (c is Dictionary): neden[0] = "Bu kodla turnuva yok"; return null
		var o: Dictionary = c.get("oyuncular", {})
		if o.has(ben()): return c
		if c.get("durum") != "kayit": neden[0] = "Turnuva başlamış"; return null
		if o.size() >= int(c.get("boyut", 4)): neden[0] = "Turnuva dolu"; return null
		o[ben()] = {"ad": benim_ad(), "ts": veri.simdi_ms()}; c["oyuncular"] = o; return c)
	if t[0]: ana._bildir("Turnuvaya katıldın"); trn_ac(kod)
	else: ana._bildir(neden[0])
func trn_kura():
	var u: Array = trn.oyuncular.keys().slice(0, int(trn.get("boyut", 4))); u.shuffle(); var L := []
	for i in range(0, u.size(), 2): L.append({"a": u[i], "b": u[i + 1]})
	if not await veri._yaz("sahaTurnuva/" + trn_id, {"durum": "surer", "aktifTur": 0, "tur": {"0": L}, "kuraTs": {".sv": "timestamp"}}, HTTPClient.METHOD_PATCH): ana._bildir("Kura çekilemedi")
func trn_sil(): if await veri._yaz("sahaTurnuva/" + trn_id, null, HTTPClient.METHOD_DELETE): ana._bildir("Turnuva silindi"); _trn_unut()
func trn_ayril(): if await veri._yaz("sahaTurnuva/%s/oyuncular/%s" % [trn_id, ben()], null, HTTPClient.METHOD_DELETE): _trn_unut()
func trn_oda(r: int, i: int, m: Dictionary):
	var rak := String(m.b if String(m.a) == ben() else m.a); if ana.oda_kod != "": ana.oda_cik()
	var kod: String = await ana.oda_olustur(); if kod == "": ana._bildir("Oda oluşturulamadı"); return
	await veri._yaz("sahaOdalar/%s/turnuva" % kod, {"tid": trn_id, "r": r, "m": i}); await veri._yaz("sahaTurnuva/%s/tur/%d/%d/oda" % [trn_id, r, i], kod)
	await veri._yaz("sahaDavet/%s/%s" % [rak, ben()], {"ad": benim_ad(), "oda": kod, "ts": {".sv": "timestamp"}, "turnuva": trn_id}); ana._bildir("Turnuva maç odası kuruldu, rakibe davet gitti"); ana.menu._ac("arkadas")
func trn_sonuc(t: Dictionary, hu: String, ku: String, hg: int, ag: int, pen):   # odayı kuran cihaz yazar; tur biterse sonraki tur kurulur
	var r := int(t.get("r", 0)); var i := int(t.get("m", 0))
	var s: Array = await veri.islem("sahaTurnuva/" + String(t.tid), func(c):
		if not (c is Dictionary) or c.get("durum") != "surer": return null
		var tur := {}; var tl := liste(c.get("tur")); for q in tl.size(): tur[str(q)] = tl[q]
		var L := liste(tur.get(str(r))); if i >= L.size() or not (L[i] is Dictionary) or L[i].get("kazanan") != null: return null
		var m: Dictionary = L[i]; var pk := ""; if hg == ag and pen is Array and pen.size() == 2 and int(pen[0]) != int(pen[1]): pk = hu if int(pen[0]) > int(pen[1]) else ku
		m.erase("oda")
		if hg == ag and pk == "": m["berabere"] = int(m.get("berabere", 0)) + 1
		else:
			var kz := pk if pk != "" else (hu if hg > ag else ku); if kz != String(m.a) and kz != String(m.b): return null
			var ae: bool = String(m.a) == hu; if pk != "": m["pen"] = "%d-%d" % ([pen[0], pen[1]] if ae else [pen[1], pen[0]])
			m["kazanan"] = kz; m["skor"] = "%d-%d" % ([hg, ag] if ae else [ag, hg])
			if L.all(func(x): return x is Dictionary and x.get("kazanan") != null):
				if L.size() == 1: c["durum"] = "bitti"; c["sampiyon"] = kz; c["bitisTs"] = veri.simdi_ms()
				else:
					var Y := []; for k in range(0, L.size(), 2): Y.append({"a": L[k].kazanan, "b": L[k + 1].kazanan})
					c["aktifTur"] = int(c.get("aktifTur", 0)) + 1; tur[str(c.aktifTur)] = Y
		tur[str(r)] = L; c["tur"] = tur; return c)
	if s[0]: ana._bildir("Turnuva maçı berabere: yeniden oynanacak" if hg == ag and not (pen is Array and int(pen[0]) != int(pen[1])) else "Turnuva sonucu kaydedildi")
	if ana.has_meta("ag_test"): print("TURNUVA sonuc yazildi=%s" % s[0])
