# Cihazdaki ayarlar (user://ayarlar.cfg). Değişince "degisti" sinyali.
extends Node
signal degisti(anahtar: String, deger)
const DOSYA := "user://ayarlar.cfg"
var _c := ConfigFile.new()
func _ready(): _c.load(DOSYA)
func al(k: String, v = null): return _c.get_value("a", k, v)
func yaz(k: String, v):
	_c.set_value("a", k, v); guvenli_kaydet(_c, DOSYA); emit_signal("degisti", k, v)
func yaz_sessiz(k: String, v): _c.set_value("a", k, v); guvenli_kaydet(_c, DOSYA)   # ayar ekranını ve ses/grafik kurulumunu tetiklemez
func gecici(k: String, v): _c.set_value("a", k, v); emit_signal("degisti", k, v)   # kaydırırken anında uygulanır, bırakınca dosyaya yazılır

# Yarıda kapanan yazma dosyayı bozmasın: önce yanına yazılır, tamamlanınca eskisinin yerine geçer
static func guvenli_kaydet(c: ConfigFile, y: String) -> void:
	if c.save(y + ".yeni") != OK: DirAccess.remove_absolute(y + ".yeni"); return   # depolama dolu: eldeki kayıt kalır
	if DirAccess.rename_absolute(y + ".yeni", y) != OK: c.save(y)
