# Yalnız test (--yasam-ag, iki cihazın birinde): çevrimiçi maçta ekran kapanır, 8 sn sonra açılır, "Devam et"e basılır
extends Node
var ana
func _b(s: float): await get_tree().create_timer(s).timeout
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	while ana.ag_rol == "" or not ana.oyun_acik or (ana.ag_rol == "host" and ana.durum != "oyun") or ana.sure < 3.0: await _b(1.0)
	await _b(6.0)
	for i in 2:
		var s0: float = ana.sure; print("YASAMAG %s kapandı durum=%s" % [ana.ag_rol, ana.durum]); get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED); get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED); await _b(8.0)
		get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED); await _b(1.0)
		print("YASAMAG %s açıldı panel=%s duraklı=%s saat+%.1f" % [ana.ag_rol, ana.mac_katman != null and ana.mac_katman.visible, ana.ag_ek.durakli(), ana.sure - s0]); ana._devam(); await _b(5.0)
		print("YASAMAG %s devam duraklı=%s saat+%.1f durum=%s" % [ana.ag_rol, ana.ag_ek.durakli(), ana.sure - s0, ana.durum]); await _b(4.0)
