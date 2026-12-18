# Görev: SAHA'nın motoru Three.js → Godot 4.6 (godot/ klasörü). saha.html'deki özellikler taşınınca SAHA APK'sı Godot'ya geçer (önce test, kök onayla).
Repo: azataslan065-png/saha  Dal: wip/godot-saha  Başlangıç: 2026-12-13 00:35
Kaynak: godot/ denemesi (2026-12-12). Model ve animasyonlar: futbol-ligi/ortak/saha_ozel.glb (SAHA'nın kendi modeli).
APK: godot/ main'e alınınca "Godot deneme APK" iş akışı derler (sürüm etiketi godot-deneme). saha.html/android/ dokunulmaz.
## Adımlar
- [x] 1. Gölgeler: kale direk/üst direk temaslı gölge, ağ alpha scissor ile gölge, PSSM 3 dilim + bias; ekran görüntüsü
- [x] 2. Adım senkronu: animasyonların doğal hızını ölç, oynatma hızı = gerçek hız / doğal hız; yürüme klibi; BlendSpace1D (bekle-yürü-koş-depar); ayak kayması ölçümü
- [x] 3. Kamera: taç tarafında top ve oyuncular görünür; duran top kamerası
- [x] 4. Firebase (REST): takımlar, kadrolar, oyuncu adları, formalar SAHA veritabanından (test/ öneki)
- [x] 5. Giriş ekranı (görsel, dokun-başla, isim/şifre girişi saha.html ile aynı hesap) + bakım (izinli kullanıcı) — zorunlu güncelleme 14. adıma (APK geçişi) bırakıldı
- [x] 6. Ana menü: Takım · Antrenman · Ayarlar (Lig/Arkadaş gizli, kodda duruyor — saha.html ile aynı)
- [x] 7. Takım: [x] 7a kadro düzenleme + diziliş (5, SAHA_SLOT sırası) + kaptan · [x] 7b forma (iç/dep: ana+ikinci renk, şort, 6 desen; sahaFormalar; sahada desen gölgelendiricisi) · [x] 7c-1 transfer (satın al + süzgeç, satışa çıkar/iptal, ilan tamamlama 5 sn döngü, başlangıç çıkar, piyasa akışı, kadro dışı listesi) · [x] 7c-2 açık artırma (teklif=ETag'li koşullu yazım, sonuçlandırma, ödeme tahsili; JS ile eşitlik testi araclar/artirma_testi.gd)
- [x] 8. Maç: saat+uzatma (durma×6, 44,5'te açıklanır, penaltı sonuçlanmadan devre bitmez), devre arası+taraf değişimi (yon_k), faul (yalnız kayarak müdahale teması + yapay zekâ kayması), kart (saha.html olasılıkları, DOGSO/SPA), penaltı, serbest vuruş+baraj, ofsayt (pas/şut anı, dolaylı serbest vuruş), oyuncu değişikliği (5 hak, ilk ölü topta), duraklatma, maç sonu ekranı, istatistik + olaylar (Puan Tablosu şeması, mac_sonucu()). Testler: --senaryo=penalti|serbest|ofsayt|kart|kayma|degisim, --ekran=duraklat|degisim|devre|macsonu, --oto --durum-yaz --ikinci-yari-otomatik
- [ ] 8b. VAR (gol ofsayt çizgisi, penaltı yeri, sınırdaki kırmızı, hakemin kaçırdığı olay), sakatlık, kondisyon, kaleci 8 sn kuralı
- [x] 9a. Ses: scripts/ses.gd — sentez sesleri saha.html parametreleriyle (düdük, vuruş, ağ, ooo, yuha, alkış, zil, tezahürat, tribün; assets/ses/sentez/*.wav, araclar/ses_uret.gd), olay tepkileri (olaySesi), maç önü/sonu, kayıtlı anlatım (liste.json, kayitSec LRU, 45 sn tekrar yok, tür aralığı, söz sırası/öncelik, diyalog, varyant, genel yorumcu Y kuralı, maç önü diyaloğu), isim kayıtları (_isimOlay), stat anonsu (anonsSes, gol anonsu), taraftar klipleri, menü müziği; Ayarlar: Ses/düzey/Spiker/Yorumcu/Müzik
- [ ] 9b. ONAY BEKLİYOR: m4a/webm kayıtların ogg kopyası (araclar/ses-ogg taslağı → futbol-ligi iş akışı). Onaya kadar bu kayıtlar Godot'ta sessiz geçer (ogg/mp3/wav olanlar çalar)
- [x] 10a. Antrenman: duran top/şut döngüsü (saha.html ANT_DRILLER: penalti, kurtaris, korner, serbest, sut — kur→vuruş→sonuç→1,6 sn sonra yeniden; rakipten yalnız kaleci), penaltı kuralı duranCalistir'den (isabet/kaleci gücü, insan atıcı sapmasız, kaleci 0,11-0,30 sn sonra atlar, kullanıcı kalecisinde çubuk yalnız dalış yönü), topHedefHiz (_hedef_hiz), menü kartları saha.html açıklamalarıyla. Test: --ant=<tur> --oto
- [x] 10b. Beceri/top sürme alıştırmaları (saha.html HRK: pasAlis, slalom, kapiAvi, hizSurus, topKoruma, hedefSut, kafa, savunma; en iyi skor user://hrk_eniyi.json; test sürücüsü _hrk_oto yalnız --oto). Kaleci saha.html modeline göre: tepki 0,12-0,36 sn, erişim 1,45+güç·0,5 (+plonjon), köşeye sert şut kaçışı (şut başına bir kez, _sut_no), çelme erişim/dalış/hıza bağlı. Faul düşme animasyonu adı düzeltildi (Faul_Dusme)
- [ ] 10c. Kontrol eğitimi (adım adım), korner paneli (köşe/atıcı seçimi), gelişim (gelisimAntrenman) — gelişim sistemi port edilince
- [ ] 11. Ayarlar (ses, oyun, görüntü, kontroller, oyun kolu)
- [ ] 12. Lig ve arkadaş maçı (gizli) + çevrimiçi maç + canlı izleme + Puan Tablosu'na sonuç yazma
- [ ] 13. Performans (M51): LOD, gölge kalitesi, düşük performans modu; teşhis kayıtları
- [ ] 14. SAHA APK'sını Godot'ya geçir (android/ yerine Godot dışa aktarımı, aynı paket adı) — önce test, kök onayla
## Şu an
Adım 11: ayarlar (saha.html AYAR: kamera, kontrol, oyun, grafik, ses ...). 9b kullanıcı onayı bekliyor.

## Notlar / kararlar
- AZAT (13 Ara 00:33): saha-futbol başka depo, ona karışılmaz.
- AZAT (13 Ara 01:00): "Değiştir dedim ya" → SAHA'nın motoru Godot'ya geçiyor. 01:02 "Önerileri yap": önce özellikler taşınır, sonra APK geçer (test → kök onayla). saha.html o güne kadar yayında.
- Her ilerlemede ekran görüntüsü sohbete.
- Adım 2 kök nedenleri: (a) Kosu animasyonunun doğal hızı 2,1 m/s, oyun 5,6–7,9 m/s istiyordu, tempo en çok 1,5x idi; (b) oynat() hızı hem play() hem speed_scale ile veriyordu → tempo hızın karesi.
- Çözüm: evre bükme (ayak yerdeyken tempo = hız/doğal hız, uçuşta tempo hedef adım sıklığına göre). IK ile adım uzatma bacak boyuna takıldı (≥5 m/s'de kötüleştirdi) → kapalı, TwoBoneIK3D kurulu duruyor.
- Adım 3 kök neden: yayın kamerası z=31'de, yani yakın taç çizgisinin (z=34) İÇİNDEYDİ → top o çizgide kameranın altında kalıyordu. Kamera tribüne (z≈39–44) alındı, yakın tribün kaldırıldı (yerine LED + duvar).
- Veri yolları (saha.html ile aynı): test/sahaVeri/activeDisplayLeague → leaguesMeta yedeği → test/sahaVeri/leagues/<lig>/teams (name, kitHome1/2, kitAway1/2, kitShortsHome/Away, squad.starting[{name,number,position}], formation), test/sahaFormalar/<tid> {ic:{a,b,sort}, dep:{...}}. Okuma için anonim oturum (refresh token user://oturum.cfg).
- Giriş (adım 5): profil = "v_" + tr küçük ad ([^a-z0-9çğıöşü]→_), userProfiles/<profil>.authEposta + şifre "SAHA·"+pw → Identity Toolkit signInWithPassword; kimlik/<uid> = {p, ts}; yenileme anahtarı user://oturum.cfg [k]. Bakım: globalConfig/maintenanceSaha (manualState/enabled/startAt/endAt) + bakimSahaIzinli/<profil> + allowedUsers. Giriş görseli: sahaGorunum/girisArkaplan, yedek assets/arayuz/giris.jpg.
- Menü (adım 6): kendi kadro = kullanicilar/<profil>/kadro{ilk11,yedek} → oyuncuHavuzu/<id>{ad,mevki,guc,hiz,sut,pas,kaptan}; SL = kullanicilar/<profil>/para; takım = takimId. Ayarlar user://ayarlar.cfg (fps, radar, kalite). HUD ⟲ = menüye dön.
- Yazma (7a): tek PATCH {DB}/test.json çok-yollu (saha.html fbDb.ref().update ile aynı). kadro/ilk11 her zaman 11 eleman ("" boş), yedek ≤7; dizilis; oyuncuHavuzu/<id>/kaptan = profil (tek kaptan). Maçta ilk11[i] → DIZILISLER[diz][i] (SAHA_SLOT sırası).
- Kadro eşitleme (7a eki): kadro/diziliş/kaptan değişince 1,2 sn sonra sahaVeri/leagues/<lig>/teams/<tid>/{squad,squadKaynak,squadGercek,formation} yazılır (saha.html sahaKadroTabloyaYaz). scripts/kadro_esitle.gd = saha.html ortak blok birebir; doğrulama: node araclar/esitle/calistir.js ile godot -s araclar/esitle_testi.gd çıktısı aynı (4 durum).
- Transfer (7c-1): satın al = tek PATCH (sahip, alisTs, alisFiyat, katilimKaybi, satista:false, maclar:null, macSayisi:0, puanToplam:0, para {.sv increment -fiyat}, harcamaKayit/<push>); satış ilanı satisIlan{fiyat,bitis(+1sa),sahip}; tamamlama sahibi yapar (para +, paraKanit{tur:satis,ref,tutar,ts:.sv}, kadrodan çıkar); en az 18 oyuncu kilidi; sahaTransferAkis push. Fiyat/katılım kaybı JS ile aynı (araclar/ekonomi_testi.gd).
- Forma (7b): sahaFormalar/<tid> = {ic:{a,b,desen,sort}, dep:{...}, sort, uid, ad, ts} (PUT), sıfırla = DELETE. Renk Arama Motoru (ortak.js sözlüğü) henüz yok: 14 hazır renk + serbest seçici.
- Hızlar: koşu 5,0, depar 7,0, topla 4,5 / 6,3 m/s.
