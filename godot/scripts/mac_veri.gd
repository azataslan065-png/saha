# MAÇ VERİSİ (saha.html OYIST, ISI, ŞUT HARİTASI, OLAY KAYDI, OZT/OZET, sahaHavuzIstatYaz): Puan Tablosu'nun maç detayında ve maç özetinde kullandığı kayıtlar.
# Yalnız maçı yöneten cihaz yazar. Özet biçimi saha.html ile birebir aynıdır (Puan Tablosu'ndaki "Maç özetini izle" oynatıcısı okur).
extends Node
const ONEM := {"gol": 9, "kirmizi": 8, "var": 8, "penalti": 7, "kurtaris": 6, "serbest": 5, "direk": 5, "kart": 3, "firsat": 2}
const KLIP := {"Sut": "sutSag", "Sut_1": "sutSag", "Sut_2": "sutSol", "Sut_Yeni": "sutSag", "Plase_Yeni": "sutSag", "Uzun_Top": "gucluSut", "Kosarak_Sut": "gucluSut", "Pas": "pas", "Kaleci_Plonjon_1": "plonjonSol", "Kaleci_Plonjon_2": "plonjonSag", "Kafa_1": "kafa", "Tac_Atisi": "tac",
	"Kayarak_Mudahale_1": "kayma", "Faul_Dusme": "dusme", "Kaleci_Tutma_1": "tutma", "Kaleci_Elle_Atis": "elleAtis", "Sevinc": "sevinc"}
const W := 24
const H := 16
var ana
var ist := {}        # "takım:ad" → {pas, pasOk, sut, sutIs, kap, top, sn, kurt, faul, id, mevki, no, t, ad}
var isi := {1: PackedInt32Array(), -1: PackedInt32Array()}
var sutlar := []
var olay_kaydi := []
var tampon := []     # son 42 sn, saniyede 10 kare
var anlar := []
var var_kayit := []
var bekleyen := []   # [zaman, çağrı]
var _isi_t := 0.0
var _oz_t := 0.0
var _bek = null      # sonucu beklenen şut
var _son = null
var _faz := {}
var sakat := {}

func sifirla():
	oynat_dur()
	ist = {}; sutlar = []; olay_kaydi = []; tampon = []; anlar = []; var_kayit = []; bekleyen = []; _bek = null; _son = null; sakat = {}; oynat = {}
	for t in [1, -1]:
		var a := PackedInt32Array(); a.resize(W * H); isi[t] = a
func sakla() -> Dictionary: return {"ist": ist, "sutlar": sutlar, "olay": olay_kaydi, "sakat": sakat, "isi": [Array(isi[1]), Array(isi[-1])]}
func yukle(k):
	if not (k is Dictionary) or k.is_empty(): return
	ist = k.get("ist", {}); sutlar = k.get("sutlar", []); olay_kaydi = k.get("olay", []); sakat = k.get("sakat", {}); var I = k.get("isi", [])
	if I is Array and I.size() == 2 and I[0].size() == W * H: isi = {1: PackedInt32Array(I[0]), -1: PackedInt32Array(I[1])}
	for x in ist.values(): x.t = int(x.t)
	for x in sutlar: x.t = int(x.t)
func acik() -> bool: return ana.ant_tur == "" and not ana.demo and ana.ag_rol != "konuk" and String(ana.get_meta("kur_ant", "")) == ""
func _soy(o) -> String: var s: PackedStringArray = String(o.ad).split(" ", false) if o != null else PackedStringArray(); return s[-1] if s.size() > 0 else ""
func ekle(o, k: String, n := 1.0):
	if o == null or not acik(): return
	var an := "%d:%s" % [o.takim, o.ad]
	if not ist.has(an): ist[an] = {"pas": 0, "pasOk": 0, "sut": 0, "sutIs": 0, "kap": 0, "top": 0.0, "sn": 0.0, "kurt": 0, "faul": 0, "id": o.havuz_id, "mevki": mevki(o), "no": String(o.forma_no), "t": o.takim, "ad": String(o.ad)}
	ist[an][k] += n
static func mevki(o) -> String: return "KL" if o.mevki == "K" else String(o.mevki)

# her fizik adımı (oyun sürerken)
func adim(dt: float):
	if not acik(): return
	for q in ana.oyuncular: if not q.dis: ekle(q, "sn", dt)
	var s = ana.top.son_dokunan
	if s != null and ana.durum == "oyun" and Vector2(ana.top.position.x - s.position.x, ana.top.position.z - s.position.z).length_squared() < 2.6 and ana.top.position.y < 1.2: ekle(s, "top", dt)
	_isi_t += dt
	if _isi_t >= 0.25:
		_isi_t = 0.0
		for q in ana.oyuncular:
			if q.dis or q.mevki == "K": continue
			var d: float = ana.hy(q.takim); var cx := clampi(int((q.position.x * d + ana.SAHA_X) / (2.0 * ana.SAHA_X) * W), 0, W - 1); var cy := clampi(int((q.position.z * d + ana.SAHA_Z) / (2.0 * ana.SAHA_Z) * H), 0, H - 1); isi[q.takim][cy * W + cx] += 1
	_sut_izle()

