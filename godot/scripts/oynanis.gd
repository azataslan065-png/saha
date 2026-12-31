# OYNANIŞ (adım 29): saha.html'deki yapay zekâ, koşu hızları, top sürme ritmi, pas ve şut hesapları birebir.
# Karşılıkları: aiHedef, aiVurus, destekSec, engelSec, engelHedef, topKontrol (sürüş/kapma), pasVer, havaPasi, topYolu, yerPasHizi, lobHizi.
extends RefCounted
const Top := preload("res://scripts/top.gd")
const HLX := 52.5
const HWZ := 34.0
const G_ESKI := 21.0

var m                                   # ana sahne (main.gd)
var z := 0.0                            # oyun saati (yalnız top oyundayken ilerler)
var kare := 0
var yakin = null                        # topa 1,6 m içindeki en yakın oyuncu (topSahibi)
var suren = null                        # topu ayağında taşıyan (topuSuruyor)
var faz := 0                            # hücum eden takım
var kov := {1: null, -1: null}
var destek := {1: null, -1: null}
var engel := {1: [], -1: []}
var pa := {}                            # yoldaki pas: {p, pasor, takim, t, hedef}
var kilit := 0.0                        # vuruştan hemen sonra kimse topa yapışmaz (topKilit)
var b_ileri := 0.0
var _kayip := {1: -99.0, -1: -99.0}
var _tk := 0
var _blok := {}
var cubuk := {1: {"x": 0.0, "y": 0.0, "bar": 100.0}, -1: {"x": 0.0, "y": 0.0, "bar": 100.0}}

# ───────────── TOP MATEMATİĞİ ─────────────
static func yavas(v: float, f: float) -> float: return Top.YUVARLANMA * f + Top.HAVA * v * v
static func t_hava(vh: float, d: float) -> float: vh = maxf(1.0, vh); return (exp(Top.HAVA * d) - 1.0) / (Top.HAVA * vh)
static func g_ucus(vy: float) -> float: return vy * Top.G / G_ESKI
static func g_hedef(vy: float, vh: float, d: float) -> float:
	var t := t_hava(vh, maxf(1.0, d))
	return g_ucus(vy) if 2.0 * vy / G_ESKI < t else vy - (G_ESKI - Top.G) * t / 2.0
static func kale_mesafe(px: float, dx: float, d: float) -> float:
	return clampf(absf((d * HLX - px) / dx), 3.0, 45.0) if dx * d > 0.1 else 30.0
func yer_mesafe(v0: float, vs: float) -> float:
	var a: float = Top.YUVARLANMA * m.top.surt_k; var k := Top.HAVA
	return log((a + k * v0 * v0) / (a + k * vs * vs)) / (2.0 * k)
func yer_pas_hizi(u: float, vs: float) -> float:   # hedefe vs hızıyla varacak ilk hız (kapalı çözüm)
	var a: float = Top.YUVARLANMA * m.top.surt_k; var k := Top.HAVA
	return minf(70.0, sqrt(maxf(0.0, ((a + k * vs * vs) * exp(2.0 * k * u) - a) / k)))
const _rsk := 0.7    # rakip yarı sahada ileri pasta göze alınan risk (28 Ara denetimi, ölçümle)
const _hf := 0.8     # rakip yarı sahada sıkışınca ileri oynama payı (kalanı geriye pas / top saklama)
const _mrj := -0.8   # koşuya pasta rakibe tanınan pay (sn)
static func pas_varis(u: float, np := -1.0) -> float:
	return minf(14.0, 8.0 + u * 0.18) * (1.0 if np < 0.0 else 0.86 + 0.14 * clampf((np - 0.58) / 0.76, 0.0, 1.4))
static func lob_sure(u: float) -> float: return 0.75 + u * 0.03
static func lob_hizi(u: float, T: float) -> Vector2:   # (yatay, dikey)
	var vy := Top.G * T / 2.0 * 1.04; var vh := u / T; var h := 1.0 / 60.0
	for i in 4:
		var x := 0.0; var y := Top.R; var vx := vh; var vv := vy; var t := 0.0
		while t < 6.0:
			vv -= Top.G * h; var kd := maxf(0.0, 1.0 - Top.HAVA * sqrt(vx * vx + vv * vv) * h); vx *= kd; vv *= kd
			x += vx * h; y += vv * h; t += h
			if y <= Top.R and vv < 0.0: break
		if x < 0.1: break
		vh *= u / x
	return Vector2(vh, vy)

# Topun önümüzdeki 3,6 sn'lik yolu (0,1 sn aralıkla), karede bir kez
var _yol := PackedVector3Array()
var _yol_k := -1
func yol() -> PackedVector3Array:
	if _yol_k == kare: return _yol
	_yol_k = kare
	_yol.resize(37)
	var p: Vector3 = m.top.position; var v: Vector3 = m.top.hiz; var sp: float = -m.top.donus.y; var h := 1.0 / 60.0
	var sk: float = m.top.sekme_k; var yk: float = m.top.yatay_k; var sf: float = m.top.surt_k
	_yol[0] = p
	for i in range(1, 217):
		v.y -= Top.G * h
		if p.y > Top.R + 0.03: v *= maxf(0.0, 1.0 - Top.HAVA * v.length() * h)
		if absf(sp) > 0.02 and p.y > Top.R + 0.06:
			var s2 := sqrt(v.x * v.x + v.z * v.z)
			if s2 > 0.5: var mg := minf(1.5, s2 / 26.0) * sp * h * 9.0 / s2; var ox := v.x; v.x -= v.z * mg; v.z += ox * mg; sp *= pow(0.5, h)
		p += v * h
		if p.y < Top.R:
			p.y = Top.R
			if v.y < -0.6: v = Vector3(v.x * yk, -v.y * 0.5 * sk, v.z * yk)
			else: v.y = 0.0
		if p.y <= Top.R + 0.03:
			var hv := sqrt(v.x * v.x + v.z * v.z)
			if hv > 0.0: var k := maxf(0.0, hv - yavas(hv, sf) * h) / hv; v.x *= k; v.z *= k
		if i % 6 == 0: _yol[i / 6] = p
	return _yol

func yetisme(o, vmax := 8.2) -> Vector3:   # topYetismeNoktasi: topa en erken varılabilecek yer
	var y := yol(); var px: float = o.position.x; var pz: float = o.position.z
	var ek := 0.4 if Vector2(o.hiz.x, o.hiz.z).length() < 2.0 else 0.15
	for j in range(1, 37):
		var q := y[j]
		if q.y > 1.6: continue
		var dx := q.x - px; var dz := q.z - pz
		if ek + maxf(0.0, sqrt(dx * dx + dz * dz) - 0.8) / vmax <= j * 0.1: return Vector3(q.x, 0, q.z)
	return Vector3(y[36].x, 0, y[36].z)

func inis():   # havadaki topun yere ilk değeceği nokta
	for q in yol():
		if q.y <= Top.R + 0.12: return Vector3(clampf(q.x, -HLX + 1, HLX - 1), 0, clampf(q.z, -HWZ + 1, HWZ - 1))
	return null

