# SAHA KADRO EŞİTLEME — saha.html "SAHA KADRO EŞİTLEME ortak blok" (kdUygunKadro, sahaSquadKur, sahaKanonik) birebir.
# Kullanıcının SAHA kadrosu (kullanicilar/<profil>/kadro) Puan Tablosu'ndaki takım kadrosuna (leagues/<lig>/teams/<tid>/squad) yazılır.
# admin.html ve saha.html AYNI kuralı kullanır; farklı kural iki tarafın kadroyu sırayla birbirinin üstüne yazması demektir.


const SAHA_SLOT := {
	"4-4-2": ["KL", "SLB", "STP1", "STP2", "SĞB", "SLK", "DOS", "OOS", "SĞK", "SF", "GF"],
	"4-3-3": ["KL", "SLB", "STP1", "STP2", "SĞB", "OOS", "DOS", "OOS", "SLA", "SF", "SĞA"],
	"5-3-2": ["KL", "SLB", "STP1", "STP2", "STP1", "SĞB", "OOS", "DOS", "OOS", "SF", "GF"],
	"4-2-3-1": ["KL", "SLB", "STP1", "STP2", "SĞB", "DOS", "DOS", "SLK", "OOS", "SĞK", "SF"],
	"4-3-2-1": ["KL", "SLB", "STP1", "STP2", "SĞB", "OOS", "DOS", "OOS", "SLK", "SĞK", "SF"],
}
const TABLO_DIZILIS := ["4-4-2", "5-3-2", "4-3-3", "4-2-3-1", "4-3-2-1"]
const NO_TERCIH := {"KL": 1, "SĞB": 2, "SLB": 3, "STP1": 4, "STP2": 5, "DOS": 6, "SĞK": 7, "OOS": 8, "GÖ": 8, "SF": 9, "GF": 10, "SLK": 11, "SĞA": 7, "SLA": 11, "MOS": 8, "SĞO": 7, "SLO": 11}
const GECERLI_MEVKI := ["KL", "SĞB", "SLB", "STP1", "STP2", "GÖ", "DOS", "MOS", "OOS", "SĞO", "SLO", "SĞK", "SLK", "SF", "GF", "SLA", "SĞA"]

static func rakamsiz(m: String) -> String:
	var s := ""
	for c in m: if not c.is_valid_int(): s += c
	return s

static func mevki_grup(m) -> int:
	var s := rakamsiz(String(m) if m != null else "")
	if s == "KL": return 0
	if s in ["STP", "SĞB", "SLB"]: return 1
	if s in ["SF", "GF", "SLA", "SĞA"]: return 3
	return 2

static func ceza_bilgi(o) -> Dictionary:
	var c = o.get("ceza") if o is Dictionary else null
	if c is Dictionary and float(c.get("mac", 0)) > 0:
		var tur := String(c.get("tur", ""))
		return {"mac": int(c.mac), "tur": tur if tur in ["sakat", "sari"] else "kirmizi"}
	return {}

static func uygun(havuz: Dictionary, id: String) -> bool:
	return id != "" and havuz.get(id) is Dictionary and ceza_bilgi(havuz[id]).is_empty()

static func dizi(v) -> Array:
	if v is Array: return v.duplicate()
	if v is Dictionary:
		var k: Array = v.keys(); k.sort_custom(func(a, b): return int(a) < int(b))
		return k.map(func(x): return v[x])
	return []

static func ilk_dizi(kd) -> Array:
	var a := dizi(kd.get("ilk11") if kd is Dictionary else null).slice(0, 11).map(func(x): return String(x) if x != null and String(x) != "" else "")
	while a.size() < 11: a.append("")
	return a

# Cezalı/sakat ilk 11 oyuncusunun yerine aynı hattan en güçlü uygun yedek (kullanıcının kendi kadrosu değişmez)
static func uygun_kadro(kd, havuz: Dictionary) -> Dictionary:
	var ilk := ilk_dizi(kd)
	var yed := dizi(kd.get("yedek") if kd is Dictionary else null).filter(func(x): return x != null and String(x) != "").map(func(x): return String(x))
	var uy := yed.filter(func(y): return uygun(havuz, y))
	var disari := []
	var grup := func(id): return mevki_grup((havuz.get(id, {}) as Dictionary).get("mevki", "") if havuz.get(id) is Dictionary else "")
	for i in ilk.size():
		var id: String = ilk[i]
		if id == "" or uygun(havuz, id): continue
		disari.append(id)
		var g: int = 0 if i == 0 else grup.call(id)
		var aday := uy.filter(func(y): return grup.call(y) == g)
		if aday.is_empty() and g != 0: aday = uy.filter(func(y): return grup.call(y) != 0)
		aday.sort_custom(func(a, b): return float(havuz[a].get("guc", 0)) > float(havuz[b].get("guc", 0)))
		var sec: String = aday[0] if aday.size() > 0 else ""
		if sec != "": uy.erase(sec)
		ilk[i] = sec
	var son := uy.duplicate(); son.append_array(disari)
	for y in yed:
		if not uygun(havuz, y) and not disari.has(y): son.append(y)
	return {"ilk11": ilk, "yedek": son}

static func tum(sq) -> Array:
	if not (sq is Dictionary): return []
	var a := dizi(sq.get("starting")); a.append_array(dizi(sq.get("bench")))
	return a.filter(func(p): return p is Dictionary and String(p.get("name", "")) != "")

static func ad_anahtar(ad) -> String:
	return String(ad if ad != null else "").strip_edges().replace("İ", "i").replace("I", "ı").to_lower()