# ── ŞUT HARİTASI ──
func sut(o, tur := "sut", pas = null, pas_yer := Vector3.INF):
	if not acik() or not ana.PEN.is_empty() or sutlar.size() >= 80: return
	if _bek: _sut_bitir("isabetsiz")
	var d: float = ana.hy(o.takim); var gx: float = d * ana.SAHA_X
	var e := {"t": o.takim, "dk": maxi(1, ana.mac_dakika()), "d": snappedf(absf(gx - o.position.x), 0.1), "l": snappedf(o.position.z * d, 0.1), "n": String(o.forma_no), "ad": String(o.ad), "tur": tur, "s": "isabetsiz"}
	if tur != "pen" and pas != null and pas != o and pas.takim == o.takim and pas_yer != Vector3.INF:
		e["an"] = String(pas.forma_no); e["aad"] = String(pas.ad); e["ad2"] = snappedf(absf(gx - pas_yer.x), 0.1); e["al"] = snappedf(pas_yer.z * d, 0.1)
	sutlar.append(e); _bek = {"e": e, "p": o, "ts": Time.get_ticks_msec(), "d": d}; _son = _bek; ekle(o, "sut")
func _sut_bitir(s: String, x = null, z = null):
	var S = _bek; if S == null: return
	_bek = null
	if x == null: x = ana.top.position.x; z = ana.top.position.z
	if s in ["isabetli", "gol"] and not S.has("is"): S["is"] = 1; ekle(S.p, "sutIs")
	S.e.s = s; S.e["ed"] = snappedf(maxf(0.0, absf(S.d * ana.SAHA_X - float(x))), 0.1); S.e["el"] = snappedf(float(z) * S.d, 0.1)
func _sut_izle():
	if _bek == null: return
	var g: int = Time.get_ticks_msec() - int(_bek.ts); var sd = ana.top.son_dokunan
	if sd != null and sd != _bek.p and g > 40:
		if sd.takim != _bek.p.takim:
			if sd.mevki == "K": ekle(sd, "kurt")
			_sut_bitir("isabetli" if sd.mevki == "K" else "engellenen")
		else: _sut_bitir("isabetsiz")
	elif (ana.durum == "duran" and g > 300) or g > 4000: _sut_bitir("isabetsiz")
func gol(takim: int):   # son 6 sn içindeki şut (sapmış/kurtarılmış olsa bile) gol olur
	if _son == null or _son.e.t != takim or Time.get_ticks_msec() - int(_son.ts) > 6000: return
	_bek = _son; _son = null; _sut_bitir("gol", _bek.d * ana.SAHA_X, ana.top.position.z)

# ── OLAY KAYDI ve önemli anlar: main _olay / _s'den çağrılır ──
func olay(tur: String, p):
	if not acik(): return
	var tk := "" if p == null else ("away" if p.takim == -1 else "home")
	match tur:
		"foul", "pen_awarded": ekle(p, "faul")
		"goal", "pen_goal": gol(p.takim)
		"yellow": _olay_yaz("sari", {"oyuncu": String(p.ad), "takim": tk})
		"red", "yellow2red": _olay_yaz("kirmizi", {"oyuncu": String(p.ad), "takim": tk, "ikinciSari": tur == "yellow2red"})
	match tur:
		"goal", "pen_goal": ozet("gol", _soy(p), 5.0, p.takim)
		"og": ozet("gol", _soy(p), 5.0, -p.takim)
		"red", "yellow2red": ozet("kirmizi", _soy(p), 0.0, -p.takim)
		"yellow": ozet("kart", _soy(p), 0.0, -p.takim)
		"pen_awarded": ozet("penalti", _soy(p), 0.0, 0)
func _olay_yaz(tur: String, e: Dictionary):
	if olay_kaydi.size() > 120: return
	var x := {"dk": ana.mac_dakika(), "tur": tur, "ts": int(Time.get_unix_time_from_system() * 1000.0)}; var ek: int = ana.mac_ek_dakika(); if ek > 0: x["ek"] = ek
	x.merge(e); olay_kaydi.append(x)
func baglanti(koptu: bool, sn := 0): if acik(): _olay_yaz("kopma" if koptu else "baglandi", {} if koptu else {"sure": sn})
func soz(tur: String, p):   # spiker olayı: önemli anlar
	if not acik(): return
	match tur:
		"sut", "kafa": if p != null and absf(ana.hy(p.takim) * ana.SAHA_X - p.position.x) < 24.0: ozet("firsat", _soy(p), 2.5, p.takim)
		"kurtaris": if p != null: ozet("kurtaris", _soy(p), 2.5, -p.takim)
		"direk": ozet("direk", _soy(p), 2.5, p.takim if p != null else 0)
		"serbest": if p != null: ozet("serbest", _soy(p), 2.5, p.takim)
