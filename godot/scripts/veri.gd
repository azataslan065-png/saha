# SAHA veritabanı (adım 4): Firebase Realtime Database'den REST ile okuma.
# saha.html ile aynı yerler: <önek>sahaVeri/activeDisplayLeague, <önek>sahaVeri/leaguesMeta,
# <önek>sahaVeri/leagues/<lig>/teams (name, kitHome, kitAway, kitShorts*, squad{starting,bench}, formation),
# <önek>sahaFormalar/<tid> (kullanıcının kendi forması: ic/dep). Test sürümü önek "test/".
# Okuma kuralı "auth != null" → anonim oturum (Identity Toolkit REST). Yenileme anahtarı cihazda saklanır,
# her açılışta yeni anonim hesap açılmaz.
extends Node
const KadroEsitle = preload("res://scripts/kadro_esitle.gd")

const API_KEY := "AIzaSyDzWf2yD0rlOUJCSHkHJg-JLvBssX1dNUY"
const DB_GERCEK := "https://superlig-208e3-default-rtdb.europe-west1.firebasedatabase.app"
var DB := DB_GERCEK            # testte --db=http://127.0.0.1:PORT ile yerel sahte sunucuya yönlenir (adım 12 ağ testleri)
var ONEK := "" if String(ProjectSettings.get_setting("application/config/kanal", "test")) == "kok" else "test/"   # yayına geçişte (kullanıcı onayı) project.godot: config/kanal="kok"
const OTURUM_DOSYA := "user://oturum.cfg"

signal hazir(takimlar: Array, lig_adi: String)
signal hata(mesaj: String)

var durum := "bekliyor"        # bekliyor, baglaniyor, hazir, cevrimdisi, ornek
var _id_token := ""
var profil := ""               # saha.html benimUid: "v_" + ad (visitorIdFromNameSaha)
var ad := ""
var uid := ""
var kullanici_oturumu := false
var takimlar := []             # son okunan lig takımları (_isle biçiminde)
var lig_adi := ""
var lig_id := ""
var ham_takimlar := {}        # leagues/<lig>/teams ham hali (squad, squadKaynak, squadGercek, formation)
var _son_squad_yazim := ""
var kayit := {}                # kullanicilar/<profil>: takimId, para (SL), kadro{ilk11,yedek}, dizilis
var fikstur := {}              # sahaVeri/leagues/<lig>/matches (moral tabanı için son 5 sonuç)
var havuz := {}                # oyuncuHavuzu # true: isim/şifreyle girilmiş hesap; false: anonim

func baslat(ornek_dosya := ""):
	if ornek_dosya != "":
		var j = JSON.parse_string(FileAccess.get_file_as_string(ornek_dosya))
		durum = "ornek"; lig_id = "ornek"
		_isle(j.get("teams", {}), j.get("formalar", {}), String(j.get("leagueName", "Örnek lig")))
		return
	durum = "baglaniyor"
	for a in OS.get_cmdline_user_args():   # ağ testleri: yerel sahte sunucu (araclar/sahte_firebase.py), oturumsuz
		if a.begins_with("--db="): DB = a.substr(5); _id_token = "test"
		if a.begins_with("--profil="): profil = a.substr(9); kullanici_oturumu = true
		if a.begins_with("--ad="): ad = a.substr(5)
		if a.begins_with("--takim="): kayit["takimId"] = a.substr(8)
	if not await _oturum():
		durum = "cevrimdisi"; emit_signal("hata", "Oturum açılamadı"); return
	var lig = await _oku("sahaVeri/activeDisplayLeague")
	if lig == null or String(lig) == "":
		var meta = await _oku("sahaVeri/leaguesMeta")
		lig = _son_sezon(meta if meta is Dictionary else {})
	if lig == null or String(lig) == "":
		durum = "cevrimdisi"; emit_signal("hata", "Lig bulunamadı"); return
	lig_id = String(lig)
	var takimlar = await _oku("sahaVeri/leagues/%s/teams" % String(lig))
	var ad = await _oku("sahaVeri/leagues/%s/leagueName" % String(lig))
	var formalar = await _oku("sahaFormalar")
	var fk = await _oku("sahaVeri/leagues/%s/matches" % String(lig))
	fikstur = fk if fk is Dictionary else {}
	if not (takimlar is Dictionary) or takimlar.is_empty():
		durum = "cevrimdisi"; emit_signal("hata", "Takımlar okunamadı"); return
	durum = "hazir"
	_isle(takimlar, formalar if formalar is Dictionary else {}, String(ad) if ad != null else String(lig))

func _son_sezon(meta: Dictionary):
	var idler := meta.keys()
	if idler.is_empty(): return null
	var acik := idler.filter(func(i): return (meta[i] if meta[i] is Dictionary else {}).get("status", "") != "finished")
	var havuz: Array = acik if acik.size() > 0 else idler
	havuz.sort_custom(func(a, b): return float((meta[a] if meta[a] is Dictionary else {}).get("createdAt", 0)) > float((meta[b] if meta[b] is Dictionary else {}).get("createdAt", 0)))
	return havuz[0]

# Takım listesini oyunun kullanacağı düz biçime çevirir
func _isle(ham: Dictionary, formalar: Dictionary, lig_adi: String):
	ham_takimlar = ham
	var liste := []
	for tid in ham:
		var t = ham[tid]
		if not (t is Dictionary): continue
		var sq: Dictionary = t.get("squad", {}) if t.get("squad") is Dictionary else {}
		var oyuncular := []
		for grup in ["starting", "bench"]:
			var g = sq.get(grup, [])
			var dizi: Array = g.values() if g is Dictionary else (g if g is Array else [])
			for p in dizi:
				if p is Dictionary and String(p.get("name", "")) != "":
					oyuncular.append({"ad": String(p.name), "no": String(p.get("number", "")), "mevki": String(p.get("position", "")), "ilk11": grup == "starting"})
		var f: Dictionary = formalar.get(tid, {}) if formalar.get(tid) is Dictionary else {}
		var ic: Dictionary = f.get("ic", {}) if f.get("ic") is Dictionary else {}
		var dep: Dictionary = f.get("dep", {}) if f.get("dep") is Dictionary else {}
		liste.append({
			"id": String(tid),
			"ad": String(t.get("name", tid)),
			# saha.html formaAc ile aynı öncelik: kullanıcı forması (sahaFormalar) > lig renkleri (kitHome1/kitAway1) > varsayılan
			"ic": _renk(ic.get("a", t.get("kitHome1", t.get("kitHome", ""))), Color.html("#d8443a")),
			"ic2": _renk(ic.get("b", t.get("kitHome2", "")), Color.html("#ffffff")),
			"ic_desen": String(ic.get("desen", t.get("kitDesen", "duz"))),
			"dep2": _renk(dep.get("b", t.get("kitAway2", "")), Color.html("#111318")),
			"dep_desen": String(dep.get("desen", t.get("kitAwayDesen", "duz"))),
			"lig_kit": {"ic": {"a": _hex(t.get("kitHome1", ""), "#d8443a"), "b": _hex(t.get("kitHome2", ""), "#ffffff"), "desen": String(t.get("kitDesen", "duz")), "sort": _hex(t.get("kitShortsHome", t.get("kitShorts", "")), "#24242a")},
				"dep": {"a": _hex(t.get("kitAway1", ""), "#f4f4f2"), "b": _hex(t.get("kitAway2", ""), "#111318"), "desen": String(t.get("kitAwayDesen", "duz")), "sort": _hex(t.get("kitShortsAway", t.get("kitShorts", "")), "#24242a")}},
			"kayitli_forma": f.duplicate(true),
			"dep": _renk(dep.get("a", t.get("kitAway1", t.get("kitAway", ""))), Color.html("#f4f4f2")),
			"sort": _renk(ic.get("sort", t.get("kitShortsHome", t.get("kitShorts", ""))), Color.html("#24242a")),
			"sort_dep": _renk(dep.get("sort", t.get("kitShortsAway", t.get("kitShorts", ""))), Color.html("#24242a")),
			"dizilis": String(t.get("formation", "4-4-2")),
			"oyuncular": oyuncular,
		})
	liste.sort_custom(func(a, b): return a.ad.naturalnocasecmp_to(b.ad) < 0)
	takimlar = liste; self.lig_adi = lig_adi
	emit_signal("hazir", liste, lig_adi)

func _hex(v, yedek: String) -> String:   # saha.html hx6
	var s := String(v).strip_edges() if v != null else ""
	var c := s.trim_prefix("#")
	return ("#" + c).to_lower() if c.length() == 6 and c.is_valid_hex_number() else yedek

func _renk(v, yedek: Color) -> Color:
	var s := String(v).strip_edges() if v != null else ""
	if not s.begins_with("#") and s.length() == 6 and s.is_valid_hex_number(): s = "#" + s
	if s.begins_with("#") and (s.length() == 7 or s.length() == 4) and Color.html_is_valid(s): return Color.html(s)
	return yedek

# ── ağ ──
func _istek(url: String, govde := "", yontem := HTTPClient.METHOD_GET) -> Variant:
	var h := HTTPRequest.new(); h.timeout = 12.0; add_child(h)
	var err := h.request(url, ["Content-Type: application/json"], yontem, govde)
	if err != OK: h.queue_free(); return null
	var r = await h.request_completed
	h.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] < 200 or r[1] >= 300: return null
	return JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())

