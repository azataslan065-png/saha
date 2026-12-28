#!/bin/bash
# NÖBETÇİ: oyunu gerçekten oynatıp sınar; biri bile geçmezse çıkış 1 (APK üretilmez). GitHub'da kendiliğinden, yerelde: bash araclar/denetim/nobetci.sh
cd "$(dirname "$0")/../.."; G=${GODOT:-/opt/godot/Godot_v4.6.1-stable_linux.x86_64}; K=0; export XDG_DATA_HOME=${XD:-/tmp/nobetci}; rm -rf "$XDG_DATA_HOME"; mkdir -p "$XDG_DATA_HOME"
dene(){ # ad, beklenen satır, süre, argümanlar
	timeout $3 $G --headless --fixed-fps 60 --path . -- --ornek --menu-goster "${@:4}" > /tmp/nb.txt 2>&1
	if grep -qE "$2" /tmp/nb.txt && ! grep -qE "SCRIPT ERROR|Parse Error" /tmp/nb.txt; then echo "GECTI   $1"; else echo "KALDI   $1"; grep -E "SCRIPT ERROR|Parse Error|at: .*\.gd|^KAMTARA|HATA|KILIT|kilitlenen=[1-9]" /tmp/nb.txt | awk '!g[$0]++' | cut -c1-300 | head -12; K=1; fi; }
dene "kamera ve top (dışarı vuruşlar + doğal maç, 4 açı)" "KAMTARA BITTI .* hata=0 " ${KS:-900} --kam-tara
dene "duran toplar (72 durum)" "DURAN SONUC kilitlenen=0" 600 --duran-test
dene "gerçek dokunuşlar" "DOKUN SONUC hata=0" 300 --dokun-test
dene "ekran kilidi ve geri tuşu" "YASAMT SONUC hata=0" 300 --yasam-test
[ $K = 0 ] && echo "NOBETCI TEMIZ" || echo "NOBETCI HATA BULDU"; exit $K