func var_karar(V: Dictionary):   # varOzetKaydet
	if not acik(): return
	var T: Array = {"gol": ["Gol geçerli", "Gol iptal"], "penalti": ["Penaltı", "Penaltı yok"], "kirmizi": ["Kırmızı kart", "Sarı karta çevrildi"]}.get(V.tur, ["Karar", ""]); var ip: bool = V.karar.karar == "iptal"; var nd := String(V.karar.get("neden", "")); var n := anlar.size()
	ozet("var", T[1 if ip else 0] + ((" · " + nd) if ip and nd != "" else ""), 0.0, int(V.kim.get("takim", 0))); var no = null
	if anlar.size() > 0 and anlar[-1].tur == "var" and (anlar.size() > n or n == 24) and var_kayit.size() < 12:
		var a: Dictionary = anlar[-1].duplicate(); a["kararTs"] = int(Time.get_unix_time_from_system() * 1000.0); var_kayit.append(a); no = var_kayit.size() - 1
	var e := {"konu": V.tur, "karar": V.karar.karar, "neden": nd}; var of = V.karar.get("ofsayt"); if of is Dictionary and of.get("fark") != null: e["fark"] = snappedf(maxf(0.05, float(of.fark)), 0.01)
	if no != null: e["kayitNo"] = no
	_olay_yaz("var", e)

# ── ÖZET TAMPONU: saniyede 10 kare; konumlar, kamera, topa son dokunan takım ──
func _process(dt):
	if not oynat.is_empty(): _oynat_adim(dt); return
	if ana != null and ana.durum == "bitti" and ana.oyun_acik and not anlar.is_empty() and ana.mac_katman and ana.mac_katman.visible and not (ana.toren and ana.toren.aktif) and not (ana._klip and ana._klip.suruyor): oynat_basla(); return
	if ana == null or not ana.oyun_acik or not acik() or get_tree().paused or ana.durum in ["bitti", "devre", "tekrar"] or not ana.PEN.is_empty(): return
	var s := Time.get_ticks_msec()
	if ana.VAR.is_empty() or String(ana.VAR.get("faz", "")) == "karar":
		_oz_t += dt
		if _oz_t >= 0.1:
			_oz_t = 0.0; tampon.append(_kare())
			if tampon.size() > 420: tampon.pop_front()
	while bekleyen.size() > 0 and s >= bekleyen[0][0]: bekleyen.pop_front()[1].call()
func _kare() -> Dictionary:
	var c: Camera3D = get_viewport().get_camera_3d(); var p := PackedFloat32Array(); var O: Array = ana.oyuncular; p.resize(O.size() * 3)
	for i in O.size(): p[i * 3] = O[i].position.x; p[i * 3 + 1] = O[i].position.z; p[i * 3 + 2] = O[i].rotation.y
	var b: Vector3 = c.global_position + -c.global_basis.z * 20.0 if c else Vector3.ZERO; var g: Vector3 = c.global_position if c else Vector3.ZERO; var ek := get_viewport().get_visible_rect().size
	var yf := rad_to_deg(2.0 * atan(tan(deg_to_rad(c.fov) / 2.0) * ek.x / maxf(1.0, ek.y))) if c else 50.0
	var R: Array = [ana.hakem] + ana.yan_hakemler; var hk := []
	for r in R: if r: hk.append_array([r.position.x, r.position.z, r.rotation.y])
	var sd = ana.top.son_dokunan
	return {"t": ana.top.position, "p": p, "dis": O.map(func(q): return q.dis), "an": O.map(func(q): return q.an_kaydi()), "k": [g.x, g.y, g.z, b.x, b.y, b.z, yf], "hk": hk, "hz": O.map(func(q): return 0.0 if q.dis else Vector2(q.hiz.x, q.hiz.z).length()), "hhz": R.map(func(q): return Vector2(q.hiz.x, q.hiz.z).length() if q else 0.0), "s": sd.takim if sd != null else 0, "ts": Time.get_ticks_msec()}
func _sicrama(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.t.x - b.t.x, a.t.z - b.t.z).length() > 6.0
func _pencere(takim: int, ts: int) -> Array:   # _ozetPencere: pozisyonun başı ve sonu
	var n := tampon.size(); if n < 12: return []
	var ev := n - 1
	while ev > 0 and tampon[ev].ts > ts: ev -= 1
	if takim == 0: takim = tampon[ev].s
	var bas := maxi(0, ev - 300); var sebep := ""; var rk := 0; var i := ev
	while i > 0 and ev - i < 300:
		if _sicrama(tampon[i], tampon[i - 1]): bas = i; sebep = "yerlesim"; break
		if takim != 0 and tampon[i - 1].s == -takim:
			rk += 1
			if rk >= 6: bas = maxi(0, i - 10); break
		else: rk = 0
		i -= 1
	if sebep != "yerlesim":
		bas = mini(bas, maxi(0, ev - 40))
		for j in range(ev, bas, -1): if _sicrama(tampon[j], tampon[j - 1]): bas = j; break
	var son := n - 1
	for q in range(ev + 1, n):
		if _sicrama(tampon[q], tampon[q - 1]): son = q - 1; break
	return [bas, son] if son - bas >= 8 else []
func ozet(tur: String, metin: String, gecikme: float, takim: int):
	var ts := Time.get_ticks_msec(); var dk0: int = ana.mac_dakika(); var al := func(): _ozet_al(tur, metin, takim, ts, dk0)
	if gecikme > 0.0: bekleyen.append([ts + int(gecikme * 1000.0), al]); bekleyen.sort_custom(func(a, b): return a[0] < b[0])
	else: al.call()