# ───────────── OYUNCU ÇARPANLARI ─────────────
static func d2(a: Vector3, b: Vector3) -> float: var x := a.x - b.x; var y := a.z - b.z; return sqrt(x * x + y * y)
func rakipler(o) -> Array: return m.dep if o.takim == 1 else m.ev
func takim(t: int) -> Array: return m.ev if t == 1 else m.dep
func dir(o) -> float: return m.hy(o.takim)
func insan_mi(o) -> bool: return (o == m.kontrol and not m.demo and not m.has_meta("oto")) or (o == m.kontrol2 and m.ag_rol == "host")
func insan_takimi(t: int) -> bool: return (not m.demo and not m.has_meta("oto")) if t == 1 else m.ag_rol == "host"
func toplu_kat(o) -> float:   # topluHizCarpan
	if o != suren: return 1.0
	return (0.84 + 0.10 * clampf((o.nSur - 0.56) / 0.86, 0.0, 1.0)) * (1.0 - 0.12 * tasima(o))
static func tasima(o) -> float: return clampf((o.tas_t - 5.0) / 7.0, 0.0, 1.0)
func baskidakiler(o, r: float) -> int:   # baskiAltindakiRakipler
	var n := 0; var vm := Vector2(o.hiz.x, o.hiz.z).length()
	for q in rakipler(o):
		if q.dis or q.mevki == "K": continue
		var dx: float = q.position.x - o.position.x; var dz: float = q.position.z - o.position.z; var d := sqrt(dx * dx + dz * dz)
		if d > r: continue
		if vm < 1.0 or (dx * o.hiz.x + dz * o.hiz.z) / maxf(0.01, d * vm) > -0.2: n += 1
	return n

# ───────────── KARE BAŞI ─────────────
func adim(dt: float):
	kare += 1
	var oyun: bool = m.durum == "oyun"
	if oyun: z += dt
	kilit = maxf(0.0, kilit - dt)
	var top = m.top; var bp: Vector3 = top.position
	var s = top.sahip
	suren = s if s != null and s.mevki != "K" or (s != null and not s.has_meta("elde_t")) else null
	yakin = null; var bd := 1.6
	for o in m.oyuncular:
		if o.dis: continue
		o.kap_t = maxf(0.0, o.kap_t - dt); o.toparlan = maxf(0.0, o.toparlan - dt); o.karar = maxf(0.0, o.karar - dt)
		o.tas_t = o.tas_t + dt if o == suren else maxf(0.0, o.tas_t - dt * 3.0)
		var d: float = o.position.distance_to(bp)
		if d < bd: bd = d; yakin = o
	if s != null: yakin = s
	faz = yakin.takim if yakin != null else (top.son_dokunan.takim if top.son_dokunan != null else 0)
	if yakin != null:
		if _tk != 0 and _tk != yakin.takim: _kayip[_tk] = z
		_tk = yakin.takim
	if not pa.is_empty() and (pa.p.dis or not oyun or z - pa.t > 3.8 or (top.son_dokunan != null and top.son_dokunan != pa.pasor)): pa = {}
	b_ileri += ((7.0 if (top.son_dokunan != null and top.son_dokunan.takim == -1) else -3.0) - b_ileri) * minf(1.0, dt * 0.8)
	for t in [1, -1]:
		if yakin != null and yakin.takim == t: kov[t] = yakin
		elif not pa.is_empty() and pa.takim == t: kov[t] = pa.p
		else:
			var en = null; var ed := 1e9
			for o in takim(t):
				if o.dis or o.mevki == "K": continue
				var d := d2(o.position, bp)
				if d < ed: ed = d; en = o
			kov[t] = en
		destek[t] = _destek_sec(t); engel[t] = _engel_sec(t)

func _destek_sec(t: int):
	var s = yakin
	if s != null and s.takim == t: return null
	var bas: float = float(m.ayarlar.al("baski", 7)) if t == 1 and not m.demo else 7.0
	var kale_uz: float = absf(s.position.x + m.hy(t) * HLX) if s != null else 99.0
	var srk: bool = s != null and s == suren
	var uzun: bool = srk and (s.tas_t > 1.5 or kale_uz < 40.0)
	var kp: bool = s != null and z - float(_kayip[t]) < 2.5
	var yari: bool = srk and kale_uz < HLX
	if not uzun and not kp and not yari and bas <= 0.0: return null
	var bd := maxf(maxf(bas, 18.0 if uzun else 0.0), maxf(15.0 if kp else 0.0, 20.0 if yari else 0.0)); var en = null
	for o in takim(t):
		if o.mevki == "K" or o.dis or o == kov[t]: continue
		var d := d2(o.position, m.top.position)
		if d < bd: bd = d; en = o
	return en

func _engel_sec(t: int) -> Array:   # YOL KESME
	var s = suren
	if s == null or s.takim == t or m.durum != "oyun": return []
	var gx: float = -m.hy(t) * HLX; var sx: float = s.position.x; var sz: float = s.position.z
	var yk := signf(gx - sx); if yk == 0.0: yk = 1.0
	var dg := Vector2(gx - sx, sz * 0.6).length()
	if dg > HLX + 4.0: return []
	var a := []
	for q in takim(t):
		if q.mevki == "K" or q.dis or q == kov[t] or q == destek[t] or insan_mi(q): continue
		var dx: float = q.position.x - sx; var dz: float = q.position.z - sz; var d := sqrt(dx * dx + dz * dz)
		if d > 15.0 or dx * yk < -0.8 or absf(dz) > 13.0: continue
		a.append([d, q])
	a.sort_custom(func(x, y): return x[0] < y[0])
	return a.slice(0, 2 if dg < 35.0 else 1).map(func(x): return x[1])

func _engel_hedef(o, sira: int) -> Vector3:
	var gx: float = -dir(o) * HLX; var sv: Vector3 = suren.hiz; var b: Vector3 = m.top.position + sv * 0.3
	var u := Vector2(gx - b.x, -b.z * 0.55).normalized()
	var ara := clampf(d2(o.position, m.top.position) * 0.3, 2.2, 4.5)
	var tx := b.x + u.x * ara; var tz := b.z + u.y * ara
	if sira == 1: var yan := 1.0 if (sv.z if sv.z != 0.0 else b.z) >= 0.0 else -1.0; tx -= u.y * 1.8 * yan; tz += u.x * 1.8 * yan
	return Vector3(clampf(tx, -HLX + 1.5, HLX - 1.5), 0, clampf(tz, -HWZ + 1.5, HWZ - 1.5))

