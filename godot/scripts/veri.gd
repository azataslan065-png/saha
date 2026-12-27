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
		if a.begins_with("--kimlik="): KIMLIK = a.substr(9) + "/accounts:"; JETON = a.substr(9) + "/token"
		if a.begins_with("--profil="): profil = a.substr(9); kullanici_oturumu = true
		if a.begins_with("--ad="): ad = a.substr(5)
		if a.begins_with("--takim="): kayit["takimId"] = a.substr(8)
	kayit_yuklendi = false; hata_tur = ""; _son_kimlik = ""
	if not await _oturum():
		hata_tur = "" if _son_kimlik == "" else ("kimlik" if _son_kimlik in ["ADMIN_ONLY_OPERATION", "OPERATION_NOT_ALLOWED"] else "giris:" + _son_kimlik)
		durum = "cevrimdisi"; emit_signal("hata", "Oturum açılamadı"); return
	var lig = await _oku("sahaVeri/activeDisplayLeague")
	if lig == null or String(lig) == "":
		var meta = await _oku("sahaVeri/leaguesMeta")
		lig = _son_sezon(meta if meta is Dictionary else {})
	if lig == null or String(lig) == "":
		hata_tur = "okuma" if _son_http in [401, 403] else ""; durum = "cevrimdisi"; emit_signal("hata", "Lig bulunamadı"); return
	lig_id = String(lig)
	var takimlar = await _oku("sahaVeri/leagues/%s/teams" % String(lig))
	var ad = await _oku("sahaVeri/leagues/%s/leagueName" % String(lig))
	var formalar = await _oku("sahaFormalar")
	var fk = await _oku("sahaVeri/leagues/%s/matches" % String(lig))
	fikstur = fk if fk is Dictionary else {}
	if not (takimlar is Dictionary) or takimlar.is_empty():
		hata_tur = "okuma" if _son_http in [401, 403] else ""; durum = "cevrimdisi"; emit_signal("hata", "Takımlar okunamadı"); return
	durum = "hazir"
	_taze_iz = str([lig, ad, takimlar, formalar]).hash()   # ilk yenileme turu da değişikliği görsün
	_isle(takimlar, formalar if formalar is Dictionary else {}, String(ad) if ad != null else String(lig))

func lig_tazele() -> bool:   # aktif lig, takımlar, formalar ve fikstür yeniden okunur; değiştiyse true
	var lig = await _oku("sahaVeri/activeDisplayLeague"); if lig == null or String(lig) == "": lig = lig_id
	var t = await _oku("sahaVeri/leagues/%s/teams" % lig); if not (t is Dictionary) or t.is_empty(): return false
	var a = await _oku("sahaVeri/leagues/%s/leagueName" % lig); var f = await _oku("sahaFormalar"); var fk = await _oku("sahaVeri/leagues/%s/matches" % lig)
	var iz := str([lig, a, t, f]).hash(); var fz := str((fk as Dictionary).values().map(func(x): return [x.get("week"), x.get("played"), x.get("isLive"), x.get("homeGoals"), x.get("awayGoals"), x.get("sahaOnayli"), x.get("date"), x.get("time"), x.get("homeId"), x.get("awayId"), x.get("stadium"), x.get("sahaHakem"), x.get("sahaHava")] if x is Dictionary else 0) if fk is Dictionary else 0).hash(); var ilk := _taze_iz == 0; var dg := not ilk and (iz != _taze_iz or (_taze_fz != 0 and fz != _taze_fz))
	if macta.is_valid() and macta.call(): return false   # maç başladı: takımlar değiştirilmez, sonraki turda bakılır
	var yeni := iz != _taze_iz; _taze_iz = iz; _taze_fz = fz
	if fk is Dictionary: fikstur = fk
	elif String(lig) != lig_id and _son_http == 200: fikstur = {}   # yeni ligin fikstürü boş: eski ligin maçları kalmasın
	if yeni and not ilk: lig_id = String(lig); _isle(t, f if f is Dictionary else {}, String(a) if a != null else lig_id)
	return dg
var _taze_iz := 0
var macta := Callable()
var _taze_fz := 0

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
			"kit_ev": ic.has("a") or String(t.get("kitHome1", t.get("kitHome", ""))) != "", "kit_dep": dep.has("a") or String(t.get("kitAway1", t.get("kitAway", ""))) != "",   # tanımlı forma var mı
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
static func _u(url: String) -> String:   # profil adlarındaki Türkçe harfler (v_çağrı_ş) adreste kodlanır
	var o := ""
	for c in url: o += c if c.unicode_at(0) < 128 else c.uri_encode()
	return o

func _istek(url: String, govde := "", yontem := HTTPClient.METHOD_GET) -> Variant:
	var h := HTTPRequest.new(); h.timeout = 12.0; add_child(h)
	var err := h.request(_u(url), ["Content-Type: application/json"], yontem, govde)
	if err != OK: h.queue_free(); return null
	var r = await h.request_completed
	h.queue_free(); _son_http = int(r[1]) if r[0] == HTTPRequest.RESULT_SUCCESS else 0
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] < 200 or r[1] >= 300: return null
	return JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())

var _oturum_suruyor := false
var _token_bitis := 0.0          # kimlik belgesi 1 saatte sona erer; bitmeden yenilenir
var _yenile_anahtari := ""
var KIMLIK := "https://identitytoolkit.googleapis.com/v1/accounts:"
var JETON := "https://securetoken.googleapis.com/v1/token"

