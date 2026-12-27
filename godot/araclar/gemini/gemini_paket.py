import re,json,sys
T=int(sys.argv[1]); OO='/home/claude/ortak-oyun/'; G='/home/claude/saha/godot/'
main=open(G+'main.gd').read()
def dilim(bas,son):   # "func a" .. "func b" arası
    i=main.index(bas); j=main.index(son,i+1) if son else len(main); return main[i:j]
P={'1-hesap':['giris','veri','hizmet','menu','menu_ek','uyari','bakim'],'2-takim':['menu','menu_ek','veri','renk_motoru','kadro_esitle'],
 '3-ayar-online':['menu','menu_ek','menu_kol','arkadas','arkadas_sayfa','ag_ekran','ag_olay','hizmet','canli','paylas'],'4-mac-ekran':['mac_ekran','hud','klip','mac_veri','kol_menu','baglam','uyari','hizmet','sonuc_kart','stadyum','paylas']}
M={'1-hesap':[('func _ekonomi_dongu','func _bildir('),('func _cikis(','func _')],'2-takim':[('func _kaldigi','func _')] if 0 else [],
 '3-ayar-online':[('func cihaz_puani','func oda_olustur'),('func _gol_tekrar_adim','func _kayit_kare'),('func _konuk_adim','func _ag_ara('),('func _ag_kur():','func _y2('),('func _baski_kosulu','func _beceri('),('func _y2(','func _ag_ara('),('var _bag','# ═════════ LİG MAÇI')],
 '4-mac-ekran':[('func _ofs_cal(','# Her karede topa son'),('func _tekrar_dugme','func _gol_tekrar_adim'),('const EGT_ADIM','func _egt_basla'),('func _egt_metin','func _egt_kart_ciz'),('func _mac_bitti():','func _moral'),('func sonuc_verisi','# Maç içinden kadro'),('func _kontrol_duzen_bitti','# ═════════ KONTROL SETİ'),('# TÖRENLER','func sonuc_gorsel'),('# ═════════ LİG MAÇI','')]}
K=json.load(open('/tmp/gt/aciklama.json'))
for ad in P:
    if len(sys.argv)>2 and ad not in sys.argv[2:]: continue
    s=open(OO+f'saha/{ad}.txt').read(); s=s[:s.index('===== GODOT')] if '===== GODOT' in s else s
    s+='===== GODOT =====\n'
    for f in P[ad]: s+=f'\n##### GODOT: scripts/{f}.gd\n'+open(G+f'scripts/{f}.gd').read()
    for b,e in M[ad]:
        try: s+=f'\n##### GODOT: main.gd (bölüm)\n'+dilim(b,e)
        except ValueError as x: print('bulunamadı',b,e)
    s+='\n##### main.gd (yalnız işlev adları)\n'+' '.join(re.findall(r'^(?:static )?func (\w+)',main,re.M))
    open(OO+f'saha/{ad}.txt','w').write(s)
    g=json.load(open(OO+'gemini/sira/%s.json'%{'1-hesap':'60-1-hesap','2-takim':'61-2-takim','3-ayar-online':'62-3-ayar-online','4-mac-ekran':'63-4-mac-ekran'}[ad]))
    gorev=g['gorev']+f"\nBU {T}. TUR. Önceki turdaki eksiklerin çoğu giderildi. Geliştiricinin (Claude) açıklamaları aşağıda; her birini KODDAN kontrol et, inanma: yanlışsa yaz.\n"+'\n'.join('- '+x for x in K['ortak']+K[ad])+"\nKarar ölçütü: kullanıcının gördüğü ya da veriyi etkileyen ÖNEM 1 ve ÖNEM 2 eksik kalmadıysa ONAY; kaldıysa RET. ÖNEM 3'leri yine listele. Dosyası verilmeyen şey için eksik deme, 'verilmedi' diye ayrı yaz.\n"
    json.dump({'baglam':[f'saha/{ad}.txt'],'gorev':gorev,'cikti':f'saha/cevap/{ad}-tur{T}.md','tur':T+1},open(OO+f'gemini/sira/{70+T}-{ad}.json','w'),ensure_ascii=False)
    print(ad,len(s))
