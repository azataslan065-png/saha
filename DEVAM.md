# Görev: SAHA FUTBOL'u Godot 4.6 ile SIFIRDAN kurmak (istem: 207 satırlık "Yeniden Geliştirme İstemi")
Repo: saha  Dal: wip/godot-yeniden  Klasör: oyun/  Başlangıç: 2026-12-12 19:00
Kural: Eski godot/ denemesinden ve eski SAHA'dan kod, grafik, model ALINMAZ. Her şey yeni.

## Adımlar
- [x] 0. Proje iskeleti (oyun/): Mobile, Jolt, 60 Hz + enterpolasyon, sensör yatay, immersive/edge-to-edge, arm64
- [x] 1. Saha/kale/ışık SIFIRDAN yeniden: araclar/saha_dokulari.py (çizgi/aşınma/şerit maskesi + çim lifi), dunya/cim.gdshader,
      dunya/kale.gd (tek parça yuvarlak direk, Verlet ağ, kapsama korumalı elle mip), dunya/isik.gd (PSSM, odak dilimi, bias)
- [x] 2. Gölge test görüntüleri (araclar/golge_testi.gd) → sohbete gönderildi
- [~] 3. Model/animasyon: Quaternius UAL1+UAL2 Standard (CC0) indirildi (CI: varlik-indir.yml). Base Characters itch'ten
      CI ile inmiyor ("invalid key") → KULLANICIDAN zip bekleniyor. Şimdilik UAL mankeni.
      UAL Standard'da OLMAYANLAR: geri yürüme/koşu, yan adım, yerinde dönüş, fren, kalkış, şut/pas/top sürme, kaleci → Mixamo ya da UAL Pro
- [~] 4. Hareket senkronu: araclar/anim_olc.gd (doğal hız = kaymayı en aza indiren hız; faz işareti), oyuncu/futbolcu.gd
      (AnimationTree, custom timeline=1 döngü + start_offset → faz senkronu, tempo = hız/adım boyu), oyuncu/ayak_kilidi.gd
      (topuk→parmak iki evreli kilit, iki kemik IK, kalça düşürme). Test: araclar/ayak_testi.gd
      SONUÇ: hafif koşu/koşu/ivme 0–0,8 cm (geçti). Yürüme ort. ~1,6–6 cm, en çok 5–8 cm; depar ort. 3–6 cm,
      tek tük 15–25 cm; fren 11–18 cm → HENÜZ GEÇMEDİ. Neden: kilidin adım ortasında kopması (BIRAK_MESAFE / erişilemezlik)
      ve UAL Sprint klibinde parmağın zemine 2 cm gömülmesi.
- [ ] 5. Top fiziği · [ ] 6. Kontroller + kamera · [ ] 7. Yapay zekâ · [ ] 8. Kurallar/akış
- [ ] 9. Stadyum/taraftar/gece/hava · [ ] 10. Menüler/Firebase · [ ] 11. Lig/arkadaş/takım/antrenman · [ ] 12. Ses/tekrar/bildirim
- [ ] 13. CI: oyun-apk.yml → "oyun-test" sürümü

## Şu an
Adım 4: kilit kopmasını düzelt (kopma yerine ayağı kaldır / kilidi kaydırarak bırak), sprint gömülmesini düzelt, fren için
"Run To Stop" klibi gerekli. Sonra adım 5.

## Notlar / kararlar
- Ekran görüntüleri her ilerlemede sohbete atılacak.
- Godot 4.6.1'de TwoBoneIK3D ve AnimationNodeAnimation.use_custom_timeline var (doğrulandı).
- Ekran görüntüsü: xvfb + lavapipe Vulkan, --rendering-method mobile.
- Kullanıcı (12 Ara 19:03–19:05): mevcut oyun geliştirilmiyor; grafik/görüntü dahil HER ŞEY sıfırdan. Eski godot/ ve oyuncu.glb kullanılmaz.
- Model/animasyon kaynağı kararı: Quaternius CC0.
- Ekran görüntüsü: xvfb + lavapipe Vulkan (/tmp/cek.sh), ayak testi: --fixed-fps 60.