func _oturum() -> bool:
	while _oturum_suruyor: await get_tree().process_frame   # aynı anda iki anonim hesap açılmasın
	if _id_token != "": return true
	_oturum_suruyor = true
	var ok: bool = await _oturum_ac()
	_oturum_suruyor = false
	return ok

func _belge(tok: String, yenile: String, sn: float = 3600.0):
	_id_token = tok; _yenile_anahtari = yenile; _token_bitis = Time.get_unix_time_from_system() + sn

# {ok, kod, d}: kod "" | "ag" | Firebase hata adı (INVALID_LOGIN_CREDENTIALS, EMAIL_EXISTS …)
func _kimlik_istek(url: String, govde: Dictionary) -> Dictionary:
	var h := HTTPRequest.new(); h.timeout = 15.0; add_child(h)
	if h.request(url + "?key=" + API_KEY, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(govde)) != OK: h.queue_free(); return {"ok": false, "kod": "ag", "d": {}}
	var r = await h.request_completed; h.queue_free()
	var d = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[0] == HTTPRequest.RESULT_SUCCESS else null
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] >= 500: return {"ok": false, "kod": "ag", "d": {}}
	if not (d is Dictionary): d = {}
	if r[1] >= 200 and r[1] < 300: return {"ok": true, "kod": "", "d": d}
	var e = d.get("error", {}); var k := String(e.get("message", "bilinmeyen") if e is Dictionary else e).split(" ")[0]
	_son_kimlik = k; return {"ok": false, "kod": "ag" if k == "TOO_MANY_ATTEMPTS_TRY_LATER" else k, "d": d}

func _jeton_yenile(anahtar: String) -> Dictionary:
	return await _kimlik_istek(JETON, {"grant_type": "refresh_token", "refresh_token": anahtar})

# Uzun açık kalan oyunda ve arka plandan dönüşte belge yenilenir (önceden 1 saat sonra her okuma/yazma sessizce reddediliyordu)
var _yen_t := 0.0
var _yen_suruyor := false
signal belge_yenilendi
func _process(dt: float):
	_yen_t -= dt
	if _yen_t > 0.0 or _yen_suruyor or _yenile_anahtari == "" or Time.get_unix_time_from_system() < _token_bitis - 300.0: return
	_yen_t = 20.0; _yen_suruyor = true
	var eski := _yenile_anahtari; var r := await _jeton_yenile(eski)
	_yen_suruyor = false
	if eski == _yenile_anahtari and r.ok and r.d.has("id_token"): _belge(r.d.id_token, String(r.d.get("refresh_token", eski)), float(r.d.get("expires_in", 3600))); emit_signal("belge_yenilendi")

func _oturum_ac() -> bool:
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
	var ky := String(cfg.get_value("k", "yenile", ""))
	if ky != "":   # isim/şifreyle bir kez girilmiş hesap: şifre sorulmaz (saha.html "dokun-başla" ile aynı)
		var rk := await _jeton_yenile(ky)
		if rk.ok and rk.d.has("id_token"):
			_belge(rk.d.id_token, String(rk.d.get("refresh_token", ky)), float(rk.d.get("expires_in", 3600))); uid = String(rk.d.get("user_id", ""))
			profil = String(cfg.get_value("k", "profil", "")); ad = String(cfg.get_value("k", "ad", ""))
			kullanici_oturumu = true
			return true
		if rk.kod == "ag": return false   # bağlantı yok: kayıtlı hesap silinmiş sayılmaz
	return await _anonim_ac(cfg)

func _anonim_ac(cfg: ConfigFile) -> bool:
	var yenile := String(cfg.get_value("o", "yenile", ""))
	if yenile != "":
		var r := await _jeton_yenile(yenile)
		if r.ok and r.d.has("id_token"): _belge(r.d.id_token, String(r.d.get("refresh_token", yenile)), float(r.d.get("expires_in", 3600))); return true
		if r.kod == "ag": return false
	var y := await _kimlik_istek(KIMLIK + "signUp", {"returnSecureToken": true})
	if y.ok and y.d.has("idToken"):
		_belge(y.d.idToken, String(y.d.get("refreshToken", "")))
		cfg.set_value("o", "yenile", y.d.get("refreshToken", "")); preload("res://scripts/ayarlar.gd").guvenli_kaydet(cfg, OTURUM_DOSYA)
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

func hatirla_oku() -> bool: var c := ConfigFile.new(); c.load(OTURUM_DOSYA); return bool(c.get_value("a", "hatirla", true))
func hatirla_yaz(a: bool): var c := ConfigFile.new(); c.load(OTURUM_DOSYA); c.set_value("a", "hatirla", a); preload("res://scripts/ayarlar.gd").guvenli_kaydet(c, OTURUM_DOSYA)

func hatirlanan_ad() -> String:
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
	return String(cfg.get_value("k", "ad", ""))

# ── SahaKimlik (ortak.js) ──
var profil_kaydi := {}           # userProfiles/<profil> (girişte okunan hali: name, avatar, authEposta …)
var google_bagli := false
var google_ad = null          # Google hesabındaki görünen ad (bakım izni eşleşmesi)
var _bekleyen_google := ""       # bağlanmayı bekleyen Google belgesi: ad + şifreyle girilince kendiliğinden bağlanır
signal google_sonuc(d: Dictionary)

