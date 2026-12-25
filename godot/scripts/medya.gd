# VİDEO (Android'in kendi çözücü/kodlayıcısı JavaClassWrapper ile; eklenti gerekmez)
#  · video_al(adres): mp4'ü indirir, arka iş parçacığında küçük karelere çözer, cihazda saklar → {"kare": [jpg...], "fps"}
#  · Kayit: 1280x720 H.264 + AAC mp4 yazar (gol klibi). Kareler GPU'da NV12'ye çevrilir.
# Bilgisayarda (test) çözme/kodlama ffmpeg ile yapılır; ikisi de yoksa özellik sessizce kapalı kalır.
extends Node
const KLASOR := "user://video/"
const FPS := 12
const SURE_SN := 8.0
const EN := 480
var _bekleyen := {}
var _hazir := {}

static func android() -> bool: return OS.get_name() == "Android"
static func pc() -> bool: return OS.get_name() == "Linux"
static func kayit_var() -> bool: return android() or pc()

func video_al(u: String) -> Dictionary:
	if not (u.begins_with("http") or u.begins_with("data:video/")) or not kayit_var(): return {}
	if _hazir.has(u): return _hazir[u]
	if _bekleyen.has(u):
		while _bekleyen.has(u): await get_tree().process_frame
		return _hazir.get(u, {})
	_bekleyen[u] = true
	DirAccess.make_dir_recursive_absolute(KLASOR); var kok := KLASOR + u.md5_text(); var r := {}
	if FileAccess.file_exists(kok + ".kare"): r = _oku(kok + ".kare")
	if r.is_empty():
		var ok := false
		if u.begins_with("data:"):
			var f := FileAccess.open(kok + ".mp4", FileAccess.WRITE)
			if f: f.store_buffer(Marshalls.base64_to_raw(u.substr(u.find(",") + 1))); f.close(); ok = true
		else:
			var h := HTTPRequest.new(); h.timeout = 90.0; h.download_file = kok + ".mp4"; add_child(h)
			if h.request(u.split("#")[0]) == OK: var c = await h.request_completed; ok = c[0] == HTTPRequest.RESULT_SUCCESS and c[1] == 200
			h.queue_free()
		if ok:
			var kutu := {"r": {}}; var yol := ProjectSettings.globalize_path(kok + ".mp4"); var is_ := Thread.new()
			is_.start(func(): kutu.r = _coz(yol))
			while is_.is_alive(): await get_tree().process_frame
			is_.wait_to_finish(); r = kutu.r
			if not r.is_empty(): var f := FileAccess.open(kok + ".kare", FileAccess.WRITE); if f: f.store_var(r); f.close()
		if FileAccess.file_exists(kok + ".mp4"): DirAccess.remove_absolute(kok + ".mp4")
	_hazir[u] = r; _bekleyen.erase(u); return r

func _oku(y: String) -> Dictionary:
	var f := FileAccess.open(y, FileAccess.READ); var v = f.get_var() if f else null
	return v if v is Dictionary and v.has("kare") else {}

func _coz(yol: String) -> Dictionary:
	var L := []
	if android():
		var R = JavaClassWrapper.wrap("android.media.MediaMetadataRetriever"); if R == null: return {}
		var m = R.MediaMetadataRetriever(); m.setDataSource(yol)
		var ms := int(str(m.extractMetadata(9))); var g := int(str(m.extractMetadata(18))); var y := int(str(m.extractMetadata(19)))   # süre, en, boy
		if ms <= 0 or g <= 0: return {}
		var jpg = JavaClassWrapper.wrap("android.graphics.Bitmap$CompressFormat").valueOf("JPEG"); var BO = JavaClassWrapper.wrap("java.io.ByteArrayOutputStream")
		var en := mini(EN, g); var boy := maxi(2, int(float(en) * y / g)); var n := maxi(1, int(minf(ms / 1000.0, SURE_SN) * FPS))
		for i in n:
			var b = m.getScaledFrameAtTime(int(i * 1000000.0 / FPS), 3, en, boy)   # OPTION_CLOSEST
			if b == null: continue
			var o = BO.ByteArrayOutputStream(); b.compress(jpg, 82, o); L.append(o.toByteArray()); b.recycle()
		m.release()
	else:
		var d := OS.get_cache_dir() + "/saha_kare"; DirAccess.make_dir_recursive_absolute(d); for f in DirAccess.get_files_at(d): DirAccess.remove_absolute(d + "/" + f)
		OS.execute("ffmpeg", ["-loglevel", "error", "-i", yol, "-t", str(SURE_SN), "-vf", "fps=%d,scale=%d:-2" % [FPS, EN], "-q:v", "4", d + "/k%04d.jpg"])
		var F := Array(DirAccess.get_files_at(d)); F.sort(); for f in F: L.append(FileAccess.get_file_as_bytes(d + "/" + f))
	return {"kare": L, "fps": FPS} if L.size() > 0 else {}