# ───────────── HEDEF (aiHedef) ─────────────
func hedef(o) -> Vector3:
	var d := dir(o); var top = m.top; var bp: Vector3 = top.position; var bv: Vector3 = top.hiz; var s = top.sahip
	if s != null and s.takim != o.takim and s.has_meta("elde_t"):   # rakip kaleci topu tutuyor: yerleş, 16 m uzak dur
		var tg := Vector3(o.taban.x - d * 4.0, 0, o.taban.z + (bp.z - o.taban.z) * 0.2); var u: Vector3 = tg - s.position; u.y = 0
		if u.length() < 16.0: tg = s.position + (u.normalized() if u.length() > 0.1 else Vector3(-d, 0, 0)) * 16.0
		return Vector3(clampf(tg.x, -HLX + 3, HLX - 3), 0, clampf(tg.z, -HWZ + 3, HWZ - 3))
	var bh := Vector2(bv.x, bv.z).length()
	if not pa.is_empty() and pa.p == o and s == null:
		if bp.y > 0.7: var i = inis(); return i if i != null else pa.hedef
		if bh > 2.0: return yetisme(o, 8.0)
		var tt := minf(1.2, d2(o.position, bp) / maxf(4.0, bh + 6.0))
		return Vector3(bp.x + bv.x * tt, 0, bp.z + bv.z * tt)
	if o == kov[o.takim]:
		var ds := d2(o.position, bp)
		if o == suren:   # topu sürer: ileri, öndeki rakipten uzak yana kıvrılır
			var zs := (float(o.sira % 5) - 2.0) * 3.2; var rd := 4.5; var rz := INF
			for r in rakipler(o):
				if r.dis: continue
				var dx: float = r.position.x - o.position.x; var dz: float = r.position.z - o.position.z; var dd := sqrt(dx * dx + dz * dz)
				if dd < rd and dx * d > -0.5: rd = dd; rz = dz
			if rz != INF: zs = (-1.0 if rz > 0.0 else 1.0) * (7.0 - rd)
			var tx: float = o.position.x + d * 14.0; var tz: float = bp.z + zs
			# SON BÖLGE (28 Ara denetimi): düz çizgide koşup dip çizgide sıkışıyordu; kaleye 34 m kala kale ağzına yönelir, kaçınma payı korunur
			var kx: float = o.position.x * d; var ic := clampf((kx - 18.5) / 10.0, 0.0, 1.0)
			if ic > 0.0:
				var gz: float = clampf(o.position.z * 0.25, -5.0, 5.0); var gu := Vector2(HLX - 5.0 - kx, gz - o.position.z)
				var gn := gu.normalized() * 14.0; tx = lerpf(tx, o.position.x + d * maxf(gn.x, 1.0), ic); tz = lerpf(tz, o.position.z + gn.y + zs * 0.55, ic)
			return Vector3(clampf(tx, -HLX + 4, HLX - 4), 0, clampf(tz, -HWZ + 4, HWZ - 4))
		if suren != null and suren.takim != o.takim:   # sürücünün gideceği yere, arkadaysa önüne geçecek açıyla
			var tl := minf(0.8, ds / 9.0); var hx: float = bp.x + suren.hiz.x * tl; var hz: float = bp.z + suren.hiz.z * tl
			var gx := -d * HLX; var yk := signf(gx - suren.position.x)
			if (o.position.x - suren.position.x) * yk < 0.5 and ds > 1.8: var u := Vector2(gx - hx, -hz * 0.4).normalized(); hx += u.x * 1.4; hz += u.y * 1.4
			return Vector3(clampf(hx, -HLX + 1, HLX - 1), 0, clampf(hz, -HWZ + 1, HWZ - 1))
		if bh > 2.0 and s != o: return yetisme(o, 8.6)
		return Vector3(bp.x, 0, bp.z)
	var ei: int = engel[o.takim].find(o)
	if ei >= 0 and suren != null: return _engel_hedef(o, ei)
	if o == destek[o.takim]:
		var k := Vector3(-d * HLX, 0, 0) - bp; k.y = 0
		return Vector3(bp.x, 0, bp.z) + k.normalized() * 3.5
	return blok(o)

func _blok_olcu(t: int) -> Vector2:
	var c = _blok.get(t)
	if c != null and absf(c[1] - z) < 0.5: return c[0]
	var a := 1e9; var b := -1e9
	for q in takim(t):
		if q.mevki == "K" or q.dis: continue
		var d: float = q.taban.x * m.hy(t); a = minf(a, d); b = maxf(b, d)
	if a > b: a = -34.0; b = -5.0
	_blok[t] = [Vector2(a, b), z]; return Vector2(a, b)

