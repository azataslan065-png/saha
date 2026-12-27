#!/bin/bash
# GitHub'daki sanal telefonda çalışır (godot-sinama.yml)
mkdir -p cikti; P=com.azat.sahagodot
adb shell settings put system accelerometer_rotation 0
adb shell settings put secure immersive_mode_confirmations confirmed
adb install -r godot/build/a.apk; adb logcat -c
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null
for i in $(seq 14); do sleep 2; adb exec-out screencap -p > cikti/a$i.png; done
adb logcat -d | grep -iE "godot|AndroidRuntime" | tail -300 > cikti/a_log.txt
adb uninstall $P; adb install -r godot/build/b.apk; adb logcat -c
adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 >/dev/null
for i in $(seq 80); do sleep 10; [ $((i % 6)) = 1 ] && adb exec-out screencap -p > cikti/b$i.png; adb logcat -d | grep -q PAYLASTEST && [ ! -f cikti/paylas.png ] && sleep 3 && adb exec-out screencap -p > cikti/paylas.png; adb logcat -d | grep -q "COZTEST\|PAYLASTEST\|KLIPTEST *$\|FATAL" && break; done
sleep 3; adb logcat -d | grep -iE "godot|AndroidRuntime|codec|muxer" | tail -600 > cikti/b_log.txt
adb shell "ls -laR /sdcard/Movies /sdcard/Download" > cikti/dosyalar.txt
adb pull /sdcard/Movies cikti/ ; adb exec-out run-as $P sh -c 'cat files/coz.jpg' > cikti/coz.jpg; adb shell run-as $P ls -laR files | head -60 >> cikti/dosyalar.txt
true
