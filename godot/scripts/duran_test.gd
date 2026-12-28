# Yalnız test (--duran-test): her duran top türü × takım × kullanıcı davranışı; oyunun kaç saniyede yeniden başladığını ölçer
extends Node
var ana; var kotu := 0
func _k(n: int): for i in n: await get_tree().physics_frame
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; await _k(120); ana.set_meta("hizli_mac", true)
	if ana.menu_katman == null or OS.has_environment("TUR"):
		while not ana.oyun_acik: await _k(5)   # --hemen-mac ile açılır
	else: ana._mac_baslat("rastgele")
	await _k(30)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat(); ana._mac_gir("rastgele", "", {})
	if ana.toren != null and ana.toren.aktif: ana.toren.bitir()
	await _k(60)
	for tur in (["tac", "korner", "kale", "serbest", "penalti", "baslama"] if not OS.has_environment("TUR") else [OS.get_environment("TUR")]):
		for tk in [1, -1]:
			var l := []
			for d in ["bos", "pas", "sut", "degistir", "karisik", "degisiklik"]: l.append("%s=%s" % [d, await _bir(tur, tk, d)])
			print("DURAN %-8s %-8s %s" % [tur, "sen" if tk == 1 else "rakip", " ".join(l)])
	print("DURAN SONUC kilitlenen=%d" % kotu); get_tree().quit()
func _bir(tur: String, tk: int, d: String) -> String:
	ana.TEK = {}; ana.VAR = {}; ana.PEN = {}; ana.sure = 60.0; ana.devre = 1; ana.durum = "oyun"; ana.duran_oyuncu = null; get_tree().paused = false; ana.oyun_acik = true; ana.top.golde = false; ana.top.disarida = false; ana.toplayici.sifirla()
	ana.hud._joy_id = 9; ana.hud.joy = Vector2.ZERO; ana.hud.pas_bas = false; ana.hud.sut_birakti = -1.0; ana.top.sahip = null
	for q in ana.oyuncular: q.kilit = 0.0; q.vurus_bekle = 0.0; q.kayiyor = 0.0
	await _k(20); ana.durum = "oyun"
	var h: float = ana.hy(tk); var son = (ana.dep if tk == 1 else ana.ev)[7]; var on = (ana.ev if tk == 1 else ana.dep)[7]
	match tur:
		"tac": ana.top.hiz = Vector3(0, 0, 8); ana._out_oldu(Vector3(10, 0.1, 34.6), son)
		"korner": ana.top.hiz = Vector3(8 * h, 0, 0); ana._out_oldu(Vector3(h * 53.0, 0.1, 12), son)
		"kale": ana.top.hiz = Vector3(-8 * h, 0, 0); ana._out_oldu(Vector3(-h * 53.0, 0.1, 12), son)
		"serbest": ana._duran_baslat("serbest", tk, Vector3(h * 26.0, 0.11, 6))
		"penalti": ana._duran_baslat("penalti", tk, Vector3(h * 41.5, 0.11, 0))
		"baslama": ana._baslama_vurusu(tk)
	if ana.durum == "oyun": return "KURULMADI"
	var n := 0
	if d == "degisiklik" and ana.duran_oyuncu != null: # vuracak oyuncu o anda oyundan çıkıyor
		ana.duran_oyuncu.dis = true; ana.duran_oyuncu.visible = false
	var dis_o = ana.duran_oyuncu
	while n < 2400 and ana.durum != "oyun":
		await _k(1); n += 1
		if ana.durum == "gol" or ana.durum == "tekrar": break
		if n % 30 == 0:
			match d:
				"pas": ana.hud.pas_bas = true
				"sut": ana.hud.sut_birakti = 0.5
				"degistir": ana.hud.degistir_bas = true; ana.hud.mud_bas = true
				"karisik": ana.hud.joy = Vector2(randf_range(-1, 1), randf_range(-1, 1)); ana.hud.degistir_bas = n % 60 == 0; ana.hud.mud_bas = n % 90 == 0; ana.hud.pas_bas = n % 120 == 0
	if d == "degisiklik": dis_o.dis = false; dis_o.visible = true
	ana.hud.joy = Vector2.ZERO
	if n >= 2400: kotu += 1; return "KİLİT(kontrol%s,sure=%.1f,top=%s,atici=%s)" % ["=" if ana.kontrol == ana.duran_oyuncu else "≠", ana.durum_sure, ana.toplayici.aktif.keys().size(), ana._atici != null]
	return "%.0fsn" % (n / 60.0)