# TAKIM BLOĞU: diziliş derinliği korunur, blok topla kayar; koşu, pas açısı ve kale tarafı markaj
func blok(o, dene_faz := 9) -> Vector3:
	var d := dir(o); var bp: Vector3 = m.top.position; var bx := bp.x * d; var B := _blok_olcu(o.takim)
	var f: int = faz if dene_faz == 9 else dene_faz
	var biz: bool = f == o.takim; var onlar: bool = f != 0 and not biz
	var arka: float; var on: float
	if biz: arka = clampf(bx - 28.0, -38.0, 4.0); on = maxf(arka + 22.0, minf(arka + 30.0, bx + 14.0))
	elif onlar: arka = clampf(bx - 17.0, -41.0, -2.0); on = arka + 24.0
	else: arka = clampf(bx - 21.0, -40.0, 4.0); on = arka + 28.0
	var oran: float = (o.taban.x * d - B.x) / (B.y - B.x) if B.y - B.x > 0.5 else 0.8
	var ileri: float = (float(m.ayarlar.al("agirlik", 0)) if not m.demo else 0.0) if o.takim == 1 else b_ileri
	var gen := 1.12 if biz else (0.72 if onlar else 0.9); var kay := 0.18 if biz else (0.42 if onlar else 0.3)
	var hz: float = o.taban.z; var yan := signf(hz) if hz != 0.0 else 1.0
	var tx := (arka + oran * (on - arka) + ileri * 0.5) * d; var tz := hz * gen + bp.z * kay
	var no: int = o.sira
	tx += float((no * 37) % 7 - 3) * 0.2 * d; tz += float((no * 53) % 5 - 2) * 0.4
	if biz and absf(hz) > 18.0: tz = yan * maxf(absf(tz), HWZ - 5.0)
	if biz and oran > 0.3 and oran < 0.8 and yan == (signf(bp.z) if bp.z != 0.0 else 1.0): tx += d * 3.0
	if o.takim == 1 and not m.demo and m.ant_tur == "":   # bireysel talimat
		match m._talimat(o):
			"bindir":
				if biz: tx += d * 14.0; tz = yan * maxf(absf(tz), HWZ - 3.0)
			"geride": tx -= d * (8.0 if biz else 2.0)
			"kutuya":
				if biz and bx > 12.0: tx = d * (HLX - 12.0); tz *= 0.4
			"derin":
				if biz: tx -= d * 10.0; tz *= 0.75
			"arkaya":
				if biz: tx += d * 9.0
	var rk := rakipler(o); var r1 := -1e9; var r2 := -1e9; var say := 0
	for q in rk:
		if q.dis: continue
		say += 1; var v: float = q.position.x * d
		if v > r1: r2 = r1; r1 = v
		elif v > r2: r2 = v
	var cizgi := maxf(r2 if say > 1 else HLX, 0.0)
	var sh = yakin; var px: float = o.position.x * d; var kosuyor := false
	if biz and sh != null and sh.takim == o.takim and sh != o and sh.mevki != "K" and m.durum == "oyun":
		if oran > 0.78: tx = maxf(tx * d, minf(cizgi - 1.0, minf(bx + 32.0, HLX - 8.0))) * d
		if o.kosu_bit > z: kosuyor = true
		elif oran > 0.5 and z > o.kosu_bek and z - o.kosu_karar > 0.4:
			o.kosu_karar = z
			var shx: float = sh.position.x * d; var shd := d2(sh.position, o.position)
			if px > cizgi - 14.0 and px <= cizgi + (0.9 if randf() < 0.12 else 0.2) and px > -6.0 and shx < px + 2.0 and shd > 7.0 and shd < 42.0 and cizgi < HLX - 14.0 \
				and not rk.any(func(q): return not q.dis and d2(q.position, sh.position) < 2.0) and randf() < 0.35:
				o.kosu_bit = z + 1.8 + randf() * 0.8; o.kosu_bek = o.kosu_bit + 3.5
				o.kosu_z = clampf(o.position.z * 0.8 + (randf() - 0.5) * 6.0, -HWZ + 6.0, HWZ - 6.0); kosuyor = true
		if kosuyor: tx = minf(cizgi + 14.0, HLX - 6.0) * d; tz = o.kosu_z
		else:
			var sp: Vector3 = sh.position; var sd := Vector2(sp.x - tx, sp.z - tz).length()
			if sd > 6.0 and sd < 30.0:
				if z - o.acik_t > 0.5:
					var dz := 0.0
					if _kapali(rk, sp, tx, tz):
						var y2 := signf(tz - sp.z); if y2 == 0.0: y2 = 1.0
						for c in [3.5 * y2, -3.5 * y2, 6.0 * y2, -6.0 * y2]:
							if absf(tz + c) < HWZ - 2.0 and not _kapali(rk, sp, tx, tz + c): dz = c; break
					o.acik_t = z; o.acik_dz = dz
				tz += o.acik_dz
	else: o.kosu_bit = 0.0
	if onlar and oran < 0.3 and m.durum == "oyun":   # kale tarafı markaj
		var kx := -d * HLX; var mm = null; var md := 7.0
		for r in rk:
			if r.mevki == "K" or r == sh or r.dis: continue
			var dd := Vector2(r.position.x - tx, r.position.z - tz).length()
			if dd < md and absf(r.position.x - kx) < 35.0: md = dd; mm = r
		if mm != null:
			var g := Vector2(kx - mm.position.x, -mm.position.z * 0.5).normalized()
			tx += (mm.position.x + g.x * 1.6 - tx) * 0.6; tz += (mm.position.z + g.y * 1.6 - tz) * 0.6
	if not kosuyor and px > 0.0 and tx * d > cizgi - 0.3 and cizgi < HLX: tx = (cizgi - 0.3) * d
	return Vector3(clampf(tx, -HLX + 4, HLX - 4), 0, clampf(tz, -HWZ + 3, HWZ - 3))

func _kapali(rk: Array, sp: Vector3, tx: float, zz: float) -> bool:
	var vx := tx - sp.x; var vz := zz - sp.z; var d := maxf(0.01, sqrt(vx * vx + vz * vz))
	for r in rk:
		if r.dis: continue
		var rx: float = r.position.x - sp.x; var rz: float = r.position.z - sp.z; var u := (rx * vx + rz * vz) / (d * d)
		if u > 0.08 and u < 0.95 and absf(rx * vz - rz * vx) / d < 0.9 + u * d * 0.11: return true
		if Vector2(r.position.x - tx, r.position.z - zz).length() < 2.2: return true
	return false

func duran_yer(o, t: int) -> Vector3:   # duran topta bekleyen oyuncu (aiHedef duran dalı)
	var bp: Vector3 = m.top.position
	var p := Vector3(o.taban.x + (bp.x - o.taban.x) * 0.4, 0, o.taban.z + (bp.z - o.taban.z) * 0.3)
	var u := Vector3(p.x - bp.x, 0, p.z - bp.z)
	if u.length() < 0.2: u = Vector3(-dir(o), 0, 0)
	var mn := 4.5 if o.takim == t else 9.15
	if u.length() < mn: p = Vector3(bp.x, 0, bp.z) + u.normalized() * mn
	return Vector3(clampf(p.x, -HLX + 2, HLX - 2), 0, clampf(p.z, -HWZ + 2, HWZ - 2))

# ───────────── SAHA OYUNCUSU ─────────────
func oyna(o, dt: float):
	if o.sira < 0: o.sira = m.oyuncular.find(o) % 11
	var top = m.top; var benim: bool = o == top.sahip
	var kovalar: bool = o == kov[o.takim]
	var baskida: bool = suren != null and suren.takim != o.takim and (o == destek[o.takim] or engel[o.takim].has(o))
	if o.yz_yeni or kovalar or baskida or (kare + o.sira) % 3 == 0: o.yz_hedef = hedef(o); o.yz_yeni = false
	var f: Vector3 = o.yz_hedef - o.position; f.y = 0; var uz := f.length()
	o.hareketli = uz > 0.6; o.hizli = kovalar; o.kos = false
	var spd := 6.0
	if kovalar: spd = 9.1 if suren != null and suren.takim != o.takim else 8.6
	elif baskida: spd = 8.0
	elif o.kosu_bit > z: spd = 8.4
	elif uz > 10.0: spd = 7.0
	spd *= o.hiz_kat * toplu_kat(o) * (0.5 if o.toparlan > 0.0 else 1.0)
	var istek := Vector3.ZERO
	# varınca durur, hedef belirgin uzaklaşınca yeniden yürür (dur-kalk titremesi olmasın)
	if o.yuru and uz <= 0.35: o.yuru = false
	elif not o.yuru and uz > (0.4 if kovalar or baskida else 1.1): o.yuru = true
	if o.yuru:
		if not kovalar and not baskida: spd = minf(spd, 0.9 + uz * 1.6)
		istek = f / uz * spd
	if o.vs_t > 0.0: istek = _vurus_sonrasi(o, istek, dt)
	o.surus(dt, istek, benim, true)
	if istek == Vector3.ZERO and not benim: o.bak(top.position, dt)
	vurus(o)
	if kovalar and suren != null and suren.takim != o.takim: m._ai_kayma(o, suren, dt)

func _vurus_sonrasi(o, istek: Vector3, dt: float) -> Vector3:   # duran topu kullanan önce yerinde kalır, sonra yavaş yürür
	o.vs_t -= dt; var bd := d2(m.top.position, o.position); o.vs_uzak = maxf(o.vs_uzak, bd)
	if o.vs_t > 1.8: return Vector3.ZERO
	if (bd < 6.0 and o.vs_uzak > 10.0) or m.durum != "oyun": o.vs_t = 0.0; return istek
	return istek.limit_length(5.6 * (0.28 + 0.4 * clampf((35.0 - bd) / 29.0, 0.0, 1.0)))

