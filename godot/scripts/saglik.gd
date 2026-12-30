# SAĞLIK EKİBİ (30 Ara, Model Üretme: saha_saglikci, saha_sedye, saha_saglik_canta, h_sedye_tasima)
# İki sağlıkçı sedyeyle tünelin yanında bekler. Bir oyuncu sakatlanınca sedyeyi taşıyarak çizgi boyunca oyuncunun hizasına yürür,
# sedyeyi yere koyup bekler; oyuncu değişince ya da 20 sn sonra yerine döner. Yalnız görüntü: sahaya girmez, oyunu etkilemez.
extends Node3D
const _I := preload("res://scripts/insan.gd")
const YER := Vector3(3.2, 0, 35.3)   # bekleme yeri (tünel ile ev sahibi kulübesi arası, çizginin dışında)
const YOL_Z := 34.8                  # sedyeyle yürüme çizgisi: taç çizgisinin 0,8 m dışı (direktörlerin önünden geçer)
const HIZ := 1.7                     # sedyeyle yürüme (m/sn)
const ARA := 2.3                     # iki taşıyıcı arası (sedye 2 m)
var on: Node3D
var arka: Node3D
var sedye: Node3D
var canta: Node3D
var hedef_x := YER.x
var faz := "bekle"                   # bekle | git | yanda | don
var hasta = null
var _t := 0.0
var _ap := []
var _el := []                        # [iskelet, sol el, sağ el] her taşıyıcı için

func kur():
	on = _I.insan("saglikci", ["h_sedye_tasima"]); arka = _I.insan("saglikci", ["h_sedye_tasima"])
	sedye = _I.nesne("sedye"); canta = _I.nesne("saglik_canta")
	for n in [on, arka, sedye, canta]:
		add_child(n)
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in [on, arka]:
		var ap: AnimationPlayer = k.find_child("AnimationPlayer", true, false); _ap.append(ap)
		var sk: Skeleton3D = k.find_children("*", "Skeleton3D", true, false)[0]; _el.append([sk, sk.find_bone("LeftHand"), sk.find_bone("RightHand")])
	_yerlestir(YER.x, 0.0, YER.z); _dur()

func cagir(p):
	if p == null: return
	hasta = p; hedef_x = clampf(p.position.x, -47.0, 47.0); _t = 0.0
	if faz != "git": faz = "git"; _yuru()

func birak(): if faz == "git" or faz == "yanda": faz = "don"; _yuru()

func sifirla(): faz = "bekle"; hasta = null; _yerlestir(YER.x, 0.0, YER.z); _dur()

func _yuru():
	for ap: AnimationPlayer in _ap: ap.play("h_sedye_tasima", 0.25); ap.speed_scale = 1.0

func _dur():
	for i in _ap.size():
		var ap: AnimationPlayer = _ap[i]; ap.play("Atak_Bekleme", 0.3); ap.seek(0.3 + i * 0.7, true); ap.speed_scale = 0.8

# sedye ortası x'te; yön: +1 sağa (x artar), -1 sola. Taşıyıcılar sedyenin iki ucunda, yüzleri gidiş yönünde.
func _yerlestir(x: float, yon: float, z := YOL_Z):
	var ry := PI / 2.0 if yon >= 0.0 else -PI / 2.0
	if yon == 0.0:   # beklerken: sedye yerde, sağlıkçılar sahaya bakar
		on.position = Vector3(x - 1.4, 0, z); arka.position = Vector3(x + 1.4, 0, z); on.rotation.y = PI; arka.rotation.y = PI
		sedye.position = Vector3(x, 0, z + (0.55 if z > YOL_Z + 0.1 else 0.0)); sedye.rotation.y = PI / 2.0; canta.position = Vector3(x + 2.1, 0, z + 0.2); canta.rotation.y = 0.4
		return
	var s := signf(yon)
	on.position = Vector3(x + s * ARA / 2.0, 0, z); arka.position = Vector3(x - s * ARA / 2.0, 0, z); on.rotation.y = ry; arka.rotation.y = ry
	sedye.rotation.y = PI / 2.0; canta.position = Vector3(x + s * 0.3, 0, z + 0.5); canta.rotation.y = ry
	sedye.position = Vector3(x, _el_y(), z)

# sedye taşıyıcıların ellerinin ortalama yüksekliğinde (kollar inip kalktıkça sedye de)
func _el_y() -> float:
	var t := 0.0; var n := 0
	for e in _el:
		var sk: Skeleton3D = e[0]
		for b in [e[1], e[2]]:
			if b >= 0: t += (sk.global_transform * sk.get_bone_global_pose(b)).origin.y; n += 1
	return clampf(t / maxf(n, 1) - 0.12, 0.35, 1.1) if n > 0 else 0.7

func orta() -> float: return (on.position.x + arka.position.x) / 2.0

func adim(dt: float):
	if faz == "bekle": return
	_t += dt
	var x := orta(); var hx := YER.x if faz == "don" else hedef_x
	if faz == "yanda":
		if _t > 20.0 or hasta == null or not is_instance_valid(hasta) or not hasta.sakat: birak()
		return
	var d := hx - x
	if absf(d) < 0.08:
		if faz == "git": faz = "yanda"; _t = 0.0; _yerlestir(x, 0.0); _dur()
		else: faz = "bekle"; _yerlestir(YER.x, 0.0, YER.z); _dur()
		return
	if faz == "git" and (hasta == null or not is_instance_valid(hasta) or not hasta.sakat): birak(); return
	x += signf(d) * minf(absf(d), HIZ * dt); _yerlestir(x, signf(d))
