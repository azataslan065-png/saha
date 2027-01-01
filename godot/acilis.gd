# AÇILIŞ (2026-12-25, kullanıcı: "bu videoyu Godot ekranını kaldırıp ekle; videodan sonra başka bir şey olmadan direkt giriş ekranı gelsin").
# Godot'nun kendi açılış resmi kapalıdır, zemin videonun mavisidir.
# (1 Oca 2027, AZAT: "giriş videosu ortalama 3 saniye sonra takılıyor") KÖK NEDEN: oyun 3,6. saniyede, video oynarken ana iş parçacığında
# kuruluyordu; kurulum bitene dek yeni kare çizilemediği için görüntü donuyordu. ŞİMDİ: video boyunca yalnız dosyalar arka planda okunur. Video son
# karesine gelip kendiliğinden durunca oyun o duran görüntünün arkasında parça parça kurulur ve giriş ekranına yumuşak geçilir.
extends Node
const YOL := ["res://main.tscn", "res://assets/arayuz/giris.jpg", "res://assets/futbolcu/hareket.res", "res://assets/yeni/kutup/futbolcu.res", "res://assets/yeni/kutup/hakem.res", "res://assets/yeni/insan/hakem.glb", "res://assets/futbolcu/f0.scn", "res://assets/goruntu/gok_gece.hdr", "res://assets/goruntu/cim.png"]
var _k: CanvasLayer; var _v: VideoStreamPlayer; var _ses: AudioStreamPlayer; var _per: Control
var _t := 0.0; var _bitti := false; var _ana: Node = null; var _faz := ""; var _sira := 0; var _bekle := 0.0
var enuzun := 0.0   # test: video oynarken iki kare arasındaki en uzun süre

func _ready():
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and not a.has("--acilis"): _hemen.call_deferred(); return   # testler videoyu atlar
	_k = CanvasLayer.new(); _k.layer = 120; add_child(_k); _per = Control.new(); _per.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _k.add_child(_per)
	var z := ColorRect.new(); z.color = ProjectSettings.get_setting("application/boot_splash/bg_color"); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _per.add_child(z)
	var ar := AspectRatioContainer.new(); ar.ratio = 1600.0 / 700.0; ar.stretch_mode = AspectRatioContainer.STRETCH_FIT; ar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ar.mouse_filter = Control.MOUSE_FILTER_IGNORE; _per.add_child(ar)
	_v = VideoStreamPlayer.new(); _v.expand = true; _v.buffering_msec = 900; _v.stream = load("res://assets/arayuz/acilis.ogv"); _v.mouse_filter = Control.MOUSE_FILTER_IGNORE; ar.add_child(_v)
	_v.finished.connect(func(): _bitti = true)
	_ses = AudioStreamPlayer.new(); _ses.stream = load("res://assets/arayuz/acilis.ogg"); add_child(_ses)
	_faz = "isin"

func _hemen():
	var m: Node = load("res://main.tscn").instantiate(); get_tree().root.add_child(m); get_tree().current_scene = m; queue_free()

func _process(dt: float):
	if _k == null: return
	match _faz:
		"isin":   # ilk iki karede ekran kartı ısınır, sonra görüntü ve ses birlikte başlar
			_sira += 1
			if _sira == 3: _v.play(); _ses.play(); _faz = "video"; _sira = 0
		"video":
			_t += dt; if _t > 0.3: enuzun = maxf(enuzun, dt)
			# dosyalar teker teker, tek iş parçacığında okunur: telefonun çekirdekleri video çözmeye kalır
			if _sira < YOL.size() and _t > 0.5:
				var d := ResourceLoader.THREAD_LOAD_INVALID_RESOURCE if _sira == 0 and _bekle == 0.0 else ResourceLoader.load_threaded_get_status(YOL[_sira])
				if _bekle == 0.0: ResourceLoader.load_threaded_request(YOL[_sira]); _bekle = 1.0
				elif d != ResourceLoader.THREAD_LOAD_IN_PROGRESS: _tut.append(ResourceLoader.load_threaded_get(YOL[_sira])); _sira += 1; _bekle = 0.0
			if _bitti or _t > 9.5: _v.paused = true; _faz = "kur"; print("ACILIS video bitti t=%.2f en_uzun_kare=%.0fms okunan=%d/%d" % [_t, enuzun * 1000.0, _sira, YOL.size()])
		"kur":
			if _ana == null:
				_ana = (load("res://main.tscn") as PackedScene).instantiate(); _ana.set_meta("parcali", true); get_tree().root.add_child(_ana); get_tree().current_scene = _ana
			elif not _ana.has_meta("parcali"): _faz = "gec"; _t = 0.0; _sira = 0
		"gec":   # giriş ekranı iki kare çizilsin, sonra yumuşak geçiş
			_sira += 1; if _sira < 3: return
			_t += minf(dt, 0.05); _per.modulate.a = 1.0 - smoothstep(0.0, 0.35, _t)
			if _t >= 0.35: queue_free()
var _tut := []
