# SAHA ses sistemi (adım 9). saha.html karşılıkları:
#  · Sentez (dosya yok, Web Audio ile aynı parametreler): sesDuduk / sesDudukSeri / sesVurus / sesAg / sesOhh / sesYuh / sesAlkisDalga /
#    stadyumZil / tezahurat / tribün uğultusu (sesMacOrtami, sesTribun) / olaySesi / macOnuSesleri / macSonuSesleri.
#  · Kayıtlı sesler (veritabanı + ortak/ses/kayit): spiker ve yorumcu klipleri (spk → spkSoyle, kayitSec: en uzun süredir çalınmamış,
#    45 sn tekrar yok, tür aralığı), oyuncu adı kayıtları (isimSes, _isimOlay), stat anonsu (anonsSes, _anonsOlay, golAnonsu),
#    taraftar klipleri (taraftarSes/<ev sahibi>), menü müziği (sahaGorunum/ses/muzikler).
#  Godot çalışırken yalnız ogg / mp3 / wav açar. Başka biçimdeki kaydın ogg kopyası sahaGorunum/sesOgg eşlemesinde aranır;
#  kopyası yoksa o kayıt saha.html'deki "kayıt yoksa sessiz geçer" kuralıyla atlanır.
extends Node

const HZ := 22050
const KAYIT_LISTE := "https://azataslan065-png.github.io/futbol-ligi/ortak/ses/kayit/liste.json"

var ayarlar
var veri
var _b := {}                 # sentez tamponları
var _havuz: Array[AudioStreamPlayer] = []
var _tribun: AudioStreamPlayer
var _tribun_taban := 0.0
var _tribun_seviye := 0.0
var _cosku := {"bas": -100.0, "sure": 1.0, "seviye": 0.0, "once": 0.0}   # sesTribun zarfı
var _konusan: AudioStreamPlayer
var _muzik: AudioStreamPlayer
var _ana := 0.7              # ana ses düzeyi (AYAR.sesSeviye/100)
var macta := false
var anlatim := true          # antrenmanda spiker/yorumcu/anons susar
var _tez_sonraki := 0.0
var _rng := RandomNumberGenerator.new()

func kur(v, a):
	veri = v; ayarlar = a
	add_to_group("ses")
	_rng.randomize()
	for i in 14:
		var p := AudioStreamPlayer.new(); add_child(p); _havuz.append(p)
	_tribun = AudioStreamPlayer.new(); add_child(_tribun)
	_konusan = AudioStreamPlayer.new(); add_child(_konusan)
	_konusan.finished.connect(_konusma_bitti)
	_muzik = AudioStreamPlayer.new(); add_child(_muzik)
	_muzik.finished.connect(_muzik_sonraki)
	_tamponlar()
	_tribun.stream = _b.tribun; _tribun.volume_db = -80.0; _tribun.play()
	ayar_uygula()

# Ses kanalları (saha.html 2026-10-06-L): genel ses (açık/kapalı + düzey) hepsine; ayrıca kanal başına düzey
var _efekt := 1.0
var _spiker_d := 1.0
var _tus_d := 1.0
var _muzik_d := 1.0
func ayar_uygula():
	var acik: bool = ayarlar.al("ses", true) if ayarlar else true
	_ana = (float(ayarlar.al("sesSeviye", 70)) / 100.0 if ayarlar else 0.7) if acik else 0.0
	if ayarlar:
		_efekt = float(ayarlar.al("sesEfekt", 100)) / 100.0; _spiker_d = float(ayarlar.al("sesSpiker", 100)) / 100.0
		_tus_d = float(ayarlar.al("sesTus", 100)) / 100.0; _muzik_d = float(ayarlar.al("sesMuzik", 100)) / 100.0
	if _muzik and _muzik.playing: _muzik.volume_db = linear_to_db(max(0.00001, _ana * _muzik_d * float(ses_ayar.get("muzikSeviye", 45)) / 100.0))

func _process(dt: float):
	if _tribun == null: return
	var t := Time.get_ticks_msec() / 1000.0
	# tribün (sesTribun): 0,2 sn'de coşku seviyesine çıkar, süre sonunda tabana doğrusal iner; maç dışında 0
	var g: float = t - _cosku.bas
	if g < 0.2: _tribun_seviye = lerp(float(_cosku.once), float(_cosku.seviye), g / 0.2)
	elif g < _cosku.sure: _tribun_seviye = lerp(float(_cosku.seviye), _tribun_taban, (g - 0.2) / max(0.01, _cosku.sure - 0.2))
	else: _tribun_seviye = move_toward(_tribun_seviye, _tribun_taban, dt / 0.6 * max(0.035, abs(_tribun_seviye - _tribun_taban)))
	_tribun.volume_db = linear_to_db(max(0.00001, _tribun_seviye * _ana * _efekt))
	if macta and not uzak and t > _tez_sonraki and _tez_sonraki > 0.0:
		_tez_sonraki = t + 25.0 + _rng.randf() * 20.0
		tezahurat(false)
	_spk_adim(t)


# ═════════════════════ SENTEZ ═════════════════════
func _wav(ornek: PackedFloat32Array, dongu := false) -> AudioStreamWAV:
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = HZ; w.stereo = false
	var d := PackedByteArray(); d.resize(ornek.size() * 2)
	for i in ornek.size(): d.encode_s16(i * 2, int(clamp(ornek[i], -1.0, 1.0) * 32767.0))
	w.data = d
	if dongu: w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_begin = 0; w.loop_end = ornek.size()
	return w

# RBJ biquad (bandpass sabit tepe 0 dB, lowpass, highpass)
class Suzgec:
	var b0 := 0.0; var b1 := 0.0; var b2 := 0.0; var a1 := 0.0; var a2 := 0.0
	var x1 := 0.0; var x2 := 0.0; var y1 := 0.0; var y2 := 0.0
	var tur := "bp"
	func _init(t: String): tur = t
	func ayarla(f: float, q: float, hz: float):
		var w: float = TAU * clamp(f, 10.0, hz * 0.45) / hz; var cs := cos(w); var al := sin(w) / (2.0 * q)
		var a0 := 1.0 + al
		match tur:
			"bp": b0 = al; b1 = 0.0; b2 = -al
			"lp": b0 = (1.0 - cs) / 2.0; b1 = 1.0 - cs; b2 = (1.0 - cs) / 2.0
			"hp": b0 = (1.0 + cs) / 2.0; b1 = -(1.0 + cs); b2 = (1.0 + cs) / 2.0
		a1 = -2.0 * cs; a2 = 1.0 - al
		b0 /= a0; b1 /= a0; b2 /= a0; a1 /= a0; a2 /= a0
	func isle(x: float) -> float:
		var y := b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1; x1 = x; y2 = y1; y1 = y
		return y

func _bos(sure: float) -> PackedFloat32Array:
	var a := PackedFloat32Array(); a.resize(int(sure * HZ)); return a

# ton(f0, f1, sure, tip, ses): üstel frekans kayması, üstel sönüm (Web Audio exponentialRamp)
func _ton(a: PackedFloat32Array, bas: float, f0: float, f1: float, sure: float, tip: String, ses: float):
	var n := int(sure * HZ); var o := int(bas * HZ); var faz := 0.0
	for i in n:
		if o + i >= a.size(): break
		var u := float(i) / n
		var f := f0 * pow(f1 / f0, u) if f1 > 0.0 else f0
		faz += f / HZ
		var s := (1.0 if fmod(faz, 1.0) < 0.5 else -1.0) if tip == "square" else (sin(TAU * faz) if tip == "sine" else (fmod(faz, 1.0) * 2.0 - 1.0))
		a[o + i] += s * ses * pow(0.0001 / ses, u) if ses > 0.0001 else 0.0