var _oturum_suruyor := false
func _oturum() -> bool:
	while _oturum_suruyor: await get_tree().process_frame   # aynı anda iki anonim hesap açılmasın
	if _id_token != "": return true
	_oturum_suruyor = true
	var ok: bool = await _oturum_ac()
	_oturum_suruyor = false
	return ok

func _oturum_ac() -> bool:
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
	var ky := String(cfg.get_value("k", "yenile", ""))
	if ky != "":   # isim/şifreyle bir kez girilmiş hesap: şifre sorulmaz (saha.html "dokun-başla" ile aynı)
		var rk = await _istek("https://securetoken.googleapis.com/v1/token?key=" + API_KEY,
			JSON.stringify({"grant_type": "refresh_token", "refresh_token": ky}), HTTPClient.METHOD_POST)
		if rk is Dictionary and rk.has("id_token"):
			_id_token = rk.id_token; uid = String(rk.get("user_id", ""))
			profil = String(cfg.get_value("k", "profil", "")); ad = String(cfg.get_value("k", "ad", ""))
			kullanici_oturumu = true
			return true
	var yenile := String(cfg.get_value("o", "yenile", ""))
	if yenile != "":
		var r = await _istek("https://securetoken.googleapis.com/v1/token?key=" + API_KEY,
			JSON.stringify({"grant_type": "refresh_token", "refresh_token": yenile}), HTTPClient.METHOD_POST)
		if r is Dictionary and r.has("id_token"):
			_id_token = r.id_token; return true
	var y = await _istek("https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=" + API_KEY,
		JSON.stringify({"returnSecureToken": true}), HTTPClient.METHOD_POST)
	if y is Dictionary and y.has("idToken"):
		_id_token = y.idToken
		cfg.set_value("o", "yenile", y.get("refreshToken", "")); cfg.save(OTURUM_DOSYA)
		return true
	return false

func _oku(yol: String) -> Variant:
	return await _istek("%s/%s%s.json?auth=%s" % [DB, ONEK, yol, _id_token])

# ───────── HESAP (adım 5): saha.html / ortak.js SahaKimlik ile aynı hesap ─────────
static func tr_kucuk(m: String) -> String:
	return m.replace("İ", "i").replace("I", "ı").to_lower()

static func profil_kimligi(isim: String) -> String:
	var k := tr_kucuk(isim)
	var cik := ""
	for c in k:
		cik += c if ("abcdefghijklmnopqrstuvwxyz0123456789çğıöşü".contains(c)) else "_"
	return "v_" + cik

func hatirlanan_ad() -> String:
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
	return String(cfg.get_value("k", "ad", ""))

# Sonuç: {durum: "ok" | "hatali" | "yok" | "tasinmamis" | "ag"}
func giris(isim: String, sifre: String) -> Dictionary:
	isim = isim.strip_edges()
	if isim == "" or sifre == "": return {"durum": "hatali"}
	if not await _oturum(): return {"durum": "ag"}
	var p := profil_kimligi(isim)
	var kayit = await _oku("userProfiles/" + p)
	if kayit == null: return {"durum": "yok"}
	if not (kayit is Dictionary) or String(kayit.get("authEposta", "")) == "": return {"durum": "tasinmamis"}
	var r = await _istek("https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=" + API_KEY,
		JSON.stringify({"email": kayit.authEposta, "password": "SAHA·" + sifre, "returnSecureToken": true}), HTTPClient.METHOD_POST)
	if not (r is Dictionary) or not r.has("idToken"): return {"durum": "hatali"}
	_id_token = r.idToken; uid = String(r.get("localId", "")); profil = p; ad = String(kayit.get("ad", isim)) if String(kayit.get("ad", "")) != "" else isim
	kullanici_oturumu = true
	# kimlik bağı (kurallar için): kimlik/{uid} = {p, ts} — saha.html her girişte tazeler
	await _istek("%s/%skimlik/%s.json?auth=%s" % [DB, ONEK, uid, _id_token], JSON.stringify({"p": p, "ts": Time.get_unix_time_from_system() * 1000.0}), HTTPClient.METHOD_PUT)
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
	cfg.set_value("k", "yenile", r.get("refreshToken", "")); cfg.set_value("k", "profil", p); cfg.set_value("k", "ad", ad); cfg.save(OTURUM_DOSYA)
	return {"durum": "ok"}

func cikis():
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
	if cfg.has_section("k"): cfg.erase_section("k")
	cfg.save(OTURUM_DOSYA)
	_id_token = ""; kullanici_oturumu = false; profil = ""; ad = ""; uid = ""

# Kayıtlı hesapla şifresiz giriş (dokun-başla). false: kayıtlı hesap yok / süresi dolmuş
func kayitli_giris() -> bool:
	_id_token = ""
	var ok: bool = await _oturum()
	return ok and kullanici_oturumu

# Bakım (saha.html _sahaBakimHesapla + _sahaBakimIzinliMi ile aynı kural)
# Sonuç: {bakim: bool, izinli: bool}
func bakim_durumu() -> Dictionary:
	var mt = await _oku("globalConfig/maintenanceSaha")
	var aktif := _bakim_hesapla(mt)
	if not aktif: return {"bakim": false, "izinli": true}
	var izin = await _oku("bakimSahaIzinli/" + profil) if profil != "" else null
	if izin == true: return {"bakim": true, "izinli": true}
	var liste = (mt as Dictionary).get("allowedUsers", []) if mt is Dictionary else []
	if liste is Dictionary: liste = liste.values()
	if not (liste is Array): liste = [liste]
	var adaylar := [tr_kucuk(ad.strip_edges())]
	for x in liste:
		if x == null or String(x) == "": continue
		var n := tr_kucuk(String(x).strip_edges())
		if adaylar.has(n): return {"bakim": true, "izinli": true}
		if profil != "" and profil_kimligi(" ".join(String(x).strip_edges().split(" ", false))) == profil: return {"bakim": true, "izinli": true}
	return {"bakim": true, "izinli": false}

func _bakim_hesapla(mt) -> bool:
	if not (mt is Dictionary): return false
	var d = mt.get("manualState")
	if d != "on" and d != "off": d = "on" if (mt.get("enabled") == true and d == null) else "auto"
	if d == "on": return true
	if d == "off": return false
	if not mt.has("startAt") and not mt.has("endAt"): return false
	var simdi := Time.get_unix_time_from_system() * 1000.0
	if mt.has("startAt") and simdi < float(mt.startAt): return false
	if mt.has("endAt") and simdi > float(mt.endAt): return false
	return true

# Yönetici giriş arka planı: sahaGorunum/girisArkaplan (URL ya da data: görsel). null: yok / indirilemedi
# YÖNETİCİ GÖRSELLERİ (saha.html sahaArkaplanDinle): sahaGorunum/{girisArkaplan, oyunArkaplan, logo}. Son görsel cihazda saklanır ve
# açılışta hemen kullanılır; sunucudaki değiştiyse arkada çözülüp yenilenir.
func _gorsel_coz(b: PackedByteArray) -> Texture2D:
	if b.size() < 12: return null
	var img := Image.new(); var ok := false
	if b[0] == 0xFF: ok = img.load_jpg_from_buffer(b) == OK
	elif b[0] == 0x89: ok = img.load_png_from_buffer(b) == OK
	elif b[0] == 0x52: ok = img.load_webp_from_buffer(b) == OK
	return ImageTexture.create_from_image(img) if ok else null

func gorsel_onbellek(alan: String) -> Texture2D:
	var y := "user://gorsel_%s_%s.img" % ["kok" if ONEK == "" else "test", alan]
	return _gorsel_coz(FileAccess.get_file_as_bytes(y)) if FileAccess.file_exists(y) else null

# dönen: yeni görsel, "" (kaldırılmış) ya da null (değişmedi / okunamadı)
func gorsel_guncelle(alan: String):
	if not await _oturum(): return null
	var y := "user://gorsel_%s_%s.img" % ["kok" if ONEK == "" else "test", alan]; var oz := y + ".oz"
	var u = await _oku("sahaGorunum/" + alan)
	if u == null and durum != "hazir": return null
	if not (u is String) or not (u.begins_with("data:image/") or u.begins_with("http")):
		if u == null and FileAccess.file_exists(y): DirAccess.remove_absolute(y); DirAccess.remove_absolute(oz); return ""
		return null
	if FileAccess.file_exists(oz) and FileAccess.file_exists(y) and FileAccess.get_file_as_string(oz) == u.md5_text(): return null
	var b := PackedByteArray()
	if u.begins_with("data:"): b = Marshalls.base64_to_raw(u.substr(u.find(",") + 1))
	else:
		var h := HTTPRequest.new(); h.timeout = 15.0; add_child(h)
		if h.request(u.split("#")[0]) != OK: h.queue_free(); return null
		var r = await h.request_completed; h.queue_free()
		if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200: return null
		b = r[3]
	var t := _gorsel_coz(b)
	if t != null:
		var f := FileAccess.open(y, FileAccess.WRITE); if f: f.store_buffer(b); f.close()
		f = FileAccess.open(oz, FileAccess.WRITE); if f: f.store_string(u.md5_text()); f.close()
	return t

# ───────── KULLANICI KAYDI VE KADRO (adım 6) ─────────
func kayit_oku() -> Dictionary:
	if profil == "" or not await _oturum(): return {}
	var k = await _oku("kullanicilar/" + profil)
	kayit = k if k is Dictionary else {}
	if kayit.has("kadro"):
		var h = await _oku("oyuncuHavuzu")
		havuz = h if h is Dictionary else {}
	return kayit

