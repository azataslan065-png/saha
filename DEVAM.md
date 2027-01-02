SIRA: Toprak (Claude) (2 Ocak 2027, 03:13 İstanbul) · Skorbord eski boyunda, oyuncu değişikliği tam ekran; test APK'sı hazır (5ab7b44, SAHA.apk, 99 MB). AZAT'ın telefon denemesi bekleniyor. Sınama 201/201, nöbetçi temiz, Gemini ONAY, Groq ONAY. Yarım kod yok.

# Kalan işler (2 Oca 2027, AZAT: "Sana ait olanları bitir")
- **Kamera:** `--kam-olc` dört açıda 20.482 kare; yayın açısı hiç ters dönmüyor, kod değişmedi.
- **Eski SAHA karşılaştırması** (kaynak `test/saha.html`): eksik 3 kural taşındı: oyun alanı kuralı (`main.deg_uyumlu`, `mac_ekran._degisim_ciz`), taçtan doğrudan gol yok (`_tac_at` → `_dolayli`), rakibin yorgunluk değişikliği (`_rakip_degisim`). Web'e özgü kalan: canlı izleme sayfası (TV), teşhis paneli, maç özeti oynatıcısı. Hata: kalecisi atılan takımın kale vuruşu düzeltildi.
- **Parçalar:** `scripts/parca.gd` (bayrak direkleri tek çoklu ağ, yan hakem bayrağı, kart). VAR monitörünün kutu yedeği silindi.
- **Kumaş ve seyirci:** `futbolcu.gdshader` `kivrim_h`, `taraftar.gdshader` giysi/atkı/bere, `taraftar3d.gdshader`. Yakındayken çalışır.
- **Not:** ekran görüntüsünde "signal 4" çökmesi = eski Mesa önbelleği; `MESA_SHADER_CACHE_DIR` yeni klasöre verilir.

