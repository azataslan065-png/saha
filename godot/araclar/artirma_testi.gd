extends SceneTree
const V = preload("res://scripts/veri.gd")
func _init():
	var O = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	print("SONUC ", JSON.stringify(O.map(func(o): return [V.artirma_aktif(o), V.artirma_min(o), V.artirma_teklifciler(o).map(func(x): return [x.u, x.tutar])])))
	quit()