const SENTEZ := ["duduk_k", "duduk_u", "duduk_s", "vurus_2", "vurus_5", "vurus_8", "ag", "ohh", "yuh", "alkis_15", "alkis_25", "alkis_40", "zil", "tez_0", "tez_1", "tribun"]
# Paketteki hazır tamponlar (araclar/ses_uret.gd ile üretilir); eksikse çalışırken üretilir
func _tamponlar():
	var eksik := false
	for k in SENTEZ:
		var y := "res://assets/ses/sentez/%s.wav" % k
		if ResourceLoader.exists(y): _b[k] = load(y)
		else: eksik = true
	if eksik: _uret_hepsi()
	var t: AudioStreamWAV = _b.tribun
	t.loop_mode = AudioStreamWAV.LOOP_FORWARD; t.loop_begin = 0; t.loop_end = int(t.get_length() * t.mix_rate)

func _uret_hepsi():
	# düdük: kısa 0,22 sn, uzun 0,6 sn, seri sonu 0,75 sn (1500→1350 Hz kare dalga, 0,12)
	for k in [["duduk_k", 0.22], ["duduk_u", 0.6], ["duduk_s", 0.75]]:
		var a := _bos(k[1] + 0.02); _ton(a, 0.0, 1500.0, 1350.0, k[1], "square", 0.12); _b[k[0]] = _wav(a)
	# vuruş: azalan gürültü, alçak geçiren 700+g·900 Hz, kazanç 0,16+g·0,2 (üç düzey)
	for g in [0.2, 0.5, 0.8]:
		var a := _bos(0.09); var s := Suzgec.new("lp"); s.ayarla(700.0 + g * 900.0, 0.707, HZ)
		for i in a.size(): a[i] = s.isle((_rng.randf() * 2.0 - 1.0) * (1.0 - float(i) / a.size())) * (0.16 + g * 0.2)
		_b["vurus_%d" % int(g * 10)] = _wav(a)
	# ağ: 2500 Hz üstü gürültü, 0,03 sn'de 0,09'a çıkıp 0,45 sn'de söner
	var ag := _bos(0.5); var hp := Suzgec.new("hp"); hp.ayarla(2500.0, 0.707, HZ)
	for i in ag.size():
		var t := float(i) / HZ
		var z := t / 0.03 * 0.09 if t < 0.03 else 0.09 * pow(0.0001 / 0.09, (t - 0.03) / 0.42)
		ag[i] = hp.isle(_rng.randf() * 2.0 - 1.0) * z
	_b.ag = _wav(ag)
	# "ooo": 420→300 (Q 2,2) ve 880→650 Hz (Q 3) kayan bant, 0,28 sn'de 0,16'ya çıkar, 0,6'dan sonra 1,9 sn'ye söner (g=1 için)
	var oh := _bos(1.95); var s1 := Suzgec.new("bp"); var s2 := Suzgec.new("bp")
	for i in oh.size():
		var t := float(i) / HZ
		if i % 32 == 0: s1.ayarla(420.0 * pow(300.0 / 420.0, t / 1.9), 2.2, HZ); s2.ayarla(880.0 * pow(650.0 / 880.0, t / 1.9), 3.0, HZ)
		var z := 0.16 * t / 0.28 if t < 0.28 else (0.16 if t < 0.6 else 0.16 * pow(0.0001 / 0.16, (t - 0.6) / 1.3))
		oh[i] = (s1.isle(_rng.randf() * 2.0 - 1.0) + s2.isle(_rng.randf() * 2.0 - 1.0)) * z
	_b.ohh = _wav(oh)
	# yuha: 240 Hz bant gürültü (Q 1,8) + dağınık parmak ıslıkları (g=1: 8 ıslık)
	var yu := _bos(2.45); var s3 := Suzgec.new("bp"); s3.ayarla(240.0, 1.8, HZ)
	for i in yu.size():
		var t := float(i) / HZ
		var z := 0.12 * t / 0.4 if t < 0.4 else (0.12 if t < 1.4 else 0.12 * pow(0.0001 / 0.12, (t - 1.4) / 1.0))
		yu[i] = s3.isle(_rng.randf() * 2.0 - 1.0) * z
	for k in 8:
		var t1 := 0.15 + _rng.randf() * 1.4; var f0 := 2300.0 + _rng.randf() * 900.0; var d := 0.35 + _rng.randf() * 0.5; var f1 := f0 * (1.15 if _rng.randf() < 0.5 else 0.85)
		var faz := 0.0
		for i in int(d * HZ):
			var j := int(t1 * HZ) + i
			if j >= yu.size(): break
			var u := float(i) / (d * HZ); faz += lerp(f0, f1, u) / HZ
			var z2 := 0.018 * (float(i) / (0.05 * HZ)) if i < int(0.05 * HZ) else 0.018 * pow(0.0001 / 0.018, (float(i) / HZ - 0.05) / (d - 0.05))
			yu[j] += sin(TAU * faz) * z2
	_b.yuh = _wav(yu)
	# alkış dalgası: 0,07 sn'lik el çırpmaları (1400 Hz bant, kübik sönüm), yoğunluk sin zarfıyla (sure·38·g adet); 3 uzunluk
	for sure in [1.5, 2.5, 4.0]:
		var a := _bos(sure + 0.1)
		var n := int(sure * 38.0)
		for k in n:
			var u := _rng.randf(); var zarf: float = sin(PI * min(1.0, u * 1.15))
			_alkis(a, u * sure, 0.05 * (0.4 + zarf * 0.6) * (0.6 + _rng.randf() * 0.6))
		_b["alkis_%d" % int(sure * 10)] = _wav(a)
	# zil: 784 Hz 0,55 sn + 0,42 sn sonra 622 Hz 0,8 sn (sinüs)
	var zl := _bos(1.25); _ton(zl, 0.0, 784.0, 0.0, 0.55, "sine", 0.09); _ton(zl, 0.42, 622.0, 0.0, 0.8, "sine", 0.08); _b.zil = _wav(zl)
	# tezahürat: "O-le, o-le o-le o-le" (5 akortsuz testere + 650 Hz "o" süzgeci) + alkış; normal 2 tur, coşkulu 3 tur
	for cos_ in [false, true]:
		var turlar := 3 if cos_ else 2; var ses := 0.07 if cos_ else 0.045
		var a := _bos(turlar * 3.2 + 0.5)
		var notalar := [[392.0, 0.45], [330.0, 0.45], [392.0, 0.3], [330.0, 0.3], [392.0, 0.3], [330.0, 0.6]]
		for tr in turlar:
			var t := tr * 3.2; var tt := t
			for nt in notalar:
				_nakarat(a, tt, nt[0] * (1.06 if cos_ else 1.0), nt[1], ses); tt += nt[1] + 0.05
			for k in 6: _alkis(a, t + k * 0.5 + (0.02 if k % 2 else 0.0), ses * 1.6)
		_b["tez_%d" % int(cos_)] = _wav(a)
	# tribün uğultusu: 420 Hz bant gürültü (Q 0,6), 2 sn döngü
	var tb := _bos(2.0); var s4 := Suzgec.new("bp"); s4.ayarla(420.0, 0.6, HZ)
	for i in tb.size(): tb[i] = s4.isle((_rng.randf() * 2.0 - 1.0) * 0.5)
	var kes := int(0.05 * HZ)   # döngü ekinde tık olmasın
	for i in kes: tb[i] = lerp(tb[tb.size() - kes + i], tb[i], float(i) / kes)
	_b.tribun = _wav(tb, true)

func _alkis(a: PackedFloat32Array, t: float, ses: float):
	var s := Suzgec.new("bp"); s.ayarla(1400.0, 0.8, HZ)
	var n := int(0.07 * HZ); var o := int(t * HZ)
	for i in n:
		if o + i >= a.size(): break
		a[o + i] += s.isle((_rng.randf() * 2.0 - 1.0) * pow(1.0 - float(i) / n, 3.0)) * ses

