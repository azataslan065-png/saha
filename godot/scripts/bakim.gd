# BAKIM EKRANI (saha.html _sahaBakimDinle / _sahaBakimUygula): globalConfig/maintenanceSaha ve bakimSahaIzinli/<profil> canlı izlenir; giriş
# yapılmışsa ve kişi izinli değilse her ekranın üstünde açılır (oyun sırasında da), sürmekte olan maç durur. Bakım bitince kendiliğinden kapanır.
extends CanvasLayer
const T = preload("res://scripts/tema.gd")
signal bitti(sonuc: String)   # "serbest" | "don"
var ana
var mt = null
var izin = false
var girdi := false            # isim/şifre doğrulandı
var _dm
var _di
var _iz_p := ""
var _ekran: Control
var _mesaj: Label
var _zaman: Label
var _t := 0.0
var _durdurdum := false
var _bos_n := 0

func _ready(): layer = 94; process_mode = Node.PROCESS_MODE_ALWAYS

func _dinle():
	if _dm == null and ana.veri._id_token != "" and ana.veri.durum != "ornek":
		ana._ag_kur(); _dm = ana.canli.dinle("globalConfig/maintenanceSaha"); _dm.degisti.connect(func(v): mt = v; uygula())
	if _iz_p != ana.veri.profil:
		if _di: _di.durdur(); _di = null
		_iz_p = ana.veri.profil; izin = false
		if _iz_p != "" and ana.veri._id_token != "" and ana.veri.durum != "ornek":
			ana._ag_kur(); _di = ana.canli.dinle("bakimSahaIzinli/" + _iz_p); _di.degisti.connect(func(v): izin = v is bool and v; uygula())

func oku() -> bool:   # sunucudan yeniden; bağlantı yoksa false
	var y: String = ana.veri.profil; var a: Array = await ana.veri.bakim_ham()
	if y != ana.veri.profil: return false
	if a.is_empty(): return false
	mt = a[0]; izin = a[1]; return true

func engelli() -> bool: return girdi and ana.veri._bakim_hesapla(mt) and not ana.veri.bakim_izinli(mt, izin)
func acik() -> bool: return _ekran != null and _ekran.visible

func giris_denetle() -> bool:   # giriş ekranı çağırır: true → içeri girilebilir; bakımda ekran açılır ve sonucu beklenir
	girdi = true; await oku(); uygula()
	if not acik(): return true
	return String(await bitti) == "serbest"

func uygula():
	if not engelli():
		if acik():
			_ekran.visible = false
			if _durdurdum: _durdurdum = false; get_tree().paused = false
			if ana.ses: ana.ses.bakimda = false; ana.ses.muzik_denetle()
			emit_signal("bitti", "serbest")
		return
	if _ekran == null: _kur()
	var m := String(mt.get("message", "")) if mt is Dictionary and mt.get("message") != null else ""
	_mesaj.text = m if m != "" else "SAHA şu an bakımda. Kısa süre içinde tekrar açılacaktır."
	_zaman.text = _tarih(mt.get("endAt")) if mt is Dictionary else ""; _zaman.visible = _zaman.text != ""
	if _ekran.visible: return
	_ekran.visible = true; _tani()
	if ana.ses: ana.ses.bakimda = true; ana.ses.muzik_dur()
	if ana.oyun_acik and not get_tree().paused and ana.ag_rol == "": _durdurdum = true; get_tree().paused = true   # yarım maç sonucu yazılmasın
	elif ana.oyun_acik and ana.ag_rol != "": ana.ag_ek.yaz(true)

func _tani():   # saha.html bakimEkraniGosterildi
	if String(get_meta("tani", "-")) != String(ana.veri.profil): set_meta("tani", String(ana.veri.profil)); ana.hizmet.kayit("saha_oyun", "bilgi", "bakimEkraniGosterildi", {"giris": not ana.oyun_acik, "anlami": "Giriş yapan kullanıcı bakım ekranında; izin listesinde ve kişisel izinde bulunamadı."}.merged(_tani_liste()))
