# SAHA veritabanı (adım 4): Firebase Realtime Database'den REST ile okuma.
# saha.html ile aynı yerler: <önek>sahaVeri/activeDisplayLeague, <önek>sahaVeri/leaguesMeta,
# <önek>sahaVeri/leagues/<lig>/teams (name, kitHome, kitAway, kitShorts*, squad{starting,bench}, formation),
# <önek>sahaFormalar/<tid> (kullanıcının kendi forması: ic/dep). Test sürümü önek "test/".
# Okuma kuralı "auth != null" → anonim oturum (Identity Toolkit REST). Yenileme anahtarı cihazda saklanır,
# her açılışta yeni anonim hesap açılmaz.
extends Node

const API_KEY := "AIzaSyDzWf2yD0rlOUJCSHkHJg-JLvBssX1dNUY"
const DB := "https://superlig-208e3-default-rtdb.europe-west1.firebasedatabase.app"
const ONEK := "test/"          # Godot sürümü şimdilik yalnız TEST veritabanını okur
const OTURUM_DOSYA := "user://oturum.cfg"

signal hazir(takimlar: Array, lig_adi: String)
signal hata(mesaj: String)

var durum := "bekliyor"        # bekliyor, baglaniyor, hazir, cevrimdisi, ornek
var _id_token := ""

func baslat(ornek_dosya := ""):
	if ornek_dosya != "":
		var j = JSON.parse_string(FileAccess.get_file_as_string(ornek_dosya))
		durum = "ornek"
		_isle(j.get("teams", {}), j.get("formalar", {}), String(j.get("leagueName", "Örnek lig")))
		return
	durum = "baglaniyor"
	if not await _oturum():
		durum = "cevrimdisi"; emit_signal("hata", "Oturum açılamadı"); return
	var lig = await _oku("sahaVeri/activeDisplayLeague")
	if lig == null or String(lig) == "":
		var meta = await _oku("sahaVeri/leaguesMeta")
		lig = _son_sezon(meta if meta is Dictionary else {})
	if lig == null or String(lig) == "":
		durum = "cevrimdisi"; emit_signal("hata", "Lig bulunamadı"); return
	var takimlar = await _oku("sahaVeri/leagues/%s/teams" % String(lig))
	var ad = await _oku("sahaVeri/leagues/%s/leagueName" % String(lig))
	var formalar = await _oku("sahaFormalar")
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
			"dep": _renk(dep.get("a", t.get("kitAway1", t.get("kitAway", ""))), Color.html("#f4f4f2")),
			"sort": _renk(ic.get("sort", t.get("kitShortsHome", t.get("kitShorts", ""))), Color.html("#24242a")),
			"sort_dep": _renk(dep.get("sort", t.get("kitShortsAway", t.get("kitShorts", ""))), Color.html("#24242a")),
			"dizilis": String(t.get("formation", "4-4-2")),
			"oyuncular": oyuncular,
		})
	liste.sort_custom(func(a, b): return a.ad.naturalnocasecmp_to(b.ad) < 0)
	emit_signal("hazir", liste, lig_adi)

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

func _oturum() -> bool:
	var cfg := ConfigFile.new(); cfg.load(OTURUM_DOSYA)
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