# YAPAY ZEKÂ VURUŞ KARARI (aiVurus)
func vurus(o):
	var top = m.top
	if o.karar > 0.0 and top.sahip == o and d2(top.position, o.position) < 0.9 and m.durum == "oyun" and o.vurus_bekle <= 0.0 and not insan_takimi(o.takim) and z - o.kosu_bak > 0.3:   # sürerken başlayan koşuyu görür
		o.kosu_bak = z; if takim(o.takim).any(func(q): return q != o and q.kosu_bit > z + 0.9) and randf() < 0.45 and _kosuya(o): o.karar = 0.0; return
	if o.vurus_bekle > 0.0 or o.karar > 0.0 or insan_takimi(o.takim) or m.durum != "oyun" or top.position.y > 1.8: return
	if top.sahip == o and d2(top.position, o.position) > 1.0: return   # top ayağından açıkken vuramaz; önce yetişir
	if top.sahip != o:   # ilk vuruş: gelen top ayağa ulaştıysa
		if top.sahip != null or kilit > 0.0 or top.position.y > 0.95 or d2(top.position, o.position) > 0.8 or m._son_sut_takim != 0 or top.hiz.length() > 21.0: return
		if not pa.is_empty() and pa.pasor == o: return
	if m._ofs_takim == o.takim and m._ofs_aday.has(o): m._ofs_cal(o); return
	var er := 999.0; var d := dir(o); var onbos := true
	for r in rakipler(o):
		if r.dis: continue
		var rx: float = r.position.x - o.position.x; var rz: float = r.position.z - o.position.z; var rd := sqrt(rx * rx + rz * rz)
		er = minf(er, rd)
		if rd < 8.0 and rx * d / maxf(0.1, rd) > 0.45: onbos = false
	var baski := er < 3.2
	var sapma: float = (2.0 - (m.zor_kat if o.takim == -1 else 1.0)) * 1.2
	var kz: float = (randf() - 0.5) * Top.KALE_YARI * sapma * (1.35 - o.nIsb * 0.7)
	var uzak := Vector2(d * HLX - o.position.x, kz - o.position.z).length()
	var ss := (0.7 if uzak < 16.0 else (0.38 if uzak < 24.0 else 0.18)) if baski else (0.5 if uzak < 14.0 else (0.28 if uzak < 24.0 else 0.12))
	# KALE ÖNÜNDE KARAR (28 Ara denetimi): kararlar 0,8-1,6 sn arayla verildiği için hücumların çoğu kaleciye / savunmacıya sürülerek bitiyordu.
	# 26 m içinde 0,35 sn'de bir düşünür (şans buna göre bölünür); kaleci önünü kapatmadan vurur.
	if uzak < 26.0:
		ss = (0.70 if uzak < 16.0 else (0.46 if uzak < 21.0 else 0.30)) if baski else (0.60 if uzak < 14.0 else (0.44 if uzak < 19.0 else 0.30))
		var kl = null
		for r in rakipler(o): if r.mevki == "K" and not r.dis: kl = r
		if uzak < 20.0 and kl != null and d2(kl.position, o.position) < 7.5 and (kl.position.x - o.position.x) * d > 0.0: ss = 0.95
	if uzak < 31.0 and randf() < ss: m._sut(o, 0.6, Vector3(0, 0, kz)); return
	if o.position.x * d > HLX - 19.0 and absf(o.position.z) > 15.0 and randf() < (0.5 if baski else 0.3):   # kanattan orta: yerden ceza sahasına, yoksa havadan
		if m._pas(o, Vector3.ZERO, "yerdenOrta"): o.karar = 0.0; return
	var sur: float = o.nSur; var sikisti := er < 1.8 or baskidakiler(o, 2.6) >= 2
	if takim(o.takim).any(func(q): return q != o and q.kosu_bit > z) and randf() < 0.35 + 0.35 * clampf((o.nPas - 0.6) / 0.6, 0.0, 1.0):
		if _kosuya(o): o.karar = 0.0; return
	var sans := clampf(0.1 + (sur - 1.0) * 0.4, 0.05, 0.2) if sikisti else (clampf(0.22 + (sur - 1.0) * 0.8, 0.12, 0.4) if baski else (0.85 if onbos else minf(0.75, 0.55 + (sur - 1.0) * 0.5)))
	if randf() < sans:
		o.karar = 0.5 + randf() * 0.4 if baski else 0.8 + randf() * 0.8
		if uzak < 26.0: o.karar = minf(o.karar, 0.35)
		return
	if m._pas(o, Vector3.ZERO): return
	if not baski: o.karar = 0.4; return
	# RAKİP YARI SAHADA TOP DİKİLMEZ (28 Ara denetimi): önce geriye / yana kısa pas, o da yoksa topu saklar. Uzaklaştırma yalnız kendi yarısında.
	if o.position.x * d > -8.0 and randf() > _hf:
		if m._pas(o, Vector3.ZERO, "geri"): o.karar = 0.0; return
		o.karar = 0.3; return
	var y := signf(o.position.z); if y == 0.0: y = 1.0
	o.tek("Pas", 0.45, 1.3); o.vurus_bekle = 0.4; kilit = 0.3
	top.vur(Vector3(d * 19.0, 4.0, y * (4.0 + randf() * 6.0)), Vector3.ZERO, o); m._ofs_temizle(); m.ses.vurus(0.4)

func _kosuya(o) -> bool: return m._pas(o, Vector3.ZERO, "kosu") or m._pas(o, Vector3.ZERO, "kosuUst")

