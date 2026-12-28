# GİRİŞ SONRASI HİZMETLER (saha.html): günlük giriş ödülü, görevler/başarımlar, yönetici duyuruları, takım seçimi, reklam panoları,
# hakem havuzu, çevrimiçi kaydı (sahaAktif / sahaCevrimici), sürüm notları, takım logoları ve teşhis kayıtları (diagnostics/logs).
extends Node
const T := preload("res://scripts/tema.gd")
var ana
var veri
var ayarlar
var srv_ofs := 0.0           # sunucu saati − cihaz saati (ms)
var gorev_tanim = null
var gorev_odul := {}
var basarim_odul := {}
var gunluk_ayar := {}
var hakemler := []
var reklam = null
var surumler := []
var takim_secimi := true
var _basladi := false
var _duyuru_t := 0.0
var _aktif_t := 0.0
var _duyuru_acik := false
var _duyuru_k := []

var medya   # scripts/medya.gd
func kur(a): ana = a; veri = a.veri; ayarlar = a.ayarlar; name = "Hizmet"; medya = preload("res://scripts/medya.gd").new(); add_child(medya); if yakala == null: yakala = Yakala.new(); OS.add_logger(yakala)

func srv_ms() -> float: return Time.get_unix_time_from_system() * 1000.0 + srv_ofs
func gun_no() -> int: return int(floor((srv_ms() + 10800000.0) / 86400000.0))
func bugun(fark := 0) -> String:
	var d := Time.get_date_dict_from_unix_time((gun_no() + fark) * 86400); return "%04d-%02d-%02d" % [d.year, d.month, d.day]

func bildir(m: String): ana._bildir(m)

# giriş tamamlanınca bir kez
func basla():
	if _basladi or veri.profil == "" or veri.durum != "hazir": return
	_basladi = true; _gorunum_oku()
	await _saat_esitle()
	var gs = await veri._oku("globalAdminSettings")
	if gs is Dictionary:
		if gs.get("sahaGorevler") is Dictionary: gorev_tanim = gs.sahaGorevler
		if gs.get("sahaGorevOdul") is Dictionary: gorev_odul = gs.sahaGorevOdul
		if gs.get("sahaBasarimOdul") is Dictionary: basarim_odul = gs.sahaBasarimOdul
		if gs.get("sahaGunlukOdul") is Dictionary: gunluk_ayar = gs.sahaGunlukOdul
		takim_secimi = not (gs.get("sahaTakimSecimi") is bool and gs.sahaTakimSecimi == false)
	_aktif_yaz(true); _aktif_t = 20.0; _duyuru_t = 4.0
	takim_secim_kontrol()
	await get_tree().create_timer(2.0).timeout
	await gunluk_odul(); gorev_bildir(); yarim_maclar()
	if ana.menu: ana.menu.ek.gb_yanit()
	await _surum_notlari()
	var h = await veri._oku("referees")
	if h is Dictionary: hakemler = h.values().filter(func(r): return r is Dictionary and String(r.get("role", "")) == "main" and String(r.get("name", "")) != "").map(func(r): return String(r.name).strip_edges())

func _gorunum_oku():   # günlük ödül penceresini beklemez; ilk maça yetişsin
	var ga = await veri._oku("sahaGorunum/golAnim")
	if ga is Dictionary: gol_anim = ga; gol_hazirla()
	var r = await veri._oku("reklamPanolari")
	if r is Dictionary: reklam = r; reklam_uygula(); _var_ark_yukle()

func durdur():
	if veri.profil != "": cevrimdisi_hemen()   # belge silinmeden önce, yavaş ağda da giden yoldan
	_basladi = false; _duyuru_k = []

func hakem_adi() -> String:
	if ana.lig_fk != null:
		var m = veri.fikstur.get(ana.lig_fk.matchId, {}); if m is Dictionary and String(m.get("referee", "")) != "": return String(m.referee)
	return hakemler[randi() % hakemler.size()] if hakemler.size() > 0 else ""

func _saat_esitle():   # HTTP Date başlığı: gün hesabı cihaz saatine bağlı kalmasın
	var c0 := Time.get_unix_time_from_system()
	var r: Array = await veri._istek_ham("%s/%sglobalConfig/maintenanceSaha.json?auth=%s&shallow=true" % [veri.DB, veri.ONEK, veri._id_token], PackedStringArray())
	for b in r[1]:
		if String(b).to_lower().begins_with("date:"):
			var p := String(b).substr(5).strip_edges().split(" ", false)   # Thu, 24 Dec 2026 13:08:00 GMT
			if p.size() >= 5:
				var ay := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"].find(p[2]) + 1; var sa := p[4].split(":")
				if ay > 0 and sa.size() == 3:
					var s := Time.get_unix_time_from_datetime_dict({"year": int(p[3]), "month": ay, "day": int(p[1]), "hour": int(sa[0]), "minute": int(sa[1]), "second": int(sa[2])})
					srv_ofs = (s + 0.5 - (c0 + Time.get_unix_time_from_system()) / 2.0) * 1000.0

