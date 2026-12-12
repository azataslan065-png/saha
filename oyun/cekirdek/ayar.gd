# Ayarlar (autoload "Ayar"). Grafik kalitesi ve düşük performans modu tek yerden okunur.
extends Node

const SAHA_X := 52.5          # 105 / 2
const SAHA_Z := 34.0          # 68 / 2
const KALE_YARI := 3.66
const KALE_YUK := 2.44

# "yuksek" · "orta" · "dusuk" (düşük performans modu)
var kalite := "orta"
var dusuk_performans := false
var ag_golgesi := true

func _ready():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kalite="): kalite = a.trim_prefix("--kalite=")
	dusuk_performans = kalite == "dusuk"
	ag_golgesi = not dusuk_performans
