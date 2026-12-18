# OYUNCU NİTELİKLERİ (adım 12a) — saha.html nitelikAta / sahaGucOran / adSapma / MEVKI_NITELIK / sahaGelisimBonus / sahaUyum /
# oyuncuForm / gucIvme birebir. Oyuncunun gücü (havuzdaki guc + gelişim bonusu, mevki uyumu, haftalık form) 0..1,26 ölçeğine (g01)
# çevrilir; hız, şut gücü, pas, top sürme, kapma, şut isabeti ve kalecilik bu ölçekle büyür.
extends RefCounted

const VARSAYILAN_GUC := 38
const MEVKI_NITELIK := [   # [hiz, sut, pas] - 0 kaleci, 1-4 defans, 5-8 orta saha, 9-10 forvet
	[0.92, 0.70, 0.90],
	[0.97, 0.78, 0.95], [0.95, 0.75, 0.96], [0.95, 0.75, 0.96], [0.97, 0.78, 0.95],
	[1.00, 0.95, 1.06], [0.98, 0.98, 1.08], [0.98, 0.98, 1.08], [1.00, 0.95, 1.06],
	[1.05, 1.12, 0.96], [1.05, 1.12, 0.96],
]
const FORM_SEV := [[-2, "↓", 0.90, "#ef4444", "Kötü form"], [-1, "↘", 0.95, "#f59e0b", "Düşük form"], [0, "→", 1.0, "#94a3b8", "Normal form"], [1, "↗", 1.05, "#84cc16", "İyi form"], [2, "↑", 1.10, "#22c55e", "Çok iyi form"]]

# Kadro kartındaki güç (saha.html _kdKart): gelişimli güç × yer uyumu × haftalık form
static func kart_guc(id: String, o: Dictionary, ayar: Dictionary, slot := "") -> int:
	var g: float = clamp(float(o.get("guc", VARSAYILAN_GUC)) + gelisim_bonus(o, ayar), 1.0, 150.0)
	var u: float = uyum(String(o.get("mevki", "")), slot) if slot != "" else 1.0
	return int(round(g * u * form(id, o)))

static func guc_oran(guc) -> float:
	var g: float = clamp(float(guc) if guc != null else 50.0, 1.0, 150.0)
	return g / 99.0 if g <= 99.0 else 1.0 + (g - 99.0) / 99.0 * 0.6

static func ad_sapma(ad: String) -> float:
	var h := 0
	for c in ad: h = (h * 31 + c.unicode_at(0)) % 1000
	return 0.94 + (h / 1000.0) * 0.12

static func gelisim_xp(o: Dictionary) -> float:
	var g = o.get("gelisim")
	if g is Dictionary and g.get("u") != null and String(g.u) == String(o.get("sahip", "")) and String(g.u) != "": return max(0.0, float(g.get("xp", 0)))
	return 0.0

static func gelisim_bonus(o: Dictionary, ayar: Dictionary) -> int:
	if not (int(ayar.get("max", 10)) > 0): return 0
	return min(int(ayar.get("max", 10)), int(floor(gelisim_xp(o) / float(ayar.get("xpGuc", 100)))))

# sahaUyum: oyuncunun kendi mevkisi dışında oynadığı yerdeki güç oranı
static func uyum(mevki: String, slot: String) -> float:
	var m := _rakamsiz(mevki); var s := _rakamsiz(slot)
	if s == "" or m == s: return 1.0
	var gm := _grup(m); var gs := _grup(s)
	if gm == 0 or gs == 0: return 0.5
	var km := _kanat(m)
	if km != "" and km == _kanat(s): return 0.95
	return 0.95 if gm == gs else 0.8

static func _rakamsiz(m: String) -> String:
	var s := ""
	for c in m: if not c.is_valid_int(): s += c
	return s

static func _grup(s: String) -> int:
	if s == "KL": return 0
	if s in ["STP", "SĞB", "SLB"]: return 1
	if s in ["SF", "GF", "SLA", "SĞA"]: return 3
	return 2

static func _kanat(x: String) -> String:
	if x in ["SĞA", "SĞK", "SĞO"]: return "sag"
	if x in ["SLA", "SLK", "SLO"]: return "sol"
	return ""