# ───────────── PAS ─────────────
# pasVer: alıcı seçimi ve topun hızı. {al, v} döner; uygun arkadaş yoksa boş.
func pas_sec(o, tercih: Vector3, tur: String) -> Dictionary:
	var d := dir(o); var P: Vector3 = o.position; var bp: Vector3 = m.top.position
	var rk := rakipler(o).filter(func(q): return not q.dis and q.mevki != "K"); var ad := []; var ara_var := false
	for q in takim(o.takim):
		if q == o or q.dis or q.mevki == "K": continue
		if (tur == "kosu" or tur == "kosuUst") and q.kosu_bit <= z: continue
		if q.kosu_bit > z and not insan_takimi(o.takim):   # koşana pas: top vardığında olacağı yere (kaleci alanına girmeden), üç adımda yaklaşır
			var hp: Vector3 = q.position; var kv: Vector3 = Vector3(d * 7.6, 0, clampf((q.kosu_z - q.position.z) * 0.5, -3.0, 3.0))
			for i in 3: hp = q.position + kv * clampf(d2(hp, P) / (13.5 if tur != "kosuUst" else 15.0) + 0.15, 0.4, 2.6)
			var T := clampf(d2(hp, P) / (13.5 if tur != "kosuUst" else 15.0) + 0.15, 0.4, 2.6); var uy: float = d2(hp, P)
			if absf(hp.x) < HLX - 7.0 and uy < (30.0 if tur != "kosuUst" else 42.0) and not rakipler(o).any(func(r): return not r.dis and d2(r.position, hp) / (7.0 if r.mevki == "K" else 7.8) < T + (0.15 if r.mevki == "K" else _mrj)):
				ad.append([q, hp.x, hp.z, true]); ara_var = true; continue   # rakip (kaleci dahil) oraya daha önce varamıyorsa
			if tur == "kosu" or tur == "kosuUst": continue
		var tv := minf(1.6, d2(q.position, P) / 13.0) * 0.6
		ad.append([q, q.position.x + q.hiz.x * tv, q.position.z + q.hiz.z * tv, false])
		if (q.position.x - P.x) * d > 4.0:
			var ox: float = q.position.x + d * 6.0; var oz: float = q.position.z
			if absf(ox) < HLX - (3.0 if insan_takimi(o.takim) else 9.0) and not rk.any(func(r): return Vector2(r.position.x - ox, r.position.z - oz).length() < 4.5): ad.append([q, ox, oz, true]); ara_var = true
	var xs := []
	for r in rakipler(o):
		if not r.dis: xs.append(r.position.x * d)
	xs.sort(); xs.reverse()
	var cz := maxf(xs[1] if xs.size() > 1 else -HLX, 0.0); var otx := bp.x * d; var yz := not insan_takimi(o.takim)
	var en = null; var bs := -1e9; var bh := Vector3.ZERO; var risk := 0.0
	for a in ad:
		var q = a[0]; var hx: float = a[1]; var hz: float = a[2]
		if tur == "ara" and ara_var and not a[3]: continue
		if tur == "kosu" and q.kosu_bit <= z: continue
		if tur == "yerdenOrta" and not (hx * d > HLX - 18.0 and absf(hz) < 15.0): continue
		var px: float = q.position.x * d; var ofs: bool = px > cz + 0.4 and px > otx + 0.4 and px > 0.0
		if ofs and yz and (px - cz > 0.9 or randf() > clampf(0.45 - (o.nPas - 0.7) * 0.5, 0.12, 0.45)): continue
		var vx := hx - P.x; var vz := hz - P.z; var u := sqrt(vx * vx + vz * vz)
		if u > (55.0 if tur == "uzun" else (42.0 if tur == "kosuUst" else 40.0)) or u < (16.0 if tur in ["uzun", "kosuUst"] else 3.5): continue
		var s := vx * d * 1.5 - u * 0.45
		if tur == "uzun" or tur == "kosuUst": s += u * 0.6
		if a[3]: s += 6.0
		if q.kosu_bit > z and not ofs: s += 10.0
		if ofs and not yz: s -= 15.0
		if tur == "geri": s = -u * 0.6
		elif vx * d < -3.0: s -= 6.0
		if tercih != Vector3.ZERO:
			if not yz:   # KULLANICI PASI (28 Ara denetimi): çubuğun gösterdiği yön belirler; "ileri gitsin" puanı yönün önüne geçmez
				var ac := rad_to_deg(acos(clampf((vx * tercih.x + vz * tercih.z) / u, -1.0, 1.0)))
				if ac > (50.0 if tur == "" else 60.0): continue
				s = 40.0 - ac * 1.5 - absf(u - (30.0 if tur == "uzun" else 14.0)) * (0.5 if tur == "uzun" else 0.9) + (5.0 if a[3] and tur == "ara" else (-6.0 if a[3] else 0.0)) - (12.0 if ofs else 0.0)
			else: s += (vx * tercih.x + vz * tercih.z) / u * 26.0
		var kes := 0.0; var mk := 99.0; var vo := maxf(8.0, 7.0 + u * 0.35)
		for r in rk:
			var rx: float = r.position.x - P.x; var rz: float = r.position.z - P.z; var t := (rx * vx + rz * vz) / (u * u)
			if t > 0.0 and t < 1.05:
				var yolu := absf(rx * vz - rz * vx) / u; var pay := 1.25 + maxf(0.0, t * u / vo - 0.2) * 5.5
				if yolu < pay: kes = maxf(kes, 1.0 - yolu / pay)
			mk = minf(mk, Vector2(r.position.x - hx, r.position.z - hz).length())
		if tur == "kosuUst": kes = maxf(0.0, 1.0 - mk / 4.0)   # savunmanın üstünden: yalnız düşeceği yerdeki rakip önemli
		s -= kes * (8.0 if tur == "uzun" else (55.0 if yz or tercih == Vector3.ZERO else 22.0))
		if mk < 2.5: s -= (2.5 - mk) * 7.0
		s += minf(6.0, mk) * 1.2
		if s > bs: bs = s; en = q; bh = Vector3(hx, 0, hz); risk = kes
	var ilr: bool = (bh.x - P.x) * d > 5.0 and P.x * d > -6.0   # rakip yarı sahada ileri pasta biraz daha cesur
	if en == null or (yz and risk > (0.7 if tur == "geri" else (_rsk if ilr else 0.45))): return {}
	if tur == "kosuUst":   # yere koşanın gerisinde düşer, sekip önüne yuvarlanır
		var yn := Vector3(bh.x - P.x, 0, bh.z - P.z).normalized(); return {"al": en, "v": pas_hizi(o, bh - yn * clampf(d2(bh, P) * 0.22, 4.0, 8.0), "uzun"), "hedef": bh, "u": d2(bh, bp)}
	return {"al": en, "v": pas_hizi(o, bh, tur), "hedef": bh, "u": d2(bh, bp)}

func pas_hizi(o, h: Vector3, tur: String) -> Vector3:
	var v := Vector3(h.x - m.top.position.x, 0, h.z - m.top.position.z); var u := maxf(0.5, v.length()); v /= u
	var np: float = o.nPas; var bsk := 0.0
	for q in rakipler(o):
		if not q.dis: var dd := d2(q.position, o.position); if dd < 2.5: bsk = maxf(bsk, 1.0 - dd / 2.5)
	var hf: Dictionary = m._hava_fizik()
	var sap: float = maxf(0.0, 1.1 - np) * 2.0 + bsk * maxf(0.0, 1.25 - np) * 0.5 + hf.sapma + (hf.uzunSapma if tur == "uzun" else 0.0)
	v = v.rotated(Vector3.UP, (randf() - 0.5) * sap)
	var isab: float = 0.97 + minf(0.2, maxf(0.0, np - 0.85) * 0.5) * 0.3 + (randf() - 0.5) * maxf(0.0, 1.1 - np) * 0.12
	if tur == "uzun": var L := lob_hizi(u * isab, lob_sure(u)); return v * L.x + Vector3.UP * L.y
	var vs := pas_varis(u, np) * (1.05 if tur == "ara" else 1.0)
	if tur == "yerdenOrta": vs = maxf(vs, 13.0)
	return v * yer_pas_hizi(u, vs) * isab + Vector3.UP * 0.5

