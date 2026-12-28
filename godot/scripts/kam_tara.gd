# Yalnız test (--kam-tara): yakın çizgiden dışarı giden yüzlerce topta kamera saha yerine tribüne / dik aşağı bakıyor mu?
extends Node
var ana; var B := []; var n := 0; var en := {}
func _k(i: int): for q in i: await get_tree().physics_frame
func olc(ad: String):
	var k: Camera3D = ana.kamera; var f := -k.global_basis.z; var p := k.global_position; var c := p + f * (p.y / maxf(0.02, -f.y)); n += 1
	var tp: Vector3 = ana.top.position; var kotu := []
	if ana._kam_ad() != "kus" and rad_to_deg(asin(clampf(-f.y, -1, 1))) > 72.0: kotu.append("dik")
	if c.z > 37.0: kotu.append("tribun")
	if not (ana._kam_ad() in ["arkadan", "kus"]) and f.z > -0.25: kotu.append("yon")
	if kotu.is_empty(): return
	var a := "%s/%s %s:%s %s" % [ad, ana._kam_ad(), ana.durum, ana.duran_tur, kotu]; en[a] = int(en.get(a, 0)) + 1
	if en[a] == 1: print("KAMTARA ", a, " kam=", p.snappedf(0.1), " bak=", ana._kam_hedef.snappedf(0.1), " top=", tp.snappedf(0.1), " hiz=", ana.top.hiz.snappedf(0.1), " sahip=", ana.top.sahip != null, " dg=", snappedf(ana._kam_dg, 0.01), " fov=", snappedf(k.fov, 0.1))
func _ready():
	while ana.menu == null or ana.veri.takimlar.is_empty(): await _k(5)
	ana._mac_baslat("rastgele"); await _k(15)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat()
	ana._mac_gir("rastgele", "", {}); await _k(10)
	if ana.toren != null and ana.toren.aktif: ana.toren.bitis = Callable(); ana.toren.bitir()
	ana.set_meta("oto", 1); var rs := RandomNumberGenerator.new(); rs.seed = 5
	for m in ["yayin", "yakin", "arkadan", "kus"]:
		ana._kam_mac = m; ana._kam_otur = true
		for i in int(OS.get_environment("KT")) if OS.has_environment("KT") else 60:
			ana._panel_kapat(); ana.TEK = {}; ana.VAR = {}; ana.PEN = {}; ana.durum = "oyun"; ana.duran_oyuncu = null; ana.sure = 300.0; ana.toplayici.sifirla(); ana.top.sahip = null; ana.top.disarida = false; ana.top.golde = false
			var x := rs.randf_range(-48, 48); ana.top.position = Vector3(x, 0.11, rs.randf_range(10, 33.8)); await _k(rs.randi_range(1, 40))
			ana.top.sahip = null; ana.top.son_dokunan = (ana.ev if i % 2 else ana.dep)[6 + i % 4]; ana.top.hiz = Vector3(rs.randf_range(-14, 14), rs.randf_range(0, 15), rs.randf_range(6, 30))
			for q in 200: await _k(1); olc("dis")
	print("KAMTARA BITTI kare=", n, " ", en); get_tree().quit()
