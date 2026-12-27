# Kimlik katmanı denemesi: sahte sunucuya karşı (godot --headless -s araclar/kimlik_testi.gd -- --db=.. --kimlik=../kimlik)
extends SceneTree
var n := 0; var kotu := 0

func _initialize(): calis()
func _x(ad: String, ok: bool, ek = ""):
	n += 1; if not ok: kotu += 1
	print("OK   " if ok else "HATA ", ad, "  ", ek)
func calis():
	await process_frame
	var v = load("res://scripts/veri.gd").new(); root.add_child(v)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--db="): v.DB = a.substr(5)
		if a.begins_with("--kimlik="): v.KIMLIK = a.substr(9) + "/accounts:"; v.JETON = a.substr(9) + "/token"
	v.cikis()
	_x("yok", (await v.giris("Olmayan", "1")).mesaj.begins_with("Bu isimde"))
	_x("yanlış şifre", (await v.giris("Eski Çağrı", "9999")).mesaj == "İsim veya şifre hatalı.")
	var r = await v.giris("Eski Çağrı", "1234"); _x("taşıma", r.durum == "ok", r); var k = await v._oku("userProfiles/" + v.profil)
	_x("düz şifre silindi", k is Dictionary and not k.has("password") and String(k.get("authEposta", "")).ends_with("@saha-lig.app"), k); _x("kimlik bağı", (await v._oku("kimlik/" + v.uid)).p == v.profil)
	_x("dokun-başla", (await v.kayitli_giris()).durum == "ok", v.ad)
	_x("şifre yanlış değişim", (await v.sifre_degistir("0000", "5678"))[1] == "Mevcut şifre hatalı.")
	_x("şifre değişti", (await v.sifre_degistir("1234", "5678"))[0]); _x("yeni şifreyle dokun", (await v.kayitli_giris()).durum == "ok")
	_x("eski şifre geçmez", (await v.giris("Eski Çağrı", "1234")).durum == "hata"); _x("yeni şifre geçer", (await v.giris("Eski Çağrı", "5678")).durum == "ok")
	_x("boş şifre", (await v.giris("Eski Çağrı", "")).mesaj == "Şifreni gir.")
	r = await v.giris("Gecici Ali", "abi123"); _x("geçici şifre (küçük harf)", r.mesaj.begins_with("Geçici şifreyle girdin"), r)
	# beni hatırla kapalı
	await v.giris("Eski Çağrı", "5678", false); _x("hatırlama kapalı", v.hatirlanan_ad() == "")
	# Google: belge googleDonus üzerinden gelir
	v.cikis(); var g = await google(v, "g:oyuncu@g.com", func(): return await v.google_giris()); _x("google bağlı değil", g.durum == "bagli-degil", g)
	var olay := []; v.google_sonuc.connect(func(d): olay.append(d)); await v.giris("Eski Çağrı", "5678"); for i in 60: await process_frame
	_x("ad+şifreyle kendiliğinden bağlandı", olay.size() == 1 and olay[0].durum == "ok", olay)
	v.cikis(); g = await google(v, "g:oyuncu@g.com", func(): return await v.google_giris()); _x("google ile giriş", g.durum == "ok" and v.ad == "Eski Çağrı", [g, v.ad]); _x("google bağlı işareti", (await v.hesap_bak()).google)
	_x("google sonrası dokun", (await v.kayitli_giris()).durum == "ok")
	v.cikis(); g = await google(v, "g:yonetici@g.com", func(): return await v.google_giris()); _x("yönetici hesabı reddi", v.google_mesaj(g).begins_with("Bu Google hesabı bir yönetici"), g)
	await v.giris("Ikinci", "1111"); g = await google(v, "g:oyuncu@g.com", func(): return await v.google_bagla()); _x("başkasına bağlı", g.durum == "baska", g)
	g = await google(v, "", func(): return await v.google_giris()); _x("vazgeçme", g.durum == "iptal", g)
	v._token_bitis = Time.get_unix_time_from_system() + 100; v._yen_t = 0.0; for i in 90: await process_frame
	_x("belge yenileme", v._token_bitis > Time.get_unix_time_from_system() + 3000)
	print("SONUC %d deneme, %d hata" % [n, kotu]); v.cikis(); quit(kotu)
func google(v, t: String, f: Callable):
	var once: int = v._google_no; var son := []
	(func(): son.append(await f.call())).call()
	while v._google_no == once: await process_frame
	for i in 20: await process_frame
	var kod: String = v.son_google_kod
	if t == "": v.google_vazgec()
	else: await v._istek_kod("%s/googleDonus/%s.json?auth=x" % [v.DB, kod], HTTPClient.METHOD_PUT, JSON.stringify({"t": t, "z": 1}))
	while son.is_empty(): await process_frame
	return son[0]
