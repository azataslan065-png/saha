# GOL KLİBİ (saha.html golKlibiKaydet): maç sonu ekranındaki gol düğmesi golü mp4 olarak kaydeder. Akış: pozisyonun canlısı → altıgen geçiş →
# üç açıdan yavaş tekrar. Görüntü ayrı bir pencerede kare kare çizilir (telefon yavaş olsa da video akıcıdır). Yalnız cihazda üretilir.
extends Node
const Medya := preload("res://scripts/medya.gd")
const T := preload("res://scripts/tema.gd")
const FPS := 30
var ana
var suruyor := false
var _v1: SubViewport   # sahne + yazılar
var _v2: SubViewport   # NV12
var _kam: Camera3D
var _ust: Control
var _gec: ColorRect
var _nv: ShaderMaterial

func kur(a): ana = a; process_mode = Node.PROCESS_MODE_ALWAYS

func _kur_vp():
	var W: int = Medya.Kayit.W; var H: int = Medya.Kayit.H
	_v2 = SubViewport.new(); _v2.size = Vector2i(W / 4, H * 3 / 2); _v2.disable_3d = true; _v2.transparent_bg = true; _v2.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(_v2)
	_v1 = SubViewport.new(); _v1.size = Vector2i(W, H); _v1.world_3d = ana.get_viewport().world_3d; _v1.msaa_3d = Viewport.MSAA_2X; _v1.render_target_update_mode = SubViewport.UPDATE_DISABLED; _v2.add_child(_v1)
	_kam = Camera3D.new(); _kam.far = 600.0; _v1.add_child(_kam); _kam.current = true
	_ust = Control.new(); _ust.size = Vector2(W, H); _ust.draw.connect(_ust_ciz); _v1.add_child(_ust)
	_gec = ColorRect.new(); _gec.size = Vector2(W, H); var gm := ShaderMaterial.new(); gm.shader = load("res://scripts/gecis.gdshader"); gm.set_shader_parameter("tip", 5); gm.set_shader_parameter("en", float(W) / H); _gec.material = gm; _gec.visible = false; _v1.add_child(_gec)
	var r := ColorRect.new(); r.size = Vector2(_v2.size); _nv = ShaderMaterial.new(); _nv.shader = load("res://scripts/nv12.gdshader"); _nv.set_shader_parameter("kaynak", _v1.get_texture()); _nv.set_shader_parameter("boy", Vector2(W, H)); r.material = _nv; _v2.add_child(r)

