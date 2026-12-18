# Kol işareti (adım 8c): animasyonun üstüne sağ (ya da iki) kolu verilen DÜNYA yönüne çevirir.
# Hakemin kart göstermesi, penaltı noktasını işaret etmesi, yan hakemin bayrak kaldırması / taç yönü için (saha.html kemikPozUygula).
extends SkeletonModifier3D

var sag_yon := Vector3.ZERO     # dünya yönü; sıfırsa sağ kol serbest
var sol_yon := Vector3.ZERO
var agirlik := 0.0              # 0..1 (yumuşak giriş/çıkış)

func _kol(sk: Skeleton3D, ust: String, alt: String, el: String, yon: Vector3):
	var a := sk.find_bone(ust); var b := sk.find_bone(alt); var c := sk.find_bone(el)
	if a < 0 or b < 0 or c < 0 or yon.length() < 0.01: return
	var ic: Basis = sk.global_transform.basis.inverse()
	var hedef: Vector3 = (ic * yon).normalized()
	# üst kol: omuz→dirsek doğrultusu hedefe döner
	var ga: Transform3D = sk.get_bone_global_pose(a)
	var gb: Transform3D = sk.get_bone_global_pose(b)
	var simdi: Vector3 = (gb.origin - ga.origin).normalized()
	if simdi.length() < 0.5: return
	var q := Quaternion(simdi, hedef) if simdi.dot(hedef) > -0.999 else Quaternion(ga.basis.x.normalized(), PI)
	var yeni_g: Basis = Basis(q) * ga.basis
	var ebeveyn := sk.get_bone_parent(a)
	var eb: Basis = sk.get_bone_global_pose(ebeveyn).basis if ebeveyn >= 0 else Basis()
	var yerel: Quaternion = (eb.inverse() * yeni_g).get_rotation_quaternion()
	sk.set_bone_pose_rotation(a, sk.get_bone_pose_rotation(a).slerp(yerel, agirlik))
	# ön kol düz: dinlenme duruşuna (dirsek açılır)
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(sk.get_bone_rest(b).basis.get_rotation_quaternion(), agirlik))

func _process_modification():
	if agirlik <= 0.001: return
	var sk := get_skeleton()
	if sk == null: return
	_kol(sk, "RightArm", "RightForeArm", "RightHand", sag_yon)
	_kol(sk, "LeftArm", "LeftForeArm", "LeftHand", sol_yon)
