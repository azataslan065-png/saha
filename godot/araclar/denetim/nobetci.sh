#!/bin/bash
# NÖBETÇİ: oyunu gerçekten oynatıp sınar; biri bile geçmezse çıkış 1 (APK üretilmez). GitHub'da kendiliğinden, yerelde: bash araclar/denetim/nobetci.sh
# Rapor: $RAPOR (varsayılan /tmp/nobetci.txt), SAHA Grubu'na bu düşer.
cd "$(dirname "$0")/../.."; G=${GODOT:-/opt/godot/Godot_v4.6.1-stable_linux.x86_64}; K=0; export XDG_DATA_HOME=${XD:-/tmp/nobetci}; rm -rf "$XDG_DATA_HOME"; mkdir -p "$XDG_DATA_HOME"; R=${RAPOR:-/tmp/nobetci.txt}; : > "$R"
dene(){ # ad, ne yaptı, beklenen satır, süre, argümanlar
	local b=$SECONDS; timeout $4 $G --headless --fixed-fps 60 --path . -- --ornek --menu-goster "${@:5}" > /tmp/nb.txt 2>&1
	local s=$((SECONDS-b)) kare=$(grep -oE "kare=[0-9]+" /tmp/nb.txt | tail -1 | cut -d= -f2)
	if grep -qE "$3" /tmp/nb.txt && ! grep -qE "SCRIPT ERROR|Parse Error" /tmp/nb.txt; then printf '✅ %s\n%s%s Süre %s sn.\n\n' "$1" "$2" "${kare:+ $kare kareye baktım, hata yok.}" $s
	else K=1; printf '❌ %s\n%s Süre %s sn. Bulduğum:\n%s\n\n' "$1" "$2" $s "$( (grep -E "SCRIPT ERROR|Parse Error|at: .*\.gd|^KAMTARA|HATA|KİLİT|DKAM HATA|kilitlenen=[1-9]" /tmp/nb.txt || echo "Test sonuna gelemedi (oyun dondu ya da kapandı).") | awk '!g[$0]++' | cut -c1-260 | head -10)"; fi | tee -a "$R"
	grep -q "^❌" "$R" && K=1; }
dene "Kamera ve top" "Topu 240 kez sahanın dışına vurdum, sonra 4 kamera açısının her birinde 1 dakika maç oynattım. Kamera sahaya bakıyor mu, top yerinde mi, oyun 25 saniye donuyor mu, taç, korner ve kale vuruşunu atan doğru yerde ve yüzü sahaya dönük mü diye izledim." "KAMTARA BITTI .* hata=0 " ${KS:-900} --kam-tara
dene "Duran toplar" "Taç, korner, kale vuruşu, serbest vuruş, penaltı ve santrayı 72 farklı durumda denedim; oyun kilitleniyor mu diye baktım." "DURAN SONUC kilitlenen=0" 600 --duran-test
dene "Duran top kamerası" "Taç, korner, kale vuruşu ve serbest vuruşu 4 kamera açısında ben kullandım: kamera oyuncunun arkasında mı, parmakla sağa sola kaydırınca dönüyor mu, pas baktığım yöne mi gidiyor, sonra seçtiğim açıya dönüyor mu, 196 kontrol yaptım." "DKAM SONUC kontrol=19[0-9] hata=0" 400 --dkam-test
dene "Yeni modeller ve hareketler" "Hakemin kartını, penaltısını, bayrağını ve VAR hareketini, çalımları, ayakta müdahaleyi, düşüp kalkmayı, itirazı, kalecinin yere yatışını, kapanmasını, elle atışını ve degajını, göğüsle kontrolü, kulübedeki oturuşu ve gol sevincini maçta tek tek tetikledim; VAR monitörünün pozisyonu canlı gösterdiğine, top toplayıcının topu göğsünde tutup attığına, sakatlıkta sağlık ekibinin sedyeyle çizgi boyunca geldiğine ve oyuncunun topalladığına, berabere maç sonunda tokalaşmaya baktım; yeni kale, korner, tünel ve kulübe yerinde mi, statın eski kutuları kalkmış mı, kulübede ayaklar gömülü mü diye baktım, kameramanlara, foto muhabirlerine, güvenliğe ve değişiklikte dördüncü hakemin tabelasına baktım, 117 kontrol yaptım." "HRKT SONUC kontrol=1[0-9][0-9] hata=0" 300 --hareket-test
dene "Dokunuşlar" "Düğmelere, çubuğa ve menülere gerçek dokunuş gönderdim." "DOKUN SONUC hata=0" 300 --dokun-test
dene "Ekran kilidi ve geri tuşu" "Maçta ekranı kapatıp açtım, geri tuşuna bastım, Devam et'i denedim." "YASAMT SONUC hata=0" 300 --yasam-test
[ $K = 0 ] && echo "SONUÇ: TEMİZ. APK üretilebilir." | tee -a "$R" || echo "SONUÇ: HATA VAR. APK üretilmesine izin vermiyorum." | tee -a "$R"; exit $K
