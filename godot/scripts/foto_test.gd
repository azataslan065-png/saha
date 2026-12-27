# Yalnız test (--foto-kam=liste.txt): her satır "ad hava x,y,z,hx,hy,hz,fov" → /tmp/foto/ad.png
extends Node
var ana; var L := []; var i := 0; var k := 0; var isin := 8; var yol := "/tmp/foto/"
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; DirAccess.make_dir_recursive_absolute(yol)
func _process(_d):
	if isin > 0: isin -= 1; return
	if i >= L.size(): get_tree().quit(); return
	var s: PackedStringArray = L[i].split(" ", false)
	if k == 0: ana._serbest_kam = s[2].split_floats(",") if s[2] != "oyun" else PackedFloat64Array(); ana._hava_su = ""; ana._hava_mac = s[1]; ana._hava_uygula(); if s.size() > 3: ana.stadyum.coskula(float(s[3]), 60.0)
	k += 1
	if k > (int(s[4]) if s.size() > 4 else 5):
		get_viewport().get_texture().get_image().save_png(yol + s[0] + ".png"); k = 0; i += 1
