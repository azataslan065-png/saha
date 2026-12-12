# Ayak kilidi (iki kemikli IK). Yere basan ayak temas süresince zemindeki noktasına kilitlenir; animasyonla
# gövde hızı arasındaki fark bacak açısıyla emilir → "ayak kayması" olmaz. İki evre:
#   1) topuk yerde: bilek kilitli noktada
#   2) topuk kalktı, parmak ucu yerde: parmak ucu kilitli, bilek onun çevresinde döner (itiş)
# Ayrıca ayağın zemine gömülmesi ve temas bandında havada kalması engellenir.
class_name AyakKilidi
extends SkeletonModifier3D

const TOPUK_ESIK := 0.015
const PARMAK_ESIK := 0.015
const BIRAK_MESAFE := 0.35
const GIRIS := 0.0001     # kilit noktası temas anındaki konum olduğundan karışım gerekmez
const CIKIS := 0.09
const GIRIS_HIZ := 1.5       # ayak hâlâ bu hızdan hızlı ilerliyorsa (savruluyor) kilitlenmez

class Bacak:
	var uyluk: int
	var baldir: int
	var ayak: int
	var parmak: int
	var evre := 0                 # 0 serbest · 1 topuk kilitli · 2 parmak kilitli
	var kilit := Vector3.ZERO
	var agirlik := 0.0
	var son_bilek := Vector3.ZERO # son poz (dünya)
	var son_parmak := Vector3.ZERO
	var onceki_A := Vector3.ZERO
	var onceki_U := Vector3.ZERO
	var hedef := Vector3.ZERO      # iskelet uzayı
	var yon := Basis()
	var cozulecek := false

var bacaklar: Array[Bacak] = []
var acik := true
var erisilemez := 0           # teşhis: hedefe bacak boyu yetmediği çözüm sayısı
var cozum := 0
var bilek_y := 0.1
var parmak_y := 0.014
var kalca: int = -1
var _dusus := 0.0               # kalça düzeltmesi (m), yumuşatılmış

func kur(sk: Skeleton3D, sol: Array, sag: Array, bilek: float, parmak: float):   # [uyluk, baldır, ayak, parmak]
	bilek_y = bilek; parmak_y = parmak
	for adlar in [sol, sag]:
		var b := Bacak.new()
		b.uyluk = sk.find_bone(adlar[0]); b.baldir = sk.find_bone(adlar[1])
		b.ayak = sk.find_bone(adlar[2]); b.parmak = sk.find_bone(adlar[3])
		bacaklar.append(b)
	kalca = sk.get_bone_parent(bacaklar[0].uyluk)

