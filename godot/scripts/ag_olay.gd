# ÇEVRİMİÇİ MAÇTA ORTAK OLAYLAR (saha.html ODA_OLAY 'so' + SPK.yayin 'sp' + _odaAdPaketi 'nm' + ODA_AG): yöneten cihaz ses, söz, anons, bant, kart,
# hakem işareti ve oyuncu hareketini numaralı kuyrukla pakete koyar; konuk her birini bir kez, kendi ses ayarıyla uygular. Bağlantı kalitesi de burada.
extends Node
var ana
var L := []
var n := 0
var alinan = null            # konuk: son işlenen numara
var gb_t := -99.0            # konuk: gol bandının geldiği an
var _ad_iz := ""
var _ad_t := -99.0
# ── bağlantı kalitesi ──
var rtt := 0.0
var araliklar := []
var son_al := 0.0
var qA := 4                  # odayı yönetenin çubuğu
var qB := 4                  # konuğunki
const OMUR := {"s": 2500.0, "tek": 900.0}      # pakette kalma süresi (ms); diğerleri 6 sn
const BAYAT := {"s": 2000.0, "tek": 700.0, "sp": 4500.0, "gb": 4000.0, "dg": 4000.0}
static func simdi() -> float: return Time.get_unix_time_from_system() * 1000.0

func basla():
	L = []; alinan = null; gb_t = -99.0; _ad_iz = ""; _ad_t = -99.0; rtt = 0.0; araliklar = []; son_al = 0.0; qA = 4; qB = 4
	var host: bool = ana.ag_rol == "host"
	ana.ses.yayin = (func(x): yay(x.k, x)) if host else Callable(); ana.ses.uzak = ana.ag_rol == "konuk"
	ana.Oyuncu.yay = (func(o, tur, x): _oyuncu(o, tur, x)) if host else Callable()
func bitir(): ana.ses.yayin = Callable(); ana.ses.uzak = false; ana.Oyuncu.yay = Callable()

func yay(k: String, x: Dictionary):
	if ana.ag_rol != "host": return
	n += 1; var y := x.duplicate(); y["k"] = k; y["n"] = n; y["ts"] = simdi(); L.append(y)
	if L.size() > 60: L = L.slice(-48)
func _oyuncu(o, tur: String, x: Dictionary):
	if ana.durum == "tekrar" or not ana.VAR.is_empty() and tur == "tek": return
	var i: int = ana.oyuncular.find(o)
	if tur == "tek":
		if i >= 0: x["i"] = i; yay("tek", x)
	elif i < 0:
		var H: Array = [ana.hakem] + ana.yan_hakemler; var j := H.find(o)
		if j >= 0: x["i"] = j; yay(tur, x)
func paket() -> Array:
	var s := simdi(); var P := L.filter(func(x): return s - float(x.ts) < float(OMUR.get(x.k, 6000.0))); return P.slice(-28)

# KONUK: gelen durum paketindeki yeni olaylar
func isle(S: Dictionary):
	var P = S.get("so"); if not (P is Array): P = []
	if alinan == null: alinan = int(P[-1].n) if P.size() > 0 else 0; return   # ilk paket: geçmiş olaylar oynatılmaz
	for x in P:
		if not (x is Dictionary) or int(x.get("n", 0)) <= int(alinan): continue
		alinan = int(x.n)
		var k := String(x.get("k", "")); if float(S.get("t", 0)) - float(x.get("ts", 0)) > float(BAYAT.get(k, 6000.0)): continue
		_uygula(k, x, S)
