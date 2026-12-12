# Görev: SAHA'ya Godot 4.6 sürümü (godot/ klasörü) — saha.html ve mevcut APK yayında kalır
Repo: azataslan065-png/saha  Dal: wip/godot-saha  Başlangıç: 2026-12-13 00:35
Kaynak: godot/ denemesi (2026-12-12). Model ve animasyonlar: futbol-ligi/ortak/saha_ozel.glb (SAHA'nın kendi modeli).
APK: godot/ main'e alınınca "Godot deneme APK" iş akışı derler (sürüm etiketi godot-deneme). saha.html/android/ dokunulmaz.
## Adımlar
- [x] 1. Gölgeler: kale direk/üst direk temaslı gölge, ağ alpha scissor ile gölge, PSSM 3 dilim + bias; ekran görüntüsü
- [x] 2. Adım senkronu: animasyonların doğal hızını ölç, oynatma hızı = gerçek hız / doğal hız; yürüme klibi; BlendSpace1D (bekle-yürü-koş-depar); ayak kayması ölçümü
- [ ] 3. Kamera: taç tarafında top ve oyuncular görünür; duran top kamerası
- [ ] 4. Firebase (REST): takımlar, kadrolar, oyuncu adları, formalar SAHA veritabanından (test/ öneki)
- [ ] 5. Giriş ekranı (SAHA giriş görseli, dokun-başla, hesap menüsü) + bakım ekranı
- [ ] 6. Ana menü: Takım · Antrenman · Ayarlar (Lig/Arkadaş gizli, saha.html ile aynı)
- [ ] 7. Maç: faul, kart, ofsayt, devre arası/taraf değişimi, oyuncu değişikliği, duraklatma
- [ ] 8. Ses: düdük, tribün, spiker/yorumcu kayıtları ve stat anonsu (SAHA veritabanındaki kayıtlar)
- [ ] 9. Antrenman modları
- [ ] 10. Performans (M51): LOD, gölge kalitesi, düşük performans modu
## Şu an
Adım 3: kamera. (Adım 2 sonucu: ayak kayması 7–9 kat azaldı, temas hızı 0,3–0,5 m/s; hedef 3 cm için parmak yuvarlanması sonra ele alınacak. Ölçüm: godot --headless --fixed-fps 60 -s araclar/ayak_testi.gd [-- --eski]) Ekran görüntüsü: /tmp/cek.sh <ad> <kare> --kam=kale|arka|yan (xvfb + gl_compatibility; vulkan yok).
## Notlar / kararlar
- AZAT (13 Ara 00:33): saha-futbol başka depo, ona karışılmaz.
- AZAT: "Yanında geliştir" — saha.html yayında kalır, Godot sürümü godot/ içinde büyür.
- Her ilerlemede ekran görüntüsü sohbete.
- Adım 2 kök nedenleri: (a) Kosu animasyonunun doğal hızı 2,1 m/s, oyun 5,6–7,9 m/s istiyordu, tempo en çok 1,5x idi; (b) oynat() hızı hem play() hem speed_scale ile veriyordu → tempo hızın karesi.
- Çözüm: evre bükme (ayak yerdeyken tempo = hız/doğal hız, uçuşta tempo hedef adım sıklığına göre). IK ile adım uzatma bacak boyuna takıldı (≥5 m/s'de kötüleştirdi) → kapalı, TwoBoneIK3D kurulu duruyor.
- Hızlar: koşu 5,0, depar 7,0, topla 4,5 / 6,3 m/s.
