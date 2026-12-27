# Cihazdaki ayarlar (user://ayarlar.cfg). Değişince "degisti" sinyali.
extends Node
signal degisti(anahtar: String, deger)
const DOSYA := "user://ayarlar.cfg"
var _c := ConfigFile.new()
func _ready(): _c.load(DOSYA)
func al(k: String, v = null): return _c.get_value("a", k, v)
func yaz(k: String, v):
	_c.set_value("a", k, v); _c.save(DOSYA); emit_signal("degisti", k, v)
func gecici(k: String, v): _c.set_value("a", k, v); emit_signal("degisti", k, v)   # kaydırırken anında uygulanır, bırakınca dosyaya yazılır