# havaPasi: kale vuruşu, kaleci degajı ve orta; koşu noktasına düşer
func hava_pasi(o, mn: float, mx: float, ideal: float, yon := Vector3.ZERO) -> Dictionary:
	var d := dir(o); var bp: Vector3 = m.top.position; var en = null; var bs := -1e9; var bh := Vector3.ZERO; var bu := 0.0
	for q in takim(o.takim):
		if q == o or q.dis or q.mevki == "K": continue
		var T0 := 0.75 + d2(q.position, bp) * 0.022; var hx: float = q.position.x + q.hiz.x * T0 * 0.5; var hz: float = q.position.z + q.hiz.z * T0 * 0.5
		var vx := hx - bp.x; var vz := hz - bp.z; var u := sqrt(vx * vx + vz * vz)
		if u < mn or u > mx: continue
		var s := vx * d * 0.8 - absf(u - ideal) * 0.3
		if yon != Vector3.ZERO: s += (vx * yon.x + vz * yon.z) / u * 30.0
		var mk := 99.0
		for r in rakipler(o):
			if not r.dis: mk = minf(mk, Vector2(r.position.x - hx, r.position.z - hz).length())
		s += minf(8.0, mk) * 2.2 - (10.0 if mk < 2.0 else 0.0)
		if s > bs: bs = s; en = q; bh = Vector3(hx, 0, hz); bu = u
	if en == null: return {}
	var np: float = 0.6 + o.nKal if o.mevki == "K" else o.nPas; var hata := 0.4 + maxf(0.0, 1.1 - np) * bu * 0.07
	bh = Vector3(clampf(bh.x + randf_range(-hata, hata), -HLX + 1, HLX - 1), 0, clampf(bh.z + randf_range(-hata, hata), -HWZ + 1, HWZ - 1))
	var v := Vector3(bh.x - bp.x, 0, bh.z - bp.z); var u2 := maxf(1.0, v.length()); var L := lob_hizi(u2, lob_sure(u2))
	return {"al": en, "v": v / u2 * L.x + Vector3.UP * L.y, "hedef": bh, "u": u2}

func pas_yolda(o, al, h: Vector3): pa = {"p": al, "pasor": o, "takim": o.takim, "t": z, "hedef": h}

# ───────────── TOP SÜRME (topKontrol) ─────────────
# Top yalnız dokunuşla hareket eder; dokunuşlar arasında fizikle yuvarlanır. Rakip ancak kapma mücadelesini kazanırsa alır.
func sur(p, dt: float):
	var top = m.top; var b: Vector3 = top.position; var ds := d2(b, p.position)
	if p.dis or b.y > 1.2 or not (ds < 1.6 or (ds < 2.6 and z - p.surus_t < 0.7)): top.sahip = null; return
	var en = p if ds < 1.45 and p.vurus_bekle <= 0.0 else null; var bd := ds - 0.35 if en != null else 1.45
	for r in rakipler(p):
		if r.dis or r.mevki == "K" or r.kayiyor > 0.0 or r.vurus_bekle > 0.0 or float(r.get_meta("kap_kilit", 0.0)) > m._zaman(): continue
		var d := d2(b, r.position)
		if d < bd: bd = d; en = r
	if en == null: return
	if en != p:
		if bd > 1.05 or en.kap_t > 0.0: return
		en.kap_t = 0.45
		var k := 1.35 if baskidakiler(p, 2.6) >= 2 else 1.0
		if p.kos or Vector2(p.hiz.x, p.hiz.z).length() > 7.6: k *= 1.15
		if randf() > clampf(0.52 * en.nKap / maxf(0.6, p.nSur) * (1.0 + tasima(p) * 0.6) * k, 0.1, 0.88):
			en.vurus_bekle = 0.4
			if p.kilit <= 0.0 and p.tip >= 0 and p.ap and p.ap.has_animation("h_omuz"): p.tek("h_omuz", 0.45, 1.4)   # 30 Ara: kapmaya gelen rakibe omuz verip topu korur (Model Üretme)
			if p == m.kontrol and not m.demo: m.hud.goster("Çalım", 0.6)
			m._s("calim", p); return
		m._ist["kapma"] += 1; m._s("kapma", en); m._oyist(en, "kap"); m.ses.vurus(0.2)
		var kd := Vector3(en.position.x - b.x, 0, en.position.z - b.z).normalized(); var f: Vector3 = en.ileri()
		top.vur(kd * 1.6 + f * 1.2 + en.gh * 0.4, Vector3.ZERO, en); en.tek("h_ayakta_mudahale", 0.4, 2.2)
		p.vurus_bekle = 0.35; en.al_t = 0.3; en.vurus_bekle = 0.08; m._son_sut_takim = 0
		if en.takim == 1 and not m.demo: m.kontrol = en
		return
	_dokun(p, dt, ds)

func _dokun(p, dt: float, ds: float):
	var top = m.top; var b: Vector3 = top.position; var ns: float = p.nSur; var g: Vector3 = p.gh; var gv := Vector2(g.x, g.z).length()
	var f: Vector3 = Vector3(g.x, 0, g.z) / gv if gv > 0.4 else (p.get_meta("beceri").f if p.has_meta("beceri") else p.ileri())
	p.dok_t -= dt
	var itme := false; var ev: float = p.adim_evresi()
	var bas: bool = ev >= 0.0 and p.evre0 >= 0.0 and int(ev * 2.0) != int(p.evre0 * 2.0)   # ayak yere bastı
	p.evre0 = ev
	if p.dok_t <= 0.0 and gv > 0.8 and (bas or ev < 0.0 or p.dok_t < -0.25):
		p.dok_t = (0.30 if p.kos else 0.45) / maxf(0.7, ns); p.dok_ayak = -p.dok_ayak; itme = true
		if p.kos and not insan_takimi(p.takim) and randf() < maxf(0.0, 1.05 - ns) * 0.22:
			top.hiz = Vector3(g.x + f.x * 2.0, 0, g.z + f.z * 2.0); p.vurus_bekle = 0.28; p.surus_t = z; return
	var acil := (0.55 if p.kos else 0.3) * (0.75 + (1.15 - ns) * 0.9 + tasima(p) * 0.6) if gv > 0.8 else 0.0
	if p.al_t > 0.0: p.al_t -= dt
	var rx: float = b.x - p.position.x; var rz: float = b.z - p.position.z
	var once: float = rx * f.x + rz * f.z; var yan: float = -rx * f.z + rz * f.x; var ilk: bool = p.ilk or p.al_t > 0.0
	var keskin: bool = p.sur_f != Vector3.ZERO and p.sur_f.dot(f) < 0.82 and ds < 1.05 and once > -0.25
	p.sur_d -= dt
	var rv: Vector3 = top.hiz - g; rv.y = 0.0; var kac := rv.length(); var sonra := once + rv.dot(f) * 0.2; var gvh := minf(1.0, gv / 8.5)
	if (itme or ilk or keskin or sonra < 0.38 or once < 0.3 or absf(yan) > 0.38 or (gv < 0.4 and kac > 0.6)) and p.sur_d <= 0.0:
		var T := 0.3 if gv < 0.4 else maxf(0.2, (0.30 if p.kos else 0.42) / maxf(0.7, ns) * (1.0 - gvh * 0.25)); if ilk: T = 0.25
		var h := 0.45 if gv < 0.4 else (0.66 if p.kos else 0.52) + (1.15 - ns) * 0.2 + acil * 0.75 + gvh * 0.25
		var yh: float = p.dok_ayak * 0.07
		var hx: float = p.position.x + g.x * T + f.x * h - f.z * yh; var hz: float = p.position.z + g.z * T + f.z * h + f.x * yh
		var dv := Vector3((hx - b.x) / T - g.x, 0, (hz - b.z) / T - g.z).limit_length(4.5)
		top.hiz = Vector3(g.x + dv.x, top.hiz.y, g.z + dv.z); p.sur_d = 0.07; p.sur_f = f; p.ilk = false
	top.hiz.y = 0.0; top.position.y = Top.R; top.donus = Vector3.ZERO
	p.surus_t = z; top.son_dokunan = p