func _ozet_al(tur: String, metin: String, takim: int, ts: int, dk0 := -1):
	var p := _pencere(takim, ts); if p.is_empty(): return
	var s := Time.get_ticks_msec(); if tur == "firsat" and anlar.any(func(x): return s - x.ts < 2600): return
	if tur != "firsat":
		for j in range(anlar.size() - 1, -1, -1):
			var x: Dictionary = anlar[j]
			if (x.tur == "firsat" or (tur == "gol" and x.tur in ["serbest", "penalti"])) and s - x.ts < (6500 if tur == "gol" else 3500): anlar.remove_at(j)
			elif tur == "gol" and x.tur == "var" and String(x.metin).begins_with("Gol geçerli") and s - x.ts < 9000: anlar.remove_at(j); metin = (metin + " · " if metin != "" else "") + "VAR onayladı"
	var V: Array = tampon.slice(p[0], p[1] + 1); var t0: int = V[0].ts; var t1: int = V[-1].ts
	var idx := func(z: int) -> float:
		var k := 0
		while k < V.size() - 1 and V[k].ts < z: k += 1
		return k / 10.0
	var sz: Array = ana.ses.soz_gunluk.filter(func(c): return c.ts >= t0 - 200 and c.ts <= t1 + 600).map(func(c): return {"t": idx.call(c.ts), "r": c.r, "m": c.m}); sz.sort_custom(func(a, b): return a.t < b.t)
	var ss: Array = ana.ses.ses_gunluk.filter(func(c): return c.ts >= t0 - 100 and c.ts <= t1 + 100).slice(-160).map(func(c): return [idx.call(c.ts), c.k, c.a, c.b])
	var bh: bool = ana.lig_fk == null or bool(ana.lig_fk.benTarafHome); var a := {"tur": tur, "metin": metin, "dk": dk0 if dk0 >= 0 else ana.mac_dakika(), "veri": V, "ts": s, "ots": ts, "soz": sz, "ses": ss, "xs": 1 if V[-1].t.x >= 0 else -1, "zs": 1 if V[-1].t.z >= 0 else -1, "sk": [ana.skor[0], ana.skor[1]] if bh else [ana.skor[1], ana.skor[0]]}
	if takim != 0: a["gt"] = 0 if (takim == 1) == bh else 1
	anlar.append(a)
	if anlar.size() > 24:
		var d := -1
		for j in anlar.size(): if anlar[j].tur != "gol" and (d < 0 or ONEM.get(anlar[j].tur, 0) < ONEM.get(anlar[d].tur, 0)): d = j
		anlar.remove_at(maxi(0, d))
func bekleyenler():
	while bekleyen.size() > 0: bekleyen.pop_front()[1].call()

static func _i16(v: float, aci: bool) -> int: return clampi(roundi(wrapf(v, -PI, PI) * 10000.0 if aci else v * 200.0), -32767, 32767)
func kodla(a: Dictionary) -> Dictionary:   # ozetKodla: Int16 kareler (5 mm), hareket ve animasyon kaydı
	var V: Array = a.veri; var N: int = V[0].p.size() / 3; var L := 3 + N * 3 + 7; var b := PackedByteArray(); b.resize(V.size() * L * 2); var an := PackedByteArray(); var hk := PackedByteArray(); hk.resize(V.size() * 18); var han := PackedByteArray(); han.resize(V.size() * 15); han.fill(255); var ek := []; var hv := true; var fz := {}
	for k in V.size():
		var f: Dictionary = V[k]; var y := k * L * 2; var yz := func(j: int, v: float, aci := false): b.encode_s16(y + j * 2, _i16(v, aci))
		yz.call(0, f.t.x); yz.call(1, f.t.y); yz.call(2, f.t.z)
		for i in N: yz.call(3 + i * 3, f.p[i * 3]); yz.call(4 + i * 3, f.p[i * 3 + 1]); yz.call(5 + i * 3, f.p[i * 3 + 2], true)
		for j in 7: yz.call(3 + N * 3 + j, f.k[j])
		var sec := []
		for i in N:
			var A: Array = f.an[i]; var ad := String(A[0]).trim_prefix("y:"); var kl: String = KLIP.get(ad, "")
			if not f.dis[i] and (kl != "" or absf(A[2]) > 0.004 or absf(A[3]) > 0.004 or absf(A[4]) > 0.004): ek.append([k, i, roundi(A[2] * 100), roundi(A[4] * 100), roundi(A[3] * 100), kl, roundi(float(A[1]) * 100), "", 0, 100])
			if f.dis[i]: continue
			var u := Vector2(f.p[i * 3] - f.t.x, f.p[i * 3 + 1] - f.t.z).length()
			if u <= 15.0 or (u <= 35.0 and ana.oyuncular[i].mevki == "K"): sec.append(i)
		an.append(sec.size())
		for i in sec: an.append(i); an.append(mini(253, roundi(f.hz[i] * 23.0))); fz[i] = fmod(float(fz.get(i, 0.0)) + 0.1 * (0.9 + f.hz[i] * 0.12), 1.0); for q in 4: an.append(int(fz[i] * 255.0))
		if f.hk.size() < 9: hv = false; continue
		for q in 9: hk.encode_s16((k * 9 + q) * 2, _i16(f.hk[q], q % 3 == 2))
		for r in 3: var h := "h%d" % r; fz[h] = fmod(float(fz.get(h, 0.0)) + 0.1 * (0.9 + f.hhz[r] * 0.12), 1.0); han[k * 15 + r * 5] = mini(253, roundi(f.hhz[r] * 23.0)); for q in 4: han[k * 15 + r * 5 + 1 + q] = int(fz[h] * 255.0)
	var o := {"tur": a.tur, "dk": a.dk, "metin": a.metin, "xs": a.xs, "zs": a.zs, "L": L, "n": V.size(), "k": Marshalls.raw_to_base64(b), "sk": a.sk, "K": 7, "fps": 10, "an": Marshalls.raw_to_base64(an)}
	if a.has("gt"): o["gt"] = a.gt
	if a.soz.size() > 0: o["soz"] = a.soz.slice(0, 16)
	if a.ses.size() > 0: o["ses"] = a.ses
	if ek.size() > 0: o["ek"] = ek.slice(0, 1500)
	if hv: o["hk"] = Marshalls.raw_to_base64(hk); o["han"] = Marshalls.raw_to_base64(han)
	return o

