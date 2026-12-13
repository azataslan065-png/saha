extends SceneTree
const V = preload("res://scripts/veri.gd")
func _init():
	var d = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var v = V.new()
	print("SONUC ", JSON.stringify({"kk": d.kk.map(func(x): return V.katilim_kaybi(x[0], x[1])), "sf": d.sf.map(func(o): return v.satis_degeri(o))}))
	v.free(); quit()
