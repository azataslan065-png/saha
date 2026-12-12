# Mevcut kütüphaneye yeni Mixamo klipleri ekler / değiştirir (tüm kaynakları yeniden içe aktarmadan):
#   godot --headless --path . -s araclar/kutuphane_ekle.gd -- ad=res://yol.fbx [ad=...] [--dongu=ad,ad]
extends SceneTree
const KUT := "res://varliklar/anim/futbolcu_anim.res"
func _initialize():
	create_timer(300).timeout.connect(func(): quit(1))
	var kut: AnimationLibrary = load(KUT)
	var dongu := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dongu="): dongu = a.trim_prefix("--dongu=").split(",")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"): continue
		var ad := a.get_slice("=", 0); var yol := a.get_slice("=", 1)
		var n: Node = load(yol).instantiate()
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
		var an: Animation = ap.get_animation("mixamo_com").duplicate(true)
		an.loop_mode = Animation.LOOP_LINEAR if dongu.has(ad) else Animation.LOOP_NONE
		if kut.has_animation(ad): kut.remove_animation(ad)
		kut.add_animation(ad, an)
		print("eklendi ", ad, " %.2fs" % an.length)
		n.free()
	print("kaydet ", ResourceSaver.save(kut, KUT, ResourceSaver.FLAG_COMPRESS))
	quit()
