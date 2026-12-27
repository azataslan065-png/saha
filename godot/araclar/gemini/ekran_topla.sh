#!/bin/bash
# bütün botları çalıştırır, ekran görüntülerini oyunun deposuna koyar (Gemini grupta bunları görür)
H=/home/claude/saha/godot/araclar/ekran; rm -rf /tmp/ek; mkdir -p /tmp/ek
for t in genel kadro transfer mac son; do T=${T:-700} bash /tmp/gt/bot.sh $t > /tmp/b_$t.txt 2>&1; for f in /tmp/bot/*.jpg; do cp "$f" "/tmp/ek/${t}_$(basename "$f")"; done; echo "$t tamam=$(grep -c TAMAM /tmp/b_$t.txt) hata=$(grep -c HATA /tmp/b_$t.txt) script=$(grep -c 'SCRIPT ERROR' /tmp/b_$t.txt)"; done; echo BITTI