# ── YAZIM (lig maçı bitince) ──
func kadro(bh: bool) -> Dictionary:   # sahada süre alan herkes (ilk 11 + oyuna girenler)
	var K := {"home": [], "away": []}
	for x in ist.values():
		if x.sn <= 0.0: continue
		var gir: bool = ana.olaylar.any(func(e): return e.type == "sub" and e.player == x.ad); var k := _lig_kaydi(x, bh)
		var y := {"name": x.ad, "number": x.no, "position": "KL" if x.mevki == "KL" else String(k.get("position", "")), "girdi": gir}
		if x.id != "": y["havuzId"] = x.id
		if not gir:
			for a in ["yer", "yerKod"]: if k.get(a) != null: y[a] = k[a]
		K["home" if (x.t == 1) == bh else "away"].append(y)
	return K
func _lig_kaydi(x: Dictionary, bh: bool) -> Dictionary:   # oyuncunun Puan Tablosu kadrosundaki satırı (mevki, yer)
	var fk = ana.lig_fk; if fk == null: return {}
	var t = ana.veri.ham_takimlar.get(fk.homeId if (x.t == 1) == bh else fk.awayId, {}); var q = t.get("squad") if t is Dictionary else null; if not (q is Dictionary): return {}
	for g in ["starting", "bench"]:
		for p in ana.veri._dizi(q.get(g, [])): if p is Dictionary and ana.veri.tr_kucuk(String(p.get("name", ""))) == ana.veri.tr_kucuk(x.ad): return p
	return {}
func puan(ad: String, taraf: String, mv: String, E: Array, st) -> Dictionary:   # sahaOyuncuMacPuani
	var g := 0; var as_ := 0; var kk := 0; var sr := 0; var kr := 0; var yen := 0
	for e in E:
		if e.team != taraf:
			if e.type in ["goal", "pen_goal"]: yen += 1
			continue
		if e.type == "og": yen += 1
		if e.player == ad:
			if e.type in ["goal", "pen_goal"]: g += 1
			elif e.type == "og": kk += 1
			elif e.type == "yellow": sr += 1
			elif e.type in ["red", "yellow2red"]: kr += 1
		if e.get("player2", "") == ad and e.type in ["goal", "pen_goal"]: as_ += 1
	var p := 6.0 + g + as_ * 0.7 - kk * 1.2 - sr * 0.3 - kr * 1.5; var o := {"g": g, "a": as_}
	if st is Dictionary:
		var ms := 1.0
		for x in ist.values(): ms = maxf(ms, x.sn)
		var k := clampf(600.0 / ms, 0.6, 3.0); var kc := maxf(0.0, st.pas - st.pasOk); p += minf(0.6, (st.sut * 0.05 + st.sutIs * 0.12) * k)
		if st.pas > 0: p += minf(0.7, st.pasOk * 0.035 * k) - minf(0.6, kc * 0.045 * k) + ((float(st.pasOk) / st.pas - 0.7) * 0.8 if st.pas >= 4 else 0.0)
		p += minf(0.6, st.kap * 0.12 * k); var pay: float = st.top / ms; p += clampf((pay - 0.025) * 8.0, -0.15, 0.5) - minf(0.4, st.faul * 0.05)
		if mv == "KL": p += st.kurt * 0.35 - minf(1.0, yen * 0.2) + (0.4 if yen == 0 and st.sn >= ms * 0.6 else 0.0)
		var or_ := minf(1.0, st.sn / ms); p = 6.0 + (p - 6.0) * (0.4 + 0.6 * or_)
		o["ist"] = {"pas": int(st.pas), "pasOk": int(st.pasOk), "sut": int(st.sut), "sutIs": int(st.sutIs), "kap": int(st.kap), "top": snappedf(pay * 100.0, 0.1), "dk": roundi(or_ * 90.0), "kurt": int(st.kurt)}
	elif mv == "KL": p += (0.4 if yen == 0 else 0.0) - minf(1.0, yen * 0.2)
	o["p"] = clampf(snappedf(p, 0.1), 3.0, 10.0); return o
