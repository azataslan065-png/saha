# MAÇ ÖNÜ VE MAÇ SONU BAĞLAMI (saha.html _spkBaglamOn / _spkBaglamSon / _spkLigSampiyonMu): spikerin maça özel kayıtları için maçın durumu
extends RefCounted
static func turnuva(ana) -> Dictionary:
	var t = ana.oda_veri.get("turnuva") if ana.oda_veri is Dictionary else null; if not (t is Dictionary) or not t.get("tid"): return {}
	var r := int(t.get("r", 0)); var b = null; var A = ana.arkadas; if A and A.trn_id == String(t.tid) and A.trn is Dictionary: b = A.trn.get("boyut")
	if b == null: b = await ana.veri._oku("sahaTurnuva/%s/boyut" % String(t.tid))
	if b == null: return {"r": r, "ad": ""}
	var k := float(b) / pow(2.0, r); return {"r": r, "ad": "final" if k <= 2.0 else ("yari" if k <= 4.0 else "ceyrek")}
static func lig_durum(ana, fk) -> Dictionary:
	if not (fk is Dictionary): return {}
	var F: Dictionary = ana.veri.fikstur; var m = F.get(fk.matchId); if not (m is Dictionary): return {}
	var W := []; for x in F.values(): if x is Dictionary and int(x.get("week", 0) if x.get("week") else 0) > 0: W.append(int(x.week))
	var L: Array = ana.veri.puan_tablosu(); var s := {}; for x in L: s[x.id] = x
	return {"m": m, "w": int(m.get("week", 0) if m.get("week") else 0), "min": W.min() if W.size() > 0 else 0, "max": W.max() if W.size() > 0 else 0, "L": L, "sira": s}
static func on(ana) -> Array:
	var B := []; var T: Dictionary = await turnuva(ana)
	if not T.is_empty():
		if T.ad != "": B.append({"final": "onFinal", "yari": "onYari", "ceyrek": "onCeyrek"}[T.ad])
		B.append("onTurnuva"); return B
	var D := lig_durum(ana, ana.lig_fk)
	if not D.is_empty():
		if D.w > 0 and D.w == D.max and D.max > D.min: B.append("onSezonFinali")
		elif D.w > 0 and D.w == D.min: B.append("onLigAcilis")
		if D.w > D.min + 1 and D.L.size() > 2:
			var h = D.sira.get(String(D.m.homeId)); var a = D.sira.get(String(D.m.awayId)); var l: Dictionary = D.L[0]
			if h and a and h.sira <= 3 and a.sira <= 3 and h.O > 0: B.append("onZirve")
			if l.O > 0 and l.P > D.L[1].P and l.id in [String(D.m.homeId), String(D.m.awayId)]: B.append("onLider")
		return B
	if ana.ag_rol != "": B.append("onArkadas")
	return B
static func sampiyon(ana, fk) -> Dictionary:   # bu maçla şampiyonluk kesinleşti mi / sezon bitti mi
	var D := lig_durum(ana, fk); if D.is_empty(): return {"sampiyon": false, "bitti": false}
	var bh: bool = fk.benTarafHome; var asil: Dictionary = ana.veri.fikstur
	var hes := func(dahil: bool) -> Dictionary:
		var K: Dictionary = asil.duplicate(); var y: Dictionary = asil[fk.matchId].duplicate(); y["played"] = dahil or false
		if dahil: y["homeGoals"] = ana.skor[0] if bh else ana.skor[1]; y["awayGoals"] = ana.skor[1] if bh else ana.skor[0]
		K[fk.matchId] = y; ana.veri.fikstur = K; var L: Array = ana.veri.puan_tablosu(); ana.veri.fikstur = asil
		var kalan := func(id): return K.values().filter(func(x): return x is Dictionary and not x.get("played", false) and (String(x.get("homeId", "")) == id or String(x.get("awayId", "")) == id)).size()
		var hepsi: bool = K.values().all(func(x): return not (x is Dictionary) or x.get("played", false)); if L.is_empty(): return {"kesin": false, "hepsi": hepsi, "lider": null}
		return {"kesin": hepsi or L.slice(1).all(func(x): return L[0].P > x.P + 3 * kalan.call(x.id)), "hepsi": hepsi, "lider": L[0]}
	var a: Dictionary = hes.call(false); var b: Dictionary = hes.call(true); var bu: bool = b.lider != null and b.lider.id in [String(D.m.homeId), String(D.m.awayId)]; var son: bool = b.hepsi and not a.hepsi
	return {"sampiyon": bu and ((b.kesin and not a.kesin) or son), "bitti": son or (D.w > 0 and D.w == D.max and D.max > D.min), "lider": b.lider}
static func son(ana, fk) -> Array:
	var B := []; var evA: bool = fk == null or bool(fk.benTarafHome); var gE: int = ana.skor[0] if evA else ana.skor[1]; var gD: int = ana.skor[1] if evA else ana.skor[0]
	var pen = ana.PEN.get("sonuc") if ana.PEN.get("sonuc") is Array and ana.PEN.sonuc[0] != ana.PEN.sonuc[1] else null; var kaz := signi(ana.skor[0] - ana.skor[1])
	if kaz == 0 and pen: kaz = 1 if pen[0] > pen[1] else -1
	var T: Dictionary = await turnuva(ana); var lg := sampiyon(ana, fk)
	if lg.sampiyon: B.append("sonLigSampiyon")
	if not T.is_empty(): B.append("sonTurnuvaTekrar" if kaz == 0 else ("sonTurnuvaSampiyon" if T.ad == "final" else "sonTurAtladi"))
	if pen: B.append("sonPenalti")
	if lg.bitti: B.append("sonSezonBitti")
	if kaz != 0 and gE != gD:
		if ana.en_kotu[kaz] < 0: B.append("sonGeriDonus")
		if ana.gec_gol: B.append("sonSonDakika")
		if ana.mv.ist.values().filter(func(x): return x.t == kaz).reduce(func(t, x): return t + x.kurt, 0) >= 3: B.append("sonKaleciYildiz")
		if absi(gE - gD) >= 3: B.append("sonFarkli")
		B.append("sonEv" if gE > gD else "sonDep")
	elif gE == gD and not pen:
		if gE == 0: B.append("sonGolsuz")
		B.append("sonBer")
	return B
