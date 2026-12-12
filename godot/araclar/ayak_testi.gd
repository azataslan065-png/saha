# Ayak kayması testi: tek oyuncu sabit hızlarda düz koşar; yere basan ayağın zemindeki kayması ölçülür.
# Kullanım: godot --headless --path godot --fixed-fps 60 -s araclar/ayak_testi.gd -- [--eski]
extends SceneTree
const Oyuncu = preload("res://scripts/oyuncu.gd")
var o
var sk: Skeleton3D
var t := 0.0
var hizlar := [1.5, 3.0, 4.5, 5.0, 6.3, 7.0]
var ayaklar := []
var kayit := {}        # hız → [kayma listesi]
var temas := [null, null]
var miny := [1e9, 1e9]
var eski := false

func _init():
	eski = OS.get_cmdline_user_args().has("--eski")
	var sahne: PackedScene = load("res://assets/oyuncu.glb")
	var ana = load("res://main.gd").new()
	ana._yerinde_animasyon(sahne)
	o = Oyuncu.new(); o.mevki = "O"
	root.add_child.call_deferred(o)
	process_frame.connect(func(): pass)
	await process_frame
	o.kur(sahne, {})
	sk = o.model.find_children("*", "Skeleton3D", true, false)[0]
	ayaklar = [sk.find_bone("LeftToeBase"), sk.find_bone("RightToeBase")]
	sk.skeleton_updated.connect(_olc)
	physics_frame.connect(_adim)

func _hiz_simdi() -> float:
	var i := int(t / 3.0)
	return hizlar[i] if i < hizlar.size() else -1.0

func _adim():
	var dt := 1.0 / 60.0
	t += dt
	var h := _hiz_simdi()
	if h < 0:
		for v in hizlar:
			var a: Array = kayit.get(v, [])
			a.sort()
			var en: float = a[-1] if a.size() else 0.0
			var ort := 0.0
			for x in a: ort += x
			ort = ort / max(a.size(), 1)
			var med: float = a[a.size() / 2] if a.size() else 0.0
			var p90: float = a[int(a.size() * 0.9)] if a.size() else 0.0
			print("hiz %.1f m/s  temas karesi %d  ayagin zemindeki hizi: ortanca %.2f m/s, %%90 %.2f m/s  (%%ortanca kayma/adim ~%.0f cm)" % [v, a.size(), med, p90, med * 0.22 * 100])
		quit(); return
	o.hiz = Vector3(0, 0, h)
	if OS.get_cmdline_user_args().has("--dogal"):
		o.hiz = Vector3.ZERO; o.rotation.y = 0.0
		o.oynat("Top_Surme" if OS.get_cmdline_user_args().has("--surme") else "Kosu", 0.0, 1.0); o.adim.active = false; o.ik.active = false
		return
	if eski:
		o.position += o.hiz * dt; o.rotation.y = 0.0
		o.oynat("Kosu", 0.2, clamp(h / 5.6, 0.55, 1.5)); o.adim.active = false; o.ik.active = false
	else:
		o.kos = h > 5.0
		o.surus(dt, Vector3(0, 0, h), false)
	if o.position.z > 30.0:   # saha sınırına dayanmasın (sınırda gövde durur, ölçüm bozulur)
		o.position.z -= 60.0; _onceki = [null, null]

var _onceki := [null, null]
var _seg := -1
func _olc():
	var h := _hiz_simdi()
	var seg := int(t / 3.0)
	if seg != _seg: _seg = seg; miny = [1e9, 1e9]; _onceki = [null, null]
	if h < 0 or fmod(t, 3.0) < 1.2: 
		for i in 2: miny[i] = min(miny[i], (sk.global_transform * sk.get_bone_global_pose(ayaklar[i]).origin).y)
		return
	for i in 2:
		var p := sk.global_transform * sk.get_bone_global_pose(ayaklar[i]).origin
		miny[i] = min(miny[i], p.y)
		if _onceki[i] != null and p.y < miny[i] + 0.008:
			var v := Vector2(p.x - _onceki[i].x, p.z - _onceki[i].z).length() * 60.0
			if not kayit.has(h): kayit[h] = []
			kayit[h].append(v)
			if OS.get_cmdline_user_args().has("--ayrinti") and h == 5.0 and i == 0: print("  t%.2f y%.3f miny%.3f v%.2f ss%.2f evre%.2f" % [t, p.y, miny[i], v, o.ap.speed_scale, o.ap.current_animation_position/0.833])
		_onceki[i] = p