func _process(dt: float):
	if not _basladi: return
	_aktif_t -= dt; _duyuru_t -= dt
	if _aktif_t <= 0.0: _aktif_t = 20.0 if ana.menu_katman != null and ana.menu_katman.visible else 60.0; _aktif_yaz(true)
	_tazele_t -= dt
	if _tazele_t <= 0.0 and not ana.oyun_acik and ana.menu != null: _tazele_t = 90.0; _tazele()
	if _duyuru_t <= 0.0 and not ana.oyun_acik: _duyuru_t = 45.0; _duyuru_oku()

var _tazele_t := 90.0
func _tazele():   # kökte canlı dinlenen seyrek değişen veriler: aktif lig ve takımlar, geri bildirim yanıtı, sürüm notları
	if veri.durum != "hazir": return
	if await veri.lig_tazele() and ana.menu and not ana.oyun_acik: ana.menu.tazele_arka()
	if ana.menu: ana.menu.ek.gb_yanit(true)
	_surum_notlari()
func _surum_notlari():
	var v = await veri._oku("sahaSurumNotlari"); if v == null: return
	surumler = v if v is Array else (v.get("versions", []) if v is Dictionary else []); surumler = surumler.filter(func(x): return x is Dictionary and x.get("v") != null)

func _notification(w):
	if w == NOTIFICATION_APPLICATION_PAUSED and _basladi: cevrimdisi_hemen()
	elif w == NOTIFICATION_APPLICATION_RESUMED and _basladi: _aktif_yaz(true)
	elif w == NOTIFICATION_WM_CLOSE_REQUEST and _basladi: cevrimdisi_hemen(); veri.hemen_bekle()
var ek_yaz := []   # arka plana geçerken aynı bağlantıyla yazılacak ek kayıt (çevrimiçi maçta duraklatma)
func cevrimdisi_hemen():
	var ek := ek_yaz; ek_yaz = []
	veri.hemen_yaz(ek + [["sahaAktif/" + veri.profil, {"online": false, "macta": false, "lastSeen": {".sv": "timestamp"}}, HTTPClient.METHOD_PATCH], ["sahaCevrimici/" + veri.profil, null, HTTPClient.METHOD_DELETE]])
func aktif_simdi(): if _basladi: _aktif_t = 20.0; _aktif_yaz(true)

func _aktif_yaz(on: bool):
	var ts := {".sv": "timestamp"}; var tk = veri.kayit.get("takimId", null)
	veri._yaz("sahaAktif/" + veri.profil, {"online": on, "ad": String(veri.kayit.get("ad", "")), "avatar": veri.profil_kaydi.get("avatar"), "takimId": tk, "macta": ana.oyun_acik, "lastSeen": ts} if on else {"online": false, "macta": false, "lastSeen": ts}, HTTPClient.METHOD_PATCH)
	if on: veri._yaz("sahaCevrimici/" + veri.profil, {"ad": String(veri.kayit.get("ad", "Oyuncu")), "ts": ts, "takim": tk})

# ── GÜNLÜK GİRİŞ ÖDÜLÜ (sahaGunlukOdulKontrol): seri + tutar sunucu gününe göre; tek atomik yazım + paraKanit ──
func _sayi(v, d: int) -> int: return int(float(v)) if (v is float or v is int) and float(v) >= 0 else d
func gunluk_deger() -> Dictionary: return {"taban": _sayi(gunluk_ayar.get("taban"), 50), "artis": _sayi(gunluk_ayar.get("artis"), 10), "gun": clampi(_sayi(gunluk_ayar.get("gun"), 7), 1, 30)}

func gunluk_odul():
	if String(veri.kayit.get("durum", "")) != "onayli": return
	var P := "kullanicilar/%s/" % veri.profil; var bg := bugun(); var gn := gun_no()
	var cur = await veri._oku(P + "gunluk")
	if cur is Dictionary and (String(cur.get("son", "")) == bg or int(cur.get("gun", -1)) == gn): veri.kayit["gunluk"] = cur; return
	var seri: int = int(cur.get("seri", 0)) + 1 if cur is Dictionary and int(cur.get("gun", -9)) == gn - 1 else 1
	var A := gunluk_deger(); var tutar: int = A.taban + A.artis * (mini(seri, A.gun) - 1); var ts := {".sv": "timestamp"}
	var g := {P + "gunluk": {"son": bg, "gun": gn, "seri": seri, "tutar": tutar, "ts": ts}}
	if tutar > 0:
		g[P + "kazancKayit/gunluk_" + bg] = {"tur": "gunluk", "sonuc": "%d. gün" % seri, "tutar": tutar, "ts": int(Time.get_unix_time_from_system() * 1000)}
		g[P + "para"] = {".sv": {"increment": tutar}}; g[P + "paraKanit"] = {"tur": "gunluk", "ref": "gunluk_" + bg, "tutar": tutar, "ts": ts}
	if await veri._guncelle(g):
		veri.kayit["gunluk"] = {"son": bg, "gun": gn, "seri": seri, "tutar": tutar}; veri.kayit["para"] = float(veri.kayit.get("para", 0)) + tutar
		if ana.menu: ana.menu.tazele_arka()
		bildir("Günlük giriş ödülü · %d. gün · +%d SL" % [seri, tutar])
	else: kayit("saha_ag", "veri", "gunlukOdul: yazılamadı", {"anlami": "Günlük ödül yatırılamadı."})

