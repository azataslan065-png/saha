# Yalnız test (--dkam-test): kullanıcının duran toplarında kamera atıcının arkasında mı, ekran kaydırınca dönüyor mu, pas bakılan yöne mi gidiyor, sonra seçilen açıya dönüyor mu? (29 Ara, AZAT)
extends Node
var ana; var hata := 0; var say := 0
func _k(i: int): for q in i: await get_tree().physics_frame
func b(ad: String, iyi: bool, ek = ""):
	say += 1; if not iyi: hata += 1; print("DKAM HATA ", ad, " ", ek)
func dok(p: Vector2, bas: bool, i: int): var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = bas; ana.get_viewport().push_input(e, true)
func kay(px: float):
	var S: Vector2 = ana.get_viewport().get_visible_rect().size; var p := S * Vector2(0.5, 0.35); dok(p, true, 5)
	for i in 10: var e := InputEventScreenDrag.new(); e.index = 5; e.relative = Vector2(S.x * px / 10.0, 0); p += e.relative; e.position = p; ana.get_viewport().push_input(e, true); await _k(1)
	dok(p, false, 5)
func ileri() -> Vector3: var f: Vector3 = -ana.kamera.global_basis.z; f.y = 0; return f.normalized()
func kur(t: String, tk: int):
	ana._panel_kapat(); ana.TEK = {}; ana.VAR = {}; ana.PEN = {}; ana.durum = "oyun"; ana.sure = 60.0; ana.devre = 1; ana.duran_oyuncu = null; ana.toplayici.sifirla(); ana.top.sahip = null; ana.top.disarida = false; ana.top.golde = false
	var h: float = ana.hy(tk); var r = (ana.dep if tk == 1 else ana.ev)[5]; await _k(30)
	match t:
		"tac": ana._out_oldu(Vector3(-14, 0.1, 34.6), r)
		"tacuzak": ana._out_oldu(Vector3(14, 0.1, -34.6), r)
		"korner": ana._out_oldu(Vector3(h * 53.0, 0.1, 12), r)
		"korneruzak": ana._out_oldu(Vector3(h * 53.0, 0.1, -12), r)
		"kale": ana._out_oldu(Vector3(-h * 53.0, 0.1, 12), r)
		"serbest": ana._duran_baslat("serbest", tk, Vector3(h * 24.0, 0.11, 8))
	for q in 400: await _k(1); if ana._atici == null and ana.toplayici.aktif.is_empty(): break
	await _k(60)
func _ready():
	while ana.menu == null or ana.veri.takimlar.is_empty(): await _k(5)
	ana._mac_baslat("rastgele"); await _k(15)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat()
	ana._mac_gir("rastgele", "", {}); await _k(10)
	if ana.toren != null and ana.toren.aktif: ana.toren.bitis = Callable(); ana.toren.bitir()
	await _k(60)
	for m in ["yayin", "yakin", "arkadan", "kus"]:
		ana._kam_mac = m
		for t in ["tac", "tacuzak", "korner", "korneruzak", "kale", "serbest"]:
			var ad: String = m + "/" + t
			for dn in 3:   # önceki vuruş bu arada gol ya da VAR'a gidebilir: durum temizlenip yeniden kurulur
				ana.TEK = {}; ana.VAR = {}; ana.PEN = {}; ana.top.sahip = null; ana.top.hiz = Vector3.ZERO; ana.top.position = Vector3(0, 0.11, 0); ana.top.son_dokunan = null; ana.top.golde = false; ana.top.disarida = false; ana.hud.tekrar_gizle = false; ana.hud.var_ekran = false; ana.durum = "oyun"; await _k(4)
				await kur(t, 1); if ana.durum == "duran" and ana.duran_oyuncu != null: break
			var o = ana.duran_oyuncu
			if ana.durum != "duran" or o == null: b(ad + " kurulamadi", false, ana.durum); continue
			var k: Vector3 = ana.kamera.global_position; var d: Vector3 = o.position - k; d.y = 0; var e: Vector2 = ana.kamera.unproject_position(o.position + Vector3(0, 1, 0)) / ana.get_viewport().get_visible_rect().size
			b(ad + " kamera aticinin arkasinda", d.length() < 15.0 and d.normalized().dot(ileri()) > 0.9 and k.y < 9.0, "uzak=%.1f yon=%.2f y=%.1f" % [d.length(), d.normalized().dot(ileri()), k.y])
			b(ad + " atici ekranda", e.x > 0.2 and e.x < 0.8 and e.y > 0.2 and e.y < 0.95, str(e.snappedf(0.01)))
			var f0 := ileri(); await kay(0.15); await _k(40); var sag := f0.signed_angle_to(ileri(), Vector3.UP)
			b(ad + " saga kaydirinca saga doner", sag < -0.15, snappedf(sag, 0.01)); await kay(-0.3); await _k(40); var sol := f0.signed_angle_to(ileri(), Vector3.UP); b(ad + " sola kaydirinca sola doner", sol > 0.15, snappedf(sol, 0.01))
			b(ad + " cubuk takilmaz", ana.hud.joy == Vector2.ZERO and ana.hud._joy_id == -1 and ana.hud._kay_id == -1)
			var by := ileri(); ana.hud.pas_bas = true
			for q in 240: await _k(1); if ana.durum == "oyun": break
			await _k(4); b(ad + " pas oyunu baslatir", ana.durum == "oyun", ana.durum); b(ad + " atici baktigi yone doner", o.ileri().dot(by) > 0.6, snappedf(o.ileri().dot(by), 0.01))
			await _k(200); if ana.durum == "oyun": b(ad + " sonra secilen aciya doner", ana._kam_dg == 0.0 and ana._kam_ad() == m and not ana.hud.kaydir_acik, ana._kam_dg)
		for dn in 4:   # rakip korneri çabuk kullanıp top bize geçtiyse (kendi kale vuruşumuz: kamera haklı olarak arkada) yeniden kur
			await kur("korner", -1); if ana.durum == "duran" and ana.duran_oyuncu != null and ana.duran_oyuncu.takim == -1: break
		if ana.durum == "duran" and ana.duran_oyuncu != null and ana.duran_oyuncu.takim == -1: b(m + "/rakip kornerinde secilen aci korunur", ana._kam_dg < 0.05 and not ana.hud.kaydir_acik, ana._kam_dg)
	print("DKAM SONUC kontrol=", say, " hata=", hata); get_tree().quit()
