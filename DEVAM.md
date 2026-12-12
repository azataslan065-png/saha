# Görev: SAHA'ya Godot 4.6 sürümü (godot/ klasörü) — saha.html ve mevcut APK yayında kalır
Repo: azataslan065-png/saha  Dal: wip/godot-saha  Başlangıç: 2026-12-13 00:35
Kaynak: godot/ denemesi (2026-12-12). Model ve animasyonlar: futbol-ligi/ortak/saha_ozel.glb (SAHA'nın kendi modeli).
APK: godot/ main'e alınınca "Godot deneme APK" iş akışı derler (sürüm etiketi godot-deneme). saha.html/android/ dokunulmaz.
## Adımlar
- [x] 1. Gölgeler: kale direk/üst direk temaslı gölge, ağ alpha scissor ile gölge, PSSM 3 dilim + bias; ekran görüntüsü
- [x] 2. Adım senkronu: animasyonların doğal hızını ölç, oynatma hızı = gerçek hız / doğal hız; yürüme klibi; BlendSpace1D (bekle-yürü-koş-depar); ayak kayması ölçümü
- [x] 3. Kamera: taç tarafında top ve oyuncular görünür; duran top kamerası
- [x] 4. Firebase (REST): takımlar, kadrolar, oyuncu adları, formalar SAHA veritabanından (test/ öneki)
- [ ] 5. Giriş ekranı (SAHA giriş görseli, dokun-başla, hesap menüsü) + bakım ekranı
- [ ] 6. Ana menü: Takım · Antrenman · Ayarlar (Lig/Arkadaş gizli, saha.html ile aynı)
- [ ] 7. Maç: faul, kart, ofsayt, devre arası/taraf değişimi, oyuncu değişikliği, duraklatma
- [ ] 8. Ses: düdük, tribün, spiker/yorumcu kayıtları ve stat anonsu (SAHA veritabanındaki kayıtlar)
- [ ] 9. Antrenman modları
- [ ] 10. Performans (M51): LOD, gölge kalitesi, düşük performans modu
## Şu an
Adım 5: giriş ekranı + bakım. (Adım 4: scripts/veri.gd; bu ortamdan Firebase'e erişim yok → yerel deneme --ornek ile araclar/ornek_veri.json; gerçek okuma telefonda doğrulanacak, tabela altındaki satır durumu gösterir.)

## Notlar / kararlar
- AZAT (13 Ara 00:33): saha-futbol başka depo, ona karışılmaz.
- AZAT: "Yanında geliştir" — saha.html yayında kalır, Godot sürümü godot/ içinde büyür.
- Her ilerlemede ekran görüntüsü sohbete.
- Adım 2 kök nedenleri: (a) Kosu animasyonunun doğal hızı 2,1 m/s, oyun 5,6–7,9 m/s istiyordu, tempo en çok 1,5x idi; (b) oynat() hızı hem play() hem speed_scale ile veriyordu → tempo hızın karesi.
- Çözüm: evre bükme (ayak yerdeyken tempo = hız/doğal hız, uçuşta tempo hedef adım sıklığına göre). IK ile adım uzatma bacak boyuna takıldı (≥5 m/s'de kötüleştirdi) → kapalı, TwoBoneIK3D kurulu duruyor.
- Adım 3 kök neden: yayın kamerası z=31'de, yani yakın taç çizgisinin (z=34) İÇİNDEYDİ → top o çizgide kameranın altında kalıyordu. Kamera tribüne (z≈39–44) alındı, yakın tribün kaldırıldı (yerine LED + duvar).
- Veri yolları (saha.html ile aynı): test/sahaVeri/activeDisplayLeague → leaguesMeta yedeği → test/sahaVeri/leagues/<lig>/teams (name, kitHome1/2, kitAway1/2, kitShortsHome/Away, squad.starting[{name,number,position}], formation), test/sahaFormalar/<tid> {ic:{a,b,sort}, dep:{...}}. Okuma için anonim oturum (refresh token user://oturum.cfg).
- Hızlar: koşu 5,0, depar 7,0, topla 4,5 / 6,3 m/s.
