package com.azat.saha;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageInfo;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.net.HttpURLConnection;
import java.net.URL;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

/* UYGULAMA GÜNCELLEME SİSTEMİ (2026-11-07).
   İlk sürüm (kullanıcı: "kökteki puan tablosu ve admin paneline güncelleme sistemi ekle; zorunluluk yok"): açılışta, günde en çok bir kez,
   APK sürümündeki surum.json okunur; sürüm adı farklı ve derleme numarası büyükse güncelleme sunulur.
   (2026-11-07, kullanıcı: "güncelleme kartında başlık 'Uygulamanın Yeni Bir Sürümü Mevcut' olacak; içeriğinde güncelleme boyutu, sürüm
   numarası vb. bilgiler olacak; güncelleme kartı ekranında, güncelleme inerken uygulamaya giriş yapılmasın").
   Artık güncelleme küçük bir pencere değil, uygulamanın tamamını kaplayan bir ekran: uygulama adı, yüklü ve yeni sürüm, güncelleme boyutu,
   yayın tarihi, derleme numarası ve yenilikler. "Güncelle"ye basınca APK uygulamanın içinde indirilir (bildirim yok); ekran ilerleme
   çubuğuyla kalır, indirme bitene kadar geri tuşu ve arkadaki sayfa kapalıdır - uygulamaya girilemez. Bitince Android kurulum ekranı açılır
   (bilinmeyen kaynak izni yoksa önce o ayar). Kurulum iptal edilirse ekranda "Kur" ve "Sonra" kalır. "Sonra" ekranı kapatır, 24 saat sonra
   yeniden sorar. surum.json'da "zorunlu": true olursa "Sonra" gösterilmez (şimdilik hepsi false).
   ZORUNLU GÜNCELLEME (2026-11-07, kullanıcı: "güncelleme düşmedi; hem kökte hem testte güncelleme mevcutsa uygulama açılınca bu bilgi görünür,
   zorunlu güncelleme yapılır ve giriş sağlanır; güncelleme indirilmezse yeni özellikler görünmesin ve çalışmasın"). KÖK SEBEP ("düşmedi"):
   denetim günde en çok bir kez yapılıyordu ve açılıştan 5 sn sonra başlıyordu; aynı gün içinde çıkan sürüm ertesi güne kadar görünmüyordu.
   ŞİMDİ: her açılışta, sayfa kullanılmadan ÖNCE denetlenir (denetim bitene kadar "Sürüm denetleniyor" ekranı; bağlantı yoksa en çok 6 sn
   beklenir, sonra uygulama açılır). Uygulama arka plandan dönünce de 15 dk'da bir denetlenir. Güncelleme her zaman zorunludur: "Sonra"
   yoktur, geri tuşu uygulamayı kapatır; güncelleme kurulmadan uygulamaya girilemez, dolayısıyla eski sürümle yeni özellikler kullanılamaz. */
final class Guncelle {
    private static final String KAYNAK = "https://github.com/azataslan065-png/saha/releases/download/apk/surum.json";
    private static final long ARALIK = 15L * 60 * 1000;   // arka plandan dönüşte denetim aralığı
    private static FrameLayout bekle;
    private static final Handler H = new Handler(Looper.getMainLooper());
    private static FrameLayout ekran;
    private static volatile boolean iniyor, denetiyor, tekrarDenendi;
    /** Etkinlik kapanırken: ekran görünümleri o etkinliğe aittir, yeni açılışta yeniden kurulur. */
    static void sifirla(Activity a) { if (etkin == a) etkin = null; ekran = null; bekle = null; durum = null; cubuk = null; dugmeler = null; }
    /* Denetim sonucu, denetim süresince etkinlik yeniden kurulduysa (açılışta sistem bunu yapabiliyor; emülatör denemesinde görüldü: kart
       kapanmış eski etkinliğe ekleniyor, ekranda hiç görünmüyordu) her zaman o anda AÇIK olan etkinliğe gösterilir. */
    private static Activity etkin;
    private static Activity etkin() { Activity x = etkin; return (x == null || x.isFinishing() || (Build.VERSION.SDK_INT >= 17 && x.isDestroyed())) ? null : x; }