# ── GÖREVLER VE BAŞARIMLAR (gorevListesi / gorevDurumlari / gorevOdulAl) ──
const OLCUT := {"mac": ["Maç oyna", "maç"], "galibiyet": ["Maç kazan", "galibiyet"], "ligMac": ["Lig maçı oyna", "maç"], "ligGalibiyet": ["Lig maçı kazan", "galibiyet"], "arkadasMac": ["Arkadaş maçı oyna", "maç"],
	"aiGalibiyet": ["Yapay zekâya karşı kazan", "galibiyet"], "gol": ["Gol at", "gol"], "temiz": ["Gol yemeden maç bitir", "maç"], "seri": ["Art arda kazan", "maç üst üste"], "yenilmez": ["Art arda kaybetme", "maç üst üste"],
	"tekMacGol": ["Tek maçta gol at", "gol (en iyi maç)"], "fark": ["Farklı kazan (gol farkı)", "fark (en iyi maç)"], "hatTrick": ["Hat-trick yap (bir oyuncu 3 gol)", "hat-trick"]}
const VARSAYILAN := [["g_oyna2", "gun", "2 maç oyna", "mac", 2, 60], ["g_kazan1", "gun", "1 maç kazan", "galibiyet", 1, 80], ["g_gol3", "gun", "3 gol at", "gol", 3, 70],
	["h_oyna6", "hafta", "6 maç oyna", "mac", 6, 250], ["h_lig2", "hafta", "2 lig maçı kazan", "ligGalibiyet", 2, 300], ["h_temiz2", "hafta", "2 maçta gol yeme", "temiz", 2, 250],
	["ilkGalibiyet", "kalici", "İlk galibiyet", "galibiyet", 1, 100], ["ilkLig", "kalici", "Lig zaferi", "ligGalibiyet", 1, 200], ["kaleSaglam", "kalici", "Kale sağlam", "temiz", 1, 100], ["hatTrick", "kalici", "Hat-trick", "hatTrick", 1, 150],
	["farkAt", "kalici", "Farklı galibiyet", "fark", 4, 150], ["golYagmuru", "kalici", "Gol yağmuru", "tekMacGol", 5, 150], ["seri3", "kalici", "Üst üste 3", "seri", 3, 200], ["yenilmez5", "kalici", "Yenilmez", "yenilmez", 5, 250],
	["galibiyet10", "kalici", "10 galibiyet", "galibiyet", 10, 300], ["mac25", "kalici", "Tecrübeli", "mac", 25, 250], ["gol50", "kalici", "50 gol", "gol", 50, 300]]

func gorevler() -> Array:
	var L := []
	if gorev_tanim is Dictionary and not gorev_tanim.is_empty():
		for id in gorev_tanim:
			var g = gorev_tanim[id]
			if not (g is Dictionary) or (g.get("aktif") is bool and not g.aktif) or not OLCUT.has(String(g.get("olcut", ""))): continue
			var tur := String(g.get("tur", "gun")); if not tur in ["hafta", "kalici"]: tur = "gun"
			L.append({"id": id, "d": tur, "ad": String(g.get("ad", OLCUT[g.olcut][0])), "olcut": String(g.olcut), "hedef": maxi(1, _sayi(g.get("hedef"), 1)), "odul": _sayi(g.get("odul"), 0), "sira": float(g.get("sira", 0))})
		L.sort_custom(func(a, b): return a.sira < b.sira); return L
	for v in VARSAYILAN:
		var o = (basarim_odul if v[1] == "kalici" else gorev_odul).get(v[0]); L.append({"id": v[0], "d": v[1], "ad": v[2], "olcut": v[3], "hedef": v[4], "odul": _sayi(o, v[5]), "sira": 0})
	return L

func _donem(d: String) -> Dictionary:
	if d == "kalici": return {"an": "", "bas": 0.0, "son": INF}
	var g := gun_no(); var bas := g * 86400000.0 - 10800000.0
	if d == "gun": return {"an": bugun(), "bas": bas, "son": bas + 86400000.0}
	var hg: int = (int(Time.get_date_dict_from_unix_time(g * 86400).weekday) + 6) % 7; var p := Time.get_date_dict_from_unix_time((g - hg) * 86400); var pb := (g - hg) * 86400000.0 - 10800000.0
	return {"an": "h%04d%02d%02d" % [p.year, p.month, p.day], "bas": pb, "son": pb + 7 * 86400000.0}

