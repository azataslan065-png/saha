# Oynanış ölçümü (yalnız test: --oyn-olc=SN). Yapay zekâ maçında hız, ivme, pas, kapma, şut ve yerleşim sayıları.
extends RefCounted
var m
var sn := 0.0; var bitis := 120.0
var h := {}      # anahtar: [toplam, adet]
var say := {}
var _once := {}
var _s0 = null
var _bos := 0.0
func ek(k: String, v: float):
	var a: Array = h.get(k, [0.0, 0]); a[0] += v; a[1] += 1; h[k] = a
func adim(dt: float):
	if m.durum != "oyun": _once.clear(); return
	sn += dt
	var s = m.top.sahip
	if s != _s0:
		if s != null and _s0 != null and s.takim != _s0.takim: say["el_degisti"] = int(say.get("el_degisti", 0)) + 1
		if s != null: _s0 = s; say["sahiplik"] = int(say.get("sahiplik", 0)) + 1
	for o in m.oyuncular:
		if o.dis or o.mevki == "K": continue
		var v: float = Vector2(o.hiz.x, o.hiz.z).length()
		ek("hiz_toplu" if o == s else "hiz_topsuz", v)
		say["enhizli"] = maxf(float(say.get("enhizli", 0.0)), v)
		if _once.has(o): ek("ivme", (o.hiz - _once[o]).length() / dt)
		_once[o] = o.hiz
	if s != null and s.mevki != "K":
		ek("top_uzaklik", Vector2(m.top.position.x - s.position.x, m.top.position.z - s.position.z).length())
		var en := 99.0
		for r in m.oyuncular:
			if r.takim != s.takim and not r.dis and r.mevki != "K": en = minf(en, r.position.distance_to(s.position))
		ek("rakip_uzaklik", en); ek("rakip_1_5m", 1.0 if en < 1.5 else 0.0)
	for t in [1, -1]:
		var xs := []
		for o in (m.ev if t == 1 else m.dep):
			if not o.dis and o.mevki != "K": xs.append(o.position.x)
		ek("blok_boy", xs.max() - xs.min())
	_bos = _bos + dt if s == null else 0.0
	if _bos > 5.0:
		_bos = 0.0; var t = m.top; var k = m.oyn.kov
		print("TAKILDI t=%.1f top=%s v=%s son=%s kilit=%.2f pa=%s" % [sn, t.position, t.hiz, [t.son_dokunan.takim, t.son_dokunan.sira, t.son_dokunan.mevki] if t.son_dokunan else null, m.oyn.kilit, m.oyn.pa.size()])
		for x in [1, -1]: print("   kov %d yer=%s hiz=%s bekle=%.2f hedef=%s kayiyor=%.1f kilit=%.1f kontrol=%s" % [k[x].sira, k[x].position, k[x].hiz, k[x].vurus_bekle, k[x].yz_hedef, k[x].kayiyor, k[x].kilit, k[x] == m.kontrol])
	ek("sahipsiz", 1.0 if s == null else 0.0)
	if sn >= bitis:
		var l := []
		for k in h: l.append("%s=%.2f" % [k, h[k][0] / maxf(1, h[k][1])])
		print("OLC ", " ".join(l), " ", say, " ", m._ist, " ist=", m.istat[1], m.istat[-1], " skor=", m.skor)
		m.get_tree().quit()