var _an := {}
var _golde := false
var _etiket := ""
func _ust_ciz():
	var fw: float = Medya.Kayit.W; _ust.draw_string(T.Y9, Vector2(fw - 170, 68), "S A H A", HORIZONTAL_ALIGNMENT_RIGHT, 134, 24, Color(1, 1, 1, 0.55))
	if _etiket != "":
		var eg := T.Y9.get_string_size(_etiket, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 36; _ust.draw_rect(Rect2(36, 96, eg, 40), Color("#ffd84a")); _ust.draw_string(T.Y9, Vector2(54, 125), _etiket, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("#16181b"))
	var u := 1.0; var x := 36.0; var y := 32.0
	for i in 2:
		var g := T.Y9.get_string_size(_an.kod[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x + 34; if i == 1: x += 0
		_ust.draw_rect(Rect2(x, y, g, 52), _an.renk[i]); _ust.draw_string(T.Y9, Vector2(x + 17, y + 37), _an.kod[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, _an.yazi[i]); x += g
		if i == 0:
			var sk: Array = _an.skor.duplicate(); if not _golde: sk[_an.gi] = maxi(0, sk[_an.gi] - 1)   # skor, top ağlara girince değişir
			var s := "%d - %d" % sk; var sg := T.Y9.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 36
			_ust.draw_rect(Rect2(x, y, sg, 52), Color(0.03, 0.045, 0.06, 0.92)); _ust.draw_string(T.Y9, Vector2(x + 18, y + 38), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE); x += sg
	var m := "%s  %d'" % [_an.ad if _an.ad != "" else "GOL", _an.dk]; var w := T.Y9.get_string_size(m, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x; var h: float = Medya.Kayit.H
	_ust.draw_rect(Rect2(36, h - 98, w + 118, 62), Color(0.03, 0.045, 0.06, 0.88)); _ust.draw_rect(Rect2(36, h - 98, 8, 62), Color("#ffd84a")); _ust.draw_string(T.Y9, Vector2(60, h - 55), "GOL", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#ffd84a")); _ust.draw_string(T.Y9, Vector2(132, h - 55), m, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)

# Klibi kaydeder; ilerleme(0..1). Dönen: dosya adı ("" başarısız)
func kaydet(an: Dictionary, ilerleme: Callable) -> String:
	if suruyor or not Medya.kayit_var() or an.kayit.size() < 20: return ""
	suruyor = true; _an = an; ana.mv.oynat_dur(); _golde = false; _etiket = ""
	if _v1 == null: _kur_vp()
	if ana.toren != null and ana.toren.aktif: ana.toren.bitis = Callable(); ana.toren.bitir()
	var eski: Array = ana._kayit; ana._kayit = an.kayit
	var hv: bool = ana.halka.visible; ana.halka.visible = false
	var son: float = an.kayit.size() - 1.0; var K: float = ana.KAYIT_HZ
	var gk := son   # topun çizgiyi geçtiği kare
	for q in an.kayit.size(): if absf(an.kayit[q].t.x) > ana.SAHA_X + 0.05 and absf(an.kayit[q].t.z) < 4.0: gk = float(q); break
	var S := _sevinc(an); var sv := int(S.size() * FPS / 10.0 * 0.8) if S.size() > 12 else 0; var oynanan := int(son / K * FPS); var canli := oynanan + sv; var dur := 8; var gecis := 32; var tb := maxf(0.0, son - 3.6 * K); var tn := int((son - tb) / (K * 0.5) * FPS); var bekle := 18
	var top_ := canli + dur + gecis / 2 + tn + bekle
	var yol := OS.get_user_data_dir() + "/klip.mp4"; var kay = Medya.Kayit.new(); kay.fps = FPS
	var ok: bool = kay.baslat(yol, await _ses_hazirla(top_, int(gk / K * FPS), canli + dur + gecis / 2, an), ana.ses.HZ)
	_nv.set_shader_parameter("semi", kay.semi)
	var tt: Vector3 = an.kayit[int(son)].t; var xs: float = signf(tt.x) if absf(tt.x) > 0.01 else 1.0; var zs: float = signf(tt.z) if absf(tt.z) > 0.01 else 1.0
	var kp := Vector3(clampf(an.kayit[0].t.x, -46, 46), 14.5, 39.0); var kb := Vector3(kp.x, 0, -2); var once := -1; var t0 := Time.get_ticks_msec()
	_v1.size = Vector2i(kay.W, kay.H); (_gec.material as ShaderMaterial).set_shader_parameter("r1", an.renk[an.gi]); (_gec.material as ShaderMaterial).set_shader_parameter("r2", an.yazi[an.gi])
	var once_im = null; var led := false
	if ana.stadyum: ana.stadyum.gol(false); ana.stadyum.led_dur = true
	for i in top_:
		if not ok: break
		var kf: float; var gi := i - canli - dur
		_golde = i >= int(gk / K * FPS); _etiket = ""
		if _golde and not led: led = true; ana.hizmet.gol_goster(an.renk[an.gi], an.yazi[an.gi], String(an.ad), String(an.get("id", "")), String(ana.ev_tam if an.gi == 0 else ana.dep_tam))   # tribün bandı videoda da kutlar
		if ana.stadyum: ana.stadyum.led_elle(1.0 / FPS)
		if sv > 0 and i >= oynanan and i < canli + dur + gecis / 2:   # sevinç: golcünün önünden
			var sk2 := minf(S.size() - 1.01, float(i - oynanan) / FPS * 10.0 / 0.8); ana.mv.kare_uygula(S, sk2); var go = ana.oyuncular[_golcu(S, an)]; var yn := Vector3(sin(go.rotation.y), 0, cos(go.rotation.y)); var hd: Vector3 = go.position + yn * 5.2 + Vector3(0, 1.9, 0)
			if i == oynanan: _kam.position = hd
			_kam.position = _kam.position.lerp(hd, 0.06); _kam.fov = 38.0; _kam.look_at(go.position + Vector3(0, 1.2, 0)); once = -1
		elif i < canli + dur + gecis / 2:
			kf = minf(son, float(i) / FPS * K); ana._kayit_kare(kf, once, 1.0)
			var tp: Vector3 = ana.top.position; var yk := clampf((tp.z - 18.0) / 16.0, 0.0, 1.0); var h := Vector3(clampf(tp.x, -46, 46), 0, clampf(tp.z, -30, 34))
			kp = kp.lerp(Vector3(h.x, 13.0 + yk * 5.5, 36.0 + yk * 5.0), 0.075); kb = kb.lerp(Vector3(h.x, 0, h.z * 0.8 - 2.0 + yk * 2.0), 0.09)
			_kam.position = kp; _kam.fov = 27.0 + yk * 3.0; _kam.look_at(kb)
		else:
			kf = minf(son, tb + float(i - canli - dur - gecis / 2) / FPS * K * 0.5); ana._kayit_kare(kf, once, 0.5)
			var tu := (kf - tb) / maxf(1.0, son - tb + 1.0); _etiket = "TEKRAR · " + ("KALE ARKASI" if tu < 0.34 else ("TRİBÜN" if tu < 0.67 else "YAKIN ÇEKİM")) if gi >= gecis else ""
			var A: Array = ana._tekrar_aci((kf - tb) / maxf(1.0, son - tb + 1.0), xs, zs, ana.top.position); _kam.position = A[0]; _kam.fov = A[2]; _kam.look_at(A[1])
		once = int(kf); _gec.visible = gi >= 0 and gi < gecis
		if _gec.visible: (_gec.material as ShaderMaterial).set_shader_parameter("p", float(gi) / gecis)
		if ana.has_meta("klip_seyrek") and i % 14 != 0 and once_im != null: ok = kay.kare(once_im); continue   # yalnız test: görüntü seyrek çizilir
		_v1.render_target_update_mode = SubViewport.UPDATE_ONCE; _v2.render_target_update_mode = SubViewport.UPDATE_ONCE; _ust.queue_redraw()
		await RenderingServer.frame_post_draw
		var im: Image = _v2.get_texture().get_image(); if im == null: ok = false; break
		if im.get_format() != Image.FORMAT_RGBA8: im.convert(Image.FORMAT_RGBA8)
		once_im = im.get_data(); ok = kay.kare(once_im)
		if i % 6 == 0: ilerleme.call(float(i) / top_)
		await get_tree().process_frame
	if ok: ok = kay.bitir()
	if ana.stadyum: ana.stadyum.led_dur = false; ana.stadyum.gol(false)
	ana._kayit = eski; suruyor = false; ana.halka.visible = hv; _v1.render_target_update_mode = SubViewport.UPDATE_DISABLED; _v2.render_target_update_mode = SubViewport.UPDATE_DISABLED
	print("KLIP kare=%d ok=%s hata=%s sure=%.1f sn boyut=%d" % [top_, ok, kay.hata, (Time.get_ticks_msec() - t0) / 1000.0, FileAccess.get_file_as_bytes(yol).size() if FileAccess.file_exists(yol) else 0])
	if not ok: ana.hizmet.kayit("saha_grafik", "uyari", "golKlibi: " + kay.hata, {}); return ""
	var ad := "SAHA_gol_%s_%d_%s.mp4" % [_sade(an.ad), an.dk, Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_").substr(4, 9)]
	for d in [OS.get_system_dir(OS.SYSTEM_DIR_MOVIES), OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), OS.get_user_data_dir()]:
		if d != "" and DirAccess.copy_absolute(yol, d.path_join(ad)) == OK: DirAccess.remove_absolute(yol); ana.son_dosya = d.path_join(ad); return ad
	return ""

static func _sade(a: String) -> String:
	var o := ""; for c in a.replace("ı", "i").replace("ş", "s").replace("ğ", "g").replace("ç", "c").replace("ö", "o").replace("ü", "u").replace("İ", "I").replace("Ş", "S").replace("Ç", "C").replace("Ö", "O").replace("Ü", "U").replace("Ğ", "G"): if c.is_valid_identifier() or c.is_valid_int(): o += c
	return o if o != "" else "gol"

func _pcm(k: String) -> PackedByteArray:
	var w = ana.ses._b.get(k); return w.data if w is AudioStreamWAV and w.format == AudioStreamWAV.FORMAT_16_BITS and not w.stereo else PackedByteArray()

func _sevinc(an: Dictionary) -> Array:   # golden sonraki kareler (maç verisi tamponundan)
	var en := []
	for a in ana.mv.anlar:
		if a.tur != "gol" or not an.has("ts") or absi(int(a.ots) - int(an.ts)) > 1500: continue   # aynı golün kaydı
		var f: Array = a.veri.filter(func(x): return x.ts > int(an.ts) + 300)
		if f.size() > en.size(): en = f
	return en.slice(0, 45)
func _golcu(S: Array, an: Dictionary) -> int:
	var b := 9 if an.gi == 0 else 20
	for i in ana.oyuncular.size(): if String(ana.oyuncular[i].ad).ends_with(an.ad) and an.ad != "" and (i < 11) == (an.gi == 0): return i
	return mini(b, ana.oyuncular.size() - 1)
# Akışın sesi tek kanala (_klipAnlatimHazirla): maçta o an GERÇEKTEN söylenen cümle, ad ve anonslar aynı anda; golde anonsçunun çağrısı + tribünün
# soyadı bağırışı + stadın gol müziği; tekrarda yorumcu. Cümleler sıraya girer, üst üste binmez.
func _ses_hazirla(kare: int, gol: int, tek: int, an: Dictionary) -> PackedByteArray:
	var L := []; var s = ana.ses; var gt := float(gol) / FPS; var tt := float(tek) / FPS; var uzun := float(kare) / FPS; var bit := 0.0; var spk_gol := false; var gor := {}
	for c in s.calinan:
		var t: float = gt + float(int(c.ts) - int(an.get("ts", 0))) / 1000.0; if t < 0.0 or t > tt - 0.5 or c.kd: continue
		var P := []; var kl = c.get("klip"); var ky := String(kl.get("id", "")) if kl is Dictionary else "|".join(c.u); if gor.has(ky): continue
		if c.an and c.u.any(func(u): return u == s._anons_url("_golBagir") or u == s._anons_url("_gol")): continue   # gol anonsu aşağıda eklenir
		if kl is Dictionary: P = [await s.akis_al("", "kayit/" + String(kl.get("d", "")))]
		else: for u in c.u: P.append(await s.akis_al(u))
		P = P.filter(func(a): return a != null); if P.is_empty(): continue
		gor[ky] = 1; if kl is Dictionary and c.r == "spiker" and (kl.get("tur", []) as Array).any(func(x): return String(x).begins_with("gol")): spk_gol = true
		var b := maxf(t, bit); if b > tt - 0.3: break
		for a in P: var o := _coz(a, 9.0); L.append([b, o, 1.0]); b += o.size() / float(s.HZ)
		bit = b + 0.12
	if not spk_gol:
		var k: Dictionary = s.kayit_sec("spiker", "gol", an.dk, [], 1); var a = await s.akis_al("", "kayit/" + String(k.get("d", ""))) if not k.is_empty() else null
		if a: var o := _coz(a, 9.0); var b := maxf(gt + 0.1, bit); L.append([b, o, 1.0]); bit = b + o.size() / float(s.HZ) + 0.12
	var G := {}; for x in s.gol_cagri: if absi(int(x.ts) - int(an.get("ts", 0))) < 25000 and (G.is_empty() or absi(int(x.ts) - int(an.ts)) < absi(int(G.ts) - int(an.ts))): G = x
	var muz := String(G.get("muzik", "")); var gb := maxf(gt + 0.6, bit)
	var soy: Array = [G.soy] if String(G.get("soy", "")) != "" else []
	for u in G.get("a1", []) + soy + G.get("a2", []) + (soy if not (G.get("a2", []) as Array).is_empty() else []):
		var a = await s.akis_al(u); if a == null: continue
		var o := _coz(a, 6.0); if gb + o.size() / float(s.HZ) > uzun - 0.5: break
		L.append([gb, o, 1.1 if u != G.get("soy", "") else 0.9]); gb += o.size() / float(s.HZ); bit = gb + 0.12
	if muz == "" and an.gi == 0: var mz: Array = s.taraftar.get("golMuzik", []).map(func(x): return x.url); if mz.size() > 0: muz = mz[randi() % mz.size()]
	if muz != "": var a = await s.akis_al(muz); if a: L.append([maxf(gt + 2.6, gb + 0.2), _coz(a, maxf(1.0, uzun - gb)), 0.45])
	var ky2: Dictionary = s.kayit_sec("yorumcu", "golY", an.dk, [], 1)
	if not ky2.is_empty(): var a = await s.akis_al("", "kayit/" + String(ky2.get("d", ""))); if a: L.append([maxf(tt + 0.4, bit), _coz(a, 9.0), 1.0])
	if ana.has_meta("klip_ses_dok"): print("KLIP SES ", L.map(func(x): return [snappedf(x[0], 0.1), snappedf(x[1].size() / float(s.HZ), 0.1), x[2]]))
	return _ses_karistir(kare, gol, tek, L)
func _coz(a: AudioStream, sn: float) -> PackedFloat32Array:   # akışı tek kanal örneklere açar, cümleyi eşit yüksekliğe getirir
	var hz: float = ana.ses.HZ; var mh := AudioServer.get_mix_rate(); var p := a.instantiate_playback(); p.start(0.0); var uz := minf(a.get_length() if a.get_length() > 0.0 else sn, sn); var F := p.mix_audio(1.0, int(uz * mh)); var n := int(F.size() * hz / mh); var o := PackedFloat32Array(); o.resize(n); var t := 0.0; var tp := 0.001
	for i in n: var f := F[mini(int(i * mh / hz), F.size() - 1)]; var v := (f.x + f.y) * 0.5; o[i] = v; t += v * v; tp = maxf(tp, absf(v))
	var rms := sqrt(t / maxf(1.0, n)); var g := clampf(minf(0.12 / maxf(0.0005, rms), 0.8 / tp), 0.3, 4.0)
	for i in n: o[i] *= g
	return o

func _ses_karistir(kare: int, gol: int, tek: int, soz := []) -> PackedByteArray:   # tribün uğultusu + golde ağ ve alkış + tekrarda kısık
	var hz: int = ana.ses.HZ; var n := int(float(kare) / FPS * hz); var o := PackedByteArray(); o.resize(n * 2); var tr := _pcm("tribun"); var al := _pcm("alkis_40"); var ag := _pcm("ag"); var g0 := int(float(gol) / FPS * hz); var g1 := int(float(tek) / FPS * hz); var sn := n - int(0.7 * hz)
	var tn := tr.size() / 2; var an := al.size() / 2; var gn := ag.size() / 2
	for i in n:
		var v := 0.0; var sol := 1.0 if i < sn else maxf(0.0, 1.0 - float(i - sn) / (0.7 * hz))
		if tn > 0: v += tr.decode_s16(i % tn * 2) * (0.75 if i < g1 else 0.5)
		var a := i - g0
		if a >= 0:
			if a < gn: v += ag.decode_s16(a * 2) * 0.8
			if a < an: v += al.decode_s16(a * 2) * 0.9
		var b := i - sn + int(0.2 * hz); if b >= 0 and b < gn: v += ag.decode_s16(b * 2) * 0.6
		if soz.size() > 0: v *= 0.45
		for x in soz: var q := i - int(x[0] * hz); if q >= 0 and q < x[1].size(): v += x[1][q] * 32767.0 * x[2] * clampf((x[1].size() - q) / (0.4 * hz), 0.0, 1.0)
		o.encode_s16(i * 2, int(clampf(v * sol, -32000.0, 32000.0)))
	return o
