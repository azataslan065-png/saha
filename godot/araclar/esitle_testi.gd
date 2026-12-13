# saha.html kadro eşitleme ile birebir aynılık testi: godot --headless -s araclar/esitle_testi.gd -- <ornek.json>
extends SceneTree
const K = preload("res://scripts/kadro_esitle.gd")
func _init():
	var d = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var uk: Dictionary = K.uygun_kadro(d.kadro, d.havuz)
	var sq: Dictionary = K.squad_kur(uk, d.havuz, d.eski, d.profil, d.diz)
	print("UK ", JSON.stringify(uk))
	print("SQ ", K.kanonik(sq))
	quit()
