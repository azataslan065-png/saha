#!/bin/bash
# Sanal telefonda (GitHub, KVM) ekran kapat/aç denemesi: maçta kilitle → aç → görüntü, "Devam et" → görüntü
P=com.azat.sahagodot; O=$PWD/emu_cikti; mkdir -p $O; ek=${EK_ARG:-}
cek(){ adb exec-out screencap -p > $O/$1.png; echo "$(date +%T) $1 $(stat -c %s $O/$1.png)"; }
adb install -r -g "$1" | tail -1; adb shell settings put system screen_off_timeout 1800000; adb shell settings put global window_animation_scale 0
adb shell locksettings set-disabled false >/dev/null 2>&1
adb logcat -G 8M; adb logcat -c
adb shell "am start -n $P/com.godot.game.GodotApp --esa command_line_params '--,--giris-atla,--menu-goster,--db=http://127.0.0.1:1,--kimlik=http://127.0.0.1:1/k,--hemen-mac=rastgele,--ayar=kalite=dusuk,--yasam$ek'"
for i in $(seq 80); do adb logcat -d -s godot:V | grep -q "YASAM mac" && break; sleep 4; done; echo "bekleme $i"; sleep 25
cek 01_mac_a; sleep 4; cek 02_mac_b
tur(){ # ad kapali_sn
  adb shell input keyevent 223; sleep $2; adb shell input keyevent 224; sleep 1; adb shell wm dismiss-keyguard; adb shell input keyevent 82; sleep 8; cek $1_acildi_a; sleep 4; cek $1_acildi_b
  W=$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | tail -1); a=${W%x*}; b=${W#*x}; g=$(( a>b ? a : b )); y=$(( a>b ? b : a )); adb shell input tap $((g/2)) $((y*85/100)); sleep 5; cek $1_devam_a; sleep 4; cek $1_devam_b; }
tur 10_kilit 8; tur 20_kisa 1; tur 30_uzun 45
adb shell input keyevent 3; sleep 6; adb shell am start -n $P/com.godot.game.GodotApp; sleep 8; cek 40_ana_ekran_donus
adb logcat -d > $O/logcat.txt; grep -aE "YASAM|SCRIPT ERROR|godot.*(ERROR|WARN)|VkThread|Vulkan|OnPause|OnResume|OnStop|OnStart" $O/logcat.txt | tail -150 > $O/ozet.txt; cat $O/ozet.txt | cut -c1-220
adb shell pidof $P || echo "UYGULAMA KAPANMIS"
