# Yalnız test (--duran-ag, iki cihaz): konuğun duran topları; konuk Pas'a basınca oyun kaç saniyede başlıyor
extends Node
var ana; var i := -1; var t := 0.0; var bas := 0.0; var top0 := 0.0
const T := ["tac", "korner", "kale", "serbest", "penalti", "tac", "korner"]
func _physics_process(dt: float):
	if ana.ag_rol == "": return
	t += dt
	if ana.ag_rol == "konuk":
		bas += dt
		if bas > 1.5 and ana.durum in ["duran", "baslama"]: bas = 0.0; ana.hud.pas_bas = true
		return
	if i >= T.size(): return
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
		"tac": ana._out_oldu(Vector3(10, 0.1, 34.6), ana.ev[7])
		"korner": ana._out_oldu(Vector3(h * 53.0, 0.1, 12), ana.ev[7])
		"kale": ana._out_oldu(Vector3(-h * 53.0, 0.1, 12), ana.ev[7])
		_: ana._duran_baslat(T[i], -1, Vector3(h * (26.0 if T[i] == "serbest" else 41.5), 0.11, 0))
