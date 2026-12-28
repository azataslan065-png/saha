# Yalnız test (--yasam, sanal telefon): 2 sn'de bir durum yazar; duraklatma / ekran değişince oyunun kendi görüntüsünü kaydeder
extends Node
var ana; var no := 0; var once := ""
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	while true:
		await get_tree().create_timer(2.0).timeout
		if not ana.oyun_acik: continue
		if ana.toren != null and ana.toren.aktif: ana.toren.bitir()
		var p: bool = ana.mac_katman != null and ana.mac_katman.is_inside_tree() and ana.mac_katman.visible; var a := "durak=%s panel=%s" % [get_tree().paused, p]
		print("YASAM mac kare=%d saat=%.1f %s" % [Engine.get_frames_drawn(), ana.sure, a])
		if a != once or no < 2:
			once = a; no += 1; await get_tree().create_timer(1.0).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("user://y_%02d.jpg" % no, 0.85)