func _nakarat(a: PackedFloat32Array, t: float, frek: float, sure: float, ses: float):
	var s := Suzgec.new("bp"); s.ayarla(650.0, 1.4, HZ)
	var fr := []; var faz := []
	for k in 5: fr.append(frek * (1.0 + (_rng.randf() - 0.5) * 0.03)); faz.append(0.0)
	var o := int(t * HZ)
	for i in int(sure * HZ):
		if o + i >= a.size(): break
		var tt := float(i) / HZ
		var z := ses * tt / 0.06 if tt < 0.06 else (ses if tt < sure * 0.7 else ses * (1.0 - (tt - sure * 0.7) / (sure * 0.3)))
		var x := 0.0
		for k in 5: faz[k] = fmod(faz[k] + fr[k] / HZ, 1.0); x += faz[k] * 2.0 - 1.0
		a[o + i] += s.isle(x) * z

func _cal(akis: AudioStream, kazanc := 1.0, gecikme := 0.0, zorla := false):
	if akis == null or _ana <= 0.0: return
	if not zorla and not macta: return            # _olaySesHazir: menüdeyken maç sesleri çalmaz
	if gecikme > 0.0:
		_sonra(gecikme, func(): _cal(akis, kazanc, 0.0, zorla)); return
	var p: AudioStreamPlayer = null
	for q in _havuz:
		if not q.playing: p = q; break
	if p == null: p = _havuz[0]
	p.stream = akis; p.volume_db = linear_to_db(max(0.00001, kazanc * _ana * _efekt)); p.play()

# ── saha.html karşılıkları ──
func gecis():   # yayın geçişi: kısa hava sesi
	if not _b.has("gecis"):
		var a := _bos(0.8); var f := Suzgec.new("bp"); var n := a.size()
		for i in n:
			var u := float(i) / n
			if i % 32 == 0: f.ayarla(300.0 + 2600.0 * sin(PI * minf(u * 1.25, 1.0)), 0.9, HZ)
			a[i] = f.isle(randf() * 2.0 - 1.0) * pow(sin(PI * u), 2.0) * 0.5
		_ton(a, 0.3, 90.0, 45.0, 0.35, "sine", 0.45)
		_b["gecis"] = _wav(a)
	_cal(_b.gecis, 0.5)
var ses_gunluk := []   # özet için çalınan sesler (saha.html SES_LOG kodları)
var calinan := []      # gol klibi için: söylenen cümle, ad ve anons kayıtlarının kendisi
var gol_cagri := []    # gol anonsları: {ts, a1, soy, muzik} (saha.html _golCagriL)
var soz_gunluk := []   # özet için söylenen cümleler (SPK.log)
var yayin := Callable()    # çevrimiçi maçı yöneten: ses ve sözler konuğa da gider (ag_olay.gd)
var uzak := false          # konuk: kendi kendine tezahürat yapmaz, sesler yönetenden gelir
var _uzaktan := false
func uzak_ses(k: String, a: float, b: float):
	match k:
		"d": duduk(a > 0.0)
		"ds": duduk_seri(int(a))
		"v": vurus(a)
		"ag": ag()
		"o": ohh(a)
		"y": yuh(a)
		"al": alkis(b, a)
		"zil": zil()
		"t": tribun(a, b)
		"z": tezahurat(a > 0.0, true)
func uzak_soz(x: Dictionary):   # yönetenin okuduğu cümle / anons / ad kaydı
	var rol := String(x.get("r", "spiker")); var an: bool = x.get("an", false)
	if not macta or (not an and _soz_kapali(rol)): return
	var y := {"rol": rol, "onemli": true, "ts": Time.get_ticks_msec(), "oncelik": 3 if an else 1}
	if x.has("id"):
		for k in kayit_liste: if k is Dictionary and String(k.get("id", "")) == String(x.id): y["klip"] = k; break
		if not y.has("klip"): return
	else: y["parca"] = (x.get("u", []) as Array).map(func(u): return {"u": String(u)})
	if an: y["anons"] = true
	if _spk.sira.size() > 3 and not an: return
	_spk.sira.append(y)
func _soz_kapali(rol: String) -> bool: return ayarlar != null and (not ayarlar.al("spiker", true) or (rol == "yorumcu" and not ayarlar.al("yorumcu", true)))
func _gun(k: String, a = 0, b = 0):
	if not macta: return
	if yayin.is_valid(): yayin.call({"k": "s", "s": k, "a": snappedf(float(a), 0.01), "b": snappedf(float(b), 0.01)})
	ses_gunluk.append({"ts": Time.get_ticks_msec(), "k": k, "a": snappedf(float(a), 0.01), "b": snappedf(float(b), 0.01)}); if ses_gunluk.size() > 600: ses_gunluk = ses_gunluk.slice(-500)
func duduk(uzun := false): _gun("d", int(uzun)); _cal(_b.duduk_u if uzun else _b.duduk_k, 1.0, 0.0, true)
func duduk_seri(n: int):
	_gun("ds", n)
	for i in n: _cal(_b.duduk_s if i == n - 1 else _b.duduk_k, 1.0, i * 0.42, true)
func vurus(g: float):
	_gun("v", g)
	var k := 2 if g < 0.35 else (5 if g < 0.65 else 8)
	_cal(_b["vurus_%d" % k], (0.16 + g * 0.2) / (0.16 + k / 10.0 * 0.2))
func cak():   # oyuncu değişikliğinde çakılan eller
	if not _b.has("cak"): var a := _bos(0.09); _alkis(a, 0.0, 0.5); _b.cak = _wav(a)
	_cal(_b.cak)
func ag(): _gun("ag"); _cal(_b.ag)
func ohh(g := 0.7): _gun("o", g); _cal(_b.ohh, clamp(g, 0.2, 1.0))
func yuh(g := 0.6, zorla := false): _gun("y", g); _cal(_b.yuh, clamp(g, 0.2, 1.0), 0.0, zorla)
func alkis(sure := 2.5, g := 0.6, gecikme := 0.0, zorla := false):
	_gun("al", g, sure)
	var k := 15 if sure < 2.0 else (25 if sure < 3.2 else 40)
	_cal(_b["alkis_%d" % k], clamp(g, 0.2, 1.0), gecikme, zorla)
func zil(): _gun("zil"); _cal(_b.zil, 1.0, 0.0, true)
func tribun(seviye: float, sure: float):
	if _tribun_taban <= 0.0: return
	_gun("t", seviye, sure); _cosku = {"bas": Time.get_ticks_msec() / 1000.0, "sure": max(0.3, sure), "seviye": seviye, "once": _tribun_seviye}
func tezahurat(cosku := false, zorla := false):
	if not zorla and _tribun_taban <= 0.0: return
	_gun("z", int(cosku))
	if taraftar_cal("gol" if cosku else "tez", zorla): return
	_cal(_b["tez_%d" % int(cosku)], 1.0, 0.0, zorla)

# Maç ortamı: tribün tabanı 0,035 (sesMacOrtami); periyodik tezahürat 25-45 sn'de bir
var _ort := 0   # maç ortamı sayacı: çıkışta artar, önceki maçtan kalan gecikmeli sesler çalmaz
func _sonra(sn: float, f: Callable):
	var n := _ort; get_tree().create_timer(sn).timeout.connect(func(): if n == _ort: f.call())
func mac_ortami(ac: bool):
	macta = ac; _ort += 1; _gol_mz = ""
	if not ac:
		for p in _havuz: p.stop()
		if _gol_oy: _gol_oy.stop()
	_tribun_taban = 0.035 if ac else 0.0
	_cosku = {"bas": -100.0, "sure": 1.0, "seviye": 0.0, "once": 0.0}
	_tez_sonraki = Time.get_ticks_msec() / 1000.0 + 20.0 if ac else 0.0
	if ac: muzik_dur(); _spk = {"sira": [], "sonTur": {}, "klipT": {}, "olaySay": {}, "dlgBitis": 0.0}; stat_yukle()
	else: _konusan.stop(); _spk_sira_bosalt()