func benim_takim() -> Dictionary:
	var tid := String(kayit.get("takimId", ""))
	for t in takimlar:
		if t.id == tid: return t
	return {}

func _dizi(v) -> Array:
	if v is Array: return v.duplicate()
	if v is Dictionary:   # Firebase seyrek diziyi nesne olarak döndürebilir: {"0": "id", "3": "id"}
		var en := -1
		for k in v: en = max(en, int(k))
		var a := []; a.resize(en + 1); a.fill("")
		for k in v: a[int(k)] = v[k] if v[k] != null else ""
		return a
	return []

# Ham kadro (saha.html kdIlkDizi/sahaDizi ile aynı): ilk11 her zaman 11 eleman ("" = boş yer), yedek boşluksuz
func kadro_ham() -> Dictionary:
	var kd = kayit.get("kadro", {})
	if not (kd is Dictionary): kd = {}
	var benim := func(id): return id != "" and havuz.get(id) is Dictionary and String(havuz[id].get("sahip", "")) == profil
	var ilk := _dizi(kd.get("ilk11", [])).slice(0, 11).map(func(x): return String(x) if x != null and benim.call(String(x)) else "")
	while ilk.size() < 11: ilk.append("")
	var yed := _dizi(kd.get("yedek", [])).map(func(x): return String(x) if x != null else "").filter(func(x): return benim.call(x) and not ilk.has(x)).slice(0, 7)
	# kadro dışı: sahibi olduğum ama ilk 11'de ve yedekte olmayanlar (güce göre)
	var dis := havuz.keys().filter(func(id): return benim.call(String(id)) and not ilk.has(String(id)) and not yed.has(String(id))).map(func(x): return String(x))
	dis.sort_custom(func(a, b): return float(havuz[a].get("guc", 0)) > float(havuz[b].get("guc", 0)))
	return {"ilk11": ilk, "yedek": yed, "dis": dis}

func kendi_kadro_var() -> bool:
	return kullanici_oturumu and kayit.get("kadro") is Dictionary and not havuz.is_empty()

func dizilis() -> String:
	var d := String(kayit.get("dizilis", ""))
	return d if d in ["4-4-2", "4-3-3", "5-3-2", "4-2-3-1", "4-3-2-1"] else "4-4-2"

func _oyuncu_bilgi(id: String) -> Dictionary:
	var o = havuz.get(id)
	if not (o is Dictionary): return {}
	var fn = o.get("formaNo")
	var no := ""
	if fn is Dictionary and int(fn.get("n", 0)) >= 1 and String(fn.get("u", "")) == String(o.get("sahip", "")): no = str(int(fn.n))
	return {"id": id, "ad": String(o.get("ad", "Oyuncu")), "no": no, "mevki": String(o.get("mevki", "")),
		"guc": int(o.get("guc", 40)), "hiz": float(o.get("hiz", 1.0)), "sut": float(o.get("sut", 1.0)), "pas": float(o.get("pas", 1.0)),
		"kaptan": profil != "" and String(o.get("kaptan", "")) == profil}

# Kullanıcının SAHA kadrosu (oyuncuHavuzu'ndaki kendi oyuncuları); yoksa lig takımının kadrosu
func benim_kadrom() -> Array:
	if kendi_kadro_var():
		var h := kadro_ham()
		var sonuc := []
		for i in 11:
			var b := _oyuncu_bilgi(h.ilk11[i])
			if not b.is_empty(): b["ilk11"] = true; b["yer"] = i; sonuc.append(b)
		for id in h.yedek:
			var b2 := _oyuncu_bilgi(id)
			if not b2.is_empty(): b2["ilk11"] = false; b2["yer"] = -1; sonuc.append(b2)
		if sonuc.size() > 0: return sonuc
	var t := benim_takim()
	return t.get("oyuncular", []) if not t.is_empty() else []

# ───────── YAZMA (adım 7a): saha.html ile aynı yollar, tek atomik çok-yollu güncelleme ─────────
func _guncelle(g: Dictionary) -> bool:
	if durum == "ornek": return true   # yerel deneme: ağ yok
	if not await _oturum(): return false
	var h := HTTPRequest.new(); h.timeout = 12.0; add_child(h)
	var govde := {}
	for k in g: govde[k] = g[k]
	if h.request("%s/%s.json?auth=%s" % [DB, ONEK.trim_suffix("/"), _id_token], ["Content-Type: application/json"], HTTPClient.METHOD_PATCH, JSON.stringify(govde)) != OK:
		h.queue_free(); return false
	var r = await h.request_completed
	h.queue_free()
	return r[0] == HTTPRequest.RESULT_SUCCESS and r[1] >= 200 and r[1] < 300

# saha.html kadroYer: değişiklik anında yazılır (Kaydet düğmesi yok)
func kadro_yaz(ilk11: Array, yedek: Array) -> bool:
	if not kendi_kadro_var(): return false
	var k := "kullanicilar/%s/kadro/" % profil
	var ok: bool = await _guncelle({k + "ilk11": ilk11, k + "yedek": yedek})
	if ok:
		var kd = kayit.get("kadro", {}); if not (kd is Dictionary): kd = {}
		kd["ilk11"] = ilk11.duplicate(); kd["yedek"] = yedek.duplicate(); kayit["kadro"] = kd
		kadro_tabloya_yaz_zamanla()
	return ok

# saha.html dizilisSec
func dizilis_yaz(ad_: String) -> bool:
	if profil == "": return false
	var ok: bool = await _guncelle({"kullanicilar/%s/dizilis" % profil: ad_})
	if ok: kayit["dizilis"] = ad_; kadro_tabloya_yaz_zamanla()
	return ok

# saha.html kaptanYap: takımda tek kaptan; aynı oyuncuya tekrar basmak bandı çıkarır
func kaptan_yaz(id: String) -> bool:
	var o = havuz.get(id)
	if not (o is Dictionary) or String(o.get("sahip", "")) != profil: return false
	var eski := ""
	for k in havuz:
		var x = havuz[k]
		if x is Dictionary and String(x.get("sahip", "")) == profil and String(x.get("kaptan", "")) == profil: eski = k; break
	var kaldir := String(o.get("kaptan", "")) == profil
	var g := {}
	if eski != "" and eski != id: g["oyuncuHavuzu/%s/kaptan" % eski] = null
	g["oyuncuHavuzu/%s/kaptan" % id] = null if kaldir else profil
	var ok: bool = await _guncelle(g)
	if ok:
		if eski != "" and eski != id: havuz[eski].erase("kaptan")
		if kaldir: o.erase("kaptan")
		else: o["kaptan"] = profil
		kadro_tabloya_yaz_zamanla()
	return ok

# ───────── FORMA (adım 7b): saha.html formaKaydet / formaSifirla ─────────
func _yaz(yol: String, deger, yontem := HTTPClient.METHOD_PUT) -> bool:
	if durum == "ornek": return true
	if not await _oturum(): return false
	var h := HTTPRequest.new(); h.timeout = 12.0; add_child(h)
	if h.request("%s/%s%s.json?auth=%s" % [DB, ONEK, yol, _id_token], ["Content-Type: application/json"], yontem, JSON.stringify(deger) if deger != null else "") != OK:
		h.queue_free(); return false
	var r = await h.request_completed
	h.queue_free()
	return r[0] == HTTPRequest.RESULT_SUCCESS and r[1] >= 200 and r[1] < 300

# Düzenlenecek forma: kayıtlı tasarım varsa o, yoksa lig renkleri (saha.html _formaTaslakKur)
func forma_taslak() -> Dictionary:
	var t := benim_takim()
	if t.is_empty(): return {}
	var lig: Dictionary = t.lig_kit
	var k: Dictionary = t.get("kayitli_forma", {})
	var sonuc := {}
	for yan in ["ic", "dep"]:
		var kk: Dictionary = k.get(yan, {}) if k.get(yan) is Dictionary else {}
		sonuc[yan] = {"a": _hex(kk.get("a", lig[yan].a), lig[yan].a), "b": _hex(kk.get("b", lig[yan].b), lig[yan].b),
			"desen": String(kk.get("desen", lig[yan].desen)), "sort": _hex(kk.get("sort", lig[yan].sort), lig[yan].sort)}
	sonuc["kayitli"] = not k.is_empty()
	return sonuc

func forma_yaz(ic: Dictionary, dep: Dictionary) -> bool:
	var t := benim_takim()
	if t.is_empty() or profil == "": return false
	var v := {"ic": ic, "dep": dep, "sort": ic.sort, "uid": profil, "ad": String(kayit.get("ad", "")).substr(0, 40), "ts": Time.get_unix_time_from_system() * 1000.0}
	var ok: bool = await _yaz("sahaFormalar/" + t.id, v)
	if ok: _forma_yerelde(t, v)
	return ok

func forma_sil() -> bool:
	var t := benim_takim()
	if t.is_empty(): return false
	var ok: bool = await _yaz("sahaFormalar/" + t.id, null, HTTPClient.METHOD_DELETE)
	if ok: _forma_yerelde(t, {})
	return ok