func _olc(k: String, L: Array) -> int:
	var ben := func(x): return int(x.get("ben", 0))
	var rak := func(x): return int(x.get("rak", 0))
	var kaz := func(x): return int(x.get("ben", 0)) > int(x.get("rak", 0))
	var s := 0; var m := 0
	match k:
		"mac": return L.size()
		"galibiyet": return L.filter(kaz).size()
		"ligMac": return L.filter(func(x): return x.tur == "lig").size()
		"ligGalibiyet": return L.filter(func(x): return x.tur == "lig" and kaz.call(x)).size()
		"arkadasMac": return L.filter(func(x): return x.tur == "arkadas").size()
		"aiGalibiyet": return L.filter(func(x): return x.tur == "ai" and kaz.call(x)).size()
		"gol": for x in L: s += ben.call(x)
		"temiz": return L.filter(func(x): return rak.call(x) == 0).size()
		"seri", "yenilmez":
			for x in L: s = s + 1 if (kaz.call(x) or (k == "yenilmez" and ben.call(x) == rak.call(x))) else 0; m = maxi(m, s)
			return m
		"tekMacGol": for x in L: s = maxi(s, ben.call(x))
		"fark": for x in L: s = maxi(s, ben.call(x) - rak.call(x))
		"hatTrick":
			for x in L:
				var c := {}; for a in veri._dizi(x.get("golcu", [])): c[a] = int(c.get(a, 0)) + 1
				if c.values().any(func(n): return n >= 3): s += 1
	return s

func gorev_durumlari() -> Array:
	var G = veri.kayit.get("macGecmisi", {}); var TT: Array = (G.values() if G is Dictionary else []).filter(func(x): return x is Dictionary and x.get("ts") != null and x.has("tur")); TT.sort_custom(func(a, b): return float(a.ts) < float(b.ts))
	var al = veri.kayit.get("gorev", {}); var bs = veri.kayit.get("basarim", {})
	return gorevler().map(func(g):
		var D := _donem(g.d); var L := TT if g.d == "kalici" else TT.filter(func(x): return float(x.ts) >= D.bas and float(x.ts) < D.son)
		var ham := _olc(g.olcut, L); var an: String = g.id if g.d == "kalici" else D.an + "_" + g.id
		var ky = (bs if g.d == "kalici" else al).get(an) if (bs if g.d == "kalici" else al) is Dictionary else null
		return {"g": g, "n": mini(g.hedef, ham), "tamam": ham >= g.hedef, "alindi": ky != null, "kayit": ky, "an": an, "D": D})

func gorev_bildir():
	var gor = ayarlar.al("gorevBildir", {}); if not (gor is Dictionary): gor = {}
	if ana.menu == null or ana.menu.GIZLI.get("lig", false): return   # Görevler Lig sekmesinde; sekme gizliyken bildirim çıkmaz
	for x in gorev_durumlari():
		if x.tamam and not x.alindi and not gor.has(x.an): gor[x.an] = 1; bildir("Görev tamam: %s · ödülünü Lig > Görevler'den al" % x.g.ad)
	ayarlar.yaz("gorevBildir", gor)

func gorev_al(id: String) -> bool:
	var l := gorev_durumlari().filter(func(y): return y.g.id == id)
	if l.is_empty() or not l[0].tamam or l[0].alindi: return false
	var x: Dictionary = l[0]; var kal: bool = x.g.d == "kalici"; var P := "kullanicilar/%s/" % veri.profil; var yol := P + ("basarim/" + String(x.g.id) if kal else "gorev/" + String(x.an))
	if veri.durum == "hazir" and await veri._oku(yol) != null: bildir("Bu görevin ödülü zaten alınmış"); return false
	var ts := {".sv": "timestamp"}; var gn := gun_no(); var tur := "basarim" if kal else "gorev"
	var g := {yol: {"ts": ts, "odul": x.g.odul}, P + "gorevSon/" + x.g.id: {"gun": gn, "hafta": int((gn + 3) / 7)}}
	if x.g.odul > 0:
		g[P + "kazancKayit/%s_%s" % [tur, x.an]] = {"tur": tur, "sonuc": x.g.ad, "tutar": x.g.odul, "ts": int(Time.get_unix_time_from_system() * 1000)}
		g[P + "para"] = {".sv": {"increment": x.g.odul}}; g[P + "paraKanit"] = {"tur": tur, "ref": x.g.id, "d": x.g.d, "tutar": x.g.odul, "ts": ts}
	if not await veri._guncelle(g): bildir("Ödül alınamadı"); return false
	var hed := "basarim" if kal else "gorev"
	if not (veri.kayit.get(hed) is Dictionary): veri.kayit[hed] = {}
	veri.kayit[hed][x.an] = {"ts": srv_ms(), "odul": x.g.odul}; veri.kayit["para"] = float(veri.kayit.get("para", 0)) + x.g.odul
	bildir("%s · +%d SL" % [x.g.ad, x.g.odul]); return true

# ── YÖNETİCİ DUYURULARI (sahaDuyuru): giriş anından sonrakiler, bir kez, maç sırasında değil ──
func _duyuru_oku():
	var an := "duyuruSon_" + String(veri.profil); var son: float = float(ayarlar.al(an, 0.0))
	if son <= 0.0: son = srv_ms(); ayarlar.yaz(an, son)
	var v = await _sorgu("sahaDuyuru", "orderBy=%22ts%22&startAt=" + str(int(son + 1)) + "&limitToLast=10")
	if not (v is Dictionary): return
	var l: Array = v.values().filter(func(d): return d is Dictionary and float(d.get("ts", 0)) > son); l.sort_custom(func(a, b): return float(a.ts) < float(b.ts))
	for d in l: if not _duyuru_k.any(func(x): return x.ts == d.ts): _duyuru_k.append(d)
	_duyuru_goster()