# Olay → tribün tepkisi (olaySesi). ev: olayın oyuncusu ev sahibi (kullanıcı) takımından mı
func olay(tur: String, ev: bool, v := {}):
	match tur:
		"kurtaris": ohh(0.8); alkis(1.8, 0.45, 0.9)
		"direk": ohh(1.0); tribun(0.16, 1.6)
		"kacti": ohh(0.95 if v.get("yakin", false) else 0.6)
		"sari": _ev_tepki(ev, 0.55, 1.4, 0.35)
		"kirmizi": _ev_tepki(ev, 1.0, 2.2, 0.6)
		"ofsayt": _ev_tepki(ev, 0.35, 0.0, 0.0)
		"faul": if v.get("ihlalci_dep", false) and _rng.randf() < 0.5: yuh(0.35)
		"penalti": if v.get("dep_lehine", false): yuh(0.9)
		"degisiklik": alkis(2.4, 0.5)
		"gol": ag()
		"devre": duduk_seri(2); alkis(3.0, 0.5, 0.9)

# ev sahibi oyuncusuna kart/ofsayt → yuha; rakibe → alkış
func _ev_tepki(ev: bool, yuh_g: float, alkis_s: float, alkis_g: float):
	if ev: yuh(yuh_g)
	elif alkis_s > 0.0: alkis(alkis_s, alkis_g)

func mac_onu():
	_spk.olaySay = {}
	_mac_onu_diyalog()
	zil()
	_sonra(1.8, func(): taraftar_cal("mars", true))
	alkis(4.0, 0.7, 1.2)
	_sonra(5.2, _mac_onu_ikinci)

func _mac_onu_ikinci():
	alkis(3.5, 0.8); tezahurat(true)

func mac_sonu(sonuc: int):   # +1 ev kazandı, 0 berabere, -1 kaybetti
	duduk_seri(3)
	_sonra(1.4, _mac_sonu_tepki.bind(sonuc))

func _mac_sonu_tepki(sonuc: int):
	if sonuc > 0: taraftar_cal("mars", true); alkis(4.0, 0.9, 0.0, true); tezahurat(true, true)
	elif sonuc < 0: yuh(0.9, true); alkis(2.5, 0.35, 2.0, true)
	else: alkis(3.0, 0.5, 0.0, true)

# ═════════════════════ KAYITLI SESLER ═════════════════════
var ogg := {}             # sesOgg eşlemesi: sha1(kaynak)[0..20] → {u}
var anons := {}           # sahaGorunum/anonsSes
var isim := {}            # sahaGorunum/isimSes {spiker:{o_x:{ton:{url}}}, yorumcu:{…}}
var kayit_liste := []     # ortak/ses/kayit/liste.json klipleri
var kayit_gizli := {}     # sahaGorunum/ses/kayitSilinen
var taraftar := {}        # tur → [{id,url}] (ev sahibi takımın)
var ses_ayar := {}        # sahaGorunum/ses (müzik, tuş sesi, seviyeler)
var _akis := {}           # adres → AudioStream | null (indiriliyor)
var _yuklendi := false
var ev_slug := ""

static func slug(ad: String) -> String:
	var k := String(ad).replace("İ", "i").replace("I", "ı").to_lower()
	for c in [["ç", "c"], ["ğ", "g"], ["ı", "i"], ["ö", "o"], ["ş", "s"], ["ü", "u"]]: k = k.replace(c[0], c[1])
	var o := ""
	for ch in k: o += ch if "abcdefghijklmnopqrstuvwxyz0123456789".contains(ch) else "_"
	while o.contains("__"): o = o.replace("__", "_")
	return o.trim_prefix("_").trim_suffix("_").substr(0, 40)

static func _temiz(u: String) -> String: return u.split("#")[0]

# Godot'un açabileceği adres: ogg/mp3/wav doğrudan; değilse dönüştürülmüş kopya (sesOgg); yoksa ""
func calinir(u: String, kaynak := "") -> String:
	var t := _temiz(u)
	if t == "" and kaynak == "": return ""
	var k := (kaynak if kaynak != "" else t).sha1_text().substr(0, 20)
	if ogg.has(k) and ogg[k] is Dictionary and String(ogg[k].get("u", "")) != "": return String(ogg[k].u)
	if t != "" and (t.get_extension().to_lower() in ["ogg", "mp3", "wav"]): return t
	return ""

func veri_yukle():
	if veri == null or veri.durum == "ornek": return
	if not await veri._oturum(): return
	var g = await veri._oku("sahaGorunum")
	if g is Dictionary:
		ogg = g.get("sesOgg", {}) if g.get("sesOgg") is Dictionary else {}
		anons = g.get("anonsSes", {}) if g.get("anonsSes") is Dictionary else {}
		isim = g.get("isimSes", {}) if g.get("isimSes") is Dictionary else {}
		ses_ayar = g.get("ses", {}) if g.get("ses") is Dictionary else {}
		kayit_gizli = ses_ayar.get("kayitSilinen", {}) if ses_ayar.get("kayitSilinen") is Dictionary else {}
	var h := HTTPRequest.new(); h.timeout = 12.0; add_child(h)
	if h.request(KAYIT_LISTE + "?t=%d" % int(Time.get_unix_time_from_system() / 600)) == OK:
		var r = await h.request_completed
		if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
			var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8())
			if j is Dictionary and j.get("klipler") is Array: kayit_liste = j.klipler
	h.queue_free()
	_yuklendi = true
	muzik_denetle()

# Ev sahibi takımın taraftar klipleri (stadSesYukle)
func stat_yukle():
	if veri == null or veri.durum == "ornek" or ev_slug == "": return
	var v = await veri._oku("sahaGorunum/taraftarSes/" + ev_slug)
	var K := {}
	if v is Dictionary:
		for id in v:
			var x = v[id]
			if x is Dictionary and String(x.get("url", "")) != "":
				var tr := String(x.get("tur", "tez"))
				if not K.has(tr): K[tr] = []
				K[tr].append({"id": id, "url": x.url})
	taraftar = K
	for tr in K:
		for x in K[tr].slice(0, 2): akis_al(x.url)

# Adresi indirip çalınır akışa çevirir (önbellek: user://ses/)
func akis_al(u: String, kaynak := "") -> AudioStream:
	var c := calinir(u, kaynak)
	if c == "": return null
	if _akis.has(c):
		while _akis[c] == null: await get_tree().process_frame
		return _akis[c] if _akis[c] is AudioStream else null
	_akis[c] = null
	var yol := "user://ses/" + c.sha1_text() + "." + _temiz(c).get_extension().to_lower()
	var bayt := PackedByteArray()
	if FileAccess.file_exists(yol): bayt = FileAccess.get_file_as_bytes(yol)
	else:
		var h := HTTPRequest.new(); h.timeout = 20.0; add_child(h)
		if h.request(_temiz(c)) == OK:
			var r = await h.request_completed
			if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200: bayt = r[3]
		h.queue_free()
		if bayt.size() > 0:
			DirAccess.make_dir_recursive_absolute("user://ses")
			var f := FileAccess.open(yol, FileAccess.WRITE)
			if f: f.store_buffer(bayt); f.close()
	var a: AudioStream = null
	if bayt.size() > 0:
		match _temiz(c).get_extension().to_lower():
			"ogg": a = AudioStreamOggVorbis.load_from_buffer(bayt)
			"mp3": a = AudioStreamMP3.load_from_buffer(bayt)
			"wav": a = AudioStreamWAV.load_from_buffer(bayt)
	_akis[c] = a if a != null else false
	return a

# Taraftar kaydı (taraftarCal): kayıt varsa çalar ve true döner; yoksa false (sentez tezahürat çalar)
var _taraftar_son := ""
var _taraftar_bitis := 0.0
func taraftar_cal(tur: String, zorla := false) -> bool:
	if tur == "mars" and macta and yayin.is_valid(): yayin.call({"k": "m"})
	var L = taraftar.get(tur, null) if tur == "mars" else taraftar.get(tur, taraftar.get("tez", taraftar.get("gol", null)))
	if not (L is Array) or L.is_empty(): return false
	var simdi := Time.get_ticks_msec() / 1000.0
	if simdi < _taraftar_bitis and not zorla: return true
	var ad: Array = L.filter(func(x): return x.id != _taraftar_son)
	var x: Dictionary = (ad if ad.size() > 0 else L)[_rng.randi() % (ad.size() if ad.size() > 0 else L.size())]
	_taraftar_son = x.id; _taraftar_bitis = simdi + 4.0
	_klip_cal(x.url, 0.62 if tur == "gol" else 0.5, zorla)
	return true