func _forma_yerelde(t: Dictionary, v: Dictionary):
	t["kayitli_forma"] = v.duplicate(true)
	var lig: Dictionary = t.lig_kit
	var ic: Dictionary = v.get("ic", lig.ic); var dp: Dictionary = v.get("dep", lig.dep)
	t["ic"] = Color.html(ic.a); t["ic2"] = Color.html(ic.b); t["ic_desen"] = ic.desen; t["sort"] = Color.html(ic.sort)
	t["dep"] = Color.html(dp.a); t["dep2"] = Color.html(dp.b); t["dep_desen"] = dp.desen; t["sort_dep"] = Color.html(dp.sort)

# ───────── PUAN TABLOSU KADRO EŞİTLEME (saha.html sahaKadroTabloyaYaz) ─────────
var _esitle_sayac := 0
func kadro_tabloya_yaz_zamanla():
	_esitle_sayac += 1
	var benim := _esitle_sayac
	await get_tree().create_timer(1.2).timeout   # art arda değişikliklerde tek yazım (saha.html 1200 ms)
	if benim == _esitle_sayac: await kadro_tabloya_yaz()

var son_squad := {}   # test/teşhis için son üretilen squad
func kadro_tabloya_yaz() -> bool:
	if lig_id == "" or profil == "" or not kendi_kadro_var(): return false
	var tid := String(kayit.get("takimId", ""))
	var t = ham_takimlar.get(tid)
	if tid == "" or not (t is Dictionary): return false
	var kd: Dictionary = kayit.get("kadro", {})
	if KadroEsitle.ilk_dizi(kd).filter(func(x): return x != "").is_empty() or havuz.is_empty(): return false
	var sq: Dictionary = KadroEsitle.squad_kur(KadroEsitle.uygun_kadro(kd, havuz), havuz, t.get("squad"), profil, dizilis())
	son_squad = sq
	if sq.starting.is_empty(): return false
	var diz = dizilis() if String(kayit.get("dizilis", "")) in KadroEsitle.TABLO_DIZILIS else null
	var yeni: String = KadroEsitle.kanonik(sq) + "|" + (diz if diz != null else "")
	var mevcut: String = KadroEsitle.kanonik(t.get("squad", {})) + "|" + (String(t.get("formation", "")) if diz != null else "")
	if String(t.get("squadKaynak", "")) == "saha" and yeni == mevcut: return true
	if yeni == _son_squad_yazim: return true
	_son_squad_yazim = yeni
	var kok := "sahaVeri/leagues/%s/teams/%s/" % [lig_id, tid]
	var g := {kok + "squad": sq, kok + "squadKaynak": "saha"}
	if String(t.get("squadKaynak", "")) != "saha" and t.get("squadGercek") == null and KadroEsitle.tum(t.get("squad")).size() > 0: g[kok + "squadGercek"] = t.squad
	if diz != null: g[kok + "formation"] = diz
	var ok: bool = await _guncelle(g)
	if ok:
		t["squad"] = sq; t["squadKaynak"] = "saha"
		if diz != null: t["formation"] = diz
	else:
		_son_squad_yazim = ""
	return ok

# ───────── TRANSFER (adım 7c-1): saha.html oyuncuSatinAl / _oyuncuSatOnayli / satisIptal / satisIlanlariniTamamla /
#           baslangicOyuncusuCikar / transferAkisYaz — aynı yollar, aynı tek atomik yazım ─────────
const SATIS_SURE_MS := 3600000.0      # SAHA_SATIS_SURE_MS: 1 saat
const KADRO_EN_AZ := 18               # SAHA_KADRO_EN_AZ: 11 ilk + 7 yedek
const PUSH_HARF := "-0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ_abcdefghijklmnopqrstuvwxyz"
var _push_son := 0.0
var _push_rnd := []

static func simdi_ms() -> float:
	return floor(Time.get_unix_time_from_system() * 1000.0)

# Firebase push anahtarı (zaman sıralı, 20 karakter) — sahaTransferAkis ve harcamaKayit için
func push_anahtar() -> String:
	var t := simdi_ms()
	var ayni := t == _push_son
	_push_son = t
	var s := ""
	var tt := int(t)
	for i in 8:
		s = PUSH_HARF[tt % 64] + s; tt = tt / 64
	if not ayni or _push_rnd.size() != 12:
		_push_rnd = []
		for i in 12: _push_rnd.append(randi() % 64)
	else:
		var i := 11
		while i >= 0 and _push_rnd[i] == 63: _push_rnd[i] = 0; i -= 1
		if i >= 0: _push_rnd[i] += 1
	for i in 12: s += PUSH_HARF[_push_rnd[i]]
	return s

static func sv_artir(n: float) -> Dictionary: return {".sv": {"increment": n}}
const SV_ZAMAN := {".sv": "timestamp"}

func tazele_ekonomi() -> bool:
	if profil == "" or not await _oturum(): return false
	var k = await _oku("kullanicilar/" + profil)
	var h = await _oku("oyuncuHavuzu")
	if k is Dictionary: kayit = k
	if h is Dictionary: havuz = h
	return k is Dictionary and h is Dictionary

func askida() -> Dictionary:
	var a = kayit.get("askida")
	if a is Dictionary and (float(a.get("bitis", -1)) == 0.0 or float(a.get("bitis", 0)) > simdi_ms()): return a
	return {}

static func katilim_kaybi(fiyat, guc) -> int:   # sahaKatilimKaybi
	var f: float = max(0.0, float(fiyat if fiyat != null else 0))
	var g0 := float(guc) if guc != null and float(guc) != 0.0 else 50.0   # JS: Number(guc) || 50
	var g: float = clamp(g0, 1.0, 99.0)
	var k: float = 75.0 + 25.0 * min(1.0, f / 2000.0) - 25.0 * ((g - 50.0) / 49.0)
	return int(round(clamp(k, 50.0, 100.0)))

static func satis_ilani(o) -> Dictionary:   # satisIlaniniOku
	var i = o.get("satisIlan") if o is Dictionary else null
	if not (i is Dictionary) or i.get("bitis") == null or float(i.bitis) == 0.0: return {}
	return {"fiyat": max(0.0, float(i.get("fiyat", 0))), "bitis": float(i.bitis), "kalan": float(i.bitis) - simdi_ms()}

static func satis_fiyati(o) -> int:   # satisFiyati
	if not (o is Dictionary) or o.get("baslangic", false): return 0
	var alis: float = max(0.0, float(o.get("alisFiyat", 0)))
	if alis == 0.0: return 0
	var mac := float(o.get("macSayisi", 0))
	if o.get("katilimKaybi") != null:
		var taban: float = max(0.0, alis - float(o.katilimKaybi))
		if mac == 0.0: return int(taban)
		var ort := float(o.get("puanToplam", 0)) / mac
		return int(round(taban * clamp(1.0 + (ort - 6.0) * 0.15, 0.35, 1.8)))
	return -1   # eski kural: aşağıdaki _satis_fiyati_eski

func satis_degeri(o) -> int:
	var v := satis_fiyati(o)
	return v if v >= 0 else satis_fiyati_eski(o)

func satis_fiyati_eski(o) -> int:   # katilimKaybi olmayan eski alımlar — saha.html satisFiyati'nın kalan kısmı
	var alis: float = max(0.0, float(o.get("alisFiyat", 0)))
	var mac := float(o.get("macSayisi", 0))
	if mac == 0.0: return int(round(alis * 0.85))
	var ort := float(o.get("puanToplam", 0)) / mac
	return int(round(alis * clamp(1.0 + (ort - 6.0) * 0.15, 0.35, 1.8)))   # maç varsa 0,85 YOK (saha.html ile aynı)

func kalan_oyuncu() -> int:   # sahaKalanOyuncu
	var n := 0
	for id in havuz:
		var o = havuz[id]
		if o is Dictionary and String(o.get("sahip", "")) == profil and satis_ilani(o).is_empty(): n += 1
	return n

func satis_kilitli() -> bool: return kalan_oyuncu() <= KADRO_EN_AZ

func _sonuc(ok: bool, m: String) -> Dictionary: return {"ok": ok, "mesaj": m}

func satin_al(id: String) -> Dictionary:
	if not askida().is_empty(): return _sonuc(false, "Hesabın SAHA'da askıda")
	await tazele_ekonomi()
	var o = havuz.get(id)
	if not (o is Dictionary) or not kendi_kadro_var(): return _sonuc(false, "Oyuncu bulunamadı")
	if o.get("sahip") != null and String(o.sahip) != "": return _sonuc(false, "Bu oyuncu başka bir takımla anlaştı")
	if not o.get("satista", false): return _sonuc(false, "Bu oyuncu şu an satışta değil")
	var a = o.get("artirma")
	if a is Dictionary and a.get("bitis") != null and a.get("durum") == null: return _sonuc(false, "Bu oyuncu açık artırmada")
	var fiyat := float(o.get("fiyat", 0)); var para := float(kayit.get("para", 0))
	if para < fiyat: return _sonuc(false, "Paran yetmiyor: %d SL gerekli, bakiyen %d SL" % [fiyat, para])
	var P := "oyuncuHavuzu/%s/" % id
	var g := {P + "sahip": profil, P + "alisTs": simdi_ms(), P + "alisFiyat": fiyat, P + "katilimKaybi": katilim_kaybi(fiyat, o.get("guc")),
		P + "satista": false, P + "maclar": null, P + "macSayisi": 0, P + "puanToplam": 0,
		"kullanicilar/%s/para" % profil: sv_artir(-fiyat),
		"kullanicilar/%s/harcamaKayit/%s" % [profil, push_anahtar()]: {"tur": "alis", "tutar": fiyat, "oyuncu": String(o.get("ad", "")).substr(0, 40), "ts": simdi_ms()}}
	if not await _guncelle(g): return _sonuc(false, "İşlem başarısız; para düşmedi")
	await tazele_ekonomi()
	transfer_akis_yaz("alis", o, fiyat)
	return _sonuc(true, "%s ile sözleşme imzalandı" % String(o.get("ad", "")))