# Sahipsiz topu bu oyuncu şu an alabilir mi (kaleci eli hariç)
func alabilir(o, d: float, hizi: float) -> bool:
	if kilit > 0.0: return false
	var t = m.top; var alici: bool = not pa.is_empty() and pa.p == o
	if o != t.son_dokunan:
		if hizi > 2.5 and d > 0.8 and (t.position.x - o.position.x) * t.hiz.x + (t.position.z - o.position.z) * t.hiz.z < 0.0: return false   # daha varmadı
		if not alici and d > 1.45 - 0.6 * clampf((t.hiz.length() - 12.0) / 12.0, 0.0, 1.0): return false
	return d < 1.45

# Sert gelen top: ilk dokunuşla yavaşlar, hemen ayağa yapışmaz
func ilk_dokunus(o) -> bool:
	var t = m.top; var h := Vector2(t.hiz.x, t.hiz.z).length()
	o.ilk = true
	if h <= Vector2(o.hiz.x, o.hiz.z).length() + 7.0: return false
	var alici: bool = not pa.is_empty() and pa.p == o
	var k: float = minf(0.42, 0.24 + (0.0 if alici else maxf(0.0, h - 14.0) * 0.02) + maxf(0.0, 1.0 - o.nSur) * 0.15); var f: Vector3 = o.ileri()
	var yuk: float = t.position.y
	t.vur(Vector3(t.hiz.x * k + o.gh.x * 0.6 + f.x * 1.2, t.hiz.y, t.hiz.z * k + o.gh.z * 0.6 + f.z * 1.2), Vector3.ZERO, o)
	if o.mevki != "K" and o.kilit <= 0.0:   # 30 Ara: göğüs hizasındaki top göğüsle, diz hizasındaki karşılanarak yumuşatılır
		if yuk > 0.95: o.tek("h_gogus_kontrol", 0.45, 2.2)
		elif yuk > 0.4: o.tek("Top_Karsilama", 0.4, 1.6)
	o.al_t = 0.3; o.vurus_bekle = 0.16; m.ses.vurus(0.1); return true

# ───────────── KULLANICI KOŞUSU ─────────────
# Çubuk süzgeci (ölü bölge %10, 60 ms), Koş barı, baskı ve pas alıcısının kendiliğinden buluşması; istenen hızı döner
func insan(o, t: int, yon: Vector3, kos: bool, baski: bool, iptal: bool, dt: float) -> Vector3:
	var c: Dictionary = cubuk[t]
	var m0 := minf(1.0, yon.length()); var m1 := 0.0 if m0 < 0.1 else pow((m0 - 0.1) / 0.9, 1.1)
	var hx := yon.x / m0 * m1 if m0 > 0.0 else 0.0; var hy := yon.z / m0 * m1 if m0 > 0.0 else 0.0
	var a := 1.0 - exp(-dt / 0.06); var sm := Vector2(c.x, c.y).length()
	if sm > 0.2 and m1 > 0.2 and (c.x * hx + c.y * hy) / (sm * m1) < -0.5: c.x = hx; c.y = hy
	else: c.x += (hx - c.x) * a; c.y += (hy - c.y) * a
	if m1 == 0.0 and Vector2(c.x, c.y).length() < 0.05: c.x = 0.0; c.y = 0.0
	var g := Vector3(c.x, 0, c.y).limit_length(1.0); var top = m.top; var benim: bool = top.sahip == o
	if baski:
		var u: Vector3 = top.position + top.hiz * 0.25 - o.position; u.y = 0; var td := u.length()
		if td > 0.2 and g.length() < 0.35: g = u / td
		if td < 1.7 and yakin != null and yakin.takim != o.takim and not (top.sahip != null and top.sahip.has_meta("elde_t")): m._mudahale(o)
	if g.length() <= 0.1 and not iptal and not pa.is_empty() and pa.p == o and top.son_dokunan == pa.pasor:
		var u2: Vector3 = hedef(o) - o.position; u2.y = 0; var dd := u2.length()
		if dd > 0.4: g = u2 / dd * minf(1.0, dd / 2.0)
	if kos and g.length() <= 0.1 and not iptal and m.durum == "oyun": g = o.ileri()
	var kosar := (kos or baski) and g.length() > 0.1
	c.bar = clampf(c.bar + (-12.5 * (1.6 if benim else 1.0) if kosar else 15.0) * dt, 0.0, 100.0)
	o.kos = kosar; o.hareketli = g.length() > 0.1; o.hizli = kosar; o.insan = true
	var kg := 0.45 + 0.55 * minf(1.0, c.bar / 25.0) if kosar else 0.0
	var bn := baskidakiler(o, 2.2) if benim else 0
	return g * (5.6 + 3.3 * kg) * (0.78 if bn >= 2 else (0.86 if bn == 1 else 1.0)) * (0.5 if o.toparlan > 0.0 else 1.0) * o.hiz_kat * toplu_kat(o)

# Oyuncular iç içe girmez (yumuşak temas, en çok 2,5 m/sn)
func itme(dt: float):
	var L: Array = m.oyuncular; var n := L.size()
	for i in n:
		var a = L[i]
		if a.dis: continue
		var ax: float = a.position.x; var az: float = a.position.z
		for j in range(i + 1, n):
			var b = L[j]; var dx: float = b.position.x - ax
			if dx > 0.9 or dx < -0.9: continue
			var dz: float = b.position.z - az
			if dz > 0.9 or dz < -0.9 or b.dis: continue
			var d := sqrt(dx * dx + dz * dz)
			if d >= 0.9 or d < 0.0001: continue
			var u := Vector3(dx / d, 0, dz / d); var p := minf((0.9 - d) / 2.0, 2.5 * dt)
			a.position -= u * p; b.position += u * p; ax = a.position.x; az = a.position.z
			var y: float = (a.hiz - b.hiz).dot(u)
			if y > 0.0: a.hiz -= u * y * 0.25; b.hiz += u * y * 0.25