func _klip_cal(u: String, kazanc := 1.0, zorla := false):
	var a: AudioStream = await akis_al(u)
	if a != null: _cal(a, kazanc, 0.0, zorla or macta)

# ── Spiker / yorumcu (kayıtlı anlatım) ──
# spk() tablosu: olay → [rol, kayıt türü, önemli, tekrar aralığı ms, gecikme ms]
const SPK_TABLO := {
	"basla": [["spiker", "basla", true, 0, 0], ["yorumcu", "basla2", false, 0, 3500]],
	"sut": [["spiker", "sut", false, 2500, 0]],
	"kurtaris": [["spiker", "kurtaris", false, 2500, 0], ["yorumcu", "kurtarisY", false, 30000, 2200]],
	"direk": [["spiker", "direk", true, 0, 0], ["yorumcu", "direkY", false, 20000, 2400]],
	"ikinci": [["spiker", "ikinci", true, 0, 0], ["yorumcu", "ikinciY", true, 0, 3500]],
	"kacti": [["spiker", "kacti", false, 4000, 0]],
	"serbest": [["spiker", "serbest", false, 3000, 0]],
	"korner": [["spiker", "korner", false, 8000, 0]],
	"faul": [["spiker", "faul", false, 7000, 0], ["yorumcu", "faulY", false, 30000, 2000]],
	"penalti": [["spiker", "penalti", true, 0, 0], ["yorumcu", "penaltiY", true, 0, 2500]],
	"ofsayt": [["spiker", "ofsayt", false, 8000, 0], ["yorumcu", "ofsaytY", false, 30000, 2000]],
	"sari": [["spiker", "sari", false, 3000, 0], ["yorumcu", "sariY", false, 25000, 2000]],
	"kirmizi": [["spiker", "kirmizi", true, 0, 0], ["yorumcu", "kirmiziY", true, 0, 2500]],
	"pas": [["spiker", "pas", false, 7000, 0]],
	"uzunPas": [["spiker", "uzunPas", false, 9000, 0]],
	"kaleciPas": [["spiker", "kaleciPas", false, 15000, 0]],
	"kapma": [["spiker", "kapma", false, 7000, 0], ["yorumcu", "kapmaY", false, 30000, 2000]],
	"kayma": [["spiker", "kayma", false, 5000, 0]],
	"kafa": [["spiker", "kafa", false, 4000, 0], ["yorumcu", "kafaY", false, 30000, 2000]],
	"kaleciAldi": [["spiker", "kaleciAldi", false, 6000, 0]],
	"tac": [["spiker", "tac", false, 14000, 0]],
	"kale": [["spiker", "kaleV", false, 12000, 0]],
	"uzatma": [["spiker", "uzatma", true, 0, 0], ["yorumcu", "uzatmaY", false, 0, 3000]],
	"degisiklik": [["spiker", "degisiklik", false, 2000, 0]],
	"gol": [["spiker", "gol", true, 0, 0], ["yorumcu", "golY", true, 0, 3000]],
	"devre": [["spiker", "devre", true, 0, 0], ["yorumcu", "devreY", true, 0, 3000]],
	"son": [["spiker", "son", true, 0, 0], ["yorumcu", "durumY", false, 22000, 3500]],
}
var _spk := {"sira": [], "sonTur": {}, "klipT": {}, "olaySay": {}, "dlgBitis": 0.0}
var _kson := {}           # kayıt → son çalınma (cihazda kalıcı; SIRAYLA KULLANIM)
var _kson_yuklu := false

func _kson_yukle():
	if _kson_yuklu: return
	_kson_yuklu = true
	if FileAccess.file_exists("user://kayit_son.json"):
		var j = JSON.parse_string(FileAccess.get_file_as_string("user://kayit_son.json"))
		if j is Dictionary: _kson = j