func _sorgu(yol: String, q: String):
	if not await veri._oturum(): return null
	var r: Array = await veri._istek_ham("%s/%s%s.json?%s&auth=%s" % [veri.DB, veri.ONEK, yol, q, veri._id_token], PackedStringArray()); return r[2] if r[0] == 200 else null

func _duyuru_goster():
	if _duyuru_acik or _duyuru_k.is_empty() or ana.oyun_acik or ana.menu == null or not ana.menu_katman.visible: return
	var d: Dictionary = _duyuru_k.pop_front(); _duyuru_acik = true
	await ana.menu._onay(String(d.get("baslik", "")) if String(d.get("baslik", "")) != "" else "Yönetici duyurusu", [], String(d.get("metin", "")), "Tamam")
	ayarlar.yaz("duyuruSon_" + String(veri.profil), float(d.ts)); _duyuru_acik = false; _duyuru_goster()

# ── TAKIM SEÇİMİ (takimSecimKontrol / takimSec / hesapKur) ──
var _secim: Control
func takim_secim_kontrol():
	if not takim_secimi or String(veri.kayit.get("takimId", "")) != "" or veri.takimlar.is_empty() or ana.menu == null or is_instance_valid(_secim): return
	takim_secim_ac()

func takim_secim_ac():
	await veri.sahiplik_oku()
	var P: Array = ana.menu._pencere("Takımını seç", 760, "ilan"); _secim = P[0]; var v: VBoxContainer = P[1]
	var a := T.yazi("SAHA'da bu takımı yöneteceksin. Seçtiğin takımı başka kimse seçemez. Seçimini yalnızca yönetici değiştirebilir.", 17, Color(1, 1, 1, 0.72), T.Y5); a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(a)
	for t in veri.takimlar:
		var sahip := String(veri.takim_sahipleri.get(t.id, "")); var dolu: bool = sahip != "" and sahip != veri.profil
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 58); b.disabled = dolu; T.dugme_zemin(b, T.kutu(Color(1, 1, 1, 0.03) if dolu else Color(0.18, 0.68, 0.48, 0.14), 17, Color(1, 1, 1, 0.14), 16, 8), Color.WHITE, 19); v.add_child(b)
		var h := HBoxContainer.new(); h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); h.offset_left = 16; h.offset_right = -16; h.add_theme_constant_override("separation", 14); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(h)
		h.add_child(ana.menu._logo(String(t.id), 40)); var l := T.yazi(t.ad, 19, Color(1, 1, 1, 0.5 if dolu else 1.0), T.Y8); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(l)
		var s := T.yazi("Başka kullanıcıda" if dolu else "Seç", 15, Color("#e4b23c") if dolu else Color("#8fd0b0"), T.Y7); s.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(s)
		b.pressed.connect(_takim_sec.bind(t, P[2]))
	v.add_child(ana.menu._dug("Sonra seç", func(): P[2].call(), true))

func _takim_sec(t: Dictionary, kapat: Callable):
	if not await ana.menu._onay("Takım Seçimi", [], "%s seçilsin mi? Bu seçimi yalnızca yönetici değiştirebilir." % t.ad, "Seç"): return
	var url := "%s/%stakimSahipleri/%s.json?auth=%s" % [veri.DB, veri.ONEK, t.id, veri._id_token]   # transaction: ETag ile koşullu
	var g: Array = await veri._istek_ham(url, PackedStringArray(["X-Firebase-ETag: true"]))
	if g[0] != 200 or (g[2] != null and String(g[2]) != veri.profil): bildir("Bu takım az önce başka bir kullanıcı tarafından seçildi"); return
	var y: Array = await veri._istek_ham(url, PackedStringArray(["Content-Type: application/json", "if-match: " + veri._etag(g[1])]), HTTPClient.METHOD_PUT, JSON.stringify(veri.profil))
	if y[0] == 412: bildir("Bu takım az önce başka bir kullanıcı tarafından seçildi"); return
	if y[0] != 200: bildir("Takım seçilemedi"); kayit("saha_ag", "veri", "takimSec: %d" % y[0], {"anlami": "Takım seçimi kaydedilemedi."}); return
	var P := "kullanicilar/%s/" % veri.profil; var k: Dictionary = veri.kayit; var d := {P + "takimId": t.id}
	if String(k.get("durum", "")) == "":   # hesap + 18 kişilik başlangıç kadrosu tek yazımda
		var sahipli: bool = veri.havuz.values().any(func(o): return o is Dictionary and String(o.get("sahip", "")) == veri.profil)
		if not sahipli and k.get("baslangicVerildi") == null:
			var ids := []
			for i in 18:
				var sb: Dictionary = t.oyuncular[i] if i < t.oyuncular.size() else {}
				var mv := String(sb.get("mevki", "")).rstrip("0123456789"); if mv == "": mv = "KL" if i == 0 else ("STP" if i < 5 else ("OOS" if i < 9 else "SF"))
				var guc := 30 + randi() % 11; var c := snappedf(0.80 + guc / 99.0 * 0.45, 0.01); var id: String = veri.push_anahtar(); ids.append(id)
				d["oyuncuHavuzu/" + id] = {"ad": String(sb.get("ad", "Oyuncu %d" % (i + 1))), "mevki": mv, "guc": guc, "hiz": c, "sut": c, "pas": c, "sahip": veri.profil, "baslangic": true, "alisFiyat": 0, "alisTs": int(srv_ms()), "satista": false, "fiyat": 0, "macSayisi": 0, "puanToplam": 0}
			d[P + "kadro"] = {"ilk11": ids.slice(0, 11), "yedek": ids.slice(11, 18)}; d[P + "baslangicVerildi"] = int(srv_ms())
		d[P + "ad"] = t.ad; d[P + "takimKod"] = ana.kisa_kod(t.ad); d[P + "durum"] = "bekliyor"; if k.get("amblem") == null: d[P + "amblem"] = ""
		d[P + "renk"] = t.ic.to_html(false).hex_to_int()
		if k.get("para") == null: d[P + "para"] = 0
		if k.get("dizilis") == null: d[P + "dizilis"] = "4-4-2"
		if k.get("kayitTs") == null: d[P + "kayitTs"] = int(srv_ms())
	if await veri._guncelle(d):
		kapat.call(); await veri.kayit_oku(); ana.menu.tazele(); bildir("Takımın: " + t.ad)
	else: bildir("Kayıt başarısız, yeniden dene"); kayit("saha_ag", "veri", "hesapKur: yazılamadı", {"takimId": t.id})