static func squad_kur(kadro: Dictionary, havuz: Dictionary, eski, uid: String, diz: String) -> Dictionary:
	var eskiler := tum(eski)
	var stp := [0]
	var no_kul := {}
	var giris := func(id: String, i: int):
		var o = havuz.get(id)
		if not (o is Dictionary) or String(o.get("ad", "")) == "": return null
		if uid != "" and String(o.get("sahip", "")) != uid: return null
		var m := String(o.get("mevki", "")).strip_edges()
		var g := mevki_grup(m)
		var pos: String
		if m in ["STP", "STP1", "STP2"]: pos = "STP1" if stp[0] % 2 == 0 else "STP2"; stp[0] += 1
		elif m in GECERLI_MEVKI: pos = m
		else: pos = ["KL", "STP1", "OOS", "SF"][g]
		return {"id": id, "o": o, "pos": pos, "g": g, "i": i}
	var slot: Array = SAHA_SLOT.get(diz, [])
	var ilk := []
	var ilk_ham := dizi(kadro.get("ilk11"))
	for k in ilk_ham.size():
		var id = ilk_ham[k]
		var x = giris.call(String(id), k) if id != null and String(id) != "" else null
		if x == null: continue
		if slot.size() > k: x.pos = slot[k]; x.g = mevki_grup(slot[k]); x["yer"] = k
		ilk.append(x)
	if slot.is_empty(): ilk.sort_custom(func(a, b): return a.g < b.g or (a.g == b.g and a.i < b.i))
	var yed := []
	var yh := dizi(kadro.get("yedek"))
	for k in yh.size():
		var x2 = giris.call(String(yh[k]) if yh[k] != null else "", k)
		if x2 != null: yed.append(x2)
	var hepsi := ilk.duplicate(); hepsi.append_array(yed)
	for x in hepsi:
		var f = x.o.get("formaNo")
		var n := int(f.get("n", 0)) if f is Dictionary else 0
		if n >= 1 and n <= 99 and f is Dictionary and String(f.get("u", "")) != "" and String(f.u) == String(x.o.get("sahip", "")) and not no_kul.has(n):
			no_kul[n] = 1; x["secNo"] = n
	var numara := func(pos):
		var n = NO_TERCIH.get(pos) if pos != null else null
		if n != null and not no_kul.has(n): no_kul[n] = 1; return n
		n = 12
		while no_kul.has(n): n += 1
		no_kul[n] = 1; return n
	var cikti := func(x, yedek_mi: bool) -> Dictionary:
		var ek = null
		for e in eskiler:
			if String(e.get("havuzId", "")) == x.id or (not e.get("yerTutucu", false) and ad_anahtar(e.get("name")) == ad_anahtar(x.o.get("ad"))): ek = e; break
		var r := {}
		if ek != null:
			for k in ek: if ek[k] != null: r[k] = ek[k]
		r.erase("yerTutucu")
		r["name"] = String(x.o.ad).strip_edges()
		r["number"] = str(x.secNo) if x.has("secNo") else str(numara.call(null if yedek_mi else x.pos))   # get(varsayılan) varsayılanı hep hesaplar → numara boşa tüketilirdi
		if x.o.get("kaptan") != null and String(x.o.get("kaptan")) != "" and String(x.o.kaptan) == String(x.o.get("sahip", "")): r["kaptan"] = true
		else: r.erase("kaptan")
		var km := rakamsiz(String(x.o.get("mevki", ""))).strip_edges()
		if km == "STP": km = x.pos if x.pos in ["STP1", "STP2"] else "STP1"
		if not km in GECERLI_MEVKI: km = x.pos
		r["position"] = km
		if not yedek_mi: r["yerKod"] = x.pos
		else: r.erase("yerKod")
		r["havuzId"] = x.id
		var cz := ceza_bilgi(x.o)
		if not cz.is_empty():
			r["status"] = "injured" if cz.tur == "sakat" else ("cards" if cz.tur == "sari" else "suspended"); r["statusKaynak"] = "saha"; r["statusMac"] = cz.mac
		elif String(r.get("statusKaynak", "")) == "saha":
			r.erase("status"); r.erase("statusKaynak"); r.erase("statusMac")
		if not yedek_mi and x.has("yer"): r["yer"] = x.yer
		else: r.erase("yer")
		r["photo"] = String(x.o.get("foto", "")) if String(x.o.get("foto", "")) != "" else (String(ek.get("photo", "")) if ek != null else "")
		if x.o.get("alisTs") != null and float(x.o.alisTs) != 0.0: r["katilim"] = float(x.o.alisTs)
		if r.get("katilim") == null or float(r.get("katilim", 0)) == 0.0: r.erase("katilim")
		return r
	return {"starting": ilk.map(func(x): return cikti.call(x, false)), "bench": yed.map(func(x): return cikti.call(x, true))}

# Anahtarları sıralı, boş/null alanları atlanmış metin (saha.html sahaKanonik): "aynı kadro"yu yeniden yazmamak için
static func kanonik(v) -> String:
	if v == null: return "null"
	if v is Array: return "[" + ",".join(v.map(func(x): return kanonik(x))) + "]"
	if v is Dictionary:
		var k: Array = v.keys().filter(func(a): return v[a] != null and not (v[a] is String and v[a] == ""))
		k.sort()
		return "{" + ",".join(k.map(func(a): return JSON.stringify(String(a)) + ":" + kanonik(v[a]))) + "}"
	if (v is float) and v == floor(v) and abs(v) < 1e15: return str(int(v))
	return JSON.stringify(v)
