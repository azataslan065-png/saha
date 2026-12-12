# Görev: SAHA FUTBOL'u Godot 4.6 ile SIFIRDAN kurmak (istem: 207 satırlık "Yeniden Geliştirme İstemi")
Repo: saha  Dal: wip/godot-yeniden  Klasör: oyun/  Başlangıç: 2026-12-12 19:00
Kural: Eski godot/ denemesinden ve eski SAHA'dan kod, grafik, model ALINMAZ. Her şey yeni.

## Adımlar
- [x] 0. Proje iskeleti (oyun/): Mobile, Jolt, 60 Hz + enterpolasyon, sensör yatay, immersive/edge-to-edge, arm64
- [x] 1. Saha/kale/ışık SIFIRDAN yeniden: araclar/saha_dokulari.py (çizgi/aşınma/şerit maskesi + çim lifi), dunya/cim.gdshader,
      dunya/kale.gd (tek parça yuvarlak direk, Verlet ağ, kapsama korumalı elle mip), dunya/isik.gd (PSSM, odak dilimi, bias)
- [x] 2. Gölge test görüntüleri (araclar/golge_testi.gd) → sohbete gönderildi
- [x] 3. Model: Quaternius Universal Base Characters Standard (kullanıcı yükledi) → varliklar/karakter/ (erkek gövde, saç, kaş, sakal).
      Forma kodla: oyuncu/forma.gdshader (CUSTOM0 = dinlenme konumu; forma, yaka, kısa kol, şort, tozluk, krampon).
      Animasyon aktarımı: araclar/retarget.gd (UAL1 DEF- rig → UE rig, ortak A_TPose referansı) → varliklar/anim/futbolcu_anim.res
      Krampon: ayak köşe bulutundan dilim zarfı + süper-elips halkalar (foot/ball kemiklerine bağlı), çıplak ayak çizilmez.
      Ham UAL klasörü (kadın manken dahil) depodan silindi; oyunda yalnız erkek gövde.
      EKSİK: forma numarası/isim, yüz/ten çeşitleri, Mixamo klipleri (kullanıcıya liste verildi)
- [x] 4. Hareket senkronu: ayak kayması testi GEÇTİ (araclar/raporlar/). Başsız ölçüm: yürüme ort 0,07 en çok 0,5 cm;
      hafif koşu/koşu/depar ≤0,03 cm; ivme ≤2,6 cm (sınır 6). Görüntülü koşuda depar en çok 3,4 cm (sınır 3, kare zamanlaması farkı).
      Düzeltmeler: kilidin topuk evresinde erken kopması (BIRAK 0,6 çarpanı kaldırıldı), parmak kilidi son pozdan başlar.
      EKSİK: geri koşu, yan adım, dönüş, fren, kalkış klipleri (Mixamo bekleniyor) · eğilme/additive katman yok
- [ ] 5. Top fiziği · [ ] 6. Kontroller + kamera · [ ] 7. Yapay zekâ · [ ] 8. Kurallar/akış
- [ ] 9. Stadyum/taraftar/gece/hava · [ ] 10. Menüler/Firebase · [ ] 11. Lig/arkadaş/takım/antrenman · [ ] 12. Ses/tekrar/bildirim
- [ ] 13. CI: oyun-apk.yml → "oyun-test" sürümü

## Şu an
KARAR (12 Ara 22:03): oyuncu modeli şimdilik Mixamo "Ch38" (varliklar/mixamo/ch38_nonpbr.fbx). Quaternius gövdesi duruyor ama kullanılmıyor.
Animasyon kütüphanesi: araclar/kutuphane.gd → varliklar/anim/futbolcu_anim.res (67 Mixamo + 3 UAL aktarımı: yuru/kos/depar).
Forma renkleri: oyuncu/kumas.gdshader (Shirt/Shorts/Socks mesh'leri).
Hız ekseni (22:50): yuru = Mixamo Walking (klipte 2 döngü), jog = Mixamo jog_forward, kos = UAL Jog_Fwd aktarımı,
depar = UAL Sprint aktarımı (zemin düzeltmesi artık bilek + parmağa göre). Mixamo Fast Run / Sprint kütüphanede kos_mx / depar_mx
olarak duruyor (Mixamo Sprint 4,4 m/s ile yavaş). anim_olc.gd klipteki döngü sayısını ölçüyor (timeline_length = döngü sayısı).
Kayma testi (görüntülü): koşu/depar/hızlanma geçti; hafif koşu en çok 3,1 cm (sınır 3); yürümenin ilk adımları 17–28 cm (kalkış),
sonraki adımlar ≤4 cm; fren ivmesinde bir adım 24 cm. SIRADAKİ: kalkış ve fren geçişleri (yürüme başlangıcı, durma) düzeltilecek.
Rifle_Start_Run ve Standing_Torch_Run_Forward_Stop kollarda tüfek/meşale duruşu taşıyor → üst gövde maskesi gerekecek.

## Notlar / kararlar
- Ekran görüntüleri her ilerlemede sohbete atılacak.
- Godot 4.6.1'de TwoBoneIK3D ve AnimationNodeAnimation.use_custom_timeline var (doğrulandı).
- Ekran görüntüsü: xvfb + lavapipe Vulkan, --rendering-method mobile.
- Kullanıcı (12 Ara 19:03–19:05): mevcut oyun geliştirilmiyor; grafik/görüntü dahil HER ŞEY sıfırdan. Eski godot/ ve oyuncu.glb kullanılmaz.
- Model/animasyon kaynağı kararı: Quaternius CC0.
- Ekran görüntüsü: xvfb + lavapipe Vulkan (/tmp/cek.sh), ayak testi: --fixed-fps 60.