func satisa_cikar(id: String) -> Dictionary:
	if not askida().is_empty(): return _sonuc(false, "Hesabın SAHA'da askıda")
	var o = havuz.get(id)
	if not (o is Dictionary) or String(o.get("sahip", "")) != profil or not satis_ilani(o).is_empty(): return _sonuc(false, "Oyuncu satışa çıkarılamaz")
	if o.get("baslangic", false): return await baslangic_cikar(id)
	if satis_kilitli(): return _sonuc(false, "Kadronda %d oyuncu var; en az %d gerekir" % [kalan_oyuncu(), KADRO_EN_AZ])
	var fiyat := satis_degeri(o)
	var ok: bool = await _guncelle({"oyuncuHavuzu/%s/satisIlan" % id: {"fiyat": fiyat, "bitis": simdi_ms() + SATIS_SURE_MS, "sahip": profil}})
	if ok: await tazele_ekonomi()
	return _sonuc(ok, ("%s satışta · %d SL · 1 saat" % [String(o.get("ad", "")), fiyat]) if ok else "Satışa çıkarılamadı")

func satis_iptal(id: String) -> Dictionary:
	var o = havuz.get(id)
	if not (o is Dictionary) or String(o.get("sahip", "")) != profil or satis_ilani(o).is_empty(): return _sonuc(false, "İlan yok")
	var ok: bool = await _yaz("oyuncuHavuzu/%s/satisIlan" % id, null, HTTPClient.METHOD_DELETE)
	if ok: await tazele_ekonomi()
	return _sonuc(ok, ("%s satıştan çekildi" % String(o.get("ad", ""))) if ok else "İptal edilemedi")

func _gecmis_sil(g: Dictionary, id: String):
	var P := "oyuncuHavuzu/%s/" % id
	g[P + "sahip"] = null; g[P + "alisTs"] = null; g[P + "satista"] = false
	for a in ["maclar", "alisFiyat", "katilimKaybi"]: g[P + a] = null
	g[P + "macSayisi"] = 0; g[P + "puanToplam"] = 0

func _kadrodan_cikar(g: Dictionary, id: String):
	var h := kadro_ham()
	g["kullanicilar/%s/kadro/ilk11" % profil] = h.ilk11.map(func(x): return "" if x == id else x)
	g["kullanicilar/%s/kadro/yedek" % profil] = h.yedek.filter(func(x): return x != id)

func baslangic_cikar(id: String) -> Dictionary:
	var o = havuz.get(id)
	if not (o is Dictionary) or String(o.get("sahip", "")) != profil: return _sonuc(false, "Oyuncu bulunamadı")
	if satis_kilitli(): return _sonuc(false, "Kadronda %d oyuncu var; en az %d gerekir" % [kalan_oyuncu(), KADRO_EN_AZ])
	var g := {}
	_gecmis_sil(g, id); _kadrodan_cikar(g, id)
	var ok: bool = await _guncelle(g)
	if ok: await tazele_ekonomi(); kadro_tabloya_yaz_zamanla()
	return _sonuc(ok, ("%s kadrodan çıktı" % String(o.get("ad", ""))) if ok else "İşlem başarısız")

# Süresi dolan kendi ilanlarımı tamamla (sunucu işi yok: satış, sahibi uygulamayı açınca tamamlanır)
var _tamamlandi := {}
func satislari_tamamla() -> int:
	if profil == "" or not kendi_kadro_var(): return 0
	var n := 0
	for id in havuz.keys():
		var o = havuz[id]
		if not (o is Dictionary) or String(o.get("sahip", "")) != profil: continue
		var ilan := satis_ilani(o)
		if ilan.is_empty() or ilan.kalan > 0 or _tamamlandi.get(id, false): continue
		_tamamlandi[id] = true
		var alis_once := float(o.get("alisFiyat", 0)); var kopya := {"ad": o.get("ad", ""), "mevki": o.get("mevki", ""), "guc": o.get("guc", 0)}
		var g := {}
		_gecmis_sil(g, id); g["oyuncuHavuzu/%s/satisIlan" % id] = null
		if ilan.fiyat > 0:
			g["kullanicilar/%s/para" % profil] = sv_artir(ilan.fiyat)
			g["kullanicilar/%s/paraKanit" % profil] = {"tur": "satis", "ref": String(id), "tutar": ilan.fiyat, "ts": SV_ZAMAN}
		g["kullanicilar/%s/harcamaKayit/%s" % [profil, push_anahtar()]] = {"tur": "satis", "tutar": ilan.fiyat, "oyuncu": String(o.get("ad", "")).substr(0, 40), "ts": simdi_ms()}
		_kadrodan_cikar(g, id)
		if await _guncelle(g):
			n += 1
			transfer_akis_yaz("satis", kopya, ilan.fiyat, alis_once)
		else:
			_tamamlandi[id] = false
	if n > 0: await tazele_ekonomi(); kadro_tabloya_yaz_zamanla()
	return n

func transfer_akis_yaz(tur: String, o: Dictionary, tutar: float, alis := 0.0):
	var mevki := ""
	for c in String(o.get("mevki", "")): if not c.is_valid_int(): mevki += c
	await _yaz("sahaTransferAkis/" + push_anahtar(), {"tur": tur, "kim": String(kayit.get("ad", "Oyuncu")).substr(0, 40), "oyuncu": String(o.get("ad", "")).substr(0, 40),
		"mevki": mevki, "guc": float(o.get("guc", 0)), "tutar": tutar, "alis": alis, "ts": SV_ZAMAN})

func piyasa_oku() -> Array:
	if durum == "ornek": return []
	if not await _oturum(): return []
	var v = await _istek('%s/%ssahaTransferAkis.json?orderBy="$key"&limitToLast=60&auth=%s' % [DB, ONEK, _id_token])
	if not (v is Dictionary): return []
	var l: Array = v.values().filter(func(x): return x is Dictionary and x.get("ts") != null)
	l.sort_custom(func(a, b): return float(a.ts) > float(b.ts))
	return l

# ───────── AÇIK ARTIRMA (adım 7c-2): saha.html artirmaAktif / _artirmaMin / artirmaTeklif / _artirmaSonuclandir /
#           _artirmaOdemeTahsil / artirmaDenetle — kimse başkasının parasına yazmaz ─────────
static func artirma_aktif(o) -> bool:
	if not (o is Dictionary): return false
	var a = o.get("artirma")
	return a is Dictionary and a.get("bitis") != null and float(a.bitis) != 0.0 and a.get("durum") == null \
		and (o.get("sahip") == null or String(o.sahip) == "") and o.get("satista", false) == true

static func artirma_min(o: Dictionary) -> float:
	var a: Dictionary = o.get("artirma", {}); var t = a.get("teklif")
	if t is Dictionary and float(t.get("tutar", 0)) > 0: return float(t.tutar) + max(1.0, float(a.get("adim", 1)))
	return max(0.0, float(a.get("bas", 0)))

# Teklif veren takımlar: her takımın en yüksek teklifi, büyükten küçüğe
static func artirma_teklifciler(o: Dictionary) -> Array:
	var a: Dictionary = o.get("artirma", {}) if o.get("artirma") is Dictionary else {}
	var g = a.get("gecmis", {}); var en := {}
	if g is Dictionary:
		for k in g:
			var t = g[k]
			if not (t is Dictionary) or String(t.get("u", "")) == "": continue
			if not en.has(t.u) or float(t.get("tutar", 0)) > en[t.u].tutar: en[t.u] = {"u": t.u, "ad": String(t.get("ad", "Takım")), "tutar": float(t.get("tutar", 0)), "ts": float(t.get("ts", 0))}
	var t0 = a.get("teklif")
	if t0 is Dictionary and String(t0.get("u", "")) != "" and (not en.has(t0.u) or float(t0.get("tutar", 0)) >= en[t0.u].tutar):
		en[t0.u] = {"u": t0.u, "ad": String(t0.get("ad", "Takım")), "tutar": float(t0.get("tutar", 0)), "ts": float(t0.get("ts", 0))}
	var l := en.values()
	l.sort_custom(func(x, y): return x.tutar > y.tutar or (x.tutar == y.tutar and x.ts < y.ts))
	return l

static func artirma_kalan(o: Dictionary) -> String:
	var ms: float = max(0.0, float(o.artirma.get("bitis", 0)) - simdi_ms())
	if ms <= 0: return "sonuçlanıyor"
	var dk := int(ms / 60000.0); var sa := dk / 60; var gn := sa / 24
	if gn > 0: return "%dg %dsa" % [gn, sa % 24]
	if sa > 0: return "%dsa %ddk" % [sa, dk % 60]
	if dk > 0: return "%ddk %dsn" % [dk, int(ms / 1000.0) % 60]
	return "%dsn" % int(ms / 1000.0)

func _takim_adim() -> String:
	var t := benim_takim()
	if not t.is_empty() and String(t.get("ad", "")) != "": return String(t.ad)
	return String(kayit.get("takimAd", kayit.get("ad", "Takım")))

