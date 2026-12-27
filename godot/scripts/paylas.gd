# SİSTEM PAYLAŞIM PENCERESİ (saha.html navigator.share karşılığı): Android'in "Paylaş" listesi açılır; açılamazsa false döner.
extends RefCounted

static func _etkinlik():
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"): return null
	return Engine.get_singleton("AndroidRuntime").getActivity()

static func metin(m: String) -> bool: return _gonder("text/plain", m, null)

static func dosya(yol: String, tur: String, m := "") -> bool:
	var a = _etkinlik(); if a == null or not FileAccess.file_exists(yol): return false
	var F = JavaClassWrapper.wrap("java.io.File"); var FP = JavaClassWrapper.wrap("androidx.core.content.FileProvider"); if F == null or FP == null: return false
	var u = FP.getUriForFile(a, String(a.getPackageName()) + ".fileprovider", F.File(yol))
	if JavaClassWrapper.get_exception() != null or u == null: return false
	return _gonder(tur, m, u)

static func _gonder(tur: String, m: String, u) -> bool:
	var a = _etkinlik(); if a == null: return false
	var I = JavaClassWrapper.wrap("android.content.Intent"); if I == null: return false
	var i = I.Intent("android.intent.action.SEND"); i.setType(tur)
	if m != "": i.putExtra("android.intent.extra.TEXT", m)
	if u != null: i.putExtra("android.intent.extra.STREAM", u); i.setClipData(JavaClassWrapper.wrap("android.content.ClipData").newRawUri("", u)); i.addFlags(1)   # okuma izni
	var s = I.createChooser(i, "Paylaş"); if s == null: return false
	if u != null: s.addFlags(1)
	a.startActivity(s)
	return JavaClassWrapper.get_exception() == null

# Godot'un açamadığı görseller (HEIC/HEIF, AVIF, GIF): Android'in kendi çözücüsüyle JPEG'e çevrilir
static func gorsel_cevir(yol: String) -> PackedByteArray:
	if _etkinlik() == null: return PackedByteArray()
	var BF = JavaClassWrapper.wrap("android.graphics.BitmapFactory"); var b = BF.decodeFile(yol) if BF else null
	if JavaClassWrapper.get_exception() != null or b == null: return PackedByteArray()
	var o = JavaClassWrapper.wrap("java.io.ByteArrayOutputStream").ByteArrayOutputStream()
	b.compress(JavaClassWrapper.wrap("android.graphics.Bitmap$CompressFormat").valueOf("JPEG"), 90, o); var r = o.toByteArray()
	return r if r is PackedByteArray and JavaClassWrapper.get_exception() == null else PackedByteArray()