# ── REKLAM PANOLARI (reklamPanolari): kenar panoları ve tribün bandı; yazı ve fotoğraf (video öğesi atlanır) ──
func _oge_liste(n) -> Array:
	if not (n is Dictionary) or not n.has("ogeler"): return []
	var o = n.ogeler; var l := []
	if o is Dictionary:
		var ks: Array = o.keys(); ks.sort()
		for k in ks: l.append(o[k])
	elif o is Array: l = o
	return l.filter(func(x): return x is Dictionary and (String(x.get("kaynak", "")) != "" or String(x.get("yazi", "")) != ""))

var var_ark = null            # VAR yayınının yönetici arka planı (reklamPanolari/varArkaPlan = {url})
var var_ark_renk := Color("#8c0b14")
func _var_ark_yukle():
	var v = reklam.get("varArkaPlan") if reklam is Dictionary else null
	if not (v is Dictionary) or String(v.get("url", "")) == "": return
	var t: Texture2D = await gorsel_al(String(v.url)); if t == null: return
	var im := t.get_image(); if im == null: return
	if im.is_compressed(): im.decompress()
	im = im.duplicate(); im.resize(1, 1, Image.INTERPOLATE_BILINEAR); var_ark = t; var_ark_renk = im.get_pixel(0, 0).darkened(0.2)
	if ana._var_yayin != null: ana._var_yayin.ark = t; ana._var_yayin.ark_renk = var_ark_renk

# GOL ANİMASYONU (stat başına yazı ve arka plan videosu)
var gol_anim := {}
func gol_goster(renk: Color, renk2: Color, ad: String, id: String, takim: String):
	var st = ana.stadyum; if st == null: return
	var g = gol_anim.get(st.tema, {}); g = g if g is Dictionary else {}; var t = reklam.get("tribun") if reklam is Dictionary else null; t = t if t is Dictionary else {}
	var y := String(g.get("yazi", "")).strip_edges(); var h = veri.havuz.get(id) if id != "" else null; var ft: Texture2D = null
	if h is Dictionary and String(h.get("foto", "")) != "": ft = _gorsel.get(String(h.foto))
	var u := String(g.get("video", "")); var v: Dictionary = medya._hazir.get(u, {})
	st.gol(true, renk, {"renk2": renk2 if renk2 != renk else Color.WHITE, "yazi": (y if y != "" else "MÜKEMMEL BİR GOL").replace("i", "İ").to_upper(), "ad": ad.replace("i", "İ").to_upper(), "takim": takim.replace("i", "İ").to_upper(), "foto": ft, "akis": medya.Akis.new(v) if not v.is_empty() else null, "f1": float(t.get("golSure1", 5)), "f2": float(t.get("golSure2", 5))})
func gol_hazirla():   # maç kurulurken: stadın videosu ve sahadakilerin fotoğrafları önceden alınır
	var g = gol_anim.get(ana.stadyum.tema, {}) if ana.stadyum else {}
	if g is Dictionary and String(g.get("video", "")) != "" and String(ayarlar.al("kalite", "orta")) != "dusuk": medya.video_al(String(g.video))
	for o in ana.oyuncular:
		var h = veri.havuz.get(o.havuz_id) if o.havuz_id != "" else null
		if h is Dictionary and String(h.get("foto", "")) != "" and not _gorsel.has(String(h.foto)): await gorsel_al(String(h.foto))

