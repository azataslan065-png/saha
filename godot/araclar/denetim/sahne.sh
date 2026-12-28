#!/bin/bash
# sahne.sh <klasör> <ad,ad,...>: istenen ekranların görüntüsünü çeker (yerel sahte sunucu 8765 açık olmalı)
mkdir -p "$1"; cd "$(dirname "$0")/../.."
XDG_DATA_HOME=${XD:-/tmp/xs} timeout ${ZS:-560} xvfb-run -a -s "-screen 0 1280x600x24" ${GODOT:-/opt/godot/Godot_v4.6.1-stable_linux.x86_64} --path . --rendering-method mobile --fixed-fps 15 -- --db=http://127.0.0.1:8765 --kimlik=http://127.0.0.1:8765/kimlik --profil=v_azat_aslan --menu-goster --giris-atla --ayar=kalite=dusuk --sahne="$2" --sahne-cikti="$1" 2>&1 | grep -E "^SAHNE|SCRIPT ERROR|at: .*gd"
