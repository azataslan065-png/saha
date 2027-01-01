# Hareket aktarımını önceden hesaplar: godot --headless --path godot -s res://araclar/hareket_pisir.gd
extends SceneTree
func _initialize():
	var I = load("res://scripts/insan.gd"); var H: Array = load("res://scripts/oyuncu.gd").HAKEM_H
	I.pisir({"hakem": H + ["h_hakem_kart"], "saglikci": ["h_sedye_tasima"], "direktor": ["h_direktor_yonlendirme", "h_direktor_kizma", "h_kulube_sevinc"], "yardimci": ["h_kulube_oturma", "h_kulube_sevinc"], "kameraman": ["h_kameraman"], "guvenlik": [], "toplayici": ["h_toplayici_atma"]})
	quit()