# Karelerden akan doku: t saniyesindeki kare (aynı kareyse yeniden çözmez). Dönen: kare değişti mi
class Akis extends RefCounted:
	var v: Dictionary; var doku: ImageTexture; var _i := -1
	func _init(v_: Dictionary): v = v_
	func ilerlet(t: float) -> bool:
		var i: int = int(t * float(v.fps)) % v.kare.size(); if i == _i: return false
		_i = i; var im := Image.new(); if im.load_jpg_from_buffer(v.kare[i]) != OK: return false
		if doku == null or doku.get_size() != Vector2(im.get_size()): doku = ImageTexture.create_from_image(im)
		else: doku.update(im)
		return true

class Kayit extends RefCounted:
	const W := 1280
	const H := 720
	var fps := 30
	var hata := ""
	var semi := true           # NV12 (true) / I420 (false)
	var _k; var _mx; var _bi; var _iz := -1; var _n := 0; var _yol := ""; var _g: FileAccess
	var _ses := PackedByteArray(); var _hz := 22050; var _sk; var _siz := -1; var _bekle := []; var _spara := []
	func baslat(yol: String, ses: PackedByteArray, hz: int) -> bool:   # yol: mutlak dosya yolu
		_yol = yol; _ses = ses; _hz = hz
		if not OS.get_name() == "Android": _g = FileAccess.open(yol + ".yuv", FileAccess.WRITE); return _g != null
		var MF = JavaClassWrapper.wrap("android.media.MediaFormat"); var MC = JavaClassWrapper.wrap("android.media.MediaCodec"); var MM = JavaClassWrapper.wrap("android.media.MediaMuxer"); var BI = JavaClassWrapper.wrap("android.media.MediaCodec$BufferInfo")
		if MF == null or MC == null or MM == null or BI == null: hata = "sınıf"; return false
		_bi = BI.call("MediaCodec$BufferInfo")
		if _bi == null: _bi = BI.call("BufferInfo")
		if _bi == null: hata = "BufferInfo"; return false
		for renk in [21, 19]:
			var f = MF.createVideoFormat("video/avc", W, H)
			for x in [["color-format", renk], ["bitrate", 5000000], ["frame-rate", fps], ["i-frame-interval", 1]]: f.setInteger(x[0], x[1])
			_k = MC.createEncoderByType("video/avc"); if _k == null: hata = "kodlayıcı"; return false
			_k.configure(f, null, null, 1)
			if JavaClassWrapper.get_exception() == null:
				_k.start()
				if JavaClassWrapper.get_exception() == null: semi = renk == 21; hata = ""; break
			hata = "renk %d" % renk; _k.release(); _k = null
		if _k == null: return false
		_mx = MM.MediaMuxer(yol, 0); if _mx == null: hata = "muxer"; return false
		if _ses.size() > 0: _ses_kodla(MF, MC, BI)
		return true
	func _ses_kodla(MF, MC, BI):   # ses baştan sona önce kodlanır, paketler görüntüyle birlikte yazılır
		var f = MF.createAudioFormat("audio/mp4a-latm", _hz, 1); f.setInteger("aac-profile", 2); f.setInteger("bitrate", 96000); f.setInteger("max-input-size", 16384)
		_sk = MC.createEncoderByType("audio/mp4a-latm"); if _sk == null: return
		_sk.configure(f, null, null, 1); _sk.start()
		if JavaClassWrapper.get_exception() != null: _sk = null; return
		var o := 0; var son := false; var dur := 0
		while dur < 400:
			if not son:
				var i := int(_sk.dequeueInputBuffer(10000))
				if i >= 0:
					var p := _ses.slice(o, mini(o + 4096, _ses.size())); var b = _sk.getInputBuffer(i); b.clear()
					if p.size() > 0: b.put(p, 0, p.size())
					var pts := int(o / 2.0 / _hz * 1000000.0); o += p.size(); son = o >= _ses.size(); _sk.queueInputBuffer(i, 0, p.size(), pts, 4 if son else 0)
			var c := int(_sk.dequeueOutputBuffer(_bi, 10000))
			if c == -2: _siz = int(_mx.addTrack(_sk.getOutputFormat()))
			elif c >= 0:
				var b = _sk.getOutputBuffer(c).slice(); var n := int(b.remaining()); var pts := int(_spara.size() * 1024.0 / _hz * 1000000.0)
				if n > 5 and _siz >= 0:   # ilk kısa paket kodlayıcı ayarıdır
					var pk := PackedByteArray(); pk.resize(n); for q in n: pk[q] = int(b.get(q)) & 0xFF
					_spara.append([pts, pk])
				_sk.releaseOutputBuffer(c, false); dur = 0
			else:
				dur += 1; if son and dur > 20: break
		_sk.stop(); _sk.release(); _sk = null
	func kare(nv: PackedByteArray) -> bool:
		if _g != null: _g.store_buffer(nv); _n += 1; return true
		var i := -1
		for d in 60:
			i = int(_k.dequeueInputBuffer(20000)); if i >= 0: break
			_bosalt()
		if i < 0: hata = "giriş"; return false
		var b = _k.getInputBuffer(i); b.clear(); b.put(nv, 0, nv.size()); _k.queueInputBuffer(i, 0, nv.size(), int(_n * 1000000.0 / fps), 0); _n += 1
		if JavaClassWrapper.get_exception() != null: hata = "kare"; return false
		_bosalt(); return true
	func _bosalt(son := false) -> bool:
		for t in 200:
			var c := int(_k.dequeueOutputBuffer(_bi, 20000 if son else 0))
			if c == -2:
				_iz = int(_mx.addTrack(_k.getOutputFormat())); _mx.start()
				for p in _spara: _paket(_siz, p[1], p[0], 1)
				_spara = []
			elif c >= 0:
				var b = _k.getOutputBuffer(c).slice(); var n := int(b.remaining()); var tip := (int(b.get(4)) & 0x1F) if n > 5 else 0
				if n > 0 and tip != 7 and _iz >= 0:   # 7: akış ayarı (addTrack zaten verdi), 5: anahtar kare
					_bi.set(0, n, int(_yazilan * 1000000.0 / fps), 1 if tip == 5 or tip == 6 and _yazilan == 0 else 0); _mx.writeSampleData(_iz, b, _bi); _yazilan += 1
				_k.releaseOutputBuffer(c, false)
				if son and _yazilan >= _n: return true
			elif not son: return false
		return false
	var _yazilan := 0
	func _paket(iz: int, d: PackedByteArray, pts: int, bayrak: int):
		if iz < 0: return
		var b = JavaClassWrapper.wrap("java.nio.ByteBuffer").allocateDirect(d.size()); b.put(d, 0, d.size()); b.flip(); _bi.set(0, d.size(), pts, bayrak); _mx.writeSampleData(iz, b, _bi)
	func bitir() -> bool:
		if _g != null:
			_g.close(); var ss := FileAccess.open(_yol + ".pcm", FileAccess.WRITE); ss.store_buffer(_ses); ss.close()
			var c := OS.execute("ffmpeg", ["-y", "-loglevel", "error", "-f", "rawvideo", "-pix_fmt", "nv12", "-s", "%dx%d" % [W, H], "-r", str(fps), "-i", _yol + ".yuv", "-f", "s16le", "-ar", str(_hz), "-ac", "1", "-i", _yol + ".pcm", "-pix_fmt", "yuv420p", "-shortest", _yol]); DirAccess.remove_absolute(_yol + ".yuv"); DirAccess.remove_absolute(_yol + ".pcm"); return c == 0
		# akış sonu: yüzey kullanılmadığı için boş paketle bildirilir
		var i := int(_k.dequeueInputBuffer(500000)); if i >= 0: _k.queueInputBuffer(i, 0, 0, int(_n * 1000000.0 / fps), 4)
		_bosalt(true); _k.stop(); _k.release(); _k = null; _mx.stop(); _mx.release(); _mx = null
		var e = JavaClassWrapper.get_exception(); if e != null: hata = "bitiş"; return false
		return _yazilan > 0