func _ortam() -> String: return "kok" if ONEK == "" else "test"
func _eposta(p: String, surum: int) -> String: return "u" + ("%s|%s|%d" % [_ortam(), p, surum]).sha256_text().substr(0, 32) + "@saha-lig.app"
func _sentetik(e: String) -> bool: return e.to_lower().ends_with("@saha-lig.app")
func _sifre(pw: String) -> String: return "SAHA·" + pw
func _tr_buyuk(m: String) -> String: return m.to_upper().replace("İ", "I")   # i/ı/İ/I ayrımı yapılmaz: yönetici kodu büyük harfle üretir
func _simdi() -> float: return floorf(Time.get_unix_time_from_system() * 1000.0)
func _db(yol: String, deger, yontem := HTTPClient.METHOD_PUT) -> bool:
	return (await _istek_kod("%s/%s%s.json?auth=%s" % [DB, ONEK, yol, _id_token], yontem, JSON.stringify(deger))) in range(200, 300)
func _istek_kod(url: String, yontem: int, govde: String) -> int:
	var h := HTTPRequest.new(); h.timeout = 12.0; add_child(h)
	if h.request(_u(url), ["Content-Type: application/json"], yontem, govde) != OK: h.queue_free(); return 0
	var r = await h.request_completed; h.queue_free(); return r[1] if r[0] == HTTPRequest.RESULT_SUCCESS else 0

func _sifre_giris(eposta: String, pw: String) -> Dictionary:
	return await _kimlik_istek(KIMLIK + "signInWithPassword", {"email": eposta, "password": _sifre(pw), "returnSecureToken": true})

func _hesap_ac(p: String, isim: String, kayit_p: Dictionary, d: Dictionary, hatirla: bool, baglandi := false):   # doğrulanmış oturum cihaza yerleşir
	_belge(d.idToken, String(d.get("refreshToken", "")), float(d.get("expiresIn", 3600))); uid = String(d.get("localId", ""))
	profil = p; ad = String(kayit_p.get("name", "")) if String(kayit_p.get("name", "")) != "" else isim
	profil_kaydi = kayit_p; kullanici_oturumu = true
	if not baglandi:   # kimlik bağı her girişte tazelenir (önce bağ, sonra profildeki authUid)
		if await _db("kimlik/" + uid, {"p": p, "ts": _simdi()}) and String(kayit_p.get("authUid", "")) != uid: await _db("userProfiles/%s/authUid" % p, uid)
	oturum_sakla(hatirla)
	await hesap_bak()   # Google bağı ve görünen ad (bakım izni) taze girişte de güncel

signal giris_ara(m: String)
func isim_sakla(hatirla: bool):   # şifresiz eski hesap: yalnız ad hatırlanır; dokununca şifresiz yeniden girilir
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
	if cfg.has_section("k"): cfg.erase_section("k")
	if hatirla: cfg.set_value("k", "ad", ad)
	preload("res://scripts/ayarlar.gd").guvenli_kaydet(cfg, OTURUM_DOSYA)

func oturum_sakla(hatirla: bool):   # "Beni hatırla" işaretli değilse isim de oturum da saklanmaz
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
	if cfg.has_section("k"): cfg.erase_section("k")
	if hatirla: cfg.set_value("k", "yenile", _yenile_anahtari); cfg.set_value("k", "profil", profil); cfg.set_value("k", "ad", ad)
	preload("res://scripts/ayarlar.gd").guvenli_kaydet(cfg, OTURUM_DOSYA)

# Yeni hesap (eski şifreden taşıma). E-posta kullanılıyorsa önce aynı şifreyle giriş denenir, olmazsa sürüm artırılır.
func _hesap_olustur(p: String, pw: String, k: Dictionary) -> Dictionary:
	var s := int(k.get("authSurum", 0))
	for i in 7:
		var e := _eposta(p, s); var r := await _kimlik_istek(KIMLIK + "signUp", {"email": e, "password": _sifre(pw), "returnSecureToken": true})
		if not r.ok and r.kod == "EMAIL_EXISTS": r = await _sifre_giris(e, pw)
		if r.ok:
			_belge(r.d.idToken, String(r.d.get("refreshToken", ""))); uid = String(r.d.get("localId", ""))
			# SIRA ÖNEMLİ: kimlik bağı yalnızca profilde bu e-posta yazılıysa kabul edilir
			if not await _db("userProfiles/" + p, {"authEposta": e, "authSurum": s, "authUid": uid, "authTs": _simdi(), "password": null}, HTTPClient.METHOD_PATCH): return {"ok": false, "kod": "ag"}
			await _db("kimlik/" + uid, {"p": p, "ts": _simdi()})
			k.authEposta = e; k.authSurum = s; k.authUid = uid
			return r
		if r.kod == "ag": return r
		s += 1
	return {"ok": false, "kod": "EMAIL_EXISTS"}

