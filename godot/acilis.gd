# AÇILIŞ (2026-12-25, kullanıcı: "bu videoyu Godot ekranını kaldırıp ekle; videodan sonra başka bir şey olmadan direkt giriş ekranı gelsin").
# Godot'nun kendi açılış resmi kapalıdır, zemin videonun mavisidir. Video oynarken oyun arka planda yüklenir; video bitince altta hazır
# duran giriş ekranı görünür. Ses ayrı çalınır: oyun kurulurken görüntü bir an dursa da ses kesilmez.
extends Node
const KUR_AN := 3.6          # logo ve yazı yerine oturduktan sonra (görüntü durağanken) oyun kurulur
var _k: CanvasLayer
var _v: VideoStreamPlayer
var _ses: AudioStreamPlayer
var _t := 0.0
var _ana: Node = null
var _bitti := false

func _ready():
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and not a.has("--acilis"): _hemen.call_deferred(); return   # testler videoyu atlar
	ResourceLoader.load_threaded_request("res://main.tscn")
	_k = CanvasLayer.new(); _k.layer = 120; add_child(_k)
	var z := ColorRect.new(); z.color = ProjectSettings.get_setting("application/boot_splash/bg_color"); z.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); _k.add_child(z)
	var ar := AspectRatioContainer.new(); ar.ratio = 1600.0 / 700.0; ar.stretch_mode = AspectRatioContainer.STRETCH_FIT; ar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); ar.mouse_filter = Control.MOUSE_FILTER_IGNORE; _k.add_child(ar)
	_v = VideoStreamPlayer.new(); _v.expand = true; _v.stream = load("res://assets/arayuz/acilis.ogv"); _v.mouse_filter = Control.MOUSE_FILTER_IGNORE; ar.add_child(_v)
	_v.finished.connect(func(): _bitti = true)
	_ses = AudioStreamPlayer.new(); _ses.stream = load("res://assets/arayuz/acilis.ogg"); add_child(_ses)
	_v.play(); _ses.play()

func _hemen():
	var m: Node = load("res://main.tscn").instantiate(); get_tree().root.add_child(m); get_tree().current_scene = m; queue_free()

func _process(dt: float):
	if _k == null: return
	_t += dt
	if _ana == null and _t >= KUR_AN and ResourceLoader.load_threaded_get_status("res://main.tscn") != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		_ana = (ResourceLoader.load_threaded_get("res://main.tscn") as PackedScene).instantiate(); get_tree().root.add_child(_ana); get_tree().current_scene = _ana
	if (_bitti or _t > 12.0) and _ana != null: queue_free()