# isoHafta: cihazın yerel tarihi → "YYYY-Www" (saha.html ile aynı dize)
static func iso_hafta(yerel: Dictionary = {}) -> String:
	var d: Dictionary = yerel if not yerel.is_empty() else Time.get_datetime_dict_from_system()
	var t: int = Time.get_unix_time_from_datetime_dict({"year": d.year, "month": d.month, "day": d.day, "hour": 0, "minute": 0, "second": 0})
	var gun: int = Time.get_datetime_dict_from_unix_time(t).weekday   # 0 = pazar
	var thu: int = t + (4 - (gun if gun != 0 else 7)) * 86400
	var y: int = Time.get_datetime_dict_from_unix_time(thu).year
	var bas: int = Time.get_unix_time_from_datetime_dict({"year": y, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0})
	var w := int(ceil(((thu - bas) / 86400.0 + 1.0) / 7.0))
	return "%d-W%02d" % [y, w]

# oyuncuForm: haftalık form (FNV-1a ile id|hafta'dan, herkes için aynı); yönetici bu hafta için elle belirleyebilir
static func form(id: String, o: Dictionary, h := "") -> float:
	return FORM_SEV[form_k(id, o, h) + 2][2]

# FORM_SEV satırı: [k, ok, çarpan, renk, ad]
static func form_bilgi(id: String, o: Dictionary) -> Array:
	return FORM_SEV[form_k(id, o) + 2]

static func form_k(id: String, o: Dictionary, h := "") -> int:
	if h == "": h = iso_hafta()
	var k := 0
	if o.get("formElle") != null and String(o.get("formHafta", "")) == h: k = clampi(int(round(float(o.formElle))), -2, 2)
	else:
		var x: int = 2166136261
		var s := (id if id != "" else String(o.get("ad", ""))) + "|" + h
		for i in s.length():
			x = (x ^ s.unicode_at(i)) & 0xFFFFFFFF
			x = (x * 16777619) & 0xFFFFFFFF
		var r := (x % 1000) / 1000.0
		k = 2 if r < 0.10 else (1 if r < 0.35 else (0 if r < 0.70 else (-1 if r < 0.90 else -2)))
	return k

# nitelikAta: o = oyuncu düğümü (ad, havuz_id), idx = dizilişteki yer (0 kaleci … 10 forvet), slot = yer kodu (yalnız kendi takımda uyum)
static func ata(p, idx: int, havuz: Dictionary, ayar: Dictionary, slot := "", uyum_kat := 1.0):
	var n: Array = MEVKI_NITELIK[clampi(idx, 0, 10)]
	var sp := 0.985 + (ad_sapma(String(p.ad)) - 0.94) * 0.25
	var hk = havuz.get(p.havuz_id) if p.havuz_id != "" else null
	if not (hk is Dictionary) and String(p.ad) != "":   # kimlik yoksa ada göre: aynı adlılar arasında sahipli ve en güçlü
		var en = null
		for id in havuz:
			var x = havuz[id]
			if not (x is Dictionary) or String(x.get("ad", "")) != String(p.ad): continue
			if en == null or (x.get("sahip") != null and en.get("sahip") == null) or float(x.get("guc", 0)) > float(en.get("guc", 0)): en = x
		hk = en
	var guc: float = clamp(float(hk.get("guc", VARSAYILAN_GUC)) + gelisim_bonus(hk, ayar), 1.0, 150.0) if hk is Dictionary else float(VARSAYILAN_GUC)
	if hk is Dictionary and slot != "": guc = max(1.0, round(guc * uyum(String(hk.get("mevki", "")), slot)))
	if p.havuz_id != "" and hk is Dictionary: guc = clamp(round(guc * form(p.havuz_id, hk)), 1.0, 150.0)
	p.guc = guc
	var g := guc_oran(guc)
	var L := func(lo: float, hi: float) -> float: return lo + (hi - lo) * g
	p.g01 = g
	p.nHiz = n[0] * L.call(0.74, 1.22) * sp
	p.nSut = n[1] * L.call(0.62, 1.36) * sp
	p.nPas = n[2] * L.call(0.58, 1.34) * sp * uyum_kat
	p.nSur = L.call(0.56, 1.42) * uyum_kat
	p.nKap = L.call(0.56, 1.42)
	p.nIsb = min(1.25, L.call(0.0, 1.0))
	p.nKal = min(1.25, L.call(0.0, 1.0))

# gucIvme: güçlü oyuncu tam hıza daha çabuk çıkar (zayıfta ~%78, ortada %100, yıldızda ~%118)
static func ivme(p) -> float: return 0.78 + min(1.25, float(p.g01)) * 0.44