# saha.html girisYap. Dönen: {durum: "ok" | "hata", mesaj}
func giris(isim: String, sifre: String, hatirla := true) -> Dictionary:
	isim = isim.strip_edges()
	if isim == "": return {"durum": "hata", "mesaj": "İsim gerekli."}
	if not await _oturum(): return {"durum": "hata", "mesaj": "Bağlantı yok."}
	var p := profil_kimligi(isim)
	var o: Array = await _istek_ham("%s/%suserProfiles/%s.json?auth=%s" % [DB, ONEK, p, _id_token], PackedStringArray())
	if int(o[0]) < 200 or int(o[0]) >= 300: return {"durum": "hata", "mesaj": "Bağlantı hatası: %s" % (str(o[0]) if int(o[0]) > 0 else "sunucuya ulaşılamadı")}
	var v = o[2]
	if not (v is Dictionary): return {"durum": "hata", "mesaj": "Bu isimde bir Puan Tablosu hesabı bulunamadı. Önce Puan Tablosu'na o isimle giriş yap."}
	var gercek := str(v.get("password", "")) if v.get("password") != null else ""; var gecici := str(v.get("tempPassword", "")) if v.get("tempPassword") != null else ""
	if String(v.get("authEposta", "")) != "":
		if sifre == "": return {"durum": "hata", "mesaj": "Şifreni gir."}
		var gt := gecici != "" and _tr_buyuk(sifre) == _tr_buyuk(gecici)   # geçici şifre harf duyarsız
		var r := await _sifre_giris(String(v.authEposta), gecici if gt else sifre)
		if r.ok:
			if v.get("sifreYenile"): return {"durum": "hata", "mesaj": "Geçici şifreyle girdin. Önce Puan Tablosu'nda yeni şifreni belirle, sonra buradan o şifreyle gir."}
			await _hesap_ac(p, isim, v, r.d, hatirla); _google_bekleyeni_bagla(); return {"durum": "ok"}
		if gt: return {"durum": "hata", "mesaj": "Geçici şifreyle önce Puan Tablosu'na gir ve yeni şifreni belirle; sonra buradan o şifreyle gir."}
		return {"durum": "hata", "mesaj": "Bağlantı sorunu - tekrar dene." if r.kod == "ag" else "İsim veya şifre hatalı."}
	if gercek != "" and sifre != gercek and not (gecici != "" and sifre == gecici): return {"durum": "hata", "mesaj": "İsim veya şifre hatalı."}
	if gercek != "" and sifre == gercek:   # eski hesap ilk girişte güvenli sisteme taşınır
		emit_signal("giris_ara", "Hesabın güvenli sisteme taşınıyor...")
		var t := await _hesap_olustur(p, sifre, v)
		if t.ok: v.erase("password"); await _hesap_ac(p, isim, v, t.d, hatirla, true); _google_bekleyeni_bagla(); return {"durum": "ok"}
	profil = p; ad = String(v.get("name", isim)); profil_kaydi = v; kullanici_oturumu = true; isim_sakla(hatirla); return {"durum": "ok"}

func cikis(unut := true):
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
	if unut and cfg.has_section("k"): cfg.erase_section("k"); preload("res://scripts/ayarlar.gd").guvenli_kaydet(cfg, OTURUM_DOSYA)
	_id_token = ""; _yenile_anahtari = ""; kullanici_oturumu = false; profil = ""; ad = ""; uid = ""; profil_kaydi = {}; google_bagli = false; google_ad = null; hata_tur = ""; kayit_yuklendi = false

# Kayıtlı hesapla şifresiz giriş (dokun-başla, saha.html gsDokun). Dönen: {durum: "ok" | "sifre" | "yenile" | "yok" | "ag"}
func kayitli_giris() -> Dictionary:
	_id_token = ""; _yenile_anahtari = ""; kullanici_oturumu = false
	if not await _oturum(): return {"durum": "ag"}
	if not kullanici_oturumu: return {"durum": "sifre"}
	var o: Array = await _istek_ham("%s/%suserProfiles/%s.json?auth=%s" % [DB, ONEK, profil, _id_token], PackedStringArray())
	if int(o[0]) < 200 or int(o[0]) >= 300: kullanici_oturumu = false; return {"durum": "ag"}
	if not (o[2] is Dictionary): kullanici_oturumu = false; return {"durum": "yok"}
	profil_kaydi = o[2]
	if profil_kaydi.get("sifreYenile"): kullanici_oturumu = false; return {"durum": "yenile"}
	var h := await hesap_bak()
	if h.get("eposta", "") != "" and h.eposta != String(profil_kaydi.get("authEposta", "")): kullanici_oturumu = false; return {"durum": "sifre"}   # yönetici hesabı sıfırlamış
	if String(profil_kaydi.get("name", "")) != "": ad = String(profil_kaydi.name)
	return {"durum": "ok"}

func hesap_bak() -> Dictionary:   # açık oturumun e-postası ve Google bağı
	var r := await _kimlik_istek(KIMLIK + "lookup", {"idToken": _id_token})
	if not r.ok: return {}
	var L = r.d.get("users", []); if not (L is Array) or L.is_empty(): return {}
	google_ad = L[0].get("displayName")
	google_bagli = (L[0].get("providerUserInfo", []) as Array).any(func(x): return String(x.get("providerId", "")) == "google.com")
	return {"eposta": String(L[0].get("email", "")), "google": google_bagli}

# Şifre değiştir (SahaKimlik.sifreDegistir). Dönen: ileti; başarı "Şifren değişti."
func sifre_degistir(eski: String, yeni: String) -> Array:
	var r := await _sifre_giris(String(profil_kaydi.get("authEposta", "")), eski)
	if r.ok: r = await _kimlik_istek(KIMLIK + "update", {"idToken": r.d.idToken, "password": _sifre(yeni), "returnSecureToken": true})
	else: return [false, "Bağlantı sorunu - tekrar dene." if r.kod == "ag" else "Mevcut şifre hatalı."]
	if not r.ok: return [false, "Şifre değiştirilemedi (%s)." % r.kod]
	if r.d.has("refreshToken"): _belge(r.d.idToken, r.d.refreshToken); oturum_sakla(hatirlanan_ad() != "")   # şifre değişince eski anahtarlar geçersiz olur
	await _db("userProfiles/" + profil, {"authTs": _simdi(), "password": null, "tempPassword": null}, HTTPClient.METHOD_PATCH)
	return [true, "Şifren değişti."]