func reklam_uygula():
	if reklam == null or ana.stadyum == null: return
	var tm: String = ana.stadyum.tema; var st = reklam.get("panoStat", {}); st = st.get(tm, {}) if st is Dictionary else {}; var ts = reklam.get("tribunStat", {}); ts = ts.get(tm, {}) if ts is Dictionary else {}
	var pano := _oge_liste(st); if pano.is_empty(): pano = _oge_liste(reklam)
	var yer = reklam.get("panoYer", {}); if yer is Dictionary and yer.get("hepsi") is Dictionary: pano = [yer.hepsi]
	var trb := _oge_liste(ts); if trb.is_empty(): trb = _oge_liste(reklam.get("tribun"))
	for o in pano + trb: if String(o.get("tur", "")) == "gorsel" and not o.has("_doku"): o["_doku"] = await gorsel_al(String(o.get("kaynak", "")))
	var vs := func(o): return String(o.get("tur", "")) != "video" or o.get("_akis") != null
	if (pano + trb).any(func(o): return not vs.call(o)): ana.stadyum.reklam(pano.filter(vs), trb.filter(vs))   # videolar çözülene dek diğerleri görünür
	for o in pano + trb:
		if String(o.get("tur", "")) == "video" and not o.has("_akis") and String(ayarlar.al("kalite", "orta")) != "dusuk":
			var v: Dictionary = await medya.video_al(String(o.get("kaynak", ""))); o["_akis"] = medya.Akis.new(v) if not v.is_empty() else null
	pano = pano.filter(func(o): return String(o.get("tur", "")) != "video" or o.get("_akis") != null); trb = trb.filter(func(o): return String(o.get("tur", "")) != "video" or o.get("_akis") != null)
	if tm != ana.stadyum.tema: return
	ana.stadyum.reklam(pano, trb); if ana.has_meta("dyaz"): print("REKLAM ", tm, " pano=", pano.map(func(o): return [o.get("tur"), o.get("_akis") != null]), " trb=", trb.size())

# ── GÖRSEL / LOGO ──
var _gorsel := {}
func gorsel_al(u: String) -> Texture2D:
	if u == "": return null
	if _gorsel.has(u): return _gorsel[u]
	var b := PackedByteArray()
	if u.begins_with("data:image/"): b = Marshalls.base64_to_raw(u.substr(u.find(",") + 1))
	elif u.begins_with("http"):
		var h := HTTPRequest.new(); h.timeout = 15.0; add_child(h)
		if h.request(u.split("#")[0]) != OK: h.queue_free(); return null
		var r = await h.request_completed; h.queue_free()
		if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200: return null
		b = r[3]
	var im := Image.new(); var ok := false
	if b.size() > 12:
		if b[0] == 0xFF: ok = im.load_jpg_from_buffer(b) == OK
		elif b[0] == 0x89: ok = im.load_png_from_buffer(b) == OK
		elif b[0] == 0x52: ok = im.load_webp_from_buffer(b) == OK
		elif b[0] == 0x3C: ok = im.load_svg_from_buffer(b) == OK
	_gorsel[u] = ImageTexture.create_from_image(im) if ok else null
	return _gorsel[u]

var _logo := {}
func logo_al(tid: String) -> Texture2D:   # takım logosu; siyah JPEG zemini kenardan başlayarak silinir (sahaLogoTemiz)
	if _logo.has(tid): return _logo[tid]
	var t = veri.ham_takimlar.get(tid, {}); var u := String(t.get("logo", "")) if t is Dictionary and t.get("logo") != null else ""
	if u == "": _logo[tid] = null; return null
	var d := await gorsel_al(u)
	if d == null: return null
	var im: Image = d.get_image(); im.convert(Image.FORMAT_RGBA8); var en := maxi(im.get_width(), im.get_height())
	if en > 160: im.resize(maxi(1, im.get_width() * 160 / en), maxi(1, im.get_height() * 160 / en), Image.INTERPOLATE_LANCZOS)
	var W := im.get_width(); var H := im.get_height(); var koyu := func(c: Color): return c.a > 0.08 and maxf(c.r, maxf(c.g, c.b)) <= 0.227
	var kn := []; for x in W: kn.append(Vector2i(x, 0)); kn.append(Vector2i(x, H - 1))
	for y in H: kn.append(Vector2i(0, y)); kn.append(Vector2i(W - 1, y))
	if kn.filter(func(p): return koyu.call(im.get_pixelv(p))).size() >= kn.size() * 0.45:
		var gor := {}; var yg: Array = kn
		while not yg.is_empty():
			var p: Vector2i = yg.pop_back()
			if p.x < 0 or p.y < 0 or p.x >= W or p.y >= H or gor.has(p): continue
			var c := im.get_pixelv(p)
			if c.a > 0.08 and not koyu.call(c): 
				var m := maxf(c.r, maxf(c.g, c.b)); if m < 0.47: im.set_pixelv(p, Color(c, c.a * clampf((m - 0.227) / 0.243, 0, 1)))
				gor[p] = 1; continue
			gor[p] = 1; im.set_pixelv(p, Color(c, 0.0)); for q in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: yg.append(p + q)
	_logo[tid] = ImageTexture.create_from_image(im); return _logo[tid]