    /** Güncelleme ekranı açıkken geri tuşu: indirme sürüyorsa yutulur; değilse ("Sonra" varsa) ekran kapanır. true = geri tuşu işlendi. */
    static boolean geri(Activity a) {
        if (ekran == null) return false;
        if (iniyor) { Toast.makeText(a, "Güncelleme indiriliyor, lütfen bekle", Toast.LENGTH_SHORT).show(); return true; }
        a.finish(); return true;                                      // zorunlu güncelleme: geri tuşu uygulamayı kapatır
    }

    /** Açılışta: denetim bitene (ya da 6 sn dolana) kadar sayfanın üstünde "Sürüm denetleniyor" ekranı. */
    static void acilis(final Activity a) {
        etkin = a;
        if (ekran != null) return;
        // (2026-11-07) "Sürüm denetleniyor" ekranı kaldırıldı (kullanıcı: "ortalama 10 sn bekleyince geldi; yeni sürüm taramasını eklerken oldu").
        // Denetim arka planda yapılır, sayfa beklemeden açılır; güncelleme varsa kart ~1 sn içinde sayfanın üstüne gelir ve girişi kapatır.
        denetle(a, false, true);
    }
    /** Arka plandan dönüşte: son denetimden 15 dk geçtiyse. */
    static void donus(Activity a) {
        SharedPreferences sp = a.getSharedPreferences("guncelle", Context.MODE_PRIVATE);
        etkin = a;
        if (ekran == null && System.currentTimeMillis() - sp.getLong("son", 0) > ARALIK) denetle(a, false, true);
    }
    /* ZORUNLULUK ANAHTARI (2026-11-13-J, kullanıcı: "admin güncelleme zorunluluğunu kapalı tutuyor fakat güncelleme ekranı çıkıyor; zorunlu
       açıksa çıkacak, kapalıysa çıkmayacak, kullanıcı mevcut sürümü kullanacak"). KÖK SEBEP: uygulama sunucudaki surum.json'a bakıp yeni
       derleme gördüğünde admin anahtarından bağımsız olarak kartı gösteriyordu. ŞİMDİ: sayfa admin anahtarını (globalConfig/minSurum var/yok)
       SahaApp.guncellemeAyar ile bildirir, değer saklanır; kapalıyken (ya da henüz bilinmiyorken) kart hiç gösterilmez, açık kartı da kapatır.
       Anahtar açılınca denetim hemen yapılır. */
    static boolean zorunluAcik(Context c) { return c.getSharedPreferences("guncelle", Context.MODE_PRIVATE).getBoolean("zorunlu", false); }
    static void ayar(final Activity a, boolean acik) {
        SharedPreferences sp = a.getSharedPreferences("guncelle", Context.MODE_PRIVATE);
        boolean once = sp.getBoolean("zorunlu", false), bilindi = sp.contains("zorunlu");
        sp.edit().putBoolean("zorunlu", acik).apply();
        etkin = a;
        if (!acik) { kapat(); bekleKapat(); return; }
        if (!once || !bilindi || ekran == null) denetle(a, false, true);
    }
    static void denetle(final Activity a, final boolean elle) { denetle(a, elle, true); }
    private static void denetle(final Activity a, final boolean elle, boolean zorla) {
        final SharedPreferences sp = a.getSharedPreferences("guncelle", Context.MODE_PRIVATE);
        if (ekran != null) { H.post(Guncelle::bekleKapat); return; }
        if (denetiyor) return; denetiyor = true;
        new Thread(new Runnable() { public void run() {
            try {
                /* (2026-11-14-F, kullanıcı: "açtım güncelleme düşmedi"). Zorunluluk bilgisi yalnızca sayfadan geliyordu; sayfa bildirmezse (eski önbellekteki
                   ortak.js, giriş öncesi okuma reddi vb.) uygulama anahtarın açıldığını hiç öğrenmiyordu. Artık uygulama anahtarı kendisi okur
                   (globalConfig/minSurum); okunamazsa sayfanın son bildirdiği değer kullanılır. */
                if (!elle) {
                    try {
                        String kok = BuildConfig.ADRES.contains("/test/") ? "test/" : "";
                        String v = Teshis.istek("GET", "https://superlig-208e3-default-rtdb.europe-west1.firebasedatabase.app/" + kok + "globalConfig/minSurum.json?auth=" + Teshis.jeton(), null);
                        boolean acik = v != null && !v.trim().equals("null") && v.trim().length() > 2;
                        sp.edit().putBoolean("zorunlu", acik).apply();
                    } catch (Exception e) { Teshis.olay("guncelle", "anahtar okunamadı", String.valueOf(e.getMessage())); }
                    if (!zorunluAcik(a)) { H.post(Guncelle::bekleKapat); return; }   // admin zorunluluğu kapalı: kart yok (sayfa sessizce güncellenir)
                }
                JSONObject kok = new JSONObject(oku(KAYNAK));
                final JSONObject j = kok.optJSONObject(BuildConfig.FLAVOR);
                if (j == null) { if (elle) mesaj(a, "Güncelleme bilgisi bulunamadı"); return; }
                PackageInfo pi = a.getPackageManager().getPackageInfo(a.getPackageName(), 0);
                long yerelKod = Build.VERSION.SDK_INT >= 28 ? pi.getLongVersionCode() : pi.versionCode;
                final String yerelAd = pi.versionName == null ? "" : pi.versionName;
                final String ad = j.optString("ad", ""), url = j.optString("url", "");
                // Test: her yeni derleme (sayfa APK'ya gömülü, bkz. Sayfa). Kök: sürüm adı (kok-surum.txt) değişince.
                boolean yeni = j.optLong("kod", 0) > yerelKod && ad.length() > 0 && url.startsWith("https://") && (BuildConfig.GOMULU || !ad.equals(yerelAd));
                // (2026-11-28) Mağazadaki uygulamada güncelleme yalnızca yöneticinin onayladığı sürümle gelir (bkz. Magaza.onayliSurum)
                // (2026-11-29, kullanıcı: "GitHub'da yeni sürüm varsa güncelleme istemeyecek; mağazaya yüklendikten sonra isteyecek") KESİN kural:
                // mağaza onayı okunamıyorsa ya da uygulama mağazada yoksa da istenmez - GitHub'daki derleme tek başına asla yetmez.
                if (yeni) { Long onay = Magaza.onayliSurum(a); if (onay == null || onay <= 0 || pi.lastUpdateTime >= onay - 120000) yeni = false; }
                sp.edit().putLong("son", System.currentTimeMillis()).apply(); tekrarDenendi = false;
                Teshis.olay("guncelle", (yeni ? "yeni " : "güncel ") + ad, yerelAd + " / " + yerelKod);
                if (!yeni) { H.post(Guncelle::bekleKapat); if (elle) mesaj(a, "Uygulama güncel (" + yerelAd + "). Yeni sürüm hazırlanıyorsa birkaç dakika sonra yeniden dene."); return; }
                H.post(new Runnable() { public void run() { Activity x = etkin(); if (x != null && (elle || zorunluAcik(x))) goster(x, j, yerelAd); bekleKapat(); } });
            } catch (Exception e) {
                H.post(Guncelle::bekleKapat);
                // (2026-11-14-B) Teşhiste "okunamadı: Connection reset" görülüyordu (açılışta ağ henüz hazır değil): bir kez 4 sn sonra yeniden denenir.
                if (!elle && !tekrarDenendi) { tekrarDenendi = true; Teshis.olay("guncelle", "okunamadı, yeniden denenecek", String.valueOf(e.getMessage())); H.postDelayed(() -> { Activity x = etkin(); if (x != null) denetle(x, false, true); }, 4000); }
                else Teshis.yaz("guncelle", "okunamadı", String.valueOf(e.getMessage()));
                if (elle) mesaj(a, "Güncelleme denetlenemedi, bağlantını kontrol et");
            } finally { denetiyor = false; }
        }}).start();
    }