func oyuncu_puani(o) -> float: return puan(String(o.ad), "home" if o.takim == 1 else "away", mevki(o), ana.olaylar, ist.get("%d:%s" % [o.takim, o.ad])).p
func lig_yaz(fk: Dictionary, E: Array, hG: int, aG: int, mvp: Dictionary):
	bekleyenler(); var v = ana.veri; var bh: bool = fk.benTarafHome; var yol := "sahaVeri/leagues/%s/matches/%s" % [fk.ligId, fk.matchId]; var K := kadro(bh); var P := {"home": [], "away": []}
	for tr in K:
		for x in K[tr]:
			var r := puan(x.name, tr, x.position, E, ist.get("%d:%s" % [1 if (tr == "home") == bh else -1, x.name])); var o := {"n": x.name, "p": r.p}; o.merge(r.get("ist", {})); if mvp.get("ad", "") == x.name: o.p = mvp.p
			P[tr].append(o)
	var A := 1 if bh else -1; var g := {"sahaOyuncuPuan": P}
	if _topla(1) + _topla(-1) >= 40: g["sahaIsi"] = {"w": W, "h": H, "home": ",".join(Array(isi[A]).map(func(x): return str(x))), "away": ",".join(Array(isi[-A]).map(func(x): return str(x))), "v": 1}
	if sutlar.size() > 0: g["sahaSutlar"] = {"home": _sut_temiz(A), "away": _sut_temiz(-A)}
	g["sahaHavaAn"] = ana._hava_aktif() if ana._hava_ilk == "" or ana._hava_ilk == ana._hava_aktif() else ana._hava_ilk + ">" + ana._hava_aktif()
	var ok := []
	for o in olay_kaydi:
		var x: Dictionary = o.duplicate()
		if x.has("takim") and not bh: x.takim = "home" if x.takim == "away" else "away"
		ok.append(x)
	g["sahaOlayKaydi"] = ok if ok.size() > 0 else [{"dk": 0, "tur": "bos"}]
	for k in g: if not await v._yaz(yol + "/" + k, g[k]): ana.hizmet.kayit("saha_ag", "veri", "Ek maç alanı yazılamadı: " + k, {"anlami": "Skor kaydedildi, ek alan yazılamadı."})
	await _havuz_yaz(fk, K, E); await _ozet_yaz(fk)
func _topla(t: int) -> int:
	var n := 0
	for x in isi[t]: n += x
	return n
func _sut_temiz(t: int) -> Array:
	var r := []
	for e in sutlar:
		if e.t != t: continue
		var o: Dictionary = e.duplicate(); o.erase("t")
		for k in o.keys(): if o[k] is String and o[k] == "": o.erase(k)
		r.append(o)
	return r
func _havuz_yaz(fk: Dictionary, K: Dictionary, E: Array):   # sahaHavuzIstatYaz: maç sayısı, puan, sarı birikimi, ceza, sakatlık, geri alma günlüğü
	var v = ana.veri; await v.sahiplik_oku(); var hz = await v._oku("oyuncuHavuzu"); if hz is Dictionary and not hz.is_empty(): v.havuz = hz
	var Z: Dictionary = v.havuz; var mc: Dictionary = v.fikstur.get(fk.matchId, {}); var g := {}; var d := {}; var simdi: float = floorf(v.simdi_ms()); var an := String(fk.ligId) + "_" + String(fk.matchId); var oy := {}; var sh := {}; var ge := {}
	var ss = await v._oku("globalAdminSettings/sahaSariSinir"); var sinir := 4 if ss == null else clampi(roundi(float(ss)), 0, 10)
	var gun := func(id): if Z.get(id) is Dictionary and not ge.has(id): ge[id] = {"c": Z[id].get("ceza") if Z[id].get("ceza") else 0, "s": float(Z[id].get("sariSay", 0) if Z[id].get("sariSay") != null else 0)}
	for tr in ["home", "away"]:
		var tid := String(mc.get("homeId" if tr == "home" else "awayId", fk.homeId if tr == "home" else fk.awayId)); var su := String(v.takim_sahipleri.get(tid, v.profil if String(v.kayit.get("takimId", "")) == tid else "")); if su != "": sh[su] = 1
		for x in K[tr]:
			var id := String(x.get("havuzId", "")); if not (Z.get(id) is Dictionary): id = ""
			if id == "":
				for k in Z: if Z[k] is Dictionary and v.tr_kucuk(String(Z[k].get("ad", ""))) == v.tr_kucuk(x.name) and (su == "" or String(Z[k].get("sahip", "")) == su): id = k; break
			if id == "": continue
			var o: Dictionary = Z[id]; if o.get("alisTs") != null and float(o.alisTs) > simdi: continue
			var r := puan(x.name, tr, x.position, E, ist.get("%d:%s" % [1 if (tr == "home") == bool(fk.benTarafHome) else -1, x.name])); var M: Dictionary = (o.get("maclar") if o.get("maclar") is Dictionary else {}).duplicate(); var kl := E.filter(func(e): return e.team == tr and e.player == x.name); var kir := kl.any(func(e): return e.type in ["red", "yellow2red"]); var sr := kl.filter(func(e): return e.type == "yellow").size()
			M[an] = {"p": r.p, "g": r.g, "a": r.a, "ts": simdi}; if kir: M[an]["k"] = "k"
			elif sr > 0: M[an]["k"] = "s"
			var tp := 0.0; var n := 0
			for y in M.values(): if y is Dictionary and y.get("p") != null: tp += float(y.p); n += 1
			var sp := String(o.get("sahip", "") if o.get("sahip") != null else ""); var h: Dictionary = g if sp == v.profil else d; var Y := "oyuncuHavuzu/%s/" % id; oy[id] = 1; var sk: bool = sakat.has(x.name)
			if sp != "" and (kir or sk or sr > 0): gun.call(id)
			if sp != "" and (kir or sk): h[Y + "ceza"] = {"mac": 1, "tur": "kirmizi", "ts": simdi} if kir else {"mac": 2 if randf() < 0.45 else 1, "tur": "sakat", "ts": simdi}
			if sp != "" and sr > 0 and not kir and sinir > 0:
				var t2 := int(o.get("sariSay", 0) if o.get("sariSay") != null else 0) + sr
				if t2 >= sinir:
					h[Y + "sariSay"] = 0
					if not sk: h[Y + "ceza"] = {"mac": 1, "tur": "sari", "ts": simdi}
				else: h[Y + "sariSay"] = t2
			h[Y + "maclar/" + an] = M[an]; h[Y + "macSayisi"] = n; h[Y + "puanToplam"] = snappedf(tp, 0.1)
	for id in Z:   # bu maçta oynamayan cezalı/sakat oyuncunun cezası bir maç azalır
		var o = Z[id]; if not (o is Dictionary) or oy.has(id) or not sh.has(String(o.get("sahip", "") if o.get("sahip") != null else "")): continue
		var c = o.get("ceza"); if not (c is Dictionary) or float(c.get("mac", 0)) <= 0: continue
		gun.call(id); (g if String(o.sahip) == v.profil else d)["oyuncuHavuzu/%s/ceza" % id] = {"mac": int(c.mac) - 1, "tur": c.get("tur", "kirmizi"), "ts": c.get("ts", simdi)} if int(c.mac) > 1 else null
	sakat = {}
	for x in [g, d]: if not x.is_empty() and not await v._guncelle(x): ana.hizmet.kayit("saha_ag", "veri", "havuzIstat: yazılamadı", {"anlami": "Oyuncuların maç sayısı/puanı oyuncu havuzuna yazılamadı."})
	if not ge.is_empty(): await v._yaz("sahaVeri/leagues/%s/matches/%s/sahaGeriAl" % [fk.ligId, fk.matchId], ge)
	if ana.has_meta("ag_test") or ana.has_meta("mv_test"): print("HAVUZ yazıldı kendi=%d rakip=%d geri=%d" % [g.size(), d.size(), ge.size()])
