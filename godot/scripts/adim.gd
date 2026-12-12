# Adım uyumu (adım 2): koşu animasyonunun adım boyunu oyuncunun gerçek hızına göre uzatır/kısaltır.
# Animasyon uygulandıktan sonra ayakların gövdeye göre ileri-geri mesafesi k katına çıkarılır, hedefler
# TwoBoneIK3D'ye verilir. Böylece yere basan ayağın zemindeki hızı ≈ 0 olur (ayak kayması biter).
# Ayrıca hızla orantılı öne eğilme ve uzun adımda kalçanın hafif alçalması.
extends SkeletonModifier3D

var k := 1.0                 # adım boyu çarpanı (1 = animasyondaki gibi)
var egilme := 0.0            # gövdenin öne eğilmesi (radyan)
var ileri := Vector3(0, 0, 1)   # oyuncunun dünya ileri yönü (oyuncu.gd her kare yazar)
var hedef_sol: Node3D
var hedef_sag: Node3D
var kutup_sol: Node3D
var kutup_sag: Node3D
var _hips := -1
var _spine := -1
var _ayak := [-1, -1]
var _diz := [-1, -1]

func kur(sk: Skeleton3D):
	_hips = sk.find_bone("Hips"); _spine = sk.find_bone("Spine1")
	_ayak = [sk.find_bone("LeftFoot"), sk.find_bone("RightFoot")]
	_diz = [sk.find_bone("LeftLeg"), sk.find_bone("RightLeg")]

func _process_modification():
	var sk := get_skeleton()
	if sk == null or _hips < 0: return
	var gt := sk.global_transform
	var kalca := gt * sk.get_bone_global_pose(_hips).origin
	var hedefler := [hedef_sol, hedef_sag]
	var kutuplar := [kutup_sol, kutup_sag]
	for i in 2:
		var ag := gt * sk.get_bone_global_pose(_ayak[i])
		var d := ag.origin - kalca
		var on := d.dot(ileri)
		var yeni := ag.origin + ileri * on * (k - 1.0)
		hedefler[i].global_transform = Transform3D(ag.basis, yeni)
		var dz := gt * sk.get_bone_global_pose(_diz[i]).origin
		kutuplar[i].global_position = dz + ileri * 0.6
	# hedefler animasyon pozundan alındıktan SONRA kalça alçalır (ayaklar zemine gömülmesin)
	# kalça alçalması: uzun adımda bacağın yetişmesi için
	if k > 1.0:
		var hp := sk.get_bone_pose_position(_hips)
		var olcek := gt.basis.get_scale().y
		sk.set_bone_pose_position(_hips, hp - Vector3(0, (k - 1.0) * 0.09 / max(olcek, 1e-4), 0))
	# öne eğilme (gövde)
	if abs(egilme) > 0.001 and _spine >= 0:
		var r := sk.get_bone_pose_rotation(_spine)
		sk.set_bone_pose_rotation(_spine, r * Quaternion(Vector3.RIGHT, egilme))
