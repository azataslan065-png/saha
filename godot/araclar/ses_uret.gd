# Sentez seslerini (saha.html Web Audio parametreleriyle) üretip assets/ses/sentez/*.wav olarak yazar.
# Çalıştır: godot --headless --path godot -s araclar/ses_uret.gd
extends SceneTree
func _init():
	var S = load("res://scripts/ses.gd").new()
	root.add_child(S)
	S._uret_hepsi()
	for k in S.SENTEZ:
		var w: AudioStreamWAV = S._b[k]
		w.save_to_wav("res://assets/ses/sentez/%s.wav" % k)
	print("YAZILDI ", S.SENTEZ.size())
	quit()
