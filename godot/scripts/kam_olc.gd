# Yalnız test (--kam-olc): seçilen açı maç boyunca korunuyor mu? Her karede kamera konumu ile seçilen açının olması gereken yeri karşılaştırılır
extends Node
var ana; var M := ["yayin", "yakin", "arkadan", "kus"]; var i := -1; var t := 0.0; var n := 0; var S := {}; var ac := false
func _physics_process(dt):
	if not ana.oyun_acik and not ana.demo: return
	t -= dt
	if t <= 0.0:
		if i >= 0: print("KAMOLC %-8s kare=%d sapan=%%%.1f %s ayar=%s" % [M[i], n, 100.0 * S.values().reduce(func(a, b): return a + b, 0) / maxf(1.0, n), S, ana.ayarlar.al("kamera")])
		i += 1; n = 0; S = {}; t = float(OS.get_environment("KS")) if OS.has_environment("KS") else 90.0
		if i >= M.size(): get_tree().quit(); return
		ana.ayarlar.yaz("kamera", M[i]); ana._kam_otur = true; return
	if not ana.TEK.is_empty() or not ana.VAR.is_empty(): return
	n += 1; var k: Vector3 = -ana.kamera.global_basis.z; var y: float = ana.kamera.position.y
	var iyi: bool = {"yayin": y > 15.0 and k.z < -0.75, "yakin": y > 5.6 and y < 7.0 and k.z < -0.7, "arkadan": y > 6.9 and y < 8.5 and k.x * ana.hy(1) > 0.75, "kus": y > 40.0}[M[i]]
	if not iyi: var a: String = ana.durum + ":" + String(ana.duran_tur); S[a] = int(S.get(a, 0)) + 1