# ── SahaGoogle (ortak.js): giriş tarayıcıda google-giris.html sayfasında yapılır; kimlik belgesi googleDonus/<kod> üzerinden gelir ──
var GOOGLE_SAYFA := "https://azataslan065-png.github.io/futbol-ligi/google-giris.html"
var _google_no := 0
var son_google_kod := ""
func google_vazgec(): _google_no += 1

func _google_belge(mod: String) -> Dictionary:
	if not await _oturum(): return {"kod": "ag"}
	_google_no += 1; var no := _google_no
	var kod := Crypto.new().generate_random_bytes(16).hex_encode(); son_google_kod = kod
	var paket := "com.azat.sahagodot"; var yol := "%s/googleDonus/%s.json" % [DB, kod]
	var u := "%s?d=%s&m=%s&s=%s" % [GOOGLE_SAYFA, paket, mod, kod]
	if OS.get_cmdline_user_args().has("--google-test"): pass
	elif OS.shell_open(u) != OK: return {"kod": "tarayici"}
	var son := Time.get_ticks_msec() + 300000
	while Time.get_ticks_msec() < son:
		await get_tree().create_timer(1.5).timeout
		if no != _google_no: return {"kod": "iptal"}
		var v = await _istek(yol + "?auth=" + _id_token)
		if v is Dictionary:
			await _istek_kod(yol + "?auth=" + _id_token, HTTPClient.METHOD_DELETE, "")
			return {"kod": "", "t": String(v.t)} if String(v.get("t", "")) != "" else {"kod": String(v.get("h", "iptal"))}
	return {"kod": "zaman-asimi"}

func _google_kimlik(t: String, bagla_tok := "") -> Dictionary:
	var g := {"postBody": "id_token=%s&providerId=google.com" % t.uri_encode(), "requestUri": "http://localhost", "returnSecureToken": true, "returnIdpCredential": true}
	if bagla_tok != "": g["idToken"] = bagla_tok
	return await _kimlik_istek(KIMLIK + "signInWithIdp", g)

# {durum: ok | bagli-degil | iptal | hata, kod}. Yalnızca bu denemede YENİ açılan boş hesap silinir; var olan hesaba dokunulmaz.
func google_giris(hatirla := true) -> Dictionary:
	var b := await _google_belge("giris")
	if b.kod != "": return {"durum": "iptal" if b.kod == "iptal" else "hata", "kod": b.kod}
	var r := await _google_kimlik(b.t)
	if not r.ok: return {"durum": "hata", "kod": r.kod}
	if r.d.get("isNewUser", false):
		await _kimlik_istek(KIMLIK + "delete", {"idToken": r.d.idToken}); _bekleyen_google = b.t; return {"durum": "bagli-degil"}
	var L := await _kimlik_istek(KIMLIK + "lookup", {"idToken": r.d.idToken}); var h: Array = L.d.get("users", []) if L.ok else []
	if h.is_empty(): return {"durum": "hata", "kod": "ag"}
	if not _sentetik(String(h[0].get("email", ""))): return {"durum": "hata", "kod": "oyuncu-hesabi-degil"}
	var bag = await _istek("%s/%skimlik/%s.json?auth=%s" % [DB, ONEK, r.d.localId, r.d.idToken])
	if not (bag is Dictionary) or String(bag.get("p", "")) == "": _bekleyen_google = b.t; return {"durum": "bagli-degil"}
	var p := String(bag.p); var v = await _istek("%s/%suserProfiles/%s.json?auth=%s" % [DB, ONEK, p, r.d.idToken])
	if not (v is Dictionary) or String(v.get("name", "")) == "": return {"durum": "hata", "kod": "profil-yok"}
	if v.get("sifreYenile"): return {"durum": "hata", "kod": "sifre-yenile"}
	await _hesap_ac(p, String(v.name), v, r.d, hatirla); google_bagli = true
	await _db("userProfiles/%s/googleSon" % p, _simdi())
	return {"durum": "ok"}

func _google_bekleyeni_bagla():
	if _bekleyen_google == "": return
	var t := _bekleyen_google; _bekleyen_google = ""
	emit_signal("google_sonuc", await _google_kimlik_bagla(t))

func _google_kimlik_bagla(t: String) -> Dictionary:
	var r := await _google_kimlik(t, _id_token)
	if r.ok:
		if r.d.get("errorMessage", "") != "": return {"durum": "baska", "kod": String(r.d.errorMessage)}
		google_bagli = true
		if r.d.has("refreshToken"): _belge(r.d.idToken, r.d.refreshToken); if hatirlanan_ad() != "": oturum_sakla(true)
		await _db("userProfiles/%s/googleBagli" % profil, _simdi()); return {"durum": "ok"}
	if r.kod == "PROVIDER_ALREADY_LINKED": return {"durum": "ok"}
	return {"durum": "baska" if r.kod in ["FEDERATED_USER_ID_ALREADY_LINKED", "EMAIL_EXISTS"] else "hata", "kod": r.kod}