# Ham istek: [kod, başlıklar, gövde(çözülmüş)]
func _istek_ham(url: String, basliklar: PackedStringArray, yontem := HTTPClient.METHOD_GET, govde := "") -> Array:
	var h := HTTPRequest.new(); h.timeout = 12.0; add_child(h)
	if h.request(url, basliklar, yontem, govde) != OK: h.queue_free(); return [0, PackedStringArray(), null]
	var r = await h.request_completed
	h.queue_free()
	if r[0] != HTTPRequest.RESULT_SUCCESS: return [0, PackedStringArray(), null]
	return [r[1], r[2], JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())]

static func _etag(basliklar: PackedStringArray) -> String:
	for b in basliklar:
		if b.to_lower().begins_with("etag:"): return b.substr(5).strip_edges()
	return ""

# Firebase transaction karşılığı: oku → f(değer) → ETag koşullu yaz; arada değişirse yeniden dener. f null dönerse vazgeçilir. Dönen: [yazıldı mı, değer]
func islem(yol: String, f: Callable) -> Array:
	if durum == "ornek" or not await _oturum(): return [false, null]
	var url := "%s/%s%s.json?auth=%s" % [DB, ONEK, yol, _id_token]
	for d in 6:
		var g: Array = await _istek_ham(url, PackedStringArray(["X-Firebase-ETag: true"])); if g[0] != 200: return [false, null]
		var y = f.call(g[2]); if y == null: return [false, g[2]]
		var r: Array = await _istek_ham(url, PackedStringArray(["Content-Type: application/json", "if-match: " + _etag(g[1])]), HTTPClient.METHOD_PUT, JSON.stringify(y))
		if r[0] == 200: return [true, y]
		if r[0] != 412: return [false, null]
	return [false, null]

# saha.html artirmaTeklif: Firebase transaction'ın REST karşılığı — ETag ile koşullu yazım; arada daha yüksek teklif gelirse reddedilir
func artirma_teklif(id: String, tutar: float) -> Dictionary:
	if not askida().is_empty(): return _sonuc(false, "Hesabın SAHA'da askıda")
	await tazele_ekonomi()
	var o = havuz.get(id)
	if not artirma_aktif(o): return _sonuc(false, "Açık artırma sona erdi")
	if simdi_ms() >= float(o.artirma.bitis): return _sonuc(false, "Açık artırma sona erdi")
	var min_t := artirma_min(o)
	tutar = floor(tutar)
	if tutar < min_t: return _sonuc(false, "Teklif en az %d SL olmalı" % min_t)
	if tutar > float(kayit.get("para", 0)): return _sonuc(false, "Teklif bakiyeni aşamaz")
	if durum == "ornek": return _sonuc(true, "(yerel) %d SL teklif" % tutar)
	if not await _oturum(): return _sonuc(false, "Bağlantı sorunu")
	var adim: float = max(1.0, float(o.artirma.get("adim", 1)))
	var url := "%s/%soyuncuHavuzu/%s/artirma/teklif.json?auth=%s" % [DB, ONEK, id, _id_token]
	var ad := _takim_adim().substr(0, 40)
	for deneme in 3:
		var g: Array = await _istek_ham(url, PackedStringArray(["X-Firebase-ETag: true"]))
		if g[0] != 200: return _sonuc(false, "Teklif verilemedi")
		var cur = g[2]
		if cur is Dictionary and float(cur.get("tutar", 0)) + adim > tutar: return _sonuc(false, "Daha yüksek bir teklif geldi, yeniden dene")
		var yeni := {"u": profil, "ad": ad, "tutar": tutar, "ts": simdi_ms()}
		var y: Array = await _istek_ham(url, PackedStringArray(["Content-Type: application/json", "if-match: " + _etag(g[1])]), HTTPClient.METHOD_PUT, JSON.stringify(yeni))
		if y[0] == 200:
			await _yaz("oyuncuHavuzu/%s/artirma/gecmis/%s" % [id, push_anahtar()], {"u": profil, "ad": ad, "tutar": tutar, "ts": simdi_ms()})
			_art_onde[id] = true
			await tazele_ekonomi()
			return _sonuc(true, "%s için %d SL teklif verildi" % [String(o.get("ad", "")), tutar])
		if y[0] != 412: return _sonuc(false, "Teklif reddedildi (bakiye, süre ya da en az tutar)")
		# 412: arada değişti → yeniden oku, tekrar dene
	return _sonuc(false, "Daha yüksek bir teklif geldi, yeniden dene")

var _art_isleniyor := {}
var _art_tahsil := {}
var _art_onde := {}

func _artirma_sonuclandir(id: String) -> String:
	var o = havuz.get(id)
	if not (o is Dictionary) or not (o.get("artirma") is Dictionary) or o.artirma.get("durum") != null or (o.get("sahip") != null and String(o.sahip) != ""): return ""
	if _art_isleniyor.get(id, false): return ""
	var a: Dictionary = o.artirma; var t = a.get("teklif"); var eski := String(a.get("eskiSahip", "")) if a.get("eskiSahip") != null else ""
	var ben_kazanan: bool = t is Dictionary and String(t.get("u", "")) == profil
	var ben_satici: bool = eski != "" and eski == profil
	var P := "oyuncuHavuzu/%s/" % id
	var iade := {P + "sahip": eski, P + "satista": false, P + "artirma/durum": "iade"}
	_art_isleniyor[id] = true
	var sonuc := ""
	if not (t is Dictionary) or String(t.get("u", "")) == "" or not (float(t.get("tutar", 0)) > 0):
		if eski != "":
			if ben_satici and await _guncelle(iade): sonuc = "iade"
		elif await _yaz(P + "artirma/durum", "teklifsiz"): sonuc = "teklifsiz"
		_art_isleniyor[id] = false
		return sonuc
	if not ben_kazanan and not ben_satici: _art_isleniyor[id] = false; return ""   # üçüncü kişiler dokunmaz
	var para_k = await _oku("kullanicilar/%s/para" % String(t.u))
	var para := float(para_k) if para_k != null else 0.0
	var tutar := float(t.tutar)
	if para < tutar:
		if ben_satici: sonuc = "iade" if await _guncelle(iade) else ""
		elif ben_kazanan and eski == "": sonuc = "yetersiz" if await _yaz(P + "artirma/durum", "yetersiz") else ""
		_art_isleniyor[id] = false
		return sonuc
	if not ben_kazanan: _art_isleniyor[id] = false; return ""   # satıcı kazananın gelmesini bekler
	var g := {P + "sahip": profil, P + "alisTs": simdi_ms(), P + "alisFiyat": tutar, P + "katilimKaybi": katilim_kaybi(tutar, o.get("guc")),
		P + "satista": false, P + "maclar": null, P + "macSayisi": 0, P + "puanToplam": 0, P + "artirma/durum": "satildi",
		"kullanicilar/%s/para" % profil: sv_artir(-tutar),
		"kullanicilar/%s/harcamaKayit/%s" % [profil, push_anahtar()]: {"tur": "artirma", "tutar": tutar, "oyuncu": String(o.get("ad", "")).substr(0, 40), "ts": simdi_ms()}}
	if eski != "" and eski != profil: g[P + "artirma/odeme"] = {"u": eski, "tutar": tutar, "durum": "bekliyor", "ts": simdi_ms()}
	if await _guncelle(g):
		transfer_akis_yaz("alis", o, tutar)
		sonuc = "kazandin:%s:%d" % [String(o.get("ad", "")), tutar]
	_art_isleniyor[id] = false
	return sonuc

# Satıcının ödemesi: kazanan sonuçlandırınca bırakılan kaydı satıcı kendisi tahsil eder (bir kez)
func _artirma_odeme_tahsil(id: String) -> String:
	var o = havuz.get(id)
	var od = o.artirma.get("odeme") if o is Dictionary and o.get("artirma") is Dictionary else null
	if not (od is Dictionary) or String(od.get("u", "")) != profil or od.get("durum") != "bekliyor": return ""
	if _art_tahsil.get(id, false): return ""
	_art_tahsil[id] = true
	var d = await _oku("oyuncuHavuzu/%s/artirma/odeme/durum" % id)
	if d != "bekliyor": return ""
	var tutar := float(od.get("tutar", 0))
	var g := {"oyuncuHavuzu/%s/artirma/odeme/durum" % id: "odendi", "kullanicilar/%s/para" % profil: sv_artir(tutar),
		"kullanicilar/%s/paraKanit" % profil: {"tur": "artirma", "ref": String(id), "tutar": tutar, "ts": SV_ZAMAN},
		"kullanicilar/%s/satisKayit/%s" % [profil, push_anahtar()]: {"tur": "artirma", "tutar": tutar, "oyuncu": String(o.get("ad", "")).substr(0, 40), "ts": simdi_ms()}}
	if await _guncelle(g): return "satildi:%s:%d" % [String(o.get("ad", "")), tutar]
	_art_tahsil[id] = false
	return ""