func _process_modification_with_delta(dt: float):
	var sk := get_skeleton()
	if sk == null or bacaklar.is_empty(): return
	var dunya := sk.global_transform
	var ters := dunya.affine_inverse()
	var o := dunya.basis.get_scale().y
	var zemin := dunya.origin.y
	for b in bacaklar:
		var ayak_gp := sk.get_bone_global_pose(b.ayak)
		var A := dunya * ayak_gp.origin
		var U := dunya * sk.get_bone_global_pose(b.parmak).origin
		# yükseklikler son pozdaki gibi (kalça düzeltmesi dahil) değerlendirilir
		var ha := A.y - (zemin + bilek_y * o)
		var hu := U.y - (zemin + parmak_y * o)
		if not acik:
			b.son_bilek = A; b.son_parmak = U
			continue
		var va := Vector2(A.x - b.onceki_A.x, A.z - b.onceki_A.z).length() / maxf(dt, 1e-4)
		var vu := Vector2(U.x - b.onceki_U.x, U.z - b.onceki_U.z).length() / maxf(dt, 1e-4)
		b.onceki_A = A; b.onceki_U = U
		var topuk := ha < TOPUK_ESIK and (b.evre == 1 or va < GIRIS_HIZ)
		# parmak kilidi, son pozdaki parmak ucu (kalça düzeltmesi dahil) temas bandını terk edene kadar sürer
		var uc := (hu < PARMAK_ESIK and (b.evre == 2 or vu < GIRIS_HIZ)) or (b.evre == 2 and b.son_parmak.y - (zemin + parmak_y * o) < PARMAK_ESIK)
		if topuk:
			if b.evre != 1:
				b.kilit = Vector3(b.son_bilek.x, 0, b.son_bilek.z) if b.agirlik > 0.0 else Vector3(A.x, 0, A.z)
				b.evre = 1
		elif uc:
			if b.evre != 2:
				b.kilit = Vector3(b.son_parmak.x, 0, b.son_parmak.z) if b.evre == 1 else Vector3(U.x, 0, U.z)
				b.evre = 2
		else:
			b.evre = 0
		var hedef := A
		if b.evre == 1:
			hedef = Vector3(b.kilit.x, zemin + bilek_y * o + maxf(ha - 0.015, 0.0), b.kilit.z)
		elif b.evre == 2:
			var fark := A - U                          # parmak ucu çevresinde dönüş
			hedef = Vector3(b.kilit.x + fark.x, A.y, b.kilit.z + fark.z)
		if b.evre != 0 and Vector2(hedef.x - A.x, hedef.z - A.z).length() > BIRAK_MESAFE * (0.6 if b.evre == 1 else 1.0):
			b.evre = 0; hedef = A
		b.agirlik = move_toward(b.agirlik, 1.0 if b.evre != 0 else 0.0, dt / (GIRIS if b.evre != 0 else CIKIS))
		var w := smoothstep(0.0, 1.0, b.agirlik)
		var son := A.lerp(hedef, w) if b.evre != 0 else A.lerp(b.son_bilek, w)
		son.y = maxf(son.y, zemin + bilek_y * o - 0.003)          # gömülme yok
		b.hedef = ters * son
		b.yon = ayak_gp.basis
		b.cozulecek = son.distance_squared_to(A) > 1e-8
	# Kalça yüksekliği: kilitli ayağa bacak boyu yetmiyorsa kalça o kadar indirilir (en çok 7 cm, yumuşak)
	var gerek := 0.0
	for b in bacaklar:
		if not b.cozulecek: continue
		var T := sk.get_bone_global_pose(b.uyluk).origin
		var uz := T.distance_to(sk.get_bone_global_pose(b.baldir).origin) + sk.get_bone_global_pose(b.baldir).origin.distance_to(sk.get_bone_global_pose(b.ayak).origin)
		var fark := b.hedef - T
		var yatay := Vector2(fark.x, fark.z).length()
		var en_uz := uz * 0.985
		if fark.length() > en_uz and yatay < en_uz:
			gerek = maxf(gerek, -fark.y - sqrt(en_uz * en_uz - yatay * yatay))
	gerek = clampf(gerek, 0.0, 0.07 / o)
	_dusus = move_toward(_dusus, gerek, dt * (1.2 if gerek > _dusus else 0.4))
	if _dusus > 1e-4 and kalca >= 0:
		var kg := sk.get_bone_global_pose(kalca)
		sk.set_bone_global_pose(kalca, Transform3D(kg.basis, kg.origin - Vector3(0, _dusus, 0)))
	for b in bacaklar:
		if b.cozulecek: _iki_kemik(sk, b, b.hedef, b.yon)
		b.son_bilek = dunya * sk.get_bone_global_pose(b.ayak).origin
		b.son_parmak = dunya * sk.get_bone_global_pose(b.parmak).origin

# Analitik iki kemikli IK (iskelet uzayı). Diz mevcut bükülme düzleminde kalır; ayak animasyondaki yönünü korur.
func _iki_kemik(sk: Skeleton3D, b: Bacak, P: Vector3, ayak_yonu: Basis):
	var tg := sk.get_bone_global_pose(b.uyluk)
	var kg := sk.get_bone_global_pose(b.baldir)
	var T := tg.origin; var K := kg.origin; var F := sk.get_bone_global_pose(b.ayak).origin
	var a := T.distance_to(K); var c_b := K.distance_to(F)
	var tp := P - T
	var c := clampf(tp.length(), absf(a - c_b) + 1e-3, a + c_b - 1e-3)
	cozum += 1
	if tp.length() > a + c_b - 1e-3: erisilemez += 1
	var d := tp.normalized()
	var kutup := (K - T) - d * (K - T).dot(d)
	if kutup.length_squared() < 1e-8: kutup = tg.basis.z
	kutup = kutup.normalized()
	var cos_t := clampf((a * a + c * c - c_b * c_b) / (2.0 * a * c), -1.0, 1.0)
	var K2 := T + d * (a * cos_t) + kutup * (a * sqrt(1.0 - cos_t * cos_t))
	var F2 := T + d * c
	var q1 := Quaternion((K - T).normalized(), (K2 - T).normalized())
	sk.set_bone_global_pose(b.uyluk, Transform3D(Basis(q1) * tg.basis, T))
	var kg2 := sk.get_bone_global_pose(b.baldir)
	var Fs := sk.get_bone_global_pose(b.ayak).origin
	var q2 := Quaternion((Fs - kg2.origin).normalized(), (F2 - kg2.origin).normalized())
	sk.set_bone_global_pose(b.baldir, Transform3D(Basis(q2) * kg2.basis, kg2.origin))
	sk.set_bone_global_pose(b.ayak, Transform3D(ayak_yonu, sk.get_bone_global_pose(b.ayak).origin))
