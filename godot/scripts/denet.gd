# Yalnız test (--denet=SN): yapay zekâ maçını her karede denetler; kural, fizik, hareket, animasyon ve akış hatalarını sayar, ilk örnekleri yazar
extends RefCounted
var m; var bitis := 600.0; var sn := 0.0; var top_sn := 0.0
var H := {}; var O := {}; var S := {}; var _y := {}; var _r := {}; var _t := {}; var _dn := {}; var _yk := []; var _at := {}
var _tp := Vector3.ZERO; var _th := Vector3.ZERO; var _tv := false; var _sh = null; var _sd := []; var _dur := ""; var _dt := 0.0; var _bos := 0.0; var _tut := 0.0; var _son = null
var _pas := {}; var P := {}; var SUT := []; var _skor := [0, 0]; var _pasn := 0; var _yan := {}; var _anim := {}; var _kay := {}; var _don := {}
func hata(k: String, ek := ""):
	H[k] = int(H.get(k, 0)) + 1
	if not O.has(k): O[k] = []
	if O[k].size() < 3: O[k].append("t=%.1f %s" % [sn, ek])
func say(k: String, v := 1.0): S[k] = float(S.get(k, 0.0)) + v
func ad(o) -> String: return "%d/%d%s" % [o.takim, m.oyuncular.find(o) % 11, o.mevki] if o != null else "-"
func adim(dt: float):
	sn += dt
	var t = m.top; var p: Vector3 = t.position; var oyun: bool = m.durum == "oyun"
	# durum süreleri
	if m.durum != _dur: say("durum_" + m.durum); _dur = m.durum; _dt = 0.0
	_dt += dt; say("sn_" + m.durum, dt)
	if m.durum in ["duran", "baslama"] and _dt > 14.0 and _dt - dt <= 14.0: hata("duran_top_gecikti", "%s %s" % [m.duran_tur, ad(m.duran_oyuncu)])
	# top
	if not p.is_finite() or not t.hiz.is_finite(): hata("top_NaN")
	if p.y < -0.05 or p.y > 45.0: hata("top_yukseklik", str(p))
	if oyun:
		top_sn += dt
		if ix_k(p, t) and Engine.get_physics_frames() % 6 == 0:
			say("kt_" + ("sahipsiz" if t.sahip == null else ("K" if t.sahip.mevki == "K" else ("sav" if t.sahip.position.x * m.hy(t.sahip.takim) < 0.0 else ("hucum_bekle" if t.sahip.vurus_bekle > 0.0 else ("hucum_karar" if t.sahip.karar > 0.0 else "hucum_uzak"))))))
		say("k_uc", dt if absf(p.x) > 35.0 else 0.0); say("k_kutu", dt if absf(p.x) > 36.0 and absf(p.z) < 20.0 else 0.0); say("k_orta", dt if absf(p.x) < 17.5 else 0.0)
		var tk: int = t.son_dokunan.takim if t.son_dokunan != null else 0; var ix: float = p.x * m.hy(tk) if tk != 0 else 0.0
		if tk != int(_t.get("tk", 0)):
			var mx: float = _t.get("mx", -99.0)
			if _t.get("tk", 0) != 0:
				say("hucum"); say("hucum_uc" if mx > 35.0 else ("hucum_yari" if mx > 0.0 else "hucum_geri"))
				if mx > 35.0:
					var kl: bool = t.son_dokunan.mevki == "K"
					say("uc_%s_%s" % ["kaleci" if kl else "oyuncu", ("sut" if m._ist.sut > int(_t.get("s0", 0)) else ("pas_" + str(_t.get("ptur", "")) if float(_t.get("psn", -9.0)) > sn - 3.0 else "surus"))])
					if kl: _yk.append("%.0f,%.0f>%.0f,%.0f h%.0f" % [_t.get("px", 0.0), _t.get("pz", 0.0), -ix, p.z, _t.get("ph", 0.0)])
					else: _yk.append("!%.0f,%.0f(%.1fs)k%.1f" % [-ix, p.z, sn - float(_t.get("uct", sn)), float(_t.get("kr", 0.0))])
			_t["tk"] = tk; _t["mx"] = ix; _t["s0"] = m._ist.sut
		if tk != 0:
			if ix > 35.0 and float(_t.get("ucx", 0.0)) <= 35.0: _t["uct"] = sn
			_t["ucx"] = ix; if t.sahip != null: _t["kr"] = t.sahip.karar
			_t["mx"] = maxf(float(_t.get("mx", -99.0)), ix)
		if OS.has_environment("IZ") and ix > 34.0 and absf(p.z) > 24.0 and Engine.get_physics_frames() % 15 == 0:
			var q0 = t.sahip if t.sahip != null else t.son_dokunan; var er := 99.0
			for r in m.oyn.rakipler(q0): er = minf(er, _d2(r.position, p))
			print("DENET iz t=%.2f top=%.1f,%.1f v=%.1f sahip=%s son=%s d=%.2f bekle=%.2f karar=%.2f kilit=%.2f rakip=%.1f hiz=%.1f hedef=%s pa=%s" % [sn, ix, p.z, t.hiz.length(), ad(t.sahip), ad(t.son_dokunan), _d2(q0.position, p), q0.vurus_bekle, q0.karar, m.oyn.kilit, er, q0.hiz.length(), q0.yz_hedef.snappedf(0.1), m.oyn.pa.size()])
		if t.hiz.length() > 42.0: hata("top_asiri_hiz", str(t.hiz.length()))
		if absf(p.x) > 53.2 and absf(p.z) > 3.8 or absf(p.z) > 34.8:
			_bos += dt
			if _bos > 0.3: hata("top_disarida_oyun_suruyor", str(p)); _bos = -99.0
		else: _bos = 0.0
		if _tv:
			var s: float = _tp.distance_to(p); var bek: float = maxf(_th.length(), t.hiz.length()) * dt
			if s > bek + 0.45: hata("top_isinlandi", "%.2f m sahip=%s son=%s anim=%s v=%.1f→%.1f" % [s, ad(t.sahip), ad(t.son_dokunan), t.son_dokunan.simdiki if t.son_dokunan else "", _th.length(), t.hiz.length()])
		_tv = true
		# sahiplik titremesi
		if t.sahip != _sh: _sd.append(sn); _sh = t.sahip
		while _sd.size() > 0 and sn - _sd[0] > 1.0: _sd.pop_front()
		if _sd.size() > 7: hata("sahiplik_titremesi", "%d degisim/sn %s" % [_sd.size(), ad(t.son_dokunan)]); _sd.clear()
		if t.sahip != null and t.sahip.mevki == "K" and t.sahip.has_meta("elde_t"): _tut += dt; if _tut > 8.0 and _tut - dt <= 8.0: hata("kaleci_topu_cok_tuttu", ad(t.sahip))
		else: _tut = 0.0
		if t.sahip == null and t.hiz.length() < 0.25: _t["bos"] = float(_t.get("bos", 0.0)) + dt
		else: _t["bos"] = 0.0
		if _t.bos > 2.5: hata("sahipsiz_duran_top", str(p)); _t.bos = -99.0
		if m._ist.pas != _pasn:
			_pasn = m._ist.pas
			if not _pas.is_empty() and not m.oyn.pa.is_empty(): say("pas_ok" if m.oyn.pa.takim == _pas.tk else "pas_kes")
			_t["psn"] = sn; _t["sg"] = 1; _t["px"] = p.x * m.hy(tk if tk != 0 else 1); _t["pz"] = p.z; _t["ph"] = t.hiz.length(); _t["ptur"] = "uz" if t.hiz.y > 2.0 else "yer"
			if not m.oyn.pa.is_empty(): _pas = {"t": sn, "k": m.oyn.pa.pasor, "a": m.oyn.pa.p, "u": _d2(p, m.oyn.pa.hedef), "tk": m.oyn.pa.takim, "h": t.hiz.length(), "y": t.hiz.y}; say("pas"); say("pas_u", _pas.u)
		if not _pas.is_empty():
			var sd = t.son_dokunan
			if sd != null and sd != _pas.k: say("pas_ok" if sd.takim == _pas.tk else "pas_kes"); say("pas_alici" if sd == _pas.a else "pas_baska"); say("pas_sure", sn - _pas.t); _pas = {}
			elif sn - _pas.t > 5.0: hata("pas_yarim_kaldi", "%s→%s u=%.0f h=%.1f" % [ad(_pas.k), ad(_pas.a), _pas.u, _pas.h]); _pas = {}
	else:
		_tv = false; _sd.clear(); _sh = t.sahip
		if not _pas.is_empty(): say("pas_disari" if m.durum == "duran" else "pas_diger"); _pas = {}
	_tp = p; _th = t.hiz
	if m.skor != _skor: say("gol"); print("DENET gol t=%.1f dk=%s skor=%s top=%s" % [sn, m.mac_dakika(), m.skor, p]); if absf(p.z) > 3.8 or p.y > 2.6: hata("gol_kale_disinda", str(p))
	_skor = m.skor.duplicate()
	# oyuncular
	for o in m.oyuncular:
		if o.dis or not o.visible: _y.erase(o); continue
		var q: Vector3 = o.position
		if not q.is_finite(): hata("oyuncu_NaN", ad(o)); continue
		if absf(q.x) > 57.0 or absf(q.z) > 38.5: hata("oyuncu_saha_disi", ad(o) + str(q)) if oyun else null
		if oyun and _y.has(o):
			var v: float = _d2(q, _y[o]) / dt; var ry: float = wrapf(o.rotation.y - _r[o], -PI, PI) / dt
			if v > 13.5: hata("oyuncu_isinlandi", "%s %.1f m/sn anim=%s" % [ad(o), v, o.simdiki])
			var y0: float = _yan.get(o, 0.0)
			if absf(ry) > 5.0 and signf(ry) != signf(y0) and y0 != 0.0: _don[o] = _don.get(o, []) + [sn]
			if absf(ry) > 1.0: _yan[o] = ry
			var L: Array = _don.get(o, []); while L.size() > 0 and sn - L[0] > 1.0: L.pop_front()
			_don[o] = L
			if L.size() >= 6: hata("donus_titremesi", "%s anim=%s sahip=%s hiz=%.1f" % [ad(o), o.simdiki, t.sahip == o, o.hiz.length()]); _don[o] = []
			# animasyon-hız uyumu
			var kosu: bool = o.simdiki in ["Kosu_Hafif", "Kosu_Hizli", "Depar", "Kosu_Geri", "Top_Surme", "Yuruyus", "Geri"] or o.simdiki.begins_with("Yan")
			var kot := ""
			if v > 2.2 and not kosu and o.kilit <= 0.0 and o.kayiyor <= 0.0 and o.dalis <= 0.0: kot = "kayarak_gidiyor:" + o.simdiki
			elif v < 0.25 and o.simdiki in ["Kosu_Hizli", "Depar", "Kosu_Hafif"]: kot = "yerinde_kosuyor:" + o.simdiki
			elif v > 1.5 and v < 9.5 and o.kilit > 0.0 and o.kayiyor <= 0.0 and o.dalis <= 0.0 and not kosu and o.simdiki in ["Bekle", "Sevinc"]: kot = "kilitli_kayma:" + o.simdiki
			if kot != "":
				_anim[o] = float(_anim.get(o, 0.0)) + dt
				if _anim[o] > 0.35: hata("anim_" + kot.get_slice(":", 0), "%s %s v=%.1f" % [ad(o), o.simdiki, v]); _anim[o] = -1.0
			else: _anim[o] = 0.0
			if o.simdiki != _dn.get(o, ""): _at["%s→%s" % [_dn.get(o, "?"), o.simdiki]] = int(_at.get("%s→%s" % [_dn.get(o, "?"), o.simdiki], 0)) + 1; _dn[o] = o.simdiki; _kay[o] = _kay.get(o, []) + [sn]
			var K: Array = _kay.get(o, []); while K.size() > 0 and sn - K[0] > 1.0: K.pop_front()
			_kay[o] = K
			if K.size() >= 7: hata("anim_titremesi", "%s son=%s hiz=%.1f" % [ad(o), o.simdiki, v]); _kay[o] = []
		_y[o] = q; _r[o] = o.rotation.y
	if oyun and (Engine.get_physics_frames() % 6) == 0:
		for i in m.oyuncular.size():
			for j in range(i + 1, m.oyuncular.size()):
				var a = m.oyuncular[i]; var b = m.oyuncular[j]
				if a.dis or b.dis or a.kayiyor > 0.0 or b.kayiyor > 0.0: continue
				if _d2(a.position, b.position) < 0.35: var kk := "%d_%d" % [i, j]; _t[kk] = float(_t.get(kk, 0.0)) + 0.1; if _t[kk] > 0.6: hata("ic_ice", ad(a) + " " + ad(b)); _t[kk] = -2.0
	for t2 in [1, -1]:
		for k in m.istat[t2]:
			if k == "sahiplik": continue
			var kk := "%d%s" % [t2, k]; var v2: float = m.istat[t2][k]; var o2: float = _t.get(kk, 0.0)
			if v2 > o2: say("ist_" + k, v2 - o2)
			_t[kk] = v2
	if m.durum == "duran" and _dt <= dt * 1.5: say("dt_" + m.duran_tur)
	# olaylar
	if sn >= bitis:
		var K2 := S.keys(); K2.sort(); var l := []; for k in K2: l.append("%s=%.0f" % [k, S[k]])
		print("DENET hata/10dk ", H.values().reduce(func(a, b): return a + b, 0) / sn * 600.0); print("DENET ozet oyun_sn=%.0f skor=%s ist=%s %s %s" % [top_sn, m.skor, m._ist, m.istat[1], m.istat[-1]]); print("DENET ", " ".join(l))
		print("DENET kaleciye ", _yk.slice(0, 60)); var AK := _at.keys(); AK.sort_custom(func(a, b): return _at[a] > _at[b]); print("DENET gecis ", AK.slice(0, 16).map(func(k): return "%s=%d" % [k, _at[k]]))
		for k in H: print("DENET HATA %-28s %4d  %s" % [k, H[k], O[k]])
		m.get_tree().quit()
func _d2(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()

func ix_k(p: Vector3, _t2) -> bool: return absf(p.x) > 34.0 and absf(p.z) < 20.0