    // ---- Ekran ----
    private static int dp(Activity a, float v) { return (int) TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, a.getResources().getDisplayMetrics()); }
    private static TextView yazi(Activity a, String s, float boy, int renk, boolean kalin) {
        TextView t = new TextView(a); t.setText(s); t.setTextSize(TypedValue.COMPLEX_UNIT_SP, boy); t.setTextColor(renk);
        if (kalin) t.setTypeface(Typeface.DEFAULT_BOLD); return t;
    }
    private static GradientDrawable zemin(int renk, float yaricap, int kenar) {
        GradientDrawable g = new GradientDrawable(); g.setColor(renk); g.setCornerRadius(yaricap); if (kenar != 0) g.setStroke(2, kenar); return g;
    }
    private static String surumYazi(String s) { return s.startsWith("test.") ? "Test · derleme " + s.substring(5) : (s.matches("^1\\.0\\.\\d+$") ? "Test · derleme " + s.substring(4) : "v" + s); }
    private static String mb(long b) { return b <= 0 ? "bilinmiyor" : String.format(Locale.US, "%.1f MB", b / 1048576.0).replace('.', ','); }
    private static String tarih(long ms) { return ms <= 0 ? "" : new SimpleDateFormat("dd.MM.yyyy HH:mm", new Locale("tr")).format(new Date(ms)); }

    private static TextView durum; private static ProgressBar cubuk; private static LinearLayout dugmeler;

    private static void goster(final Activity a, final JSONObject j, String yerelAd) {
        if (a.isFinishing() || ekran != null) return;
        final String ad = j.optString("ad", ""), url = j.optString("url", ""), not = j.optString("not", "");
        final boolean zorunlu = true;                                // (2026-11-07) her güncelleme zorunlu
        final long boyut = j.optLong("boyut", 0), zaman = j.optLong("tarih", 0), kod = j.optLong("kod", 0);

        ekran = new FrameLayout(a);
        ekran.setTag(zorunlu);
        ekran.setBackgroundColor(Color.parseColor("#F00B0B14"));
        ekran.setClickable(true);                                  // dokunuşlar arkadaki sayfaya geçmez
        ekran.setFocusable(true);
        ScrollView kaydir = new ScrollView(a);
        kaydir.setFillViewport(true);
        LinearLayout dis = new LinearLayout(a); dis.setGravity(Gravity.CENTER); dis.setPadding(dp(a, 18), dp(a, 18), dp(a, 18), dp(a, 18));
        LinearLayout kart = new LinearLayout(a); kart.setOrientation(LinearLayout.VERTICAL);
        kart.setPadding(dp(a, 22), dp(a, 20), dp(a, 22), dp(a, 18));
        kart.setBackground(zemin(Color.parseColor("#1A1D2B"), dp(a, 18), Color.parseColor("#33FFFFFF")));
        LinearLayout.LayoutParams kp = new LinearLayout.LayoutParams(Math.min(dp(a, 440), a.getResources().getDisplayMetrics().widthPixels - dp(a, 36)), ViewGroup.LayoutParams.WRAP_CONTENT);
        dis.addView(kart, kp);
        kaydir.addView(dis, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        ekran.addView(kaydir, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        /* GÜNCELLEME KARTI (2026-11-13-C, kullanıcı: "ilgili bütün güncelleme ekranlarını buna benzet" - verdiği görsel): mor daire içinde "i",
           "Uygulamanın Yeni Bir Sürümü Mevcut", uygulama adı, mor altı çizili "Yenilikler" ve notu, ince ayraç, mor "i" ile öneri satırı, yeşil
           "Güncelle". Aynı düzen sayfaların güncelleme ekranında da var (bkz. ortak.js SahaGuncelleme). */
        kart.setPadding(dp(a, 24), dp(a, 26), dp(a, 24), dp(a, 22));
        kart.setBackground(zemin(Color.parseColor("#15152A"), dp(a, 26), Color.parseColor("#3A3460")));
        TextView ik = iDaire(a, 68, 34); LinearLayout.LayoutParams ikp = new LinearLayout.LayoutParams(dp(a, 68), dp(a, 68)); ikp.gravity = Gravity.CENTER_HORIZONTAL; ikp.bottomMargin = dp(a, 16);
        kart.addView(ik, ikp);
        TextView bas = yazi(a, "Uygulamanın Yeni Bir Sürümü Mevcut", 22, Color.WHITE, true);
        bas.setGravity(Gravity.CENTER); kart.addView(bas);
        TextView alt = yazi(a, a.getString(R.string.app_name), 16, Color.parseColor("#A9A6C9"), false);
        alt.setGravity(Gravity.CENTER); alt.setPadding(0, dp(a, 6), 0, dp(a, 20)); kart.addView(alt);
        TextView nb = yazi(a, "Yenilikler", 17, Color.parseColor("#B36BFF"), true); kart.addView(nb, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        View cizgi = new View(a); GradientDrawable cg = new GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT, new int[]{ Color.parseColor("#B36BFF"), Color.parseColor("#7A3CF0") }); cg.setCornerRadius(dp(a, 2)); cizgi.setBackground(cg);
        nb.measure(0, 0); LinearLayout.LayoutParams cp = new LinearLayout.LayoutParams(Math.max(dp(a, 60), nb.getMeasuredWidth()), dp(a, 3)); cp.topMargin = dp(a, 3); cp.bottomMargin = dp(a, 12); kart.addView(cizgi, cp);
        TextView nt = yazi(a, "Güncelleme notları için Ayarlar > Yenilikler > Sürüm Notları adımını takip ederek en son sürümü kontrol edin.", 15, Color.parseColor("#ECEBF5"), false);
        nt.setLineSpacing(0, 1.3f); kart.addView(nt);
        View ayrac = new View(a); ayrac.setBackgroundColor(Color.parseColor("#2E2B4A")); LinearLayout.LayoutParams ap = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(a, 1)); ap.topMargin = dp(a, 18); ap.bottomMargin = dp(a, 16);
        kart.addView(ayrac, ap);
        LinearLayout bilgiS = new LinearLayout(a); bilgiS.setGravity(Gravity.CENTER_VERTICAL);
        bilgiS.addView(iDaire(a, 34, 18), new LinearLayout.LayoutParams(dp(a, 34), dp(a, 34)));
        TextView bilgi = yazi(a, "Güncelleme Uygulama Merkezi'nden yapılır. Uygulamayı kullanmaya devam etmek için güncellemeyi orada kur.", 13.5f, Color.parseColor("#A9A6C9"), false);
        bilgi.setPadding(dp(a, 14), 0, 0, 0); bilgi.setLineSpacing(0, 1.2f); bilgiS.addView(bilgi, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));
        LinearLayout.LayoutParams bp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT); bp.bottomMargin = dp(a, 16); kart.addView(bilgiS, bp);

        cubuk = new ProgressBar(a, null, android.R.attr.progressBarStyleHorizontal);
        cubuk.setMax(1000); cubuk.setVisibility(View.GONE); kart.addView(cubuk, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(a, 10)));
        durum = yazi(a, "", 13, Color.WHITE, false); durum.setGravity(Gravity.CENTER); durum.setVisibility(View.GONE); durum.setPadding(0, dp(a, 6), 0, 0);
        kart.addView(durum);

        dugmeler = new LinearLayout(a); dugmeler.setPadding(0, dp(a, 12), 0, 0);
        kart.addView(dugmeler);
        dugmeleriKur(a, "Güncelle", url, ad, boyut, zorunlu);

        ((FrameLayout) a.findViewById(android.R.id.content)).addView(ekran, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        ekran.requestFocus();
    }

    /** Mor degrade daire içinde "i" simgesi (bkz. GÜNCELLEME KARTI). */
    private static TextView iDaire(Activity a, int capDp, float yaziSp) {
        TextView t = new TextView(a); t.setText("i"); t.setGravity(Gravity.CENTER); t.setTextColor(Color.WHITE); t.setTextSize(TypedValue.COMPLEX_UNIT_SP, yaziSp);
        t.setTypeface(Typeface.create(Typeface.SERIF, Typeface.BOLD_ITALIC)); t.setIncludeFontPadding(false);
        GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TL_BR, new int[]{ Color.parseColor("#A066FF"), Color.parseColor("#6A33E6") }); g.setShape(GradientDrawable.OVAL);
        t.setBackground(g); return t;
    }
    private static Button dugme(Activity a, String s, boolean ana) {
        Button b = new Button(a); b.setText(s); b.setAllCaps(false); b.setTextSize(TypedValue.COMPLEX_UNIT_SP, ana ? 18 : 15);
        b.setTypeface(Typeface.DEFAULT_BOLD); b.setTextColor(ana ? Color.parseColor("#0B0B14") : Color.WHITE);
        b.setBackground(zemin(ana ? Color.parseColor("#32D28C") : Color.parseColor("#262A3B"), dp(a, 22), ana ? Color.parseColor("#5BE3A6") : 0)); b.setMinHeight(dp(a, 56));
        return b;
    }
    private static void dugmeleriKur(final Activity a, String anaYazi, final String url, final String ad, final long boyut, boolean zorunlu) {
        dugmeler.removeAllViews();
        if (!zorunlu) {
            Button sonra = dugme(a, "Sonra", false);
            sonra.setOnClickListener(v -> kapat());
            LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1); p.setMargins(0, 0, dp(a, 8), 0);
            dugmeler.addView(sonra, p);
        }
        Button g = dugme(a, anaYazi, true);
        // (2026-11-21) Güncelleme yalnızca Uygulama Merkezi'nden yapılır: düğme mağazadaki sayfayı açar (bkz. Magaza).
        if (anaYazi.equals("Güncelle")) { g.setText("Mağazada güncelle"); g.setOnClickListener(v -> Magaza.ac(a)); }
        else g.setOnClickListener(v -> indir(a, ad, url, boyut));
        dugmeler.addView(g, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));
    }

    private static void kapat() {
        if (ekran == null || iniyor) return;
        ViewGroup p = (ViewGroup) ekran.getParent(); if (p != null) p.removeView(ekran);
        ekran = null; durum = null; cubuk = null; dugmeler = null;
    }

    // ---- Açılış denetim ekranı ----
    private static void bekleGoster(Activity a) {
        if (bekle != null || a.isFinishing()) return;
        bekle = new FrameLayout(a); bekle.setBackgroundColor(Color.parseColor("#0B0B14")); bekle.setClickable(true);
        LinearLayout ic = new LinearLayout(a); ic.setOrientation(LinearLayout.VERTICAL); ic.setGravity(Gravity.CENTER_HORIZONTAL);
        ProgressBar p = new ProgressBar(a); ic.addView(p, new LinearLayout.LayoutParams(dp(a, 40), dp(a, 40)));
        TextView t = yazi(a, "Sürüm denetleniyor…", 14, Color.parseColor("#9AA3B8"), false); t.setPadding(0, dp(a, 12), 0, 0); ic.addView(t);
        bekle.addView(ic, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER));
        ((FrameLayout) a.findViewById(android.R.id.content)).addView(bekle, new FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
    }
    private static void bekleKapat() {
        if (bekle == null) return; final View b = bekle; bekle = null;
        b.animate().alpha(0f).setDuration(150).withEndAction(() -> { ViewGroup p = (ViewGroup) b.getParent(); if (p != null) p.removeView(b); }).start();
    }

    // ---- İndirme ve kurulum ----
    private static void indir(final Activity a, final String ad, final String url, final long boyut) {
        if (iniyor) return;
        iniyor = true;
        dugmeler.setVisibility(View.GONE); cubuk.setVisibility(View.VISIBLE); durum.setVisibility(View.VISIBLE);
        cubuk.setProgress(0); durum.setText("İndiriliyor…");
        final File apk = new File(a.getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS), BuildConfig.FLAVOR + "-" + ad + ".apk");
        new Thread(new Runnable() { public void run() {
            boolean tamam = false; String hata = "";
            try {
                String u = url; HttpURLConnection c = null;
                for (int i = 0; i < 6; i++) {
                    c = (HttpURLConnection) new URL(u).openConnection(); c.setConnectTimeout(15000); c.setReadTimeout(20000); c.setInstanceFollowRedirects(false);
                    int k = c.getResponseCode();
                    if (k >= 300 && k < 400) { u = new URL(new URL(u), c.getHeaderField("Location")).toString(); c.disconnect(); continue; }
                    if (k != 200) throw new Exception("HTTP " + k);
                    break;
                }
                final long top = c.getContentLength() > 0 ? c.getContentLength() : boyut;
                File gecici = new File(apk.getPath() + ".iniyor");
                try (InputStream in = c.getInputStream(); FileOutputStream out = new FileOutputStream(gecici)) {
                    byte[] buf = new byte[64 * 1024]; long say = 0, sonBildir = 0; int n;
                    while ((n = in.read(buf)) > 0) {
                        out.write(buf, 0, n); say += n;
                        long simdi = System.currentTimeMillis();
                        if (simdi - sonBildir > 150) { sonBildir = simdi; final long s2 = say; H.post(() -> ilerleme(s2, top)); }
                    }
                }
                if (apk.exists()) apk.delete();
                if (!gecici.renameTo(apk)) throw new Exception("dosya yazılamadı");
                tamam = apk.length() > 10000;
            } catch (Exception e) { hata = String.valueOf(e.getMessage()); Teshis.yaz("guncelle", "indirilemedi", hata); }
            final boolean ok = tamam; final String h2 = hata;
            H.post(() -> {
                iniyor = false;
                if (ekran == null) return;
                cubuk.setVisibility(View.GONE); dugmeler.setVisibility(View.VISIBLE);
                if (!ok) { durum.setText("İndirme tamamlanamadı (" + h2 + "). Bağlantını kontrol edip yeniden dene."); dugmeleriKur(a, "Yeniden dene", url, ad, boyut, true); return; }
                durum.setText("İndirme tamamlandı. Kurulum ekranında \"Güncelle\"ye dokun.");
                dugmeleriKur(a, "Kur", "", ad, boyut, true);
                ((Button) dugmeler.getChildAt(dugmeler.getChildCount() - 1)).setOnClickListener(v -> kur(a, apk));
                kur(a, apk);
            });
        }}).start();
    }

    private static void ilerleme(long say, long top) {
        if (cubuk == null || durum == null) return;
        if (top > 0) { cubuk.setProgress((int) Math.min(1000, say * 1000 / top)); durum.setText("İndiriliyor… %" + Math.min(100, say * 100 / top) + "  (" + mb(say) + " / " + mb(top) + ")"); }
        else durum.setText("İndiriliyor… " + mb(say));
    }

    private static void kur(Activity a, File apk) {
        try {
            if (Build.VERSION.SDK_INT >= 26 && !a.getPackageManager().canRequestPackageInstalls()) {
                if (durum != null) durum.setText("Kurulum için bu uygulamaya izin ver, sonra \"Kur\"a dokun.");
                a.startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + a.getPackageName())));
                return;
            }
            Uri u = Uri.parse("content://" + a.getPackageName() + ".dosya/" + Uri.encode(apk.getName()));
            a.startActivity(new Intent(Intent.ACTION_VIEW).setDataAndType(u, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_ACTIVITY_NEW_TASK));
        } catch (Exception e) {
            Teshis.yaz("guncelle", "kurulamadı", String.valueOf(e.getMessage()));
            if (durum != null) durum.setText("Kurulum açılamadı: " + e.getMessage());
        }
    }

    private static String oku(String adres) throws Exception {
        String u = adres;
        for (int i = 0; i < 5; i++) {
            HttpURLConnection c = (HttpURLConnection) new URL(u).openConnection();
            c.setConnectTimeout(8000); c.setReadTimeout(8000); c.setInstanceFollowRedirects(false);
            c.setRequestProperty("Cache-Control", "no-cache");
            int k = c.getResponseCode();
            if (k >= 300 && k < 400) { u = new URL(new URL(u), c.getHeaderField("Location")).toString(); c.disconnect(); continue; }
            if (k != 200) throw new Exception("HTTP " + k);
            StringBuilder s = new StringBuilder();
            try (BufferedReader r = new BufferedReader(new InputStreamReader(c.getInputStream(), "UTF-8"))) { String l; while ((l = r.readLine()) != null) s.append(l); }
            return s.toString();
        }
        throw new Exception("çok fazla yönlendirme");
    }

    private static void mesaj(final Activity a, final String m) {
        H.post(new Runnable() { public void run() { Toast.makeText(a, m, Toast.LENGTH_LONG).show(); } });
    }
}
