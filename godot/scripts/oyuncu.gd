# Futbolcu: hareket (ivme + dönüş sınırı), animasyon seçimi, vuruş/kayma eylemleri.
extends Node3D

const KOSU := 5.6        # normal koşu (m/s)
const SPRINT := 7.9      # depar
const SURME := 5.0       # topla koşu
const SURME_SPRINT := 7.0
const IVME := 9.0
const FREN := 14.0

var takim := 1           # +1: ev (x=+52.5 kalesine hücum), -1: deplasman
var no := 0
var mevki := "O"         # K, D, O, F
var taban := Vector3.ZERO     # dizilişteki yer (kendi yarı sahasında, takım yönüne göre)
var hiz := Vector3.ZERO
var insan := false
var kos := false
var vurus_bekle := 0.0   # topa yeniden dokunamama süresi
var kilit := 0.0         # tek seferlik animasyon sürüyor
var kayiyor := 0.0
var dalis := 0.0
var dalis_yon := Vector3.ZERO
var model: Node3D
var ap: AnimationPlayer
var simdiki := ""
var halka: MeshInstance3D

func kur(sahne: PackedScene, renkler: Dictionary):
	model = sahne.instantiate()
	add_child(model)
	for b in model.find_children("*", "BoneAttachment3D", true, false):
		b.queue_free()
	ap = model.find_child("AnimationPlayer", true, false)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var ad: String = mi.name
		if renkler.has(ad):
			mi.set_surface_override_material(0, renkler[ad])
	oynat("Kaleci_Bekleme" if mevki == "K" else "Atak_Bekleme")

func ileri() -> Vector3:
	return Vector3(sin(rotation.y), 0, cos(rotation.y))

func oynat(ad: String, karisim := 0.18, hizi := 1.0):
	if ap == null: return
	if simdiki != ad:
		ap.play(ad, karisim, hizi)
		simdiki = ad
	else:
		ap.speed_scale = hizi

func tek(ad: String, sure: float, hizi := 1.0):
	if ap == null: return
	ap.play(ad, 0.1, hizi)
	ap.seek(0.0, true)
	simdiki = ad
	kilit = sure

# hedef: istenen yatay hız vektörü
func surus(dt: float, hedef: Vector3, toplu: bool):
	vurus_bekle = max(0.0, vurus_bekle - dt)
	kilit = max(0.0, kilit - dt)
	if kayiyor > 0.0:
		kayiyor -= dt
		hiz = hiz.move_toward(Vector3.ZERO, 7.5 * dt)
		position += hiz * dt
		_sinirla()
		return
	if dalis > 0.0:
		dalis -= dt
		position += dalis_yon * dt
		dalis_yon = dalis_yon.move_toward(Vector3.ZERO, 9.0 * dt)
		_sinirla()
		return
	var azami := (SURME_SPRINT if kos else SURME) if toplu else (SPRINT if kos else KOSU)
	if hedef.length() > azami: hedef = hedef.normalized() * azami
	var fark := hedef - hiz
	var a := IVME if hedef.length() > hiz.length() * 0.9 else FREN
	hiz += fark.limit_length(a * dt)
	position += hiz * dt
	_sinirla()
	# yöne dön (hız arttıkça dönüş yavaşlar)
	if hiz.length() > 0.4:
		var hedef_aci := atan2(hiz.x, hiz.z)
		var donus := (10.0 if hiz.length() < 6.0 else 6.5) * dt
		rotation.y = lerp_angle(rotation.y, hedef_aci, clamp(donus, 0.0, 1.0))
	if kilit <= 0.0:
		var h := hiz.length()
		if mevki == "K" and h < 1.5:
			oynat("Kaleci_Bekleme")
		elif h < 0.6:
			oynat("Atak_Bekleme")
		elif toplu:
			oynat("Top_Surme", 0.2, clamp(h / 5.0, 0.7, 1.45))
		else:
			oynat("Kosu", 0.2, clamp(h / 5.6, 0.55, 1.5))

func bak(nokta: Vector3, dt: float):
	var d := nokta - position; d.y = 0
	if d.length() > 0.1 and hiz.length() < 0.6:
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), clamp(6.0 * dt, 0.0, 1.0))

func kay():
	if kayiyor > 0.0 or kilit > 0.0: return
	kayiyor = 0.75
	hiz = ileri() * max(hiz.length() + 2.0, 7.5)
	tek("Kayarak_Mudahale_1", 0.95, 1.25)

func dal(yon: Vector3):
	dalis = 0.7
	dalis_yon = yon
	tek("Kaleci_Plonjon_1" if yon.dot(Vector3(0, 0, 1).rotated(Vector3.UP, rotation.y + PI / 2)) > 0 else "Kaleci_Plonjon_2", 1.1, 1.3)

func _sinirla():
	position.x = clamp(position.x, -56.0, 56.0)
	position.z = clamp(position.z, -37.0, 37.0)
	position.y = 0.0