# ── TEŞHİS (diagnostics/logs): saha.html SahaTeshis ile aynı biçim; aynı başlık 30 sn'de bir ──
var _tson := {}
var son_kayit := []
# Yakalanmamış betik hataları geri bildirim tanısına girer (saha.html error / unhandledrejection)
class Yakala extends Logger:
	var L := []; var kilit := Mutex.new()
	func _log_error(_f: String, dosya: String, satir: int, kod: String, neden: String, _e: bool, tur: int, _iz: Array[ScriptBacktrace]):
		if tur == Logger.ERROR_TYPE_WARNING: return
		kilit.lock(); L.append("%s:%d %s" % [dosya.get_file(), satir, (neden if neden != "" else kod).left(140)]); if L.size() > 12: L.pop_front()
		kilit.unlock()
	func al() -> Array: kilit.lock(); var r := L.duplicate(); kilit.unlock(); return r
static var yakala: Yakala
func teshis_topla():
	veri.teshis_eki = {"surum": preload("res://scripts/uyari.gd").YAPIM, "surumNo": String(ProjectSettings.get_setting("application/config/version", "?")), "motor": "godot", "durum": veri.kayit.get("durum"), "sekme": ana.menu.sekme if ana.menu else null, "mac": ana.oyun_acik,
		"fb": veri.durum, "ag": ana.ag_rol, "kalite": ayarlar.al("kalite", "orta"), "fps": Engine.get_frames_per_second(), "gpu": RenderingServer.get_video_adapter_name(), "teshis": son_kayit.slice(-10), "hatalar": yakala.al() if yakala else []}
func kayit(mod: String, tur: String, baslik: String, ayr := {}):
	var now := Time.get_unix_time_from_system() * 1000.0; var an := mod + tur + baslik
	if now - float(_tson.get(an, 0.0)) < 30000.0 or veri.durum != "hazir": return
	_tson[an] = now; son_kayit.append("%s %s · %s" % [Time.get_time_string_from_system(), mod, baslik.left(160)]); if son_kayit.size() > 15: son_kayit.pop_front()
	ayr["surum"] = String(ProjectSettings.get_setting("application/config/version", "?")); ayr["motor"] = "godot"
	var cid := cihaz_id()
	veri._yaz("diagnostics/logs/" + veri.push_anahtar(), {"app": "saha", "appLabel": "SAHA", "mod": mod, "modLabel": mod, "kind": tur, "title": baslik.left(160), "detail": JSON.stringify(ayr).left(900), "user": String(veri.kayit.get("ad", veri.profil)),
		"ts": int(now), "ua": "Godot %s · %s · %s" % [Engine.get_version_info().string, OS.get_name(), OS.get_model_name()], "dev": cid, "rid": "%s_%d" % [cid, int(now)]})

func cihaz_id() -> String:
	var c := String(ayarlar.al("cihazId", "")); if c == "": c = "g" + str(randi()) + str(randi() % 1000); ayarlar.yaz("cihazId", c)
	return c

# ── YARIDA KALAN LİG MAÇI (sahaYarimMaclariGecersizSay): takımımın canlı görünen ama 3 dakikadır veri gelmeyen maçı geçersiz sayılır ──
var _yarim_d := {}
func yarim_maclar():
	var bt := String(veri.kayit.get("takimId", "")); if bt == "" or ana.oyun_acik: return
	await veri.fikstur_tazele(); var n := 0
	for id in veri.fikstur:
		var x = veri.fikstur[id]; if not (x is Dictionary) or not x.get("isLive", false) or x.get("played", false) or _yarim_d.has(id): continue
		if String(x.get("homeId", "")) != bt and String(x.get("awayId", "")) != bt: continue
		if x.get("sahaOynayan") and String(x.sahaOynayan) != veri.profil: continue
		var ts := maxf(float(x.get("sahaCanliTs", 0) if x.get("sahaCanliTs") else 0), float(x.get("ballTs", 0) if x.get("ballTs") else 0)); if ts > 0.0 and veri.simdi_ms() - ts < 180000.0: continue
		if ana.lig_fk != null and String(ana.lig_fk.matchId) == id: continue
		_yarim_d[id] = 1; n += 1; await mac_gecersiz(id)
	if n > 0: bildir("Yarıda kalan maç geçersiz sayıldı"); await veri.fikstur_tazele(); if ana.menu and not ana.oyun_acik: ana.menu.tazele()
func mac_gecersiz(id: String):   # macGecersizSay
	var y := "sahaVeri/leagues/%s/matches/%s" % [veri.lig_id, id]; veri._yaz(y + "/sahaTerkTs", int(veri.simdi_ms()))
	await veri._yaz(y, {"isLive": false, "played": false, "sahaMode": false, "homeGoals": 0, "awayGoals": 0, "minute": 0, "events": null, "sahaStats": null}, HTTPClient.METHOD_PATCH)
	veri._yaz(y + "/tabela", null, HTTPClient.METHOD_DELETE); veri._yaz("paylasilan/canliMaclar/" + id, null, HTTPClient.METHOD_DELETE)