func google_bagla() -> Dictionary:   # hesap ayarlarından
	var b := await _google_belge("bagla")
	if b.kod != "": return {"durum": "iptal" if b.kod == "iptal" else "hata", "kod": b.kod}
	return await _google_kimlik_bagla(b.t)

static func google_mesaj(r: Dictionary) -> String:
	var k := String(r.get("kod", ""))
	if r.get("durum", "") == "baska": return "Bu Google hesabı başka bir kullanıcıya bağlı."
	if k == "oyuncu-hesabi-degil": return "Bu Google hesabı bir yönetici hesabı; oyuncu girişinde kullanılamaz. Başka bir Google hesabı seç."
	if k == "sifre-yenile": return "Önce Puan Tablosu'nda yeni şifreni belirle."
	if k == "profil-yok": return "Profil bulunamadı."
	if k in ["OPERATION_NOT_ALLOWED", "CONFIGURATION_NOT_FOUND"]: return "Google ile giriş henüz açılmadı."
	if k in ["ag", "zaman-asimi"]: return "Bağlantı sorunu; tekrar dene."
	return "Google ile giriş yapılamadı (%s)." % k

# Bakım (saha.html _sahaBakimHesapla + _sahaBakimIzinliMi ile aynı kural)
func bakim_ham() -> Array:   # [maintenanceSaha, kişisel izin]; okunamadıysa boş
	var y: Array = []
	for yol in ["globalConfig/maintenanceSaha"] + (["bakimSahaIzinli/" + profil] if profil != "" else []):
		var r: Array = await _istek_ham("%s/%s%s.json?auth=%s" % [DB, ONEK, yol, _id_token], PackedStringArray())
		if int(r[0]) != 200: return []
		y.append(r[2])
	return [y[0], y.size() > 1 and y[1] is bool and y[1]]

func bakim_izinli(mt, izin: bool) -> bool:   # _sahaBakimIzinliMi: kişisel izin ya da listedeki ad / e-posta / hesap kimliği
	if izin: return true
	var liste = (mt as Dictionary).get("allowedUsers", []) if mt is Dictionary else []
	if liste is Dictionary: liste = liste.values()
	if not (liste is Array): liste = [liste]
	var ep := tr_kucuk(str(profil_kaydi.get("authEposta", ""))); var adaylar := [ep, ep.split("@")[0]]
	for a in [ad, profil_kaydi.get("name"), kayit.get("ad"), profil_kaydi.get("displayName"), google_ad]: if a != null: adaylar.append(tr_kucuk(str(a).strip_edges()))
	for x in liste:
		if x == null or str(x).strip_edges() == "": continue
		if adaylar.has(tr_kucuk(str(x).strip_edges())): return true
		if profil != "" and profil_kimligi(" ".join(str(x).strip_edges().split(" ", false))) == profil: return true
	return false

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
	elif b[0] == 0x42 and b[1] == 0x4D: ok = img.load_bmp_from_buffer(b) == OK
	return ImageTexture.create_from_image(img) if ok else null

func gorsel_onbellek(alan: String) -> Texture2D:
	var y := "user://gorsel_%s_%s.img" % ["kok" if ONEK == "" else "test", alan]
	return _gorsel_coz(FileAccess.get_file_as_bytes(y)) if FileAccess.file_exists(y) else null

func gorsel_indir(u: String) -> Texture2D:   # http(s) ya da data: görsel (profil fotoğrafı)
	if u.begins_with("data:"): return _gorsel_coz(Marshalls.base64_to_raw(u.substr(u.find(",") + 1)))
	if not u.begins_with("http"): return null
	var h := HTTPRequest.new(); h.timeout = 15.0; add_child(h)
	if h.request(_u(u)) != OK: h.queue_free(); return null
	var r = await h.request_completed; h.queue_free()
	return _gorsel_coz(r[3]) if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200 else null

func profil_onizle(isim: String) -> Dictionary:
	if not await _oturum(): return {}
	var p := profil_kimligi(isim); var n = await _oku("userProfiles/%s/name" % p); if not (n is String) or n == "": return {}
	var a = await _oku("userProfiles/%s/avatar" % p); return {"ad": n, "avatar": a if a is String else ""}

# dönen: yeni görsel, "" (kaldırılmış) ya da null (değişmedi / okunamadı)
func gorsel_guncelle(alan: String):
	if not await _oturum(): return null
	var y := "user://gorsel_%s_%s.img" % ["kok" if ONEK == "" else "test", alan]; var oz := y + ".oz"
	var u = await _oku("sahaGorunum/" + alan)
	if u == null and _son_http != 200: return null   # okunamadı: eldeki görsel kalır
	if not (u is String) or not (u.begins_with("data:image/") or u.begins_with("http")):
		if (u == null or String(u) == "") and FileAccess.file_exists(y): DirAccess.remove_absolute(y); DirAccess.remove_absolute(oz); return ""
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
var kayit_yuklendi := false   # kayıt boş da olsa okundu (saha.html _benimKayitYuklendi)
var _son_http := 0
var hata_tur := ""            # kimlik | okuma | giris:<neden> (durum şeridinin iletisi)
var _son_kimlik := ""
func kayit_oku() -> Dictionary:
	if profil == "" or not await _oturum(): return {}
	var k = await _oku("kullanicilar/" + profil)
	if k is Dictionary or _son_http == 200: kayit_yuklendi = true
	hata_tur = "okuma" if _son_http in [401, 403] else ""
	kayit = k if k is Dictionary else {}
	var h = await _oku("oyuncuHavuzu")   # kadro alanı eksik olsa da okunur (kök: her girişte)
	if h is Dictionary: havuz = h
	elif _son_http in [401, 403]: hata_tur = "okuma"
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
	if h.request(_u("%s/%s.json?auth=%s" % [DB, ONEK.trim_suffix("/"), _id_token]), ["Content-Type: application/json"], HTTPClient.METHOD_PATCH, JSON.stringify(govde)) != OK:
		h.queue_free(); return false
	var r = await h.request_completed
	h.queue_free()
	return r[0] == HTTPRequest.RESULT_SUCCESS and r[1] >= 200 and r[1] < 300