func _ozet_yaz(fk: Dictionary):   # ozetYukle
	if anlar.is_empty(): return
	var S := anlar.duplicate(); S.sort_custom(func(a, b): return ONEM.get(a.tur, 0) > ONEM.get(b.tur, 0) if ONEM.get(a.tur, 0) != ONEM.get(b.tur, 0) else a.ts < b.ts); S = S.slice(0, 12); S.sort_custom(func(a, b): return a.ts < b.ts)
	var A := []
	for a in S: A.append(kodla(a)); await get_tree().process_frame
	var r := func(c: Color) -> int: return c.to_rgba32() >> 8
	var bh: bool = fk.benTarafHome; var B: Dictionary = ana._boya_renk; var rA: int = r.call(B[1][0]); var rB: int = r.call(B[-1][0]); var kA: String = ana.hud.kod[0]; var kB: String = ana.hud.kod[1]; var adA: String = ana.ev_tam; var adB: String = ana.dep_tam
	var V := {"v": 1, "ts": int(ana.veri.simdi_ms()), "anlar": A, "adlar": ana.oyuncular.map(func(q): return String(q.ad)), "formaA": rA, "formaB": rB, "gkA": r.call(ana.kaleci_rengi(1)), "gkB": r.call(ana.kaleci_rengi(-1)), "shrA": r.call(ana.sort_rengi(1)), "shrB": r.call(ana.sort_rengi(-1)),
		"ev": adA if bh else adB, "dep": adB if bh else adA, "skor": "%d-%d" % ([ana.skor[0], ana.skor[1]] if bh else [ana.skor[1], ana.skor[0]]), "evKod": kA if bh else kB, "depKod": kB if bh else kA, "evRenk": rA if bh else rB, "depRenk": rB if bh else rA}
	var an: String = ana.veri._temiz_anahtar(String(fk.ligId)) + "_" + ana.veri._temiz_anahtar(String(fk.matchId))
	if var_kayit.size() > 0:
		var Q := V.duplicate(); Q.anlar = var_kayit.map(func(a): var o := kodla(a); o["kararTs"] = a.kararTs; return o); await ana.veri._yaz("sahaOdalar/var_" + an, Q)
	if await ana.veri._yaz("sahaOdalar/ozet_" + an, V): await ana.veri._yaz("sahaVeri/leagues/%s/matches/%s/sahaOzetVar" % [fk.ligId, fk.matchId], A.size())
	if ana.has_meta("ag_test") or ana.has_meta("mv_test"): print("ÖZET yazıldı an=%d var=%d tür=%s" % [A.size(), var_kayit.size(), S.map(func(a): return a.tur)])