func _tani_liste() -> Dictionary:
	var L = mt.get("allowedUsers") if mt is Dictionary else null
	return {"liste": L.size() if (L is Dictionary or L is Array) else 0, "listeDizi": L is Array, "kisiselIzin": izin, "izinDinleniyor": _di != null, "kuresel": ana.veri._bakim_hesapla(mt)}
func _tarih(v) -> String:
	if v == null or not (v is float or v is int): return ""
	var d := Time.get_datetime_dict_from_unix_time(int(float(v) / 1000.0) + int(Time.get_time_zone_from_system().bias) * 60)
	return "Tahmini bitiş: %02d.%02d.%04d %02d:%02d:%02d" % [d.day, d.month, d.year, d.hour, d.minute, d.second]

func _kur():
	_ekran = Control.new(); _ekran.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ekran.theme = T.yazi_temasi(); _ekran.visible = false; add_child(_ekran)
	var z := ColorRect.new(); z.color = Color("#0b1410"); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ekran.add_child(z)
	var c := CenterContainer.new(); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _ekran.add_child(c)
	var p := PanelContainer.new(); p.custom_minimum_size.x = 560; p.add_theme_stylebox_override("panel", T.kutu(Color("#13211b"), 26, Color(1, 1, 1, 0.14), 30, 26)); c.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); p.add_child(v)
	var lg := TextureRect.new(); lg.texture = preload("res://assets/simge/simge192.png"); lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; lg.custom_minimum_size = Vector2(106, 106); lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; v.add_child(lg)
	var b := T.yazi("Bakım Çalışması", 28, Color.WHITE, T.Y9); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(b)
	_mesaj = T.yazi("", 19, Color(1, 1, 1, 0.8), T.Y5); _mesaj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _mesaj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(_mesaj)
	_zaman = T.yazi("", 17, Color("#8fd0b0"), T.Y8); _zaman.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(_zaman)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	for x in [["Tekrar dene", _tekrar], ["← Giriş ekranına dön", _don]]:
		var d := Button.new(); d.text = x[0]; d.custom_minimum_size.y = 58; d.size_flags_horizontal = Control.SIZE_EXPAND_FILL; d.focus_mode = Control.FOCUS_NONE
		T.dugme_zemin(d, T.grad(15, 14, 13) if x[0] == "Tekrar dene" else T.kutu(Color(1, 1, 1, 0.08), 15, Color(1, 1, 1, 0.2), 14, 12), T.ACTX if x[0] == "Tekrar dene" else Color.WHITE, 18, T.Y8); d.pressed.connect(x[1]); h.add_child(d)

func _tekrar():
	if not await oku(): ana._bildir("Bağlantı sorunu - tekrar dene."); return
	uygula()
	if acik(): ana._bildir("Bakım sürüyor; bu hesaba henüz izin verilmemiş.")

func _don():   # oturum anahtarı ve hatırlanan ad kalır: giriş ekranında dokununca yeniden girilir
	girdi = false; izin = false; _ekran.visible = false
	if _durdurdum: _durdurdum = false; get_tree().paused = false
	if ana.ses: ana.ses.bakimda = false
	if ana.giris_katman == null:
		if ana.oyun_acik: ana._mactan_cik()
		ana._cikis(false)
	else: ana.veri.cikis(false)
	emit_signal("bitti", "don"); if ana.ses: ana.ses.muzik_denetle()

func _process(dt):
	_t += dt
	if _t < 2.0: return
	_t = 0.0; _dinle()
	# DURAKLATMA BEKÇİSİ: oyun duruyor ama üstünde hiçbir ekran yoksa duraklatma ekranı açılır; oyuncu "donmuş" oyunda kalmaz
	var bos: bool = ana.oyun_acik and ana.ag_rol == "" and get_tree().paused and ana.mac_katman_hazir() and not acik() and not (ana.menu_katman != null and ana.menu_katman.visible) and not (ana.hud and ana.hud.duzen_modu)
	_bos_n = _bos_n + 1 if bos else 0
	if _bos_n >= 2: _bos_n = 0; print("BEKCI duraklatma ekranı yoktu, açıldı"); ana._duraklat()
	if girdi: uygula()   # 'auto' kipinde karar saate bağlı