# saha.html kadroYer: değişiklik anında yazılır (Kaydet düğmesi yok)
func kadro_yaz(ilk11: Array, yedek: Array) -> bool:
	if not kendi_kadro_var(): return false
	ilk11 = ilk11.map(func(x): return String(x) if x != null else ""); yedek = yedek.filter(func(x): return x != null and String(x) != "")
	var eski := kadro_ham()   # güvenlik: dolu kadro tek işlemde tamamen silinemez
	if ilk11.all(func(x): return x == "") and eski.ilk11.any(func(x): return x != "") and yedek.size() <= eski.yedek.size(): push_error("kadro_yaz: boş ilk 11 yazımı durduruldu"); return false
	var k := "kullanicilar/%s/kadro/" % profil
	# Ekran hemen yeni kadroyu gösterir; o sırada gelen eski sunucu kaydı (15 sn'lik yenileme, satış tamamlanması) üstüne yazamaz
	var kd = kayit.get("kadro", {}); kd = kd.duplicate() if kd is Dictionary else {}; var once: Dictionary = kd.duplicate()
	kd["ilk11"] = ilk11.duplicate(); kd["yedek"] = yedek.duplicate(); kayit["kadro"] = kd; _kadro_yazim += 1; _kadro_yaziyor += 1; var no := _kadro_yazim
	var ok: bool = await _guncelle({k + "ilk11": ilk11, k + "yedek": yedek})
	_kadro_yaziyor -= 1
	if ok: kadro_tabloya_yaz_zamanla()
	elif no == _kadro_yazim and k.contains(profil) and profil != "": kayit["kadro"] = once   # yazılamadı: eski hâline döner
	return ok
var _kadro_yazim := 0
var _kadro_yaziyor := 0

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
	if h.request(_u("%s/%s%s.json?auth=%s" % [DB, ONEK, yol, _id_token]), ["Content-Type: application/json"], yontem, JSON.stringify(deger) if deger != null else "") != OK:
		h.queue_free(); return false
	var r = await h.request_completed
	h.queue_free()
	return r[0] == HTTPRequest.RESULT_SUCCESS and r[1] >= 200 and r[1] < 300

# KAPANIŞTA YAZMA: ana döngü durunca (arka plan, kapanış) HTTPRequest ilerlemez ve "çevrimdışı" bilgisi sunucuya hiç gitmezdi; ayrı iş
# parçacığında, döngüden bağımsız gönderilir. L: [[yol, değer, yöntem]]
var _kap_is: Thread
var kap_sonuc := []
func hemen_yaz(L: Array):
	if durum == "ornek" or _id_token == "": return
	if _kap_is != null and _kap_is.is_started(): if _kap_is.is_alive(): return
	if _kap_is != null and _kap_is.is_started(): _kap_is.wait_to_finish()
	var I := []; for x in L: I.append([_u("/%s%s.json?auth=%s" % [ONEK, x[0], _id_token]), JSON.stringify(x[1]) if x[1] != null else "", x[2]])
	kap_sonuc = []; _kap_is = Thread.new(); _kap_is.start(_hemen_is.bind(DB, I, kap_sonuc))
static func _hemen_is(db: String, I: Array, S: Array):
	var tls := db.begins_with("https"); var h := HTTPClient.new(); var bit := Time.get_ticks_msec() + 4000; var ev := db.get_slice("://", 1).trim_suffix("/")
	if h.connect_to_host(ev.get_slice(":", 0), int(ev.get_slice(":", 1)) if ev.contains(":") else (443 if tls else 80), TLSOptions.client() if tls else null) != OK: return
	while h.get_status() in [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING] and Time.get_ticks_msec() < bit: h.poll(); OS.delay_msec(5)
	for x in I:
		if h.get_status() != HTTPClient.STATUS_CONNECTED: return
		h.request(x[2], x[0], ["Content-Type: application/json", "Content-Length: %d" % x[1].to_utf8_buffer().size()], x[1])
		while h.get_status() == HTTPClient.STATUS_REQUESTING and Time.get_ticks_msec() < bit: h.poll(); OS.delay_msec(5)
		S.append(h.get_response_code())
		while h.get_status() == HTTPClient.STATUS_BODY and Time.get_ticks_msec() < bit: h.poll(); h.read_response_body_chunk(); OS.delay_msec(2)
func hemen_bitti() -> bool: return _kap_is == null or not _kap_is.is_started() or not _kap_is.is_alive()
func hemen_bekle(ms := 1500):
	var b := Time.get_ticks_msec() + ms
	while not hemen_bitti() and Time.get_ticks_msec() < b: OS.delay_msec(10)