# 5 sn'de bir (saha.html artirmaDenetle): bildirim metinleri döner
func artirma_denetle() -> Array:
	var bildirim := []
	if profil == "" or durum == "ornek": return bildirim
	for id in havuz.keys():
		var o = havuz[id]
		if not (o is Dictionary) or not (o.get("artirma") is Dictionary): continue
		if o.artirma.get("durum") != null:
			if o.artirma.get("odeme") != null:
				var r := await _artirma_odeme_tahsil(id)
				if r != "": var p := r.split(":"); bildirim.append("⚖ %s açık artırmada satıldı: +%s SL" % [p[1], p[2]])
			continue
		if o.get("sahip") != null and String(o.sahip) != "": continue
		var t = o.artirma.get("teklif")
		if simdi_ms() >= float(o.artirma.get("bitis", 0)) + 1500.0:
			var r2 := await _artirma_sonuclandir(id)
			if r2.begins_with("kazandin"): var p2 := r2.split(":"); bildirim.append("⚖ Açık artırmayı kazandın: %s (%s SL)" % [p2[1], p2[2]])
		if t is Dictionary and String(t.get("u", "")) == profil: _art_onde[id] = true
		elif _art_onde.get(id, false) and t is Dictionary:
			_art_onde[id] = false; bildirim.append("⚖ %s için teklifin geçildi: %d SL" % [String(o.get("ad", "")), float(t.get("tutar", 0))])
	return bildirim

# ───────── OYUNCU GELİŞİMİ (adım 12a; saha.html GELISIM / sahaGelisimEkle / gelisimAntrenman) ─────────
var gelisim_ayar := {"max": 10, "xpGuc": 100}

# Maç süresi (gerçek dakika) — yönetici mod başına belirler (saha.html sahaModSuresiDk)
var _mod_sure := {}
const MOD_SURE_VARSAYILAN := {"lig": 10, "arkadas": 6, "rastgele": 6, "hizli": 5}
func mod_suresi(tur: String) -> int:
	var x := int(_mod_sure.get(tur, 0)); return x if x >= 2 and x <= 90 else MOD_SURE_VARSAYILAN.get(tur, 5)

func gelisim_ayar_oku():
	if durum == "ornek" or not await _oturum(): return
	for k in [["lig", "sahaMacSuresiDk"], ["arkadas", "sahaArkadasSuresiDk"], ["rastgele", "sahaRastgeleSuresiDk"], ["hizli", "sahaHizliSuresiDk"]]:
		var sv = await _oku("globalAdminSettings/" + k[1])
		if sv is float or sv is int or (sv is String and sv.is_valid_float()): _mod_sure[k[0]] = int(float(sv))
	var v = await _oku("globalAdminSettings/sahaGelisim")
	if v is Dictionary:
		var m = v.get("max"); var x = float(v.get("xpGuc", 100))
		gelisim_ayar = {"max": clampi(int(round(float(m))), 0, 40) if m != null else 10, "xpGuc": int(round(x)) if x >= 20 and x <= 2000 else 100}

# harita: havuz kimliği → eklenecek XP; yalnız sahibi olunan oyunculara yazılır
func gelisim_ekle(harita: Dictionary, _neden := ""):
	if profil == "" or not (int(gelisim_ayar.max) > 0): return
	var g := {}
	for id in harita:
		var o = havuz.get(id)
		var ek := clampi(int(round(float(harita[id]))), 0, 200)
		if not (o is Dictionary) or String(o.get("sahip", "")) != profil or ek <= 0: continue
		var yeni: float = preload("res://scripts/nitelik.gd").gelisim_xp(o) + ek
		g["oyuncuHavuzu/%s/gelisim" % id] = {"u": profil, "xp": yeni}
		o["gelisim"] = {"u": profil, "xp": yeni}   # iyimser
	if g.is_empty() or durum == "ornek": return
	await _guncelle(g)

