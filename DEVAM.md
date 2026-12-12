# Görev: SAHA'ya Godot 4.6 sürümü (godot/ klasörü) — saha.html ve mevcut APK yayında kalır
Repo: azataslan065-png/saha  Dal: wip/godot-saha  Başlangıç: 2026-12-13 00:35
Kaynak: godot/ denemesi (2026-12-12). Model ve animasyonlar: futbol-ligi/ortak/saha_ozel.glb (SAHA'nın kendi modeli).
APK: godot/ main'e alınınca "Godot deneme APK" iş akışı derler (sürüm etiketi godot-deneme). saha.html/android/ dokunulmaz.
## Adımlar
- [x] 1. Gölgeler: kale direk/üst direk temaslı gölge, ağ alpha scissor ile gölge, PSSM 3 dilim + bias; ekran görüntüsü
- [ ] 2. Adım senkronu: animasyonların doğal hızını ölç, oynatma hızı = gerçek hız / doğal hız; yürüme klibi; BlendSpace1D (bekle-yürü-koş-depar); ayak kayması ölçümü
- [ ] 3. Kamera: taç tarafında top ve oyuncular görünür; duran top kamerası
- [ ] 4. Firebase (REST): takımlar, kadrolar, oyuncu adları, formalar SAHA veritabanından (test/ öneki)
- [ ] 5. Giriş ekranı (SAHA giriş görseli, dokun-başla, hesap menüsü) + bakım ekranı
- [ ] 6. Ana menü: Takım · Antrenman · Ayarlar (Lig/Arkadaş gizli, saha.html ile aynı)
- [ ] 7. Maç: faul, kart, ofsayt, devre arası/taraf değişimi, oyuncu değişikliği, duraklatma
- [ ] 8. Ses: düdük, tribün, spiker/yorumcu kayıtları ve stat anonsu (SAHA veritabanındaki kayıtlar)
- [ ] 9. Antrenman modları
- [ ] 10. Performans (M51): LOD, gölge kalitesi, düşük performans modu
## Şu an
Adım 2: adım senkronu. Ekran görüntüsü: /tmp/cek.sh <ad> <kare> --kam=kale|arka|yan (xvfb + gl_compatibility; vulkan yok).
## Notlar / kararlar
- AZAT (13 Ara 00:33): saha-futbol başka depo, ona karışılmaz.
- AZAT: "Yanında geliştir" — saha.html yayında kalır, Godot sürümü godot/ içinde büyür.
- Her ilerlemede ekran görüntüsü sohbete.
