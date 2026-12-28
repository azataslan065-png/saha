# Yalnız test (--duran-ag, iki cihaz): konuğun duran topları; konuk Pas'a basınca oyun kaç saniyede başlıyor
extends Node
var ana; var _kd := {}; var _nk := 0; var _kk := 0; var i := -1; var t := 0.0; var bas := 0.0; var top0 := 0.0
const T := ["tac", "korner", "kale", "serbest", "penalti", "tac", "korner"]
func _physics_process(dt: float):
	if ana.ag_rol == "": return
	t += dt
	if ana.ag_rol == "konuk":
		var dt_: String = ana._dk_tur()   # konuğun duran topunda kamera onun atıcısının arkasında
		if dt_ != "": _kd[dt_] = maxf(float(_kd.get(dt_, 0.0)), ana._kam_dg)
		if ana.durum in ["oyun", "duran", "baslama"] and ana.TEK.is_empty() and ana.VAR.is_empty():   # konuğun ekranı da sahaya bakmalı
			var k: Camera3D = ana.kamera; var f := -k.global_basis.z; var c := k.global_position + f * (k.global_position.y / maxf(0.02, -f.y)); _nk += 1
			if absf(c.z) > 37.0 or rad_to_deg(asin(clampf(-f.y, -1, 1))) > 72.0: _kk += 1; if _kk % 30 == 1: print("KONUKKAM KOTU ", ana.durum, ":", ana.duran_tur, " kam=", k.global_position.snappedf(0.1), " bak=", c.snappedf(0.1), " top=", ana.top.position.snappedf(0.1))
			if _nk % 600 == 0: print("KONUKKAM kare=", _nk, " kotu=", _kk, " duran top kamerasi=", _kd)
		bas += dt
		if bas > 1.5 and ana.durum in ["duran", "baslama"]: bas = 0.0; ana.hud.pas_bas = true
		return
	if i >= T.size():   # bitti: boşta kalan topta kim var, basınca oyun yürüyor mu
		if t > 4.0: t = 0.0; var sh = ana.top.sahip; print("DURANAG son top=", ana.top.position.snappedf(0.1), " sahip=", "yok" if sh == null else ("ev" if sh.takim == 1 else "dep") + str(sh.mevki) + (" ELIMDE" if sh == ana.kontrol else ""), " en yakin rakip=", snappedf((ana.dep if sh == null or sh.takim == 1 else ana.ev).map(func(o): return o.position.distance_to(ana.top.position)).min(), 0.1)); if sh != null and sh == ana.kontrol: ana.hud.pas_bas = true
		return
	if i < 0:
		if t > 14.0 and ana.durum == "oyun": _kur()
		return
	if ana.durum != "oyun" and fmod(t, 1.0) < dt: print("  t=%.0f %s ds=%.1f k2=%s atici=%s top=%s pas=%s" % [t, ana.durum, ana.durum_sure, ana.kontrol2 == ana.duran_oyuncu, ana._atici != null, ana.toplayici.aktif.size(), ("%.1f" % ana.duran_oyuncu.position.distance_to(ana.top.position))])
	if ana.durum == "oyun": print("DURANAG %s konuk %.1f sn" % [T[i], t]); set_physics_process(false); await get_tree().create_timer(1.5).timeout; set_physics_process(true); _kur()
	elif t > 30.0: print("DURANAG %s KİLİT" % T[i]); _kur()
func _kur():
	i += 1; t = 0.0
	if i >= T.size(): print("DURANAG bitti"); return
	ana.durum = "oyun"; ana.TEK = {}; ana.VAR = {}; ana.PEN = {}; ana.top.golde = false; ana.toplayici.sifirla(); var h: float = ana.hy(-1)
	match T[i]:
		"tac": ana.top.sahip = null; ana.top.disarida = false; ana.top.son_dokunan = ana.ev[7]; ana.top.position = Vector3(10, 0.11, 31.0); ana.top.hiz = Vector3(1, 6, 24)   # gerçekten vurulur
		"korner": ana._out_oldu(Vector3(h * 53.0, 0.1, 12), ana.ev[7])
		"kale": ana._out_oldu(Vector3(-h * 53.0, 0.1, 12), ana.ev[7])
		_: ana._duran_baslat(T[i], -1, Vector3(h * (26.0 if T[i] == "serbest" else 41.5), 0.11, 0))
