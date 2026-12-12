# Döngülü animasyonu yerinde (in-place) yapar: kök ve kalça kemiğinin YATAY izi ilk değere sabitlenir,
# dikey iz (kalçanın inip kalkması) korunur. Kemik izleri ebeveyn uzayında olduğundan (Blender kaynaklı
# rig'lerde Z yukarı) "yukarı" ekseni iskeletten hesaplanır.
class_name Yerinde
extends RefCounted

static func yap(a: Animation, sk: Skeleton3D, kemikler := ["root", "DEF-hips"]):
	for i in a.get_track_count():
		if a.track_get_type(i) != Animation.TYPE_POSITION_3D: continue
		var kemik := str(a.track_get_path(i)).get_slice(":", 1)
		var b := sk.find_bone(kemik)
		if not kemikler.has(kemik) or b < 0 or a.track_get_key_count(i) == 0: continue
		var ebeveyn := sk.get_bone_parent(b)
		var eb: Basis = sk.get_bone_global_rest(ebeveyn).basis if ebeveyn >= 0 else Basis()
		var yukari := (eb.inverse() * Vector3.UP).normalized()     # ebeveyn uzayında dünya-yukarı
		var ilk: Vector3 = a.track_get_key_value(i, 0)
		for k in a.track_get_key_count(i):
			var v: Vector3 = a.track_get_key_value(i, k)
			var dik := yukari * v.dot(yukari)
			a.track_set_key_value(i, k, ilk - yukari * ilk.dot(yukari) + dik)
