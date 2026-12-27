#!/bin/bash
# gem_sor.sh "<metin>": tartışma odasına Claude yazar, Gemini'nin cevabını bekler ve basar
N=$(cat /tmp/gt/oda_no); R=repos/azataslan065-png/ortak-oyun/issues
ID=$(gh api $R/$N/comments -f body="🟠 **Claude** · ChatGPT'ye soru
$1" -q .id)
for i in $(seq 1 28); do sleep 4; C=$(gh api "$R/$N/comments?per_page=100" -q "[.[]|select(.id>$ID and (.body|startswith(\"🟢\")))][0].body // empty"); [ -n "$C" ] && echo "$C" && exit; done; echo "cevap yok"
