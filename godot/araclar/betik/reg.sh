#!/bin/bash
cd /home/claude/saha/godot; G=/opt/godot/Godot_v4.6.1-stable_linux.x86_64
run(){ timeout 200 $G --headless --fixed-fps 60 --quit-after $1 --path . -- "${@:2}" > /tmp/gt/r.txt 2>&1; e=$(grep -cE "SCRIPT ERROR|Parse Error|ERROR: .*(meta|Invalid|null)" /tmp/gt/r.txt); echo "$2 $3 hata=$e $(grep -E 'ANT sonuc|HRK .*(BİTTİ|REKOR|İSABET|GOL|KAÇTI)' /tmp/gt/r.txt | awk '{print $2,$3}' | sort | uniq -c | tr '\n' ' ' | cut -c1-150)"; [ $e -gt 0 ] && grep -E "SCRIPT ERROR|ERROR:|at:" /tmp/gt/r.txt | head -4; }
for d in penalti kurtaris korner serbest sut pasAlis slalom kapiAvi hizSurus topKoruma hedefSut kafa savunma; do run 4000 --ornek --menu-goster --oto --ant=$d; done
for s in penalti serbest ofsayt kart kayma degisim kale korner tac; do run 900 --demo --senaryo=$s; done
for e in duraklat degisim devre macsonu; do run 200 --demo --ekran=$e; done
