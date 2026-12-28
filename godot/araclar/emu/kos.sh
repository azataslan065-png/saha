#!/bin/bash
# Sanal telefonda (GitHub, KVM) ekran kapat/aç denemesi: maçta kilitle → aç → görüntü, "Devam et" → görüntü
P=com.azat.sahagodot; O=$PWD/emu_cikti; mkdir -p $O; adb shell settings put secure immersive_mode_confirmations confirmed
cek(){ echo "$(date +%T) $1 $(adb logcat -d -s godot:V | grep 'YASAM mac' | tail -1 | cut -c40-)"; }
adb install -r -g "$1" | tail -1; adb shell settings put system screen_off_timeout 1800000; adb shell settings put global window_animation_scale 0
adb shell locksettings set-disabled false >/dev/null 2>&1
adb logcat -G 8M; adb logcat -c
ac(){ adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; }; ac
for i in $(seq 80); do adb logcat -d -s godot:V | grep -q "YASAM mac" && break; sleep 4; done; echo "bekleme $i"; sleep 15
tur(){ # ad kapali_sn
  adb shell input keyevent 223; sleep $2; adb shell input keyevent 224; sleep 1; adb shell wm dismiss-keyguard; adb shell input keyevent 82; sleep 8; cek $1_acildi_a; sleep 4; cek $1_acildi_b
  W=$(adb shell wm size | grep -o '[0-9]*x[0-9]*' | tail -1); a=${W%x*}; b=${W#*x}; g=$(( a>b ? a : b )); y=$(( a>b ? b : a )); adb shell input tap $((g/2)) $((y*85/100)); sleep 5; cek $1_devam_a; sleep 4; cek $1_devam_b; }
tur 10_kilit 8; tur 20_kisa 1; tur 30_uzun 45
adb shell input keyevent 3; sleep 6; ac; sleep 8; cek 40_ana_ekran_donus
ac; sleep 4; for i in $(seq -w 1 20); do adb exec-out run-as $P cat files/y_$i.jpg > $O/y_$i.jpg 2>/dev/null; [ $(stat -c %s $O/y_$i.jpg) -gt 2000 ] || rm -f $O/y_$i.jpg; done
adb logcat -d > $O/logcat.txt; grep -aE "YASAM|SCRIPT ERROR|godot.*(ERROR|WARN)|VkThread|Vulkan|OnPause|OnResume|OnStop|OnStart" $O/logcat.txt | tail -150 > $O/ozet.txt; cat $O/ozet.txt | cut -c1-220
adb shell pidof $P || echo "UYGULAMA KAPANMIS"
