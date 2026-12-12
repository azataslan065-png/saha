# Görev: SAHA FUTBOL'u Godot 4.6 ile SIFIRDAN kurmak (istem: 207 satırlık "Yeniden Geliştirme İstemi")
Repo: saha  Dal: wip/godot-yeniden  Klasör: oyun/  Başlangıç: 2026-12-12 19:00
Kural: Eski godot/ denemesinden ve eski SAHA'dan kod, grafik, model ALINMAZ. Her şey yeni.

## Adımlar
- [x] 0. Proje iskeleti: project.godot (Mobile, Jolt, 60 Hz, fizik enterpolasyonu, sensör yatay), export (arm64, ETC2/ASTC, immersive + edge-to-edge)
- [~] 1. Saha + kaleler + gölge (yazıldı, doğrulanmadı): dunya/cim.gdshader, kale.gd (Ø12 cm direk, çatı biçimli 2 m ağ), ag.gdshader (alfa kesmeli, gölge verir, dalgalanır), isik.gd (PSSM, odak dilimi, bias, temas AO)
- [ ] 2. Gölge kabul görüntüleri (yayın / kale önü / kaleci arkası) — bulgu: shadow_blur yüksekken direk gölgesi siliniyordu, 0.35'e indirildi
- [ ] 3. Yeni futbolcu modeli + animasyon seti (KARAR BEKLİYOR: kaynak)
- [ ] 4. Hareket animasyonu: doğal hız ölçümü, AnimationTree (custom timeline=1 döngü, start_offset=sol ayak teması → faz senkronu), TwoBoneIK3D ile ayak kilidi, kayma ölçüm testi (≤3 cm)
- [ ] 5. Top fiziği (kendi entegrasyon, Magnus, sekme, direk, ağ)
- [ ] 6. Kontroller (serbest çubuk, düğmeler) + kamera (yayın, taç tarafı)
- [ ] 7. Yapay zekâ (şekil, pres, kaleci)
- [ ] 8. Kurallar/akış, skorbord, süre
- [ ] 9. Stadyum, tribün, taraftar (MultiMesh), LED, ışık kuleleri, gece/hava
- [ ] 10. Menüler, giriş, Firebase (test/ öneki), ayarlar, düşük performans modu
- [ ] 11. Lig, arkadaş maçı (çevrimiçi), takım/transfer/sponsor, antrenman
- [ ] 12. Ses/anlatım, tekrar, bildirimler, teşhis
- [ ] 13. CI: oyun-apk.yml → "oyun-test" sürümü (köke onaysız geçilmez)

## Şu an
Adım 3 için kullanıcı kararı bekleniyor (yeni oyuncu modeli/animasyon kaynağı).

## Notlar / kararlar
- Ekran görüntüleri her ilerlemede sohbete atılacak.
- Godot 4.6.1'de TwoBoneIK3D ve AnimationNodeAnimation.use_custom_timeline var (doğrulandı).
- Ekran görüntüsü: xvfb + lavapipe Vulkan, --rendering-method mobile.