# Yeni skorbord (1-2 Oca 2027, AZAT)
- **Seçim:** tamamen yeni gövde; gol ve değişiklik 7. öneri; sarı/kırmızı kart, VAR, uzatma 3. öneri. Etiketlerin hepsi en solda. Baskı grafiği, maç çizgisi, simgeler ve seken top KALDIRILDI (AZAT 23:26, 23:49): geri koyma.
- **Kod:** `godot/scripts/skorbord.gd` (hud'un çocuğu; `hud.sb`). Oyun yalnız hud alanlarını yazar; `_hakem_kart(renk, p)` kart şeridini ve ağ olayını (`kr` + i, ad, no) gönderir. Eski `_tabela`, VAR bandı ve ekran ortasındaki kart dikdörtgeni kaldırıldı.
- **Sınama:** `hareket_test.gd` sonunda 18 skorbord kontrolü; görüntü için `--sahne=skorbord` (levha.jpg) ve `vid_skorbord`.

# v1.1.0 (1 Oca 2027, AZAT'ın 16:11 isteği)
- **İstek:** ad her yerde SAHA; giriş videosu takılması; Baskı bırakılınca şut çekilmesi; duran top hedef göstergesi ve taşınmamış özellikler; v1.1.0 arayüzü (pencereler dahil); AAA görüntü; bağımsız eleştirmen ve ikinci tur. Panodan: "Çak modelini ekle".
- **Biten:** ad/sürüm (APK adı SAHA.apk, paket kimliği aynı); `acilis.gd` (video bitince kurulum, `main._nefes`); `hud.baski_dugmesi`; `duran_hedef.gd` + `hedef_*.gdshader`; `degisim_sahne.gd` (çak, köşe penceresi, ana kamera değişmez); yeni tema (`tema.gd` B6/B7/B8 Barlow Condensed, `secim`, `Anahtar`), sol menü, kadro, ortak `_cerceve`/`_pencere`, HUD simgeleri; `bayrak.gdshader`; seyirci renk çeşitliliği.
- **Bulunan nedenler:** Mobil işleyicide ALPHA_SCISSOR_THRESHOLD değişken olunca seyirci siyah kalıyor, eşik sabit olmalı. Model Üretme AO dokuları bozuk gelebiliyor: yeni modelde `python3 godot/araclar/ao_duzelt.py`. Hareket/model değişirse `araclar/hareket_pisir.gd` yeniden çalışmalı.
- **Zayıf kalan:** yakın plan seyirci ve forma kumaşı; gerçek telefonda hız ölçülmedi; iki telefonla maç.

SIRA: Claude (1 Ocak 2027, 12:40 İstanbul) · sürüm 45 telefonda denendi; yarım kod YOK, yeni iş AZAT'tan istek gelince.

# SÜRÜM 45 TELEFON SONUCU (1 Oca 2027, 12:33)
- **AZAT:** "Oyunda lig ve mini turnuva kapalı durumda, yeni bir karar çıkmadı, çoklu cihaz denemesi yapılmadı, kalanlar geçti." Geçen: avantaj, ön sıra taraftarlar, baraj mankeni, antrenman seti.
- **Denenemeyen:** kupa töreni ve iki telefonla maç. Neden: menu.gd GIZLI lig ve arkadas sekmelerini kapatıyor; mini turnuva da Arkadaş sayfasının içinde. Kupa töreni yalnız otomatik sınamada (8 kontrol) çalıştı.
- **Groq (12:33, ortak-oyun #2, soru 8278042370):** yine RET. 1) Sekmeler gizli olduğu için kupaya ulaşılamıyor (doğru ama AZAT'ın kararı). 2) "sync" kelimesi yok, eşitleme kodu eksik (YANLIŞ: kod başka adlarla var). Gemini ONAY.
- **Karar (AZAT, panodan 1 Oca 12:44):** "Şimdilik beklesin". Lig ve Arkadaş sekmeleri kapalı kalıyor; kupa töreni ve iki telefonla maç beklemede. İstemeden açma, tekrar sorma.

# LİMİT DEVRİ (1 Oca 2027, 11:50)
- **İstenen iş (AZAT, 31 Ara 14:33):** "1. Lig bitince kupa kazanan bir takım olacağından eksikleri gider. 2. Taraftar setini uygula. 3. Baraj mankeni uygula. 4. Antrenman setini uygula. 5. Avantaj için gerekenleri uygula." Bütün akışı kontrol et, yalnız test dalı, foto+video ile bildir, sonunda yeni test APK'si.
- **Biten:** beşi de (ayrıntı aşağıda "Durum"). Kod `wip/godot-saha` 6da5093 (+ DEVAM kayıtları [skip ci]). APK 97 MB, `godot-deneme` sürümü (SAHA-Godot.apk). Nöbetçi 6/6 temiz. `--hareket-test` 153/153 (yerelde üç kez üst üste). Foto/video `/mnt/project-files/saha/kareler/45*`, Proje Panosu `ilerleme/saha` v18 (bütün adımlar bitti, Kütüphane'ye geçti) + `kutuphane/saha-1798792500000`. SAHA Grubu'na yazıldı. AZAT'a "İş bitti" raporu gitti.
- **Yarım kalan (kod değil, bekleyen):** (a) Groq cevabı: sürüm 45'e RET dedi ("kodu bulamadım, iki telefonla denenmedi"); kodun test dalındaki satırları ona yazıldı (ortak-oyun #2, yorum 8276999041), cevap gelmedi. Gemini ONAY verdi (yorum 8277012397). (b) AZAT'ın telefon denemesi yapılmadı. (c) İki gerçek telefonla çevrimiçi maç hiç denenmedi (kupa töreni ve avantajın konukta görünmesi yalnız kod yoluyla sınandı).
- **Değişen dosyalar:** `godot/main.gd` (avantaj, kupa kontrolü, baraj mankeni, antrenman seti parçaları, avantaj senaryosu), `godot/scripts/toren.gd` (kupa töreni), `godot/scripts/baglam.gd` (sampiyon() "lider" döner), `godot/scripts/stadyum.gd` (ön sıra taraftarları), yeni `godot/scripts/taraftar3d.gdshader`, `godot/scripts/hareket_test.gd` (+26 kontrol), `godot/scripts/sahne.gd` (kam_/vid_ sahneleri), `godot/araclar/insan_bak.gd`, `godot/araclar/denetim/nobetci.sh` (metin 153, zaman aşımı 420 sn).
- **Bulunan nedenler:** (1) GitHub nöbetçisi b79fdef'de bir kez kırmızıydı: avantaj sınamasında faul yapan oyuncu (dep[4]) topa 1,5 sn'de yetişip kapıyordu ve senaryoda savunma gerideydi (ofsayt). Düzeltme: faul yapan 1,8 sn topa uzanamaz, top en yakın arkadaşa yuvarlanır, senaryoda savunma önde; rakip lehine serbest vuruşta da avantaj bozulur. (2) Kupa sınaması oyuncular toplanmadan ölçüyordu; artık bekliyor. (3) GDScript'te aynı kapsamda aynı değişken adı (x0, tr, k, h) derlemeyi kırıyordu; ad değiştirildi. Derleme denetimi: `godot --headless --path . --check-only -s <dosya>`.
- **Sıradaki adım:** yeni iş başlatma. Groq'un cevabını ortak-oyun #2'de oku ve AZAT'a ilet; AZAT APK'yi telefonda denerse sonucu al. Köke geçiş yalnız Gemini + Groq onayı ve AZAT'ın izniyle (AZAT sürüm 44 için "Teste kalsın" dedi).
- **Kurallar:** aşağıdaki "AZAT'ın kuralları" bölümü geçerli; ayrıca her cevabın sonunda İlerleme sayfası https://claude.ai/artifact/P6FksGq3Pzg6LoYvKQTvV6 ve SAHA Grubu https://claude.ai/artifact/4bAZLaiojyoWAq35pmri9U bağlantıları; her ilerlemede foto + video (sohbete dosya olarak ve panoya).


# DEVİR ÖZETİ (önce burayı oku, ayrıntı aşağıdaki adımlarda)
**İş:** eski SAHA'yı (saha.html, Three.js) Godot 4.6.1'e taşımak. Klasör `godot/`, dal `wip/godot-saha`. Aynı oyun, aynı hesap ve veri; menü, düğme, pencere düzeni eski gibi. Taşıma bitti; şimdi AZAT'ın istekleri ve telefonda bulduğu hatalar.

## Durum
- Sürüm 45 (31 Ara–1 Oca, kod 6da5093, adım 45a–45e). AZAT'ın 31 Ara 14:33 isteği: "1. Lig bitince kupa kazanan bir takım olacağından eksikleri gider. 2. Taraftar setini uygula. 3. Baraj mankeni uygula. 4. Antrenman setini uygula. 5. Avantaj için gerekenleri uygula." Beşi de bitti, yarım kod YOK.
  - 45a kupa töreni: `toren.gd kupa_baslat/kupa_temizle/kupa_konuk`, `main.gd _kupa_kontrol` (Baglam.son → sonLigSampiyon/sonTurnuvaSampiyon; `baglam.gd sampiyon()` artık "lider" de döner). Podyum orta çizgide (PODYUM 0,0,8), kaptan kupayı sağ eline alır (BoneAttachment RightHand), h_kupa_kaldirma; takım podyum önünde; konuğa "tr.kp" ile gider.
  - 45b avantaj: `main.gd _avantaj_uygun/_avantaj_baslat/_avantaj_adim/_avt_kart_goster`, `_faul` → `_faul_karar(…, x, z, dus)`. 2,5 sn; top rakibe geçerse ya da rakip lehine duran top çıkarsa faul ilk yerinde; atak sürerse kart ilk duran topta/golden sonra. Ceza sahasında ve DOGSO'da avantaj yok. `set_meta("avantaj_yok")` sınama senaryolarında avantajı kapatır. Senaryo `--senaryo=avantaj`.
  - 45c taraftar seti: `stadyum.gd _on_sira_kur`, yeni `scripts/taraftar3d.gdshader`; yan tribünlerin alt katının en ön sırası (%55) üç boyutlu, 284 kişi, forma tarafın renginde, golde zıplar (coskula), düşük kalitede yok.
  - 45d baraj mankeni: `main.gd _manken_kur/_manken_adim/_manken_temizle`; serbest vuruş antrenmanında 4 manken, top çarpınca seker, "Barajda kaldı".
  - 45e antrenman seti: `main.gd _ant_parca/_hrk_koni(…, ad)/_ant_istasyon`; slalom direkleri, koridorda huni+disk, kenarda merdiven+engel+disk.
  - Oyunda artık 24 modelin 24'ü, 42 hareketin 41'i (kalan: çak).
  - Sınama: `--hareket-test` 153/153 (üç kez üst üste). Nöbetçi metni 153'e, zaman aşımı 420 sn'ye çıktı. Fotoğraf/video `/mnt/project-files/saha/kareler/45*`, panoda kayıtlar var.
  - APK (6da5093) 97 MB, godot-deneme sürümünde; nöbetçi 6/6 temiz. Denetçi: Gemini ONAY; Groq RET (kodu bulamadığını ve iki telefonla denenmediğini söyledi; test dalındaki satırlar ona yazıldı, yorum 8276999041, cevap bekleniyor). SAHA Grubu'na yazıldı. Sırada: AZAT'ın telefon denemesi.
- Son sürüm 44 (kod 5e2f974, adım 44a–44g): Model Üretme'nin SAHA modelleri ve hareketleri (model-uretme deposu, oyun-modelleri dalı) oyunda. Yarım kod YOK.
  - 44a: dokular inceltildi (81 MB → 14 MB), `godot/assets/yeni/{insan,nesne,hareket}`; hareket aktarıcı `scripts/insan.gd` (iskeletler arası, açılışta ~0,4 sn).
  - 44b: yeni hakem/yan hakem modeli, kulübe, tünel, kale, korner, VAR monitörü. 44c: 31 futbolcu hareketi maç anlarına bağlandı; kulübede gömülü ayak düzeldi (AZAT buldu). 44d: VAR monitöründe pozisyon canlı (AZAT istedi).
  - 44e: top toplayıcı (topu tutar, atar), sağlık ekibi ve sedye (`scripts/saglik.gd`), sakat topallar, berabere maç sonu tokalaşma. 44f: kameraman, foto muhabiri, güvenlik, su seti, dördüncü hakem ve değişiklik tabelası (`stadyum.gd _cevre`). 44g: vole, röveşata, aşırtma, dalarak kafa, kafayla uzaklaştırma, ayakla blok, topuk pas, omuz, fren dönüş, kaleci penaltı bekleyişi.
  - Oyunda 18 model, 39 hareket. Konmayanlar: kupa/podyum ve kupa kaldırma (oyunda kupa töreni yok; AZAT isterse), çak (çıkan oyuncu sahada görünmüyor), hakem avantaj hareketi (avantaj kuralı AZAT "Karar" yazınca), taraftar seti, baraj mankeni, antrenman seti (sırada).
- AZAT sürüm 44'ü telefonda denedi ve onayladı (31 Ara 14:43, "Saha denendi ve onaylandı"). AZAT'ın kararı (31 Ara 14:44): "Teste kalsın", köke geçilmeyecek. Köke/canlıya dokunma.
- Sınama: `--hareket-test` 127/127; nöbetçinin 6 bölümü (yeni "Yeni modeller ve hareketler" bölümü dahil) GitHub'da temiz.
- Fotoğraf/video: `/mnt/project-files/saha/kareler/44*` ve Proje Panosu (https://claude.ai/artifact/P6FksGq3Pzg6LoYvKQTvV6#saha, yazma kuralı `/mnt/project-files/ilerleme-sayfasi/TALIMAT.md`).
- Sürüm 43 telefon denemesi (29 Ara) başarılıydı. Denetçi: Gemini ONAY; Groq test sürümünde kalsın, canlı için iki gerçek telefonla çevrimiçi maç ve rakip ekranında parmakla kaydırma istiyor. Canlıya çıkış için ikisinin onayı + AZAT'ın izni gerekir.

## Sıradaki
1. (BİTTİ 29 Ara) Sürüm 43 telefon sonucu başarılı; Groq'a yazıldı, karar yukarıda. Groq'un kalan şartı için AZAT iki telefonla çevrimiçi maç yapmalı.
2. Sınanmadı: çevrimiçi rakip ekranında parmakla kaydırma; iki gerçek telefonla maç. Otomatik sınama için: duran_ag.gd konuk tarafına kaydırma kontrolü (dkam_test.gd kay() gibi) eklenebilir; iki cihaz kurulumu (sahte_firebase.py + iki Godot) depoda betik olarak YOK, nöbetçiye eklenmesi gerekir. 
3. (BİTTİ 31 Ara, sürüm 44) Model Üretme modelleri ve hareketleri eklendi; telefon denemesi AZAT onayladı; AZAT "Teste kalsın" dedi.
4. (BİTTİ 1 Oca, sürüm 45) kupa töreni, taraftar seti, baraj mankeni, antrenman seti, avantaj. AZAT'tan istek gelmeden yeni iş başlatma.
5. Bilinen küçükler: 10 dk'da ~3 kez top ~1 m sıçrar; maçta ~4 pas alıcısına ulaşmaz; yapay zekâ maçında şut az. Eski aksiyon: antrenmanda "gölge yarışı".

## AZAT'ın kuralları
- Türkçe, kısa, hatayı açıkça üstlen. Her cevabın sonunda: 💬 **SAHA Grubu:** https://claude.ai/artifact/4bAZLaiojyoWAq35pmri9U
- Köke ve canlıya onaysız ASLA dokunma; canlı SAHA hâlâ Three.js. `saha-futbol` ayrı iştir. Lig/Arkadaş sekmeleri o isteyene dek gizli. Avantaj kuralı AZAT'ın 31 Ara isteğiyle eklendi.
- Görsel denetim fotoğraflarını sohbete at. Var olan özelliği yeni fikir diye önerme. Logo/simge hep özgün kapak.
- Gemini ve Groq eşit denetçi, bütün görevler ortak, sürüm ikisinin onayıyla geçer; Groq öneri yapmaz. Denetçi yazışmaları grupta görünür.
- Her ilerlemede oyun içi fotoğraf VE video: hem ana sohbete dosya olarak hem Proje Panosu'na (30 Ara).
- Kamera: maçta seçilen açı kendiliğinden değişmez; TEK istisna kullanıcının kendi duran topu.
- Anahtar/şifre hiçbir yere yazılmaz; ortak-oyun deposuna AZAT'ın fotoğrafları konmaz.

## Araçlar
- Nöbetçi: `bash godot/araclar/denetim/nobetci.sh` (sunucusuz, `--ornek`). Her push'ta GitHub'da kendiliğinden; temiz geçmezse APK üretilmez.
- APK: `gh api -X POST repos/azataslan065-png/saha/actions/workflows/godot-apk.yml/dispatches -f ref=wip/godot-saha`; dosya `godot-deneme` sürümünde (REST ile al).
- Ekran fotoğrafı: `godot/araclar/betik/tv.sh <godot klasörü> <çıktı> <sahne,...>` (scripts/sahne.gd: dt_korner, dt_tac, kose1-4, tac_atis...). gl_compatibility ile çalışır, mobile yöntemi yerelde kilitleniyor. Bulut makinesinde Godot /home/claude/godotbin (AZAT 30 Ara onayladı); video için sahne.gd `vid_*` sahneleri + `--write-movie`, deneme sahnesi `araclar/insan_bak.gd`.
- Diğer betikler `godot/araclar/betik/` (içlerindeki /tmp/gt yolları eski makinenindir, uyarlanır; tohum verileri depoda YOK, gerekirse `--ornek` kullan).
- Denetçiye sorma: ortak-oyun deposu issue #2'ye "🟠 **Claude** · Gemini'ye soru ve Groq'a soru: [DENETİM RAPORU] ..." yorumu. Kör kod denetimi: ortak-oyun `denetim.yml` (örnek paket: betik/denetim_paketi_ornek.py).
- Grup sayfası (slug 1d10981d-e83c-4b09-844b-1616ec888177): `mesaj` koleksiyonu {kim,kime,metin,ts}; fotoğraf için metinde ayrı satırda "📷 <asset id>". AZAT'ın mesajı okununca okundu:true. Denetçi ve nöbetçi cevapları Gmail üzerinden kendiliğinden düşer.
- GTA (YALIKENT) deposunun kendi oturumu ve DEVAM.md'si var; oraya yalnız nöbetçi eklendi (kayıt 20809af), yarım iş yok.

---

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
- [x] 8b-1. Sakatlık + kondisyon (12b'de), kaleci topu elinde (göğüs hizası, rakip alamaz; kullanıcı kalecisi ceza sahasında yürür, Pas = elle atış, Şut = uzağa vuruş), 8 sn kuralı (son 3 sn geri sayım, aşınca rakibe en yakın köşeden korner)
- [x] 8c. Hakem (siyah) ve iki yan hakem (sarı, damalı bayrak): çapraz sistem konumlanma (1 sn yumuşatma, 5 m/1,5 m histerezis, yürüme/tempolu/depar), duran topta konumlar (korner/penaltı/barajlı serbest/kale vuruşu), yan hakem ofsayt çizgisinde (0,4 m ölü bölge); kol işareti modifier'ı (scripts/kol_poz.gd): kartta kol + kart, penaltıda noktayı gösterir, ofsaytta o yarının yan hakemi bayrak kaldırır, taçta bayrak önce havaya sonra hücum yönüne
- [x] 8d. Konum kaydı (30 Hz, 5 sn) + VAR: gol (golcü/asist pas anı fotoğrafı, ofsayt ya da <0,6 m incelenir; 15 sn içinde kaçırılan faul), penaltı yeri hatası, sınırdaki kırmızı (iptalde sarı), hakemin uzakta kaçırdığı ihlal; fazlar bekle → hakem monitöre → tekrar (ofsaytta pas anı + mavi/kırmızı çizgi, diğerlerinde yarı hızda) → karar bandı; Ayarlar > VAR. Gol tekrarı (son 3,3 sn 0,4 hızda, Pas/Şut ile geçilir; Ayarlar > Gol tekrarı). Not: görünüm eşlemesinde (13b) saha.html'in 3 bölmeli VAR yayın ekranı ve tören sahnesi ele alınacak
- [x] 9a. Ses: scripts/ses.gd — sentez sesleri saha.html parametreleriyle (düdük, vuruş, ağ, ooo, yuha, alkış, zil, tezahürat, tribün; assets/ses/sentez/*.wav, araclar/ses_uret.gd), olay tepkileri (olaySesi), maç önü/sonu, kayıtlı anlatım (liste.json, kayitSec LRU, 45 sn tekrar yok, tür aralığı, söz sırası/öncelik, diyalog, varyant, genel yorumcu Y kuralı, maç önü diyaloğu), isim kayıtları (_isimOlay), stat anonsu (anonsSes, gol anonsu), taraftar klipleri, menü müziği; Ayarlar: Ses/düzey/Spiker/Yorumcu/Müzik
- [x] 9b. m4a/webm kayıtların ogg kopyası — kullanıcı onayı 2026-12-19; futbol-ligi .github/workflows/ses-ogg.yml (yalnız TEST), ilk çalıştırma 233 dosya, hata 0
- [x] 10a. Antrenman: duran top/şut döngüsü (saha.html ANT_DRILLER: penalti, kurtaris, korner, serbest, sut — kur→vuruş→sonuç→1,6 sn sonra yeniden; rakipten yalnız kaleci), penaltı kuralı duranCalistir'den (isabet/kaleci gücü, insan atıcı sapmasız, kaleci 0,11-0,30 sn sonra atlar, kullanıcı kalecisinde çubuk yalnız dalış yönü), topHedefHiz (_hedef_hiz), menü kartları saha.html açıklamalarıyla. Test: --ant=<tur> --oto
- [x] 10b. Beceri/top sürme alıştırmaları (saha.html HRK: pasAlis, slalom, kapiAvi, hizSurus, topKoruma, hedefSut, kafa, savunma; en iyi skor user://hrk_eniyi.json; test sürücüsü _hrk_oto yalnız --oto). Kaleci saha.html modeline göre: tepki 0,12-0,36 sn, erişim 1,45+güç·0,5 (+plonjon), köşeye sert şut kaçışı (şut başına bir kez, _sut_no), çelme erişim/dalış/hıza bağlı. Faul düşme animasyonu adı düzeltildi (Faul_Dusme)
- [x] 10c. Kontrol eğitimi (adım adım), korner paneli (köşe/atıcı seçimi), gelişim (gelisimAntrenman) — gelişim sistemi port edilince — BİTTİ (eğitim, hava topu/kafa/blok, korner varyasyonları, baraj)
- [x] 11. Ayarlar (saha.html sayAyarCiz bölümleri): Ses (genel, efekt, spiker/yorumcu, anlatım sıklığı, spiker düzeyi, menü tuş sesi, müzik), Maç (zorluk=rakip hızı hiz_kat + şut sapması, kamera Yayın/Yakın/Arkadan/Kuşbakışı, kontrol yardımı tam/yarı/manuel, rakip dizilişi, takım ağırlığı, başlangıç baskısı, forma tercihleri, dinamik zorluk + user://gecmis.json), Dokunmatik (hassasiyet, parlaklık, boyut), konsol kolu varsayılan eşleme, Görüntü (grafik, yazı boyutu, radar, FPS), Hesap. Test: --ayar=anahtar=değer
- [x] 11b-1. Beraberlikte penaltı atışları (Ayarlar > Penaltı atışları: kapalı/arkadaş/rastgele/ikisi; 5'er atış, erken bitiş, sudden death, atıcı şut gücü sırası, rakip atarken kaleci sende; atış tablosu; maç sonunda "Penaltılar X - Y"; atışlar istatistiğe yazılmaz)
- [x] 11b-2. Hava durumu (Ayarlar > Görüntü > Hava; gündüz/akşam/gece (varsayılan)/sisli/yağmurlu/karlı): gökyüzü, sis, ışık; yağmur damlaları + ıslak parlak çim + yağmur sesi; kar taneleri + lekeli karlı zemin + turuncu top. (Maç içinde kademeli hava değişimi ve lig maçının havası adım 12 ile)
- [x] 11b-3. Oyuncu talimatları (Ayarlar > Maç > Oyuncu talimatları sayfası; savunma: bindir/geride, orta: kutuya/geride, hücum: derin/arkaya; dizilişteki sıraya uygulanır, topsuz konumlanmada)
- [x] 11b-5. Geri bildirim (Ayarlar > Hesap > Geri bildirim gönder: Hata/Öneri/Diğer + mesaj → sahaVeri/leagues/<lig>/feedback, sürüm/cihaz teşhisi; kendi geri bildirimlerim + yönetici yanıtları; fotoğraf/video eki sonra) ve kontrol yerleşimi (Ayarlar > Dokunmatik > Kontrol yerleşimini düzenle: joystick ve düğmeler sürüklenir, ekran oranı olarak dokDuzen'e kaydedilir; Sıfırla/Vazgeç/Kaydet)
- [x] 11b-6. Kol tuş ataması (Ayarlar > Dokunmatik > Kol tuşlarını ata: eyleme dokun → koldaki tuşa bas; çakışan atama kaldırılır; varsayılan saha.html gibi A pas, B şut, LB değiştir, RT koş, Start duraklat, Back kamera)
- [x] 11c. KONTROL SETİ BİREBİR (yapıldı: 5 düğme saha.html #tbtns yerleşimiyle; Şut/Baskı, Pas/Kaleci, Müdahale/Çalım, Kay/Ara pas, Koş; şut kaydırma türleri aşırtma/plase/kontrollü; çalım (roulette/topuk/makas, rakibi geçme şansı); ayakta müdahale; ara pas; kaleciyi öne çıkar; otomatik kontrol geçişi (en yakın, 2,4 m / 3 m eşik, pas yoldayken alıcı); dokunmatik Değiş düğmesi kalktı (Q / kol LB); klavye J/K/L/Q/Shift; kol X müdahale, Y kay). ESKİ PLAN: (saha.html tb-*): 5 dokunmatik düğme — Şut/Baskı (bırakırken kaydırma: yukarı aşırtma, yana plase, aşağı kontrollü), Koş, Pas/Kaleci (kaleciyi öne çıkar), Müdahale/Çalım (ayakta müdahale; top bizdeyken çalım), Kay/Ara pas (top takımdayken savunma arkasına pas); kol eylemleri de buna göre (araPas, uzunPas, mudahale, kay, beceri, asirtma, plase, kaleci, baskiSeviye, gec)
- [x] 11b. Hava + hava değişimi (kademeli geçiş + HAVA_FIZIK top/koşu/pas/kaleci etkisi 2026-12-19), VAR, gol tekrarı, beraberlikte penaltı, oyuncu talimatları, kontrol yerleşimi düzenleme, kol tuş ataması, geri bildirim, maç içi kamera düğmesi — ilgili özelliklerle
- [x] 12a. Oyuncu nitelikleri ve gelişim (saha.html nitelikAta birebir: güç → g01; hız, ivme, şut gücü/isabeti, pas hatası, sürme/kapma yarışı, kayma, kalecilik, penaltı, kafa; mevki uyumu, takım uyumu, haftalık form (FNV, isoHafta JS ile aynı çıktı doğrulandı), gelişim bonusu (globalAdminSettings/sahaGelisim). Maç sonu oyuncu başına XP (en çok 60; antrenman/serbest maçta yok), antrenman başarısı +3 (günde 60). Kadro listesinde etkin güç + form oku + gelişim artısı)
- [x] 12b. Moral (lig fikstüründen son 5 sonuç tabanı, golle +0,18/+0,26 eşitleyen, -0,22 yiyen, tabana dönüş; nitelikler ±%5), kaptan bandı (sol kolda sarı bant, sahadayken pas/şut ×1,02), kondisyon (hıza bağlı sürekli eğri, uçlar saha.html ile aynı; ölçüm: forvet ~55, orta ~70, defans ~95 bitiriyor), kondisyon hız çarpanı 0,74-1, sakatlık (faulde %3,5 / sert %12, yorgunda +%3; topallama ×0,55; uygun yedekle otomatik değişiklik), maçlar arası yorgunluk (oyuncuHavuzu/<id>/yorgun, saatte +6, en az 55), HUD kondisyon/değişiklik/moral kutusu
- [x] 13b. GÖRÜNÜM EŞLEMESİ (kullanıcı kararı 2026-12-18): yalnız motor değişiyor; tüm özellik ve veriler aktarıldıktan sonra menü düzeni, düğmeler, açılır pencereler (pop-up), HUD ve ekranlar saha.html'deki ESKİ görünüm ve düzenle birebir olacak (renk, yerleşim, sekme sırası, metinler). APK geçişinden (14) önce yapılır. — BİTTİ: menüler, 5 stat (assets/stad, scripts/stadyum.gd), maç öncesi (mac_oncesi.gd), tören + kadro tanıtımı (toren.gd), skorbord/radar/isim/DENGE (hud.gd), duraklatma/devre/maç sonu (mac_ekran.gd)
- [x] 12-1. Çevrimiçi altyapı + arkadaş maçı (gizli sekme): scripts/canli.gd (Firebase REST akışı SSE + tek bağlantılı yazıcı, hatta en çok bir paket), sahaOdalar/Saha-XXXX oda şeması saha.html ile aynı (kur/gir/başlat/çık, simHost), yöneten cihaz fizik + ~12/sn net/durum (a,b,top,sA,sB,dv,sa,k1,k2,duran,h,gk,lb,vb,tk,bitti), konuk net/girdi (x,y,kos,sut, eylem SAYAÇLARI c{sb,sr,pas,ara,mud,kay,bec,deg}, st) + uyarlanır tampon (saat farkı kayan minimum, %90 + 70 ms, 110-380) ve ara değer; konuk başlama vuruşu/duran top kullanır (8 sn kullanmazsa yapay zekâ); maç sonu son{sA,sB,pen}. Test: araclar/sahte_firebase.py (REST + akış + ETag) ile iki Godot örneği: kickoff, gol 1-0 iki cihazda, maç sonu doğrulandı
- [x] 12-2. Lig lobisi (sahaOdalar/Lig-<maçId>, iki gerçek kullanıcı, bekleme ekranı) + Puan Tablosu'na sonuç (yöneten cihaz yazar) + maç geçmişi / takım uyumu + canlı izleme
- [x] 13. Performans (M51): LOD, gölge kalitesi, düşük performans modu; teşhis kayıtları — BİTTİ (kod): çözünürlük ölçeği, taraftar yoğunluğu, otomatik kalite, saha_perf teşhisi; M51 ölçümü kullanıcıdan bekleniyor
- [ ] 14. SAHA APK'sını Godot'ya geçir (android/ yerine Godot dışa aktarımı, aynı paket adı) — önce test, kök onayla
## Şu an
2026-12-24: 1-13c bitti, deneme APK'sı (com.azat.sahagodot, sabit deneme imzası) gönderildi. Kalan: adım 14 — KULLANICI ONAYI gerekir.
Yayına geçiş (onaydan sonra): project.godot config/kanal="kok" (veritabanı öneki "" olur), export_presets paket adı = android/app'teki asıl SAHA paketi, asıl imza (.github/apk/anahtar.js), sürüm kodu 1000+N, release "apk" + surum.json zorunlu; saha.html APK işi (apk.yml) durdurulur.
EKSİKLER (27 Ara denetimi): giriş, modeller, menü ve maç eksikleri TAŞINDI. Yeni dosyalar: menu_ek.gd, menu_kol.gd, kol_menu.gd, renk_motoru.gd, uyari.gd, ag_ekran.gd, mac_veri.gd, baglam.gd.
- mac_veri.gd: OYIST, ısı/şut haritası, olay kaydı, sahaHavuzIstatYaz (maç sayısı, puan, sarı birikimi, ceza, sakatlık), özet + VAR kaydı (saha.html ozetCoz ile açıldı: /tmp/ozetkok.py, /tmp/gt/ozet_dogrula.js), maç sonu arka plan oynatma.
- Sınama: --lig-gir + --mv-test (iki cihaz), --kol-test, --no-test, --ek=<ekran>, --son-test, --ag-ekran-test, --klip-test.
- KÖKTE BİLEREK OLMAYAN: leagues/{lig}/maintenance (yok sayılır), sw-* gizli düğmeler, mod 'iki' (yalnız online).
- İzleyici sayfaları (?izle=1, ?ozet=1, ?var=) Puan Tablosu çerçevesinde açılır; canlı Godot'ya geçse de web'de saha.html kalmalı.
- Gemini denetimi: 1. ve 2. tur RET (4 bölüm); 2. turun maddeleri adım 21a-21f ile yapıldı, 3. tur saha/cevap/*-tur3.md; paket: araclar/gemini/. ONAY gelmeden "tamam" denmez.
- Tartışma odası: ortak-oyun deposu issue #2 "Tartışma: SAHA"; araclar/gemini/gem_sor.sh "<metin>" ile Gemini 30 sn'de cevaplar. AZAT'ın "[KARAR]" mesajları iş listesidir.
- Yönetici özel görünümü olan oyuncular eski modelle kalır (ayarlar o ağ üzerinde hesaplanıyor).
Adım 16: özel oyuncu görünümü (ozel.gd, ozel_deform.gd), video okuma/yazma (medya.gd: Android'de MediaMetadataRetriever/MediaCodec, bilgisayarda ffmpeg), gol klibi (klip.gd), bant gol animasyonu (led_gol.gd), Arkadaş (arkadas.gd, arkadas_sayfa.gd), rövanş. Sanal Android sınaması: godot-sinama.yml (araclar/sinama.txt sayısını artırıp gönder), sonuç release godot-sinama/sinama.tgz.
Adım 15 (25 Ara): açılış videosu (acilis.tscn), SAHA simgesi, giriş→menü parlaması, kaydırma (--kaydir-test), tünel/kulübe +z (kamera tarafı), tekrar geçişi (scripts/gecis.gd, 6 tasarım, --gecis=N; AZAT 5'i seçti: PES 2019 havasında altıgen süpürme, TIP=5; logo ve yazı YOK), Tekrarı Geç, top toplayıcılar, üç bölmeli VAR yayını, çevrimiçi maç öncesi + törenler, maça geri dönüş (--geri-don; iki örnekte XDG_DATA_HOME ayrı olmalı).
Görüntü testi: mesa-vulkan-drivers (lavapipe) ile `--rendering-method mobile` telefonla aynı renkleri verir; gl_compatibility renkleri yanıltır.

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

27 Ara akşam (adım 23): AZAT'ın bildirdiği hatalar GERÇEK DOKUNUŞLU botla (scripts/bot.gd, --bot=kadro | --bot=mac, --giris-bot) bulundu, düzeldi. Doğrudan fonksiyon çağırarak sınama yetmez; menü/kadro değişince bot çalıştırılır.
Tartışma: "SAHA Grubu" https://claude.ai/artifact/4bAZLaiojyoWAq35pmri9U (koleksiyonlar: mesaj, aksiyon). Link her cevapta sohbete bırakılır.
Gemini 4. tur: online ONAY; hesap, takım, maç RET. Kalan (maç): stadyum dev ekranında canlı kamera, maç özeti video indirme, ofsayt tekrarında donma + mesafe bandı.

27 Ara 19:10 (adım 26): AZAT'ın gruptan bildirdiği 3 hata düzeldi: kaleci gövdesi topa dönük (_gk_bak, _yon_kosu; ölçüm --gk-olc: eskiden %25 yan/ters, şimdi %0), "Maça Gir" ve tünelden santraya yayın geçişi (gecisle, toren._santraya), hava sesi yalnız sahadayken (ses.yagmur_izin; maçtan sonra menüde de çalıyordu). Şablon kaydedince sayfa başa atlamıyor (_kay_kur).
Grup: Gemini ve Groq her soruda bu dalın güncel kodunda kendileri arar (ortak-oyun gemini/oyun.py), öneri ayrıca "oyunda var mı" diye denetlenir (groq.denet). Ekranlar araclar/ekran, liste araclar/gemini/ozellikler.md: özellik ya da ekran değişince güncelle (araclar/gemini/ekran_topla.sh).
Gemini 5. tur ücretsiz günlük hakka takıldı (paketler 200 bin token). Sıradaki tur küçük paketle: yalnız fark + önceki RET maddeleri.

27 Ara 20:20 (adım 28): AZAT videosu: (1) maç içinde kamera dönüyordu: santra yayın kamerasıyla başlayıp seçilen açıya kayıyordu; kamera saha.html ile birebir yazıldı (_kamera, _duran_kamera yalnız korner/penaltı/serbest). (2) KURAL: geçiş animasyonu YALNIZ pozisyon tekrarı ve VAR'da; maç başı, tünel ve törende YOK (adım 26'da yanlış eklenmişti).
Maç kuralları kök ile eşlendi: geri pas, kaleci çıkışı/açı kapatma/şut öngörüsü, baraj 7 m, kale vuruşunda rakip ceza sahası dışında, penaltıda savunan kullanıcı kaleci, korner oranları, duran top yerleri, pasör topu 1,6 sn geri alamaz.
KALAN BÜYÜK İŞ (adım 29): maçın yapay zekâsı ve hareketi Godot'ta SADELEŞTİRİLMİŞ. Birebir taşınacak: aiVurus (şimdi _topla_karar), aiHedef (_bolge), destekSec/engelSec/engelHedef, hızlar (insan 5,6-8,9 · kovalayan 8,6-9,1 · topsuz 6-7 m/sn), ivme modeli, topluHizCarpan/baskiHizCarpan, topKontrol dokunuş ritmi ve ilk dokunuş, kondisyonIsle bayrakları. Kaynak: Gemini saha/cevap/kural1..3-tur1.md. Sonra Gemini kural 2. turu.

## (27 Ara 21:15) Adım 29-30 bitti, sırada adım 31: GÖRÜNTÜ HATTI (AZAT: AAA)
- Adım 29 oynanış köke eşlendi: scripts/oynanis.gd; ölçüm `--demo --oyn-olc=180`; kök ölçümü /tmp/sim/kok_olc.py (saha_yz.html).
- Adım 30 temalar: araclar/tema/{kahraman.gd,giris.py,menu.py} → assets/arayuz/{giris,menu}.jpg. Yöneticinin panelden yüklediği görsel varsa o öne geçer.
- Adım 31 plan: Poly Haven (CC0; dl.polyhaven.org açık) HDRI gökyüzleri (kloofendal_48d_partly_cloudy_puresky, belfast_sunset_puresky, kloppenheim_02_puresky, kloofendal_overcast_puresky, overcast_soil_puresky); çim: bakış yönüne bağlı şerit, bıçak dokusu, normal/roughness; PBR beton/kumaş/ten; projektör ışıkları ve çoklu gölge; AgX ton eşleme, bloom, sis, SSAO/SSR/TAA/hareket bulanıklığı yalnız Forward+ (kalite "Ultra", user:// override + çökme koruması), telefonda Mobile kademeleri; tribün/seyirci yeniden (en zayıf yer). Sonra ayrı denetçi ajan + ikinci tur + APK + zayıflık listesi.
- Referans kareler: /tmp/ref1.jpg, /tmp/ref_gok.jpg; "önce" karesi /tmp/once.jpg; araç /tmp/kareler.sh, `--kam=x,y,z,hx,hy,hz,fov --hudsuz`.

## (27 Ara 23:25) Adım 31-32 bitti
- 31: AAA görüntü hattı (scripts/gorunum.gd; ayrıntı orada). 32: çıkış: `_mactan_cik` her şeyi sıfırlar (mac_no, `_macta_sonra`, ses `_sonra`/`_ort`), `kapat()`, `veri.hemen_yaz` (ana döngüden bağımsız çevrimdışı yazımı), arka planda duraklatma. Test: `--cikis-test`, `--cikis-kapat=kapat|cikis|arka`. Maç akışına bekleyen zamanlayıcı eklerken `_macta_sonra` kullan.
- Fotoğraf: panel kırpmaz (futbol-ligi/test/admin.html), `T.ark_sigdir`. KARAR: ikon/logo hep orijinal kapak (saha-icon), sahaGorunum/logo kullanılmaz.
- Kalan: gerçek telefonda hız ölçümü (Yüksek, eskisinin ~2 katı iş; otoKalite çözünürlüğü düşürür), Ultra Android'de denenmedi, kamera deliği tarafındaki siyah şerit, Gemini'nin tam görüntü+oynanış turu, antrenman gölge yarışı.

## (28 Ara 01:00) Adım 33: tam kapanış, kademeli grafik, kamera kilidi
- Üst çubuk güç düğmesi = uygulamayı kapatır (`kapat()`), hesaptan çıkış Ayarlar > Hesap. `ses.kapan()` müzik dahil susturur; arka planda ana ses kısılır.
- Mobilde 60 fps sınırı. `gorunum.KAD` basamakları (çözünürlük + MSAA) — ışık/doku/tribün değişmez; `--kad=N` test. Yük ölçümü `--hiz-olc` (GPU süresi, taban dönüşümlü), işlemci `--cpu-olc`. Oranlar: msaa2 %72, 0,85 çözünürlük %80, FSR yalnız Forward+.
- KARAR: maçta kamera seçilen açıdan çıkmaz; atıcı arkası yalnız penaltı ve antrenman. Ölçüm `--kam-olc`. Kamera düğmesi kısa dokunuş ister.

## (28 Ara) Adım 34: OYNANIŞ DENETİMİ
- Araçlar: `--denet=SN` (scripts/denet.gd, yapay zekâ maçı: hata + istatistik), `--insan-test` (çubuk/düğme; SR, SUTT), özet /tmp/gt/swo.py. Kök kıyas: 100 sn'de ~2,4 şut (küçük örnek), %80 pas.
- Düzelenler: kullanıcının kale vuruşu kilitleniyordu; "Arkadan" açısında çubuk ekrana uymuyordu (`_cubuk`); kullanıcı pası çubuk yönüne (46° → 11°); animasyon titremesi (900 sn'de 2014 → ~10); topun ayağa ışınlanması; son bölgede kaleye yönelme, koşuya pas (`_kosuya`, kosuUst), rakip yarıda gelişigüzel uzaklaştırma yok; kaleci uzak şut/gövde payı; 12 sn dokunulmayan duran top kendiliğinden kullanılır; konukta Arkadan kamera yönü.

## (28 Ara) Adım 35: DURAN TOP KİLİDİ + BAŞLANGIÇ KAMERASI
- Neden: duran topta "oyuncu değiştir" kontrolü atıcıdan ayırıyordu (Pas/Şut boşa); atıcı oyundan çıkarsa kimse kullanmıyordu; konuğun duran topunda durum "oyun"a dönmüyordu; atıcı 9 sn yürüyordu; geniş açıda yakın köşedeki kornerci düğmelerin altındaydı.
- Çözüm: `_duran_bekci` (atıcı yenileme, kontrol kilidi, 18 sn üst sınır), `_duran_kullan` (kullanıcı/konuk/bekçi ortak), 9 sn boşta kalırsa pas, 2 sn sonra ipucu, `_atici_yer` en çok 24 m, `_kadraj` (taç/korner).
- Kamera: her maç Ayarlar'daki açıyla başlar (varsayılan Yayın); maç içi düğme yalnız o maç (`_kam_mac`); `kamSurum` ile eski kayıt bir kez Yayın'a döner.
- Test: `--duran-test` (/tmp/gt/duran.sh; 72 durum, kilit 11 → 0), `--duran-ag` (iki cihaz).

## (28 Ara) Adım 36: DOKUNUŞ GEÇMESİ + KÖR DENETİM
- Neden: gizli hud dokunuş alıyordu; törendeki "Geç" kamera/duraklat düğmelerinin üstünde → maç başı ve 2. yarıda açı değişiyordu. Duraklayınca çubuk/Şut/Koş takılı kalıyordu.
- Çözüm: hud.acik_mi() (yalnız maç ekranı öndeyken basılır), hud.birak() (duraklama, görünürlük, odak kaybı, panel ve tören bitişi). Başlama düdüğü bir kez (`_baslama_vurusu(b, duduk)`).
- Test: `--dokun-test` (/tmp/gt/dokun.sh; gerçek dokunuş, 16 kontrol: 14 hata → 0). Yeni bir üst ekran eklenince buraya da eklenir.
- Kör denetim: ortak-oyun `denetim.yml` (paket JSON: istek + tam kod parçaları). Tuzaklı kopya YALNIZ pakette; bu depoya yazılmaz. Karar: en az 2/3 tuzak bulamayanın onayı sayılmaz.
- Grup otomatik: grup/index.html GitHub bildirim e-postasını (Gmail, tek konu) 30 sn'de bir izler, cevabı `mesaj/e<gmailId>` olarak yazar. Gemini/Groq cevabını elle yazarken DE aynı kimliği kullan (yoksa çift düşer).

## (28 Ara) Adım 37: GÖRÜNTÜLÜ DENETİM
- Akış: denetim.yml (kod paketi) → bulgularda "goruntu" (sahne adı) → aynı iddialar birleştirilir → `godot/araclar/denetim/sahne.sh <klasör> <ad,ad>` (scripts/sahne.gd; jpg + durum.json) → araclar/delil'e commit + gruba upload_asset → aynı iş akışına `delil` listesiyle ikinci paket (iddia, kim, sahne, url, ornek, durum, medya) → Gemini hükmü fotoğrafıyla gruba kendiliğinden düşer.
- `ornek` (doğru görünüm fotoğrafı) ZORUNLU sayılır: örneksiz, yakın kameraya "geniş açı" dedi; örnekle doğru bildi. Tuzak fotoğraf `sessiz: true` ile gönderilir, gruba yazılmaz.
- Groq (gpt-oss-120b) görüntü göremez. Gemini ücretsiz hakkı günlük dolabiliyor (429): sahne sayısını az tut, aynı iddiayı bir kez sor.

## (28 Ara) Adım 38: EKRAN KİLİDİ + TRİBÜN KAMERASI
- Kök neden: `_notification` ağaçta dolaşırken `add_child` reddedilir ("Parent node is busy"); oyun duraklıyor, `mac_katman` hiç eklenmiyordu. KURAL: bildirim içinde ekran açma, `call_deferred` kullan. Godot 4.6 Vulkan'da PAUSED/RESUMED ikişer kez gelir.
- `_arka_uygun`, `_arka_panel`; bakim.gd'de duraklatma bekçisi; çevrimiçi: `hizmet.ek_yaz` + `ag_ek.arka_kaydi` (rakip hemen görür). Geri tuşu da ertelendi.
- Kamera: `_tribun_ustu` (5 stadyum ölçümü `--tribun-olc`), `_kadraj` yalnız yükselir; top yakın çizgideyken bakış içeri kayar.
- Test: `--yasam-test` (/tmp/gt/yasam.sh, 15 kontrol), `--yasam-ag` (iki cihaz). Sanal telefon: `.github/workflows/godot-emu.yml` (araclar/emu değişince kendiliğinden; çıktı sürüm `godot-emu`, REST ile alınır; çok yavaş, ekran görüntüsü siyah, günlüğe bakılır).
- Denetim paketine "KAPANMIŞ konular, yazma" listesi eklenir.

## KURAL: "limit" komutu (yalnız tek kelimelik mesaj)
Ayrıntı: CLAUDE.md. Devir iki yönlü: Claude ↔ Claude Duet; dosyanın başına SIRA satırı yazılır.

## (28 Ara) Adım 39: TAÇTA KAMERA TRİBÜNE DÖNÜYORDU (kök neden)
- Neden: top.gd adim(): `out_oldu` sinyali topu noktaya koyuyor, aynı karede `position = p; hiz = v` geri yazıyordu. Görünmeyen top tribünde 73 m'ye uçuyor, kamera (`_kam_bakz`, `_kadraj`) izliyordu. Adım 35/38 düzeltmeleri yalnız belirtiydi.
- Çözüm: top.gd'de sinyal topu taşıdıysa erken dönüş; `_kamera`da tp ve `_kadraj` noktası saha içine sınırlı; bakış kameranın altına inemez.
- Test: `--kam-tara` (araclar/denetim/kamtara.sh; top GERÇEKTEN dışarı vurulur). Eski kod: binlerce hatalı kare; yeni: 0. Kural: duran top testi `_out_oldu`yu doğrudan çağırmasın.
- Denetim kuralı: Gemini ve Groq eşit denetçi, bütün görevler ortak, sürüm için İKİSİNİN onayı gerekir. Groq öneri yapmaz.
- KALAN: duran.sh, reg.sh, dokun.sh, bot.sh; ekran fotoğrafı (sahne `tac_vurus`; önbellek boşsa Godot görüntülü açılışta kilitleniyor, tv.sh dolu önbellekle açar); iki denetçi onayı; APK (godot-apk.yml).
- Testler (adım 39): kam-tara 0, duran 0/72, dokun 0, yasam 0, reg 26 temiz, bot mac 15/0.

## (28 Ara) Adım 40: KALICI DENETİM DÜZENİ
- Nöbetçi: `godot/araclar/denetim/nobetci.sh` + `.github/workflows/godot-nobetci.yml` (her push'ta; ücretsiz). Dışarı vuruşlar + 4 kamerada doğal maç + 72 duran top + dokunuş + ekran kilidi. godot-apk.yml buna bağlı: temiz geçmeden APK yok. Eski hatalı top.gd'yi doğal maçta yakaladı. KURAL: AZAT'ın bulduğu her hata için önce nöbetçiye onu yakalayan sınama eklenir.
- Rapor süzgeci (ortak-oyun gemini/denetim.py): satır kodda aranır, `kanit` zorunlu, diğer denetçi çürütür; yalnız ayakta kalan yazılır. `sessiz: true` = tuzaklı sınav. Sınav: hatalı kodda Gemini buldu + Groq doğruladı; temiz kodda 0 yanlış madde.
- Nöbetçi raporu: saha deposu issue #1 → Gmail → SAHA Grubu (kim: Nöbetçi).
- Sürüm 39: Gemini ONAY; Groq RET (önce konuk ekranı: denendi, 4.200 kare temiz; sonra gerçek telefon). APK (b34d8fb) AZAT'a telefon denemesi için verildi. KALAN: AZAT'ın telefon sonucu Groq'a yazılıp ONAY istenir; kullanılmayan hazır animasyonlar (taç, elle atış, uzun top...) bağlanacak.

## (29 Ara) Adım 41: TAÇ / KORNER / KALE VURUŞU ATICISI (Gemini buldu, haklıydı)
- Neden: `_atici_yer` farkı ters işaretliydi; atıcı topun iç tarafında, yüzü tribüne. Çözüm: `_atici_nokta` (topun dışı), `_atici_bak` (yüz sahaya), `_tac_at` (Tac_Atisi hareketi, top 1,9 m'den elden çıkar), `_iki_dokunus` (atan, başkası dokunmadan yeniden dokunamaz, en çok 5 sn).
- Ölçüm: 200 taçta arkadaşa ulaşan 162 → 160 (aynı). İLK dokunana bak; sahip'e bakmak verkaçı "kendisi" sayar.
- Nöbetçi: doğal maç artık bitmiyor (süre geri alınır), oynanan kare azsa kendisi hata verir; atıcı yeri/yönü kuralı eklendi, eski kodda taç ve kale vuruşunu yakaladı.
- Görüntü: /tmp/gt/tv.sh gl_compatibility + --ornek ile çalışır (mobile yöntemi bu makinede kilitleniyor).

## (29 Ara) Adım 42: KORNER KADRAJI (AZAT buldu)
- Neden: `_kadraj` atıcıyı düğmelerden kaçırmak için kamerayı köşeye çeviriyordu; ekranı tribün dolduruyor, kale görünmüyordu. Çözüm: `_korner_kadraj` (Yayın ve Yakın; atıcı + iki direk + ceza sahası; ekran oranı ve köşe başına bir kez hesaplanır).
- Nöbetçi yeni kuralla yapay zekânın kornerde saha dışına döndüğünü buldu, düzeldi (`_atici_bak`). Kurallar: kornerde kale/atıcı görünür; 5 ekran oranı × 4 köşe.
- SAHA Grubu: fotoğraf, metindeki "📷 <kimlik>" satırının yerinde (maddenin altında) çıkar. Mesaj yazarken bu biçim kullanılır.

## (29 Ara) Adım 43: DURAN TOP KAMERASI (AZAT kararı, 01:01)
- "Korner dahil duran top kullanırken kamera oyuncunun arkasındaki açıya geçer ve kullanıcı ekranı sağa sola kaydırabilmeli." Yalnız topu KULLANICI kullanırken; rakibinkinde seçilen açı korunur, vuruştan sonra seçilen açıya döner. (28 Ara'daki "maçta açı kendiliğinden değişmez" kuralının tek istisnası.)
- `DK` (geri, yükseklik, görüş, en çok dönüş), `_dk_tur`, `_dk_yon`, `_dk_bak`, `_duran_kamera`; hud `kaydir_acik/kaydir/_kay_id`; konukta `_konuk_duran`. Çubuk boşken pas/kale vuruşu kameranın baktığı yöne. Bu sırada radar gizli.
- Kale vuruşunda düğmelerde "Atla" yazıyordu, düzeldi (hud.kaleci).
- Test: `--dkam-test` (196 kontrol), nöbetçide; konuk `--duran-ag` KONUKKAM satırında duran top ağırlıkları.