func _kson_yaz(id: String):
	_kson[id] = Time.get_unix_time_from_system()
	var f := FileAccess.open("user://kayit_son.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(_kson)); f.close()

func _gizli(k: Dictionary) -> bool:
	var g = kayit_gizli.get(String(k.get("id", "")))
	return g != null and not (k.has("t") and float(k.t) > float(g))

# kayitSec(rol, tur, {dk, haric, say}): uygun kayıtlar içinde en uzun süredir çalınmamış olan
func kayit_sec(rol: String, tur: String, dk: int, haric: Array, say: int) -> Dictionary:
	_kson_yukle()
	var L := kayit_liste.filter(_uygun.bind(rol, tur, dk, say))
	if L.is_empty(): return {}
	var yeni := L.filter(func(k): return not haric.has(k.id))
	if yeni.is_empty(): return {}
	var en := INF
	for k in yeni: en = min(en, float(_kson.get(k.id, 0)))
	var A := yeni.filter(func(k): return float(_kson.get(k.id, 0)) == en)
	return A[_rng.randi() % A.size()]

func _uygun(k, rol: String, tur: String, dk: int, say: int) -> bool:
	if not (k is Dictionary) or _gizli(k) or k.get("rol") != rol or not (k.get("tur", []) as Array).has(tur): return false
	if k.has("dkMax") and dk > int(k.dkMax): return false
	if k.has("sira"): return false
	if k.has("enAz") and say < int(k.enAz): return false
	return true

# DİYALOG (kayDizi): aynı türdeki diyaloglardan en uzun süredir çalınmayanı, satırları sırasıyla
func kayit_dizi(tur: String, haric := []) -> Array:
	_kson_yukle(); var G := {}
	for k in kayit_liste:
		if not (k is Dictionary) or _gizli(k) or not (k.get("tur", []) as Array).has(tur) or not k.has("sira"): continue
		var g := _dlg(k); if not G.has(g): G[g] = []
		G[g].append(k)
	var A := G.keys().filter(func(g): return not haric.has(g)); if A.is_empty(): return []
	A.shuffle(); A.sort_custom(func(a, b): return float(_kson.get("dlg:" + a, 0)) < float(_kson.get("dlg:" + b, 0))); _kson_yaz("dlg:" + A[0])
	var L: Array = G[A[0]]; L.sort_custom(func(a, b): return int(a.sira) < int(b.sira)); return L
func _dlg(k: Dictionary) -> String:
	if k.get("dlg"): return String(k.dlg)
	var m := RegEx.create_from_string("^dlg_\\d+").search(String(k.get("id", ""))); return m.get_string() if m else String(k.get("id", ""))
# maç önü / sonu bağlam kayıtları: ilk bulunan bağlamın diyaloğu, yoksa spiker + yorumcu cümlesi (yoksa maç önünde genel diyalog)
func baglam_soyle(B: Array, on: bool, stad := ""):
	if not _spk_acik(): return
	var s := Time.get_ticks_msec(); var har: Array = _spk.klipT.keys().filter(func(id): return s - int(_spk.klipT[id]) < 600000); var hd: Array = har.map(func(id): return _dlg({"id": id})); var L := []
	for b in B: L = kayit_dizi(b, hd); if not L.is_empty(): break
	if L.is_empty():
		for x in [["spiker", ""], ["yorumcu", "Y"]]:
			for b in B:
				var k := kayit_sec(x[0], b + x[1], 0, har, 1); if not k.is_empty(): L.append(k); break
		if on: L += kayit_dizi("macOnu")
	if on and stad != "": var S := kayit_liste.filter(func(k): return k is Dictionary and k.get("stad") and not _gizli(k) and slug(String(k.stad)) == slug(stad)); if S.size() > 0: L.push_front(S[_rng.randi() % S.size()])
	for k in L:
		if k.get("rol") == "yorumcu" and ayarlar and not ayarlar.al("yorumcu", true): continue
		_spk.sira.append({"rol": k.rol, "klip": k, "onemli": true, "ts": s + (20000 if on else 30000), "oncelik": 2}); _spk.klipT[k.id] = s
		if not k.has("sira"): _kson_yaz(k.id)
	if L.size() > 0: _spk.dlgBitis = s + minf(30000.0, L.reduce(func(t, k): return t + float(k.get("sn", 4)) + 0.4, 0.0) * 1000.0)

# Spiker kayıtlarının cihazdaki durumu ve önceden indirilmesi (Ayarlar > Spiker sesi)
var indirme_hata := false
var indirme := -1.0
func kayit_durum() -> Array:   # [cihazda, toplam]
	var n := 0; var t := 0
	for k in kayit_liste:
		if not (k is Dictionary) or _gizli(k): continue
		var c := calinir("", "kayit/" + String(k.get("d", ""))); if c == "": continue
		t += 1; if FileAccess.file_exists("user://ses/" + c.sha1_text() + "." + _temiz(c).get_extension().to_lower()): n += 1
	return [n, t]
func kayit_indir():
	if indirme >= 0.0: return
	indirme = 0.0; indirme_hata = false; var i := 0
	for k in kayit_liste:
		i += 1; if k is Dictionary and not _gizli(k): await akis_al("", "kayit/" + String(k.get("d", "")))
		indirme = float(i) / kayit_liste.size()
	indirme = -1.0; var kd := kayit_durum(); indirme_hata = kd[0] < kd[1]

func _spk_acik() -> bool: return macta and anlatim and not uzak and (yayin.is_valid() or ayarlar == null or ayarlar.al("spiker", true))

# Kayıt modunda yorumcunun "…Y" tepkisi bu olaylarda HER seferinde denenir (tür başına 20 sn ara; taçta 1,5 sn, "…Once"da 3,2 sn, diğerlerinde 2 sn sonra)
const Y_TEPKI := ["kurtaris", "faul", "kapma", "calim", "kafa", "direk", "kacti", "sari", "ofsayt", "tac", "kayma", "degisiklik", "avantaj", "serbestOnce", "penaltiOnce", "kornerOnce"]

# _spkVaryant: olayın koşuluna göre önce denenecek özel türler; kaydı yoksa genel tür
func varyant(tur: String, v: Dictionary) -> Array:
	var L := []
	var dk: int = v.get("dk", 0)
	match tur:
		"gol":
			var fark: int = v.get("fark", 0)
			if v.get("kk", false): L.append("golKendi")
			if dk >= 85: L.append("golSonDakika")
			if fark == 0: L.append("golEsitlik")
			elif fark == 1: L.append("golOne")
			elif fark >= 2: L.append("golFark")
		"kacti": if v.get("yakin", false): L.append("kactiYakin")
		"kirmizi": if v.get("ilk", false): L.append("kirmiziIlk")
		"sari": if dk < 45: L.append("sariIlkYari")
		"devre": if v.get("evUstun", false): L.append("devreEvUstun")
		"uzatma": if int(v.get("ek", 0)) == 4: L.append("uzatma4")
	return L

var _vry := {}

# spk(tur, v): kayıtlı anlatım + ad kaydı. v.ad: olayın oyuncusu, v.dk: maç dakikası
func spk(tur: String, v := {}):
	_spk.olaySay[tur] = int(_spk.olaySay.get(tur, 0)) + 1
	if not _spk_acik(): return
	var vl := varyant(tur, v)
	if vl.size() > 0: _vry = {"taban": tur, "L": vl, "t": Time.get_ticks_msec()}
	elif _vry.get("taban", "") == tur: _vry = {}
	if tur in Y_TEPKI and (yayin.is_valid() or ayarlar == null or ayarlar.al("yorumcu", true)):
		var gec := 1.5 if tur == "tac" else (3.2 if tur.ends_with("Once") else 2.0)
		_sonra(gec, _spk_soyle.bind("yorumcu", tur + "Y", false, 20000, int(v.get("dk", 0)), tur))
	_isim_olay(tur, v)
	for s in SPK_TABLO.get(tur, []):
		if s[0] == "yorumcu" and not yayin.is_valid() and ayarlar != null and not ayarlar.al("yorumcu", true): continue
		var dk: int = v.get("dk", 0)
		if s[4] > 0: _sonra(s[4] / 1000.0, _spk_soyle.bind(s[0], s[1], s[2], s[3], dk, tur))
		else: _spk_soyle(s[0], s[1], s[2], s[3], dk, tur)

func _spk_soyle(rol: String, tur: String, onemli: bool, aralik: int, dk: int, taban: String):
	var simdi := Time.get_ticks_msec()
	var sk: String = ayarlar.al("spkSiklik", "normal") if ayarlar else "normal"
	if not onemli and sk == "az" and randf() < 0.5: return
	var ar: float = (aralik if aralik > 0 else 6000) * (2.0 if sk == "az" else (0.6 if sk == "cok" else 1.0))
	if _spk.sonTur.has(tur) and simdi - int(_spk.sonTur[tur]) < ar: return
	if rol == "yorumcu" and simdi < float(_spk.dlgBitis): return
	var haric := []
	for id in _spk.klipT: if simdi - int(_spk.klipT[id]) < (600000 if String(id).begins_with("dlg_") else 45000): haric.append(id)
	var tb := tur.trim_suffix("Y"); var ty := "Y" if tb != tur else ""
	var tl := [tur]
	if not _vry.is_empty() and _vry.taban == tb and simdi - int(_vry.t) < 6000: tl = _vry.L.map(func(x): return x + ty) + [tur]
	var k := {}
	for t in tl:
		k = kayit_sec(rol, t, dk, haric, int(_spk.olaySay.get(t, _spk.olaySay.get(tb, 0))))
		if not k.is_empty(): break
	if k.is_empty(): return
	_spk.sonTur[tur] = simdi; _spk.klipT[k.id] = simdi; _kson_yaz(k.id)
	_sira_ekle({"rol": rol, "klip": k, "onemli": onemli, "ts": simdi, "oncelik": 2 if onemli else 1})
	if k.has("dlg"):   # diyaloğun kalan satırları ardından (spiker-yorumcu sırasıyla)
		var dp := kayit_liste.filter(func(x): return x is Dictionary and x.get("dlg") == k.dlg and not _gizli(x) and int(x.get("sira", 1)) > int(k.get("sira", 1)))
		dp.sort_custom(func(a, b): return int(a.get("sira", 1)) < int(b.get("sira", 1)))
		var sn := float(k.get("sn", 3))
		for x in dp:
			sn += float(x.get("sn", 4)) + 0.4
			_spk.sira.append({"rol": x.rol, "klip": x, "onemli": true, "ts": simdi + 20000, "oncelik": 2}); _spk.klipT[x.id] = simdi
		if dp.size() > 0: _spk.dlgBitis = simdi + min(30000.0, sn * 1000.0 + 2500.0)

# Söz sırası: önemli olay sıradaki sıradan anlatımı siler ve öne geçer; 4 sn'den eski sıradan anlatım okunmaz
func _sira_ekle(x: Dictionary):
	if x.oncelik >= 2: _spk.sira = _spk.sira.filter(func(y): return y.oncelik >= 2)
	var i := 0
	while i < _spk.sira.size() and _spk.sira[i].oncelik >= x.oncelik: i += 1
	_spk.sira.insert(i, x)

func _spk_sira_bosalt(): _spk.sira = []

# KADRO TANITIMI ANONSU (saha.html anonsIlk11): "İlk on birler" + takım + oyuncular; kaydı olmayan atlanır. true: anons var
var _ka := {}
func kadro_anonsu(takim: String, adlar: Array, id: int) -> bool:
	_ka = {"id": id, "son": -1}
	if not macta or _anons_url("_ilk11") == "" or calinir(_anons_url("_ilk11")) == "": return false
	stat_anons(["_ilk11", "t_" + slug(takim)], true)
	var say := 0
	for i in adlar.size():
		var u := _anons_url("o_" + slug(adlar[i]))
		if u == "" or calinir(u) == "": continue
		say += 1
		_spk.sira.append({"rol": "anons", "anons": true, "kadro": i + 1, "parca": [{"u": u}], "onemli": true, "ts": Time.get_ticks_msec(), "oncelik": 3})
	return say > 0

# okunan oyuncunun sırası (0: henüz takım adı, 1..11), anons bittiyse -1
func anons_sirasi(id: int) -> int:
	if _ka.get("id", 0) != id: return -1
	if _konusuyor and _ka.get("suan", 0) > 0: return _ka.suan
	return maxi(0, int(_ka.get("suan", 0))) if _spk.sira.any(func(x): return x.has("kadro")) else -1

func anons_sustur():
	_spk.sira = _spk.sira.filter(func(x): return not x.get("anons", false))
	if _konusuyor and int(_ka.get("suan", 0)) > 0: set_meta("parcalar", []); _konusan.stop(); _konusuyor = false
	_ka = {}

var _konusuyor := false
func _spk_adim(_t: float):
	if _konusuyor or _spk.sira.is_empty(): return
	var simdi := Time.get_ticks_msec()
	while not _spk.sira.is_empty():
		var x: Dictionary = _spk.sira.pop_front()
		if x.get("anons", false) or x.onemli or simdi - int(x.ts) < 4000:
			_soyle(x); return

func _soyle(x: Dictionary):
	_konusuyor = true
	var mt := String(x.klip.get("metin", x.klip.get("m", ""))) if x.has("klip") else ""
	if macta: calinan.append({"ts": Time.get_ticks_msec(), "r": x.rol, "klip": x.get("klip"), "u": (x.get("parca", []) as Array).map(func(p): return String(p.get("u", ""))), "an": bool(x.get("anons", false)), "kd": x.has("kadro")}); if calinan.size() > 200: calinan = calinan.slice(-160)
	if mt != "" and macta: soz_gunluk.append({"ts": Time.get_ticks_msec(), "r": x.rol, "m": mt}); if soz_gunluk.size() > 60: soz_gunluk.pop_front()
	if x.has("kadro"): _ka["suan"] = x.kadro
	elif not _ka.is_empty() and not _spk.sira.any(func(y): return y.has("kadro")): _ka["suan"] = 0
	var parca: Array = x.get("parca", [])
	if parca.is_empty():
		var k: Dictionary = x.get("klip", {})
		parca = [{"u": "", "kaynak": "kayit/" + String(k.get("d", ""))}] if x.has("klip") else []
	if yayin.is_valid():
		if x.has("klip"): yayin.call({"k": "sp", "r": x.rol, "id": String(x.klip.get("id", ""))})
		elif not parca.is_empty(): yayin.call({"k": "sp", "r": x.rol, "u": parca.map(func(p): return String(p.get("u", ""))), "an": bool(x.get("anons", false))})
	var kis: bool = yayin.is_valid() and not x.get("anons", false) and _soz_kapali(String(x.rol))   # kendi cihazında kapalı: rakibe gider, burada duyulmaz
	var akislar := []
	for p in parca:
		var a: AudioStream = await akis_al(String(p.get("u", "")), String(p.get("kaynak", "")))
		if a != null: akislar.append(a)
	if akislar.is_empty() or not macta and not x.get("anons", false): _konusuyor = false; return
	set_meta("parcalar", akislar)
	var kh: float = {"yavas": 0.85, "hizli": 1.2}.get(ayarlar.al("spkHiz", "normal") if ayarlar else "normal", 1.0); _spk_hiz(kh)
	_konusan.stream = akislar.pop_front(); _konusan.volume_db = linear_to_db(max(0.00001, _ana * _spiker_d * float(x.get("kazanc", 1.0)) * (0.0 if kis else 1.0))); _konusan.play()

# Konuşma hızı: kayıt hızlanır/yavaşlar, ses perdesi düzeltilir (ses incelip kalınlaşmaz)
func _spk_hiz(h: float):
	var b := AudioServer.get_bus_index("Spiker")
	if b < 0:
		if h == 1.0: _konusan.pitch_scale = 1.0; return
		AudioServer.add_bus(); b = AudioServer.bus_count - 1; AudioServer.set_bus_name(b, "Spiker"); AudioServer.add_bus_effect(b, AudioEffectPitchShift.new()); _konusan.bus = "Spiker"
	_konusan.pitch_scale = h; (AudioServer.get_bus_effect(b, 0) as AudioEffectPitchShift).pitch_scale = 1.0 / h; AudioServer.set_bus_effect_enabled(b, 0, h != 1.0)

func _konusma_bitti():
	var kalan: Array = get_meta("parcalar", [])
	if kalan.size() > 0:
		_konusan.stream = kalan.pop_front(); _konusan.play(); return
	_sonra(0.35, func(): _konusuyor = false)

# Oyuncu adı kaydı (_isimOlay → isimSoyle): pas alıcısının adı topa dokununca; kapma normal; şut/kafa/çalım/kurtarış heyecan;
# faul/kart normal; gol bağır (k.k. normal); değişiklikte giren oyuncu
const ISIM_TON := {"normal": ["normal", "heyecan", "bagir"], "heyecan": ["heyecan", "bagir", "normal"], "bagir": ["bagir", "heyecan", "normal"]}
func _isim_olay(tur: String, v: Dictionary):
	var ad: String = v.get("ad", "")
	if ad == "": return
	match tur:
		"pasAlindi", "kapma": isim_soyle(ad, "normal", 0)
		"sut", "kafa", "calim", "kurtaris": isim_soyle(ad, "heyecan", 1)
		"faul", "sari", "kirmizi": isim_soyle(ad, "normal", 1)
		"gol": isim_soyle(ad, "normal" if v.get("kk", false) else "bagir", 2)
		"degisiklik": isim_soyle(ad, "normal", 1)

func isim_soyle(ad: String, ton: String, oncelik: int):
	if not _spk_acik(): return
	var k := "o_" + slug(ad)
	for rol in ["spiker", "yorumcu"]:
		var T = isim.get(rol, {}).get(k) if isim.get(rol) is Dictionary else null
		if not (T is Dictionary): continue
		for t in ISIM_TON.get(ton, ISIM_TON.normal):
			var x = T.get(t)
			if x is Dictionary and calinir(String(x.get("url", ""))) != "":
				_sira_ekle({"rol": rol, "parca": [{"u": String(x.url)}], "onemli": oncelik >= 2, "ts": Time.get_ticks_msec(), "oncelik": oncelik})
				return

# Stat anonsu (_anonsOlay / stadAnons): zorunlu sabit cümle kaydı + sırayla adlar; kayıtsız ad atlanır, sabit cümle yoksa anons yapılmaz
func _anons_url(k: String) -> String:
	var x = anons.get(k)
	return String(x.get("url", "")) if x is Dictionary else ""

func stat_anons(parcalar: Array, zil_cal := true, gecikme := 0.0):
	if not macta: return
	var P := parcalar.filter(func(k): return _anons_url(k) != "" and calinir(_anons_url(k)) != "")
	if not P.any(func(k): return String(k).begins_with("_")): return
	if gecikme > 0.0: _sonra(gecikme, _anons_basla.bind(P, zil_cal))
	else: _anons_basla(P, zil_cal)

func _anons_basla(P: Array, zil_cal: bool):
	if zil_cal: zil()
	if zil_cal: _sonra(1.1, _anons_sirala.bind(P))
	else: _anons_sirala(P)

# Stat anonsu söz sırasının önüne girer; konuşan cümle kesilmez (bkz. _anonsKonus)
func _anons_sirala(P: Array):
	var i := 0
	while i < _spk.sira.size() and _spk.sira[i].get("anons", false): i += 1
	_spk.sira.insert(i, {"rol": "anons", "anons": true, "parca": P.map(func(k): return {"u": _anons_url(k)}), "onemli": true, "ts": Time.get_ticks_msec(), "oncelik": 3})

func anons_olay(tur: String, ad: String, ek := {}):
	var k := "o_" + slug(ad)
	match tur:
		"goal", "pen_goal": _gol_anonsu(ad, ek)
		"og": stat_anons(["_kk", k], true, 5.0)
		"yellow": stat_anons(["_sari", k], false)
		"red": stat_anons(["_kirmizi", k], true)
		"yellow2red": stat_anons(["_ikisari", k], true)
		"sub": stat_anons(["_degisiklik", "_cikan", "o_" + slug(String(ek.get("cikan", ""))), "_giren", k], true)

# GOL MÜZİĞİ (golMuzikCal): oyun yeniden başlayınca (en az 8 sn sonra) ya da en çok 30 sn sonra kısılarak biter
var _gol_mz := ""
var _gol_oy: AudioStreamPlayer
func gol_muzik(u: String):
	if yayin.is_valid(): yayin.call({"k": "gm", "u": u})
	var a: AudioStream = await akis_al(u); if a == null or not macta or _ana <= 0.0: return
	if _gol_oy == null: _gol_oy = AudioStreamPlayer.new(); add_child(_gol_oy)
	var o := _gol_oy; o.stream = a; o.volume_db = linear_to_db(maxf(0.00001, 0.75 * _ana)); o.play(); var t0 := Time.get_ticks_msec(); var p := get_parent()
	while o.playing and o.stream == a:
		await get_tree().create_timer(0.5).timeout; var sn := (Time.get_ticks_msec() - t0) / 1000.0
		if sn > 30.0 or not macta or (sn > 8.0 and p.get("durum") == "oyun") or p.get("durum") == "bitti":
			var t := create_tween(); t.tween_property(o, "volume_db", -60.0, 2.5); t.tween_callback(func(): if o.stream == a: o.stop()); return

# GOL ANONSU: ev sahibi golünde "Gooooool!" + numara + ad (oi_), tribün soyadı (os_); konuk golünde "Golü atan oyuncu …"
func _gol_anonsu(ad: String, ek: Dictionary):
	var s := slug(ad); var mz: Array = taraftar.get("golMuzik", []) if ek.get("ev", true) else []; _gol_mz = String(mz[_rng.randi() % mz.size()].url) if mz.size() > 0 else ""
	if _gol_mz != "":   # ev sahibi golünde anonsun ardından stadın gol müziği (anons kaydı yoksa kendi başına)
		var u := _gol_mz; _sonra(4.6, func():
			while _konusuyor or _spk.sira.any(func(y): return y.get("anons", false)): await get_tree().create_timer(0.25).timeout
			if _gol_mz == u and macta: gol_muzik(u))
	var gno := int(ek.get("no", 0)); var bg: bool = ek.get("ev", true) and _anons_url("_golBagir") != ""
	gol_cagri.append({"ts": Time.get_ticks_msec(), "a1": (["_golBagir"] + (["n_%d" % gno] if gno > 0 else []) + ["oi_" + s] if bg else ["_gol", "o_" + s]).map(_anons_url).filter(func(u): return u != ""), "a2": [_anons_url("oi_" + s)].filter(func(u): return u != "") if bg else [], "soy": _anons_url("os_" + s) if bg else "", "muzik": _gol_mz}); if gol_cagri.size() > 20: gol_cagri.pop_front()
	if not ek.get("ev", true) or _anons_url("_golBagir") == "":
		stat_anons(["_gol", "o_" + s], true, 3.8); return
	var no := int(ek.get("no", 0))
	stat_anons(["_golBagir"] + (["n_%d" % no] if no > 0 else []) + ["oi_" + s] + (["os_" + s] if _anons_url("os_" + s) != "" else []), false, 3.8)

# ── Menü müziği (sahaGorunum/ses/muzikler: sıra ya da karışık; maçta susar) ──
var _muzik_liste := []
var _muzik_i := 0
var bakimda := false
func muzik_denetle():
	if bakimda or _kapali or macta or (ayarlar != null and not ayarlar.al("muzik", true)) or _ana <= 0.0: muzik_dur(); return
	if _muzik.playing: return
	var m = ses_ayar.get("muzikler", {})
	if not (m is Dictionary) or m.is_empty(): return
	if _muzik_liste.is_empty():
		_muzik_liste = m.values().filter(func(x): return x is Dictionary and calinir(String(x.get("url", ""))) != "")
		_muzik_liste.sort_custom(func(a, b): return float(a.get("sira", 0)) < float(b.get("sira", 0)))
		if ses_ayar.get("karisik", false): _muzik_liste.shuffle()
	if _muzik_liste.is_empty(): return
	var x: Dictionary = _muzik_liste[_muzik_i % _muzik_liste.size()]
	var a: AudioStream = await akis_al(String(x.url))
	if a == null or macta or _kapali or bakimda or _muzik.playing: return
	_muzik.stream = a; _muzik.volume_db = linear_to_db(max(0.00001, _ana * _muzik_d * float(ses_ayar.get("muzikSeviye", 45)) / 100.0)); _muzik.play()

func _muzik_sonraki():
	_muzik_i += 1
	muzik_denetle()

var _kapali := false   # çıkış yapıldı: indirilmekte olan müzik de başlamaz
func kapan(): _kapali = true; mac_ortami(false); yagmur(false); _tribun_seviye = 0.0; muzik_dur()
func muzik_dur():
	if _muzik.playing: _muzik.stop()

# Maç önü diyaloğu (_spkKayitMacOnu): 'macOnu' türündeki kayıtlar 'sira' ile spiker-yorumcu sırasıyla; 10 dakikada bir
var _mac_onu_t := -1e9
func _mac_onu_diyalog():
	if not _spk_acik() or Time.get_ticks_msec() - _mac_onu_t < 600000: return
	_mac_onu_t = Time.get_ticks_msec()
	get_parent()._baglam_on()   # maçın bağlamına özel kayıtlar, yoksa genel maç önü diyaloğu

# Menü tuş sesi (sahaGorunum/ses/tusSesi, tusSeviye; AYAR.sesTus)
var _tus_akis: AudioStream = null
func tus():
	if _ana <= 0.0 or _tus_d <= 0.0: return
	if _tus_akis == null:
		var u := String(ses_ayar.get("tusSesi", ""))
		if u == "": return
		_tus_akis = await akis_al(u)
		if _tus_akis == null: return
	var p: AudioStreamPlayer = _havuz[_havuz.size() - 1]   # efekt düzeyinden bağımsız kanal
	p.stream = _tus_akis; p.volume_db = linear_to_db(max(0.00001, _ana * _tus_d * float(ses_ayar.get("tusSeviye", 60)) / 100.0)); p.play()


# ── YAĞMUR SESİ (adım 11b): 2 sn'lik yüksek geçirgen beyaz gürültü döngüsü; efekt sesine bağlı ──
var _yagmur: AudioStreamPlayer
var yagmur_izin := false; var yagmur_istek := false
func yagmur(ac: bool):
	yagmur_istek = ac
	if not ac or not yagmur_izin:
		if _yagmur: _yagmur.stop()
		return
	if _yagmur == null:
		var hz := 22050
		var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_16_BITS; w.mix_rate = hz; w.stereo = false
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD; w.loop_end = hz * 2
		var d := PackedByteArray(); d.resize(hz * 2 * 2)
		var a: float = exp(-TAU * 2200.0 / hz)   # tek kutuplu yüksek geçirgen
		var onceki := 0.0; var cik := 0.0
		for i in hz * 2:
			var x := randf() * 2.0 - 1.0
			cik = a * (cik + x - onceki); onceki = x
			d.encode_s16(i * 2, int(clamp(cik * 0.6, -1.0, 1.0) * 32767.0))
		w.data = d
		_yagmur = AudioStreamPlayer.new(); _yagmur.stream = w; add_child(_yagmur)
	_yagmur.volume_db = linear_to_db(max(0.0001, 0.35 * _efekt))
	if not _yagmur.playing: _yagmur.play()