func _exit_tree(): if _kap_is != null and _kap_is.is_started(): _kap_is.wait_to_finish()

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
	var yn := _kadro_yazim; var mesgul := _kadro_yaziyor > 0
	var k = await _oku("kullanicilar/" + profil)
	var h = await _oku("oyuncuHavuzu")
	if k is Dictionary:
		if (mesgul or yn != _kadro_yazim) and kayit.get("kadro") is Dictionary: k["kadro"] = kayit["kadro"]   # okuma sürerken kadro değişti: eldeki yeni
		kayit = k
	if h is Dictionary: havuz = h
	return k is Dictionary and h is Dictionary

# saha.html sahaAskiEngel: bitiş ve yöneticinin notuyla
func aski_metni() -> String:
	var a := askida(); if a.is_empty(): return ""
	var m := "Hesabın SAHA'da askıda"; var b := float(a.get("bitis", 0))
	if b > 0.0: var d := Time.get_datetime_dict_from_unix_time(int(b / 1000.0) + Time.get_time_zone_from_system().bias * 60); m += " (%02d.%02d %02d:%02d'e kadar)" % [d.day, d.month, d.hour, d.minute]
	return m + ((" · " + String(a.get("not"))) if a.get("not") else "")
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
	if not askida().is_empty(): return _sonuc(false, aski_metni())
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
	if not askida().is_empty(): return _sonuc(false, aski_metni())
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
	if not askida().is_empty(): return _sonuc(false, aski_metni())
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
		while _kadro_yaziyor > 0: await get_tree().process_frame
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
	if h.request(_u(url), basliklar, yontem, govde) != OK: h.queue_free(); return [0, PackedStringArray(), null]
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
	if not askida().is_empty(): return _sonuc(false, aski_metni())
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
var teshis_eki := {}   # hizmet.gd teshis_topla: sürüm, durum, sekme, maç, ağ, son hatalar
func geri_bildirim_gonder(tur: String, metin: String, ekler := {}) -> bool:
	if durum == "ornek" or lig_id == "" or not await _oturum(): return false
	var v := {"type": tur, "text": metin.substr(0, 1500), "ts": simdi_ms(), "status": "pending", "user": ad if ad != "" else "SAHA kullanıcısı",
		"uid": profil, "kaynak": "SAHA", "surum": teshis_eki.get("surum", SURUM),
		"teshis": {"surum": SURUM, "cihaz": "%s %s · Godot %s" % [OS.get_name(), OS.get_model_name(), Engine.get_version_info().string],
			"ekran": "%dx%d" % [DisplayServer.screen_get_size().x, DisplayServer.screen_get_size().y], "lig": lig_id, "uid": profil,
			"takim": String(kayit.get("takimId", "")) if kayit is Dictionary else ""}}
	(v.teshis as Dictionary).merge(teshis_eki, true)
	v.merge(ekler)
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

var _eski_atama := {}
var _eski_atama_okundu := false
func sahiplik_oku():
	if durum == "ornek" or not await _oturum(): return
	var ts = await _oku("takimSahipleri")
	if ts is Dictionary: takim_sahipleri = ts
	if not _eski_atama_okundu:   # takimSahipleri kaydı olmayan eski atamalar (kullanicilar/*/takimId)
		var ku = await _oku("kullanicilar")
		if ku is Dictionary:
			_eski_atama_okundu = true
			for u in ku: if ku[u] is Dictionary and str(ku[u].get("takimId", "")) not in ["", "<null>"] and u != profil: _eski_atama[str(ku[u].takimId)] = u
	for t in _eski_atama: if not takim_sahipleri.has(t): takim_sahipleri[t] = _eski_atama[t]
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
	var cn := func(x): return 0 if fikstur[x].get("isLive", false) else 1   # canlıya alınan maç en üstte
	r.sort_custom(func(x, y): return int(fikstur[x].get("week", 0)) < int(fikstur[y].get("week", 0)) if cn.call(x) == cn.call(y) else cn.call(x) < cn.call(y))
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

# DOSYA YÜKLEME (ortak.js SahaMedya): medya kapısı; dönen: adres ya da "" (son_yukleme_hata)
const MEDYA_KAPI := "https://lig-medya.azataslan065.workers.dev"
var son_yukleme_hata := ""
func dosya_yukle(b: PackedByteArray, klasor: String, uzanti: String, mime: String) -> String:
	son_yukleme_hata = ""
	if not await _oturum(): son_yukleme_hata = "oturum yok"; return ""
	var h := HTTPRequest.new(); h.timeout = 240.0; add_child(h); var yol := "%s%s/%d_%s.%s" % [ONEK, klasor, int(simdi_ms()), Crypto.new().generate_random_bytes(3).hex_encode(), uzanti]
	if h.request_raw(MEDYA_KAPI + "/yukle", ["Authorization: Bearer " + _id_token, "Content-Type: " + mime, "X-Yol: " + yol.trim_prefix("/")], HTTPClient.METHOD_POST, b) != OK: h.queue_free(); son_yukleme_hata = "bağlantı hatası"; return ""
	var r = await h.request_completed; h.queue_free(); var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
	if r[0] == HTTPRequest.RESULT_SUCCESS and int(r[1]) / 100 == 2 and j is Dictionary and j.get("url"): return String(j.url)
	son_yukleme_hata = String(j.get("hata", j.get("message", ""))) if j is Dictionary else ""; if son_yukleme_hata == "": son_yukleme_hata = "HTTP %d" % r[1]
	return ""