# Antrenman başarısı: oyuncuya +3 XP, günde en çok 60
func gelisim_antrenman(id: String):
	if id == "" or not (int(gelisim_ayar.max) > 0): return
	var gun := Time.get_date_string_from_system()
	var k = {}
	if FileAccess.file_exists("user://gelisim_gun.json"): k = JSON.parse_string(FileAccess.get_file_as_string("user://gelisim_gun.json"))
	if not (k is Dictionary) or k.get("gun") != gun: k = {"gun": gun, "top": 0}
	if int(k.top) >= 60: return
	k.top = int(k.top) + 3
	var f := FileAccess.open("user://gelisim_gun.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(k)); f.close()
	gelisim_ekle({id: 3}, "antrenman")


# _takimFormu: takımın son 5 oynanmış lig maçı → moral tabanı -0,6..0,6
func takim_formu(tid: String) -> float:
	if tid == "" or fikstur.is_empty(): return 0.0
	var l := []
	for k in fikstur:
		var m = fikstur[k]
		if m is Dictionary and m.get("played", false) and (String(m.get("homeId", "")) == tid or String(m.get("awayId", "")) == tid): l.append(m)
	l.sort_custom(_fikstur_sira)
	l = l.slice(0, 5)
	if l.is_empty(): return 0.0
	var t := 0
	for m in l:
		var h := int(m.get("homeGoals", 0)); var a := int(m.get("awayGoals", 0))
		var ev_mi: bool = String(m.homeId) == tid
		var ben: int = h if ev_mi else a; var o: int = a if ev_mi else h
		t += 1 if ben > o else (-1 if ben < o else 0)
	return clamp(t / 5.0 * 0.6, -0.6, 0.6)

func _fikstur_sira(a, b) -> bool:
	var wa := float(a.get("week", 0)); var wb := float(b.get("week", 0))
	if wa != wb: return wa > wb
	return String(a.get("date", "")) > String(b.get("date", ""))

# sahaGuncelKond: maçlar arası yorgunluk; saatte 6 puan toparlanır, en az 55
func guncel_kond(o) -> float:
	if not (o is Dictionary): return 100.0
	var y = o.get("yorgun")
	if not (y is Dictionary) or y.get("k") == null: return 100.0
	var saat: float = max(0.0, (simdi_ms() - float(y.get("ts", 0))) / 3.6e6)
	return round(min(100.0, max(55.0, float(y.k) + saat * 6.0)))

# sahaYorgunlukYaz: maç sonunda kendi oyuncularımın kondisyonu (yalnız sahibi olduğum)
func yorgunluk_yaz(liste: Array):
	if profil == "": return
	var g := {}; var ts := simdi_ms()
	for x in liste:
		var o = havuz.get(String(x[0]))
		if not (o is Dictionary) or String(o.get("sahip", "")) != profil: continue
		var k := {"k": int(round(clamp(float(x[1]), 0.0, 100.0))), "ts": ts}
		g["oyuncuHavuzu/%s/yorgun" % x[0]] = k; o["yorgun"] = k
	if g.is_empty() or durum == "ornek": return
	await _guncelle(g)


# ───────── GERİ BİLDİRİM (adım 11b; saha.html sahaSorunBildir / sahaGbDinle) ─────────
# Puan Tablosu'nun geri bildirim yoluna yazılır (admin panelindeki "Geri bildirimler" listesinde görünür); yönetici yanıtı adminReply.
const SURUM := "Godot deneme"
func geri_bildirim_gonder(tur: String, metin: String) -> bool:
	if durum == "ornek" or lig_id == "" or not await _oturum(): return false
	var v := {"type": tur, "text": metin.substr(0, 1500), "ts": simdi_ms(), "status": "pending", "user": ad if ad != "" else "SAHA kullanıcısı",
		"uid": profil, "kaynak": "SAHA", "surum": SURUM,
		"teshis": {"surum": SURUM, "cihaz": "%s %s · Godot %s" % [OS.get_name(), OS.get_model_name(), Engine.get_version_info().string],
			"ekran": "%dx%d" % [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y], "lig": lig_id, "uid": profil,
			"takim": String(kayit.get("takimId", "")) if kayit is Dictionary else ""}}
	return await _yaz("sahaVeri/leagues/%s/feedback/fb%d%s" % [lig_id, int(simdi_ms()), str(randi() % 100000)], v)

func geri_bildirimlerim() -> Array:
	if durum == "ornek" or lig_id == "" or profil == "": return []
	var v = await _oku("sahaVeri/leagues/%s/feedback" % lig_id)
	if not (v is Dictionary): return []
	var l := []
	for k in v:
		var x = v[k]
		if x is Dictionary and x.get("kaynak") == "SAHA" and (String(x.get("uid", "")) == profil if x.get("uid") != null else String(x.get("user", "")) == ad):
			l.append(x)
	l.sort_custom(func(a, b): return float(a.get("ts", 0)) > float(b.get("ts", 0)))
	return l

# ───────── MAÇ GEÇMİŞİ, MAÇ KAZANCI, TAKIM UYUMU (saha.html sahaMacGecmisYaz / sahaMacKazanciOde / sahaUyumArtir) ─────────
# Her maç sonunda (yapay zekâ, arkadaş, lig) kullanicilar/<uid>/macGecmisi/<anahtar> = {tur, rakip, ben, rak, golcu[], ts, sure, ev?};
# kural: kayıtlar arası en az 60 sn (sonMac). Kazanç, maç kaydı yazıldıktan SONRA ödenir: tutar globalAdminSettings/ekonomi/<tur>,
# aynı maç iki kez ödenmez (kazancKayit), para artışı paraKanit ile kanıtlanır. Lig/arkadaş maçında ilk 11'in uyumu +1.
var takim_sahipleri := {}
var ekonomi := {"galibiyet": 50, "beraberlik": 10, "maglubiyet": 0}

func takim_sahibi(tid: String) -> String:
	if tid == "": return ""
	if String(kayit.get("takimId", "")) == tid: return profil
	return String(takim_sahipleri.get(tid, ""))

func sahiplik_oku():
	if durum == "ornek" or not await _oturum(): return
	var ts = await _oku("takimSahipleri")
	if ts is Dictionary: takim_sahipleri = ts
	var e = await _oku("globalAdminSettings/ekonomi")
	if e is Dictionary: ekonomi = e

static func _temiz_anahtar(a: String) -> String:
	for c in [".", "#", "$", "[", "]", "/"]: a = a.replace(c, "_")
	return a

func mac_gecmis_yaz(tur: String, anahtar: String, ben: int, rak: int, rakip_ad: String, golcu: Array, ev = null, sure_sn := 0) -> bool:
	if durum == "ornek" or profil == "" or not kullanici_oturumu or anahtar == "": return false
	if not await _oturum(): return false
	var an := _temiz_anahtar(anahtar)
	var yol := "kullanicilar/%s/macGecmisi/%s" % [profil, an]
	if await _oku(yol) != null: return false
	var k := {"tur": tur, "rakip": rakip_ad.substr(0, 40), "ben": ben, "rak": rak, "golcu": golcu.slice(0, 20), "ts": {".sv": "timestamp"}}
	if sure_sn > 0: k["sure"] = sure_sn
	if ev != null: k["ev"] = bool(ev)
	var ok: bool = await _guncelle({yol: k, "kullanicilar/%s/sonMac" % profil: {".sv": "timestamp"}})
	if ok:
		if not (kayit.get("macGecmisi") is Dictionary): kayit["macGecmisi"] = {}
		var yerel := k.duplicate(); yerel["ts"] = simdi_ms()
		kayit.macGecmisi[an] = yerel
	return ok

# dönüş: ödenen tutar (0: ödeme yok)
func mac_kazanci_ode(tur: String, anahtar: String, ben: int, rak: int) -> int:
	if durum == "ornek" or profil == "" or not kullanici_oturumu: return 0
	var an := _temiz_anahtar(anahtar)
	if not (kayit.get("macGecmisi") is Dictionary) or not kayit.macGecmisi.has(an): return 0   # maç kaydı yoksa kural zaten reddeder
	var e: Dictionary = ekonomi.get(tur) if ekonomi.get(tur) is Dictionary else ({} if tur == "ai" else ekonomi)
	var sonuc := "galibiyet" if ben > rak else ("beraberlik" if ben == rak else "maglubiyet")
	var tutar: int = maxi(0, int(floor(float(e.get(sonuc, 0)))))
	if tutar <= 0: return 0
	var P := "kullanicilar/%s/" % profil
	if await _oku(P + "kazancKayit/" + an) != null: return 0
	var ok: bool = await _guncelle({P + "kazancKayit/" + an: {"tur": tur, "sonuc": sonuc, "tutar": tutar, "ts": int(simdi_ms())},
		P + "para": {".sv": {"increment": tutar}}, P + "paraKanit": {"tur": tur, "ref": an, "tutar": tutar, "ts": {".sv": "timestamp"}}})
	if ok: kayit["para"] = int(kayit.get("para", 0)) + tutar
	return tutar if ok else 0

func uyum_artir(ids: Array):
	if durum == "ornek" or profil == "" or ids.is_empty(): return
	if not (kayit.get("uyum") is Dictionary): kayit["uyum"] = {}
	var g := {}
	for id in ids:
		var k := _temiz_anahtar(String(id))
		if k == "": continue
		kayit.uyum[k] = mini(99, int(kayit.uyum.get(k, 0)) + 1)
		g["kullanicilar/%s/uyum/%s" % [profil, k]] = kayit.uyum[k]
	if not g.is_empty(): await _guncelle(g)

# ───────── LİG SAYFASI (saha.html ligSayfaHtml / _ligTablo / _macKartHtml) ─────────
func fikstur_tazele() -> bool:
	if lig_id == "": return false
	var fk = await _oku("sahaVeri/leagues/%s/matches" % lig_id)
	if fk is Dictionary: fikstur = fk; return true
	return false

func takim_adi(tid: String) -> String:
	for t in takimlar:
		if String(t.id) == tid: return String(t.ad)
	return "?"

# Puan durumu: oynanmış maçlardan (P, O, G, B, M, AG, YG, form[son 5]); sıralama puan → averaj → atılan gol
func puan_tablosu() -> Array:
	var s := {}
	for t in takimlar: s[String(t.id)] = {"id": String(t.id), "P": 0, "O": 0, "G": 0, "B": 0, "M": 0, "AG": 0, "YG": 0, "form": []}
	var maclar := []
	for k in fikstur:
		var m = fikstur[k]
		if m is Dictionary and m.get("played", false) and s.has(String(m.get("homeId", ""))) and s.has(String(m.get("awayId", ""))): maclar.append(m)
	maclar.sort_custom(func(a, b): return int(a.get("week", 0)) < int(b.get("week", 0)))
	for m in maclar:
		var h: Dictionary = s[String(m.homeId)]; var a: Dictionary = s[String(m.awayId)]
		var hg := int(m.get("homeGoals", 0)); var ag := int(m.get("awayGoals", 0))
		h.O += 1; a.O += 1; h.AG += hg; h.YG += ag; a.AG += ag; a.YG += hg
		if hg > ag: h.G += 1; a.M += 1; h.P += 3; h.form.append("G"); a.form.append("M")
		elif hg < ag: a.G += 1; h.M += 1; a.P += 3; a.form.append("G"); h.form.append("M")
		else: h.B += 1; a.B += 1; h.P += 1; a.P += 1; h.form.append("B"); a.form.append("B")
	var l: Array = s.values()
	l.sort_custom(func(x, y):
		if x.P != y.P: return x.P > y.P
		if x.AG - x.YG != y.AG - y.YG: return x.AG - x.YG > y.AG - y.YG
		return x.AG > y.AG)
	for i in l.size(): l[i]["sira"] = i + 1; l[i].form = l[i].form.slice(max(0, l[i].form.size() - 5))
	return l

# Benim takımımın oynanmamış maçları (hafta sırasıyla); takımı olmayan kullanıcıya sahipsiz takımların onaylı maçları
func kalan_maclarim() -> Array:
	var ben := String(kayit.get("takimId", ""))
	var r := []
	for k in fikstur:
		var m = fikstur[k]
		if not (m is Dictionary) or m.get("played", false): continue
		var h := String(m.get("homeId", "")); var a := String(m.get("awayId", ""))
		if ben != "" and h != ben and a != ben: continue
		if ben == "" and (not m.get("sahaOnayli", false) or (takim_sahibi(h) != "" and takim_sahibi(a) != "")): continue
		r.append(String(k))
	r.sort_custom(func(x, y): return int(fikstur[x].get("week", 0)) < int(fikstur[y].get("week", 0)))
	return r

# ───────── DURAN TOP ATICILARI VE KADRO ŞABLONLARI (saha.html _duranAdaylar / duranTopSec / sablonKaydet) ─────────
const DURAN_TIP := [["penalti", "Penaltı"], ["serbest", "Serbest vuruş"], ["korner", "Korner"], ["tac", "Taç"]]
static func duran_mevki_kat(m, tip: String) -> float:
	var k: String = KadroEsitle.rakamsiz(String(m) if m != null else ""); var g: int = KadroEsitle.mevki_grup(k)
	if g == 0: return 0.0
	var kanat: bool = k in ["SĞK", "SLK", "SĞA", "SLA", "SĞO", "SLO"]; var bek: bool = k in ["SĞB", "SLB"]
	match tip:
		"penalti": return 1.0 if g == 3 else (0.94 if g == 2 else 0.82)
		"serbest": return 1.0 if g == 2 else (0.96 if g == 3 else 0.84)
		"korner": return 1.0 if kanat else (0.94 if g == 2 else (0.92 if bek else 0.84))
		"tac": return 1.0 if bek else (0.95 if kanat else 0.86)
	return 0.9

func duran_top() -> Dictionary:
	var d = kayit.get("duranTop", {}); return d if d is Dictionary else {}

func duran_adaylar(tip: String) -> Array:
	var ham := kadro_ham(); var l := []
	for id in ham.ilk11 + ham.yedek:
		if id == null or String(id) == "" or not (havuz.get(id) is Dictionary) or KadroEsitle.mevki_grup(havuz[id].get("mevki")) == 0: continue
		l.append({"id": id, "o": havuz[id], "ilk": ham.ilk11.has(id), "u": int(round(float(havuz[id].get("guc", 0)) * duran_mevki_kat(havuz[id].get("mevki"), tip)))})
	l.sort_custom(func(a, b): return a.u > b.u if a.ilk == b.ilk else a.ilk)
	return l

func duran_top_yaz(tip: String, id: String) -> bool:
	if profil == "": return false
	var d := duran_top().duplicate()
	if id != "": d[tip] = id
	else: d.erase(tip)
	var ok: bool = await _guncelle({"kullanicilar/%s/duranTop/%s" % [profil, tip]: id if id != "" else null})
	if ok: kayit["duranTop"] = d
	return ok

func sablon_yaz(n: int, ad_: String) -> bool:
	if profil == "": return false
	var ham := kadro_ham(); var v := {"ad": ad_, "ilk11": ham.ilk11, "yedek": ham.yedek, "dizilis": dizilis(), "ts": int(simdi_ms())}
	var ok: bool = await _guncelle({"kullanicilar/%s/kadroSablon/%d" % [profil, n]: v})
	if ok:
		var S = kayit.get("kadroSablon", {}); var y := {}
		if S is Array: for i in S.size(): if S[i] != null: y[str(i)] = S[i]
		elif S is Dictionary: y = S.duplicate()
		y[str(n)] = v; kayit["kadroSablon"] = y
	return ok
