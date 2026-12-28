# Yalnız test (--yasam-test): ekran kapat/aç bildirimleri gerçek yolla (ağaçta dolaşarak) gönderilir; duraklatma ekranı ve "Devam et" denenir
extends Node
var ana; var kotu := 0
func _k(n: int): for i in n: await get_tree().process_frame
func yaz(ad: String, iyi: bool, ek := ""): kotu += 0 if iyi else 1; print("YASAMT %s %s %s" % ["iyi " if iyi else "HATA", ad, ek])
func bil(w: int): get_tree().root.propagate_notification(w)
func dug(m: String):
	if ana.mac_katman == null or not ana.mac_katman.visible: return null
	for b in ana.mac_katman.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text.contains(m) or b.find_children("*", "Label", true, false).any(func(l): return l.text.contains(m))): return b
	return null
func tur(ad: String, bekle: int):
	var once: float = ana.sure; bil(NOTIFICATION_APPLICATION_FOCUS_OUT); bil(NOTIFICATION_APPLICATION_PAUSED); bil(NOTIFICATION_APPLICATION_PAUSED); await _k(bekle)
	bil(NOTIFICATION_APPLICATION_RESUMED); bil(NOTIFICATION_APPLICATION_FOCUS_IN); bil(NOTIFICATION_APPLICATION_RESUMED); await _k(6)
	var p: bool = ana.mac_katman != null and ana.mac_katman.is_inside_tree() and ana.mac_katman.visible; var b = dug("Devam et")
	yaz(ad + ": duraklatma ekranı", p and b != null and get_tree().paused, "ekran=%s devam=%s durak=%s" % [p, b != null, get_tree().paused])
	yaz(ad + ": maç saati durdu", absf(ana.sure - once) < 0.2, "%.2f" % (ana.sure - once))
	if b != null: b.pressed.emit()
	else: get_tree().paused = false
	await _k(5); var s0: float = ana.sure; var d0: String = ana.durum; await _k(200); yaz(ad + ": Devam et sonrası oyun sürüyor", not get_tree().paused and (ana.sure > s0 or ana.durum != d0) and not (ana.mac_katman != null and ana.mac_katman.visible), "saat +%.2f durum=%s" % [ana.sure - s0, ana.durum])
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; await _k(120); ana.set_meta("hizli_mac", true); ana._mac_baslat("rastgele"); await _k(40)
	if ana.oncesi != null and ana.oncesi.acik: ana.oncesi.kapat(); ana._mac_gir("rastgele", "", {})
	if ana.toren != null and ana.toren.aktif: ana.toren.bitir()
	await _k(60); ana.durum = "oyun"; print("YASAMT panel önceden var mı: ", ana.mac_katman != null)
	await tur("ilk kilit", 0); ana.durum = "oyun"; await tur("ikinci kilit", 3); ana.durum = "oyun"; await tur("uzun kilit", 240)
	ana.top.hiz = Vector3(8, 0, 0); ana.durum = "oyun"; ana._out_oldu(Vector3(ana.hy(1) * 53.0, 0.1, 12), ana.dep[7]); await _k(5); await tur("kornerde kilit", 2)
	ana.durum = "oyun"; bil(NOTIFICATION_WM_GO_BACK_REQUEST); await _k(8); yaz("geri tuşu duraklatır", get_tree().paused and dug("Devam et") != null); bil(NOTIFICATION_WM_GO_BACK_REQUEST); await _k(8); yaz("geri tuşu sürdürür", not get_tree().paused)
	ana.durum = "oyun"; get_tree().paused = true; await get_tree().create_timer(7.0).timeout; yaz("bekçi: ekransız duraklama", dug("Devam et") != null); ana._devam()
	print("YASAMT SONUC hata=%d" % kotu); get_tree().quit()