# ── MAÇ SONU: istatistiklerin arkasında önemli anlar sırayla oynar (saha.html OZET.aktif) ──
var oynat := {}
const T_ = preload("res://scripts/tema.gd")
const AN_AD := {"gol": "GOL", "kart": "SARI KART", "kirmizi": "KIRMIZI KART", "penalti": "PENALTI", "firsat": "POZİSYON", "kurtaris": "KURTARIŞ", "serbest": "SERBEST VURUŞ", "direk": "DİREK", "var": "VAR"}
var _et_kat: CanvasLayer
var ses_kopya := []
var _et: Label             # #msEtiket: arkada dönen an (dakika · tür · oyuncu)
func oynat_basla():
	bekleyenler(); if anlar.is_empty(): return
	ses_kopya = ana.ses.ses_gunluk.duplicate(); _et_kat = CanvasLayer.new(); _et_kat.layer = 7; add_child(_et_kat); _et = Label.new(); _et.position = Vector2(20, 17); _et.add_theme_font_override("font", T_.Y8); _et.add_theme_font_size_override("font_size", 17); _et.add_theme_stylebox_override("normal", T_.kutu(Color(0, 0, 0, 0.45), 16, Color(0, 0, 0, 0), 14, 8)); _et.visible = false; _et_kat.add_child(_et)
	oynat = {"i": -1, "k": 0.0, "kam": null, "hl": ana.halka.visible}; ana.halka.visible = false; var c := Camera3D.new(); c.keep_aspect = Camera3D.KEEP_WIDTH; c.far = 600.0; add_child(c); c.current = true; oynat.kam = c; _sonraki()
func oynat_dur():
	if oynat.is_empty(): return
	if is_instance_valid(_et_kat): _et_kat.queue_free()
	if oynat.kam: oynat.kam.queue_free()
	ana.halka.visible = oynat.get("hl", true); oynat = {}; ana.kamera.current = true
	for q in ana.oyuncular: q.an_birak(); q.visible = not q.dis
func _sonraki(): oynat.i = (oynat.i + 1) % anlar.size(); oynat.k = 0.0
func _oynat_adim(dt):
	var a: Dictionary = anlar[oynat.i]; var V: Array = a.veri; oynat.k += dt * 10.0 * (0.55 if a.tur == "gol" and oynat.k > V.size() - 22 else 0.9)
	if oynat.k >= V.size() - 1: _sonraki(); return
	if is_instance_valid(_et): _et.visible = true; _et.text = "%d' %s%s" % [int(a.get("dk", 0)), AN_AD.get(a.tur, ""), (" · " + String(a.metin)) if String(a.get("metin", "")) != "" else ""]
	var i := int(oynat.k); var u: float = oynat.k - i; kare_uygula(V, oynat.k)
	if i != int(oynat.get("ses", -1)):   # maçta o an çalan sesler (an.ses)
		oynat["ses"] = i; for s in ses_kopya: if int(s.ts) > int(V[maxi(0, i - 1)].ts) and int(s.ts) <= int(V[i].ts): ana.ses.uzak_ses(s.k, s.a, s.b)
	var f: Dictionary = V[i]; var g: Dictionary = V[i + 1]
	var c: Camera3D = oynat.kam; var p := Vector3(f.k[0], f.k[1], f.k[2]).lerp(Vector3(g.k[0], g.k[1], g.k[2]), u); var b := Vector3(f.k[3], f.k[4], f.k[5]).lerp(Vector3(g.k[3], g.k[4], g.k[5]), u)
	if p.distance_to(b) > 0.1: c.look_at_from_position(p, b)
	c.fov = clampf(lerpf(f.k[6], g.k[6], u), 5.0, 120.0)
func kare_uygula(V: Array, k: float):   # kayıttaki kareyi sahneye koyar
	var i := clampi(int(k), 0, V.size() - 2); var u := k - i; var f: Dictionary = V[i]; var g: Dictionary = V[i + 1]; var O: Array = ana.oyuncular; ana.top.position = f.t.lerp(g.t, u)
	for j in mini(O.size(), f.p.size() / 3):
		var q = O[j]; q.visible = not f.dis[j]
		if f.dis[j]: continue
		q.position = Vector3(lerpf(f.p[j * 3], g.p[j * 3], u), 0, lerpf(f.p[j * 3 + 1], g.p[j * 3 + 1], u)); q.rotation.y = lerp_angle(f.p[j * 3 + 2], g.p[j * 3 + 2], u); q.an_uygula(f.an[j], g.an[j], u, false)
	var R: Array = ([ana.hakem] + ana.yan_hakemler).filter(func(x): return x != null); var a: Array = f.get("hk", []); var b: Array = g.get("hk", [])   # hakemler de kayıttaki yerinde
	for j in R.size():
		if j * 3 + 2 >= mini(a.size(), b.size()): break
		var hh = f.get("hhz", []); R[j].ag_poz(Vector3(lerpf(a[j * 3], b[j * 3], u), 0, lerpf(a[j * 3 + 1], b[j * 3 + 1], u)), lerp_angle(a[j * 3 + 2], b[j * 3 + 2], u), float(hh[j]) if j < hh.size() else 0.0, 0.016)
	var yol: Vector3 = g.t - f.t; yol.y = 0.0; if yol.length() > 0.01 and yol.length() < 6.0: ana.top.rotate(yol.cross(Vector3.DOWN).normalized(), yol.length() / 0.11 * 0.1)   # top yuvarlanır