func _uygula(k: String, x: Dictionary, S: Dictionary):
	if ana.has_meta("ag_test"): var g: Dictionary = ana.get_meta("ag_olay_say", {}); g[k] = int(g.get(k, 0)) + 1; ana.set_meta("ag_olay_say", g)
	var h = ana.hud; var yon := func(a) -> Vector3: return Vector3(float(a[0]), float(a[1]), float(a[2])) if a is Array and a.size() == 3 else Vector3.ZERO
	match k:
		"s": if not S.get("bitti", false): ana.ses.uzak_ses(String(x.s), float(x.get("a", 0)), float(x.get("b", 0)))
		"sp": ana.ses.uzak_soz(x)
		"m": ana.ses.taraftar_cal("mars", true)
		"gm": ana.ses.gol_muzik(String(x.get("u", "")))
		"gb": gb_t = ana._zaman(); ana.hud_tabela(); var i := int(x.i); h.gol_bant = {"kod": h.kod[i], "renk": h.renk[i], "yazi": h.yazi[i], "ad": String(x.get("ad", "")), "dk": int(x.get("dk", 0)), "kk": bool(x.get("kk", false))}; h._gb_t = 0.0
		"dg": ana.hud_tabela(); var i := int(x.i); h.deg_bant.append({"faz": x.faz, "ad": String(x.ad), "kod": h.kod[i], "renk": h.renk[i], "yazi": h.yazi[i], "sira": ""})
		"kr": h.kart(Color(String(x.c)), int(x.get("i", -1)), String(x.get("ad", "")), String(x.get("no", "")))
		"kg", "is":
			var H: Array = [ana.hakem] + ana.yan_hakemler; var i := int(x.i)
			if i < H.size() and H[i] != null:
				if k == "kg": H[i].kart_goster(Color(String(x.c)), float(x.sn))
				else: H[i].isaret(yon.call(x.a), yon.call(x.b), float(x.sn))
		"tek": var i := int(x.i); if i < ana.oyuncular.size() and ana.oyuncular[i].visible and ana.TEK.is_empty(): ana.oyuncular[i].tek(String(x.a), float(x.sn), float(x.h))

# OYUNCU ADLARI: "ad#no#havuz kimliği"; değişince ve 3 sn'de bir
func ad_paketi():
	var a: Array = ana.oyuncular.map(func(o): return "%s#%s#%s" % [o.ad, o.forma_no, o.havuz_id]); var iz := "|".join(a); var t: float = ana._zaman()
	if iz == _ad_iz and t - _ad_t < 3.0: return null
	_ad_iz = iz; _ad_t = t; return a
func adlari_al(a):
	if not (a is Array): return
	var iz := "|".join(a); if iz == _ad_iz: return
	_ad_iz = iz; var yeni := false
	for i in mini(a.size(), ana.oyuncular.size()):
		var p := String(a[i]).split("#"); var o = ana.oyuncular[i]; if p.size() < 3: continue
		if o.ad != p[0] or o.forma_no != p[1] or o.havuz_id != p[2]: yeni = true; o.ad = p[0]; o.forma_no = p[1]; o.havuz_id = p[2]
	if yeni: ana._nitelik_ata(); ana.ozel_uygula()
	if yeni and ana.has_meta("ag_test"): print("AG adlar güncellendi ", ana.oyuncular.slice(0, 3).map(func(o): return o.ad))

# ── BAĞLANTI KALİTESİ (_odaAgSeviye): paket aralığının %90'ı ve gidiş-dönüş süresi ──
func geldi():
	var s := simdi()
	if son_al > 0.0: araliklar.append(s - son_al)
	if araliklar.size() > 40: araliklar.pop_front()
	son_al = s
func girdi_rtt(e: float, eh: float):   # yöneten: konuğun en son gördüğü paketin saati + konukta geçen süre
	if e <= 0.0: return
	var r := simdi() - e - eh; if r >= 0.0 and r < 10000.0: rtt = r if rtt == 0.0 else lerpf(rtt, r, 0.15)
func tazele():
	var yas: float = simdi() - son_al if son_al > 0.0 else 9999.0; var b := 0
	if yas <= 1500.0:
		var a := araliklar.duplicate(); a.sort(); var p90: float = a[mini(a.size() - 1, int(a.size() * 0.9))] if a.size() > 0 else 100.0
		var k := maxf(rtt, p90 * 1.5); b = 4 if k < 200.0 else (3 if k < 330.0 else (2 if k < 520.0 else (1 if k < 900.0 else 0)))
	var host: bool = ana.ag_rol == "host"
	if host:
		qA = b
		if yas > 1500.0: qB = mini(qB, 1)
	else:
		qB = b
		if yas > 1500.0: qA = mini(qA, 1)
	ana.hud.ag_cubuk = [qA, qB] if son_al > 0.0 else []
