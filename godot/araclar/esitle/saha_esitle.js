var SAHA_NO_TERCIH = {'KL':1,'SĞB':2,'SLB':3,'STP1':4,'STP2':5,'DOS':6,'SĞK':7,'OOS':8,'GÖ':8,'SF':9,'GF':10,'SLK':11,'SĞA':7,'SLA':11,'MOS':8,'SĞO':7,'SLO':11};
var SAHA_GECERLI_MEVKI = ['KL','SĞB','SLB','STP1','STP2','GÖ','DOS','MOS','OOS','SĞO','SLO','SĞK','SLK','SF','GF','SLA','SĞA'];
var SAHA_SLOT = {
  '4-4-2': ['KL','SLB','STP1','STP2','SĞB','SLK','DOS','OOS','SĞK','SF','GF'],
  '4-3-3': ['KL','SLB','STP1','STP2','SĞB','OOS','DOS','OOS','SLA','SF','SĞA'],   // kanat forvetler: sol/sağ açık
  '5-3-2': ['KL','SLB','STP1','STP2','STP1','SĞB','OOS','DOS','OOS','SF','GF'],
  '4-2-3-1': ['KL','SLB','STP1','STP2','SĞB','DOS','DOS','SLK','OOS','SĞK','SF'],
  '4-3-2-1': ['KL','SLB','STP1','STP2','SĞB','OOS','DOS','OOS','SLK','SĞK','SF']
};
function sahaAdAnahtar(ad){ return String(ad||'').trim().toLocaleLowerCase('tr'); }
function sahaKanonik(v){
  if(v === undefined || v === null) return 'null';
  if(Array.isArray(v)) return '[' + v.map(sahaKanonik).join(',') + ']';
  if(typeof v === 'object'){
    return '{' + Object.keys(v).sort().filter(function(k){ return v[k] !== undefined && v[k] !== null && v[k] !== ''; })
      .map(function(k){ return JSON.stringify(k) + ':' + sahaKanonik(v[k]); }).join(',') + '}';
  }
  return JSON.stringify(v);
}
function sahaDizi(v){ return Array.isArray(v) ? v : (v && typeof v === 'object' ? Object.keys(v).map(function(k){ return v[k]; }) : []); }
function sahaSquadTum(sq){ sq = sq || {}; return sahaDizi(sq.starting).concat(sahaDizi(sq.bench)).filter(function(p){ return p && p.name; }); }
function sahaMevkiGrup(m){
  m = String(m||'').replace(/[0-9]/g,'');
  if(m === 'KL') return 0;
  if(m === 'STP' || m === 'SĞB' || m === 'SLB') return 1;
  if(m === 'SF' || m === 'GF' || m === 'SLA' || m === 'SĞA') return 3;
  return 2;
}
function sahaCezaBilgi(o){ var c = o && o.ceza; return (c && Number(c.mac) > 0) ? { mac:Number(c.mac), tur:(c.tur === 'sakat' || c.tur === 'sari') ? c.tur : 'kirmizi' } : null; }
function kdIlkDizi(kd){
  var a = sahaDizi(kd && kd.ilk11).slice(0, 11).map(function(x){ return x || ''; });
  while(a.length < 11) a.push('');
  return a;
}
function sahaSquadKur(kadro, havuz, eski, uid, diz){
  kadro = kadro || {}; havuz = havuz || {};
  var eskiler = sahaSquadTum(eski), stp = 0, noKul = {};
  function giris(id, i){
    var o = havuz[id]; if(!o || !o.ad) return null;
    if(uid && o.sahip !== uid) return null;
    var m = String(o.mevki||'').trim(), g = sahaMevkiGrup(m), pos;
    if(m === 'STP' || m === 'STP1' || m === 'STP2') pos = (stp++ % 2 === 0) ? 'STP1' : 'STP2';
    else if(SAHA_GECERLI_MEVKI.indexOf(m) >= 0) pos = m;
    else pos = ['KL','STP1','OOS','SF'][g];
    return { id:id, o:o, pos:pos, g:g, i:i };
  }
  var slot = diz && SAHA_SLOT[diz];
  // ilk11 BOŞLUKLU olabilir ('' = boş yer, 2026-09-27-F): oyuncu kullanıcının koyduğu
  // yerde kalır, yer bilgisi dizideki İNDİSTİR - boşluklar atlanırken indis korunur.
  var ilk = [];
  sahaDizi(kadro.ilk11).forEach(function(id, k){
    var x = id ? giris(id, k) : null; if(!x) return;
    if(slot && slot[k]){ x.pos = slot[k]; x.g = sahaMevkiGrup(slot[k]); x.yer = k; }
    ilk.push(x);
  });
  if(slot){
    // Sıra = saha yeri; mevki slottan gelir (bkz. SAHA_SLOT notu).
  } else {
    ilk.sort(function(a,b){ return (a.g - b.g) || (a.i - b.i); });
  }
  var yed = sahaDizi(kadro.yedek).map(giris).filter(Boolean);
  /* FORMA NUMARASI VE KAPTAN (2026-10-10-D, onaylanan öneriler B13, B14): kullanıcının seçtiği numara
     oyuncuHavuzu/{id}/formaNo = {n, u} ve kaptan oyuncuHavuzu/{id}/kaptan = uid olarak durur; yalnızca kayıttaki
     sahip (u) bugünkü sahiple aynıysa geçerlidir, oyuncu satılınca kendiliğinden düşer. Seçilen numaralar önce ayrılır. */
  function _secNo(o){ var f = o && o.formaNo; var n = f && Number(f.n); return (n >= 1 && n <= 99 && f.u && f.u === o.sahip) ? n : 0; }
  ilk.concat(yed).forEach(function(x){ var n = _secNo(x.o); if(n && !noKul[n]){ noKul[n] = 1; x.secNo = n; } });
  function numara(pos){
    var n = pos && SAHA_NO_TERCIH[pos];
    if(n && !noKul[n]){ noKul[n] = 1; return n; }
    n = 12; while(noKul[n]) n++; noKul[n] = 1; return n;
  }
  function cikti(x, yedekMi){
    var ek = null;
    for(var j=0;j<eskiler.length;j++){
      var e = eskiler[j];
      if(e.havuzId === x.id || (!e.yerTutucu && sahaAdAnahtar(e.name) === sahaAdAnahtar(x.o.ad))){ ek = e; break; }
    }
    var r = {};
    if(ek){ Object.keys(ek).forEach(function(k){ if(ek[k] !== undefined && ek[k] !== null) r[k] = ek[k]; }); }
    delete r.yerTutucu;
    r.name = String(x.o.ad).trim();
    r.number = String(x.secNo || numara(yedekMi ? null : x.pos));
    if(x.o.kaptan && x.o.kaptan === x.o.sahip) r.kaptan = true; else delete r.kaptan;
    /* OYUNCUNUN KENDİ MEVKİSİ (2026-09-27-O, kullanıcı: "oyuncu hangi mevkiyle kayıtlıysa
       ilk 11'e alındığında sistem ona göre uyarlansın - bütün kayıtlarına"): 'position'
       artık oyuncunun KAYITLI mevkisidir (SĞA, MOS, SĞO...); oynadığı yer 'yerKod' ve
       'yer' alanlarındadır. Puan tablosu oyuncuyu 'yer'e çizer, etiketinde kendi mevkisi
       görünür. Kayıtsız/eski kısa kodlar (STP) yerin koduna tamamlanır. */
    var _km = String(x.o.mevki || '').replace(/[0-9]/g,'').trim();
    if(_km === 'STP') _km = (/^STP[12]$/.test(x.pos) ? x.pos : 'STP1');
    if(SAHA_GECERLI_MEVKI.indexOf(_km) < 0) _km = x.pos;
    r.position = _km;
    if(!yedekMi) r.yerKod = x.pos; else delete r.yerKod;
    r.havuzId = x.id;
    // SAHA'nın verdiği ceza/sakatlık durumu (yöneticinin elle verdiği durum korunur).
    var _cz = sahaCezaBilgi(x.o);
    if(_cz){ r.status = _cz.tur === 'sakat' ? 'injured' : (_cz.tur === 'sari' ? 'cards' : 'suspended'); r.statusKaynak = 'saha'; r.statusMac = _cz.mac; }
    else if(r.statusKaynak === 'saha'){ delete r.status; delete r.statusKaynak; delete r.statusMac; }
    // Sahadaki yer (0 kaleci, 1-10 diziliş sırası, soldan sağa) - puan tablosu oyuncuyu
    // mevki koduna göre tahmin etmek yerine TAM bu yere çizer (2026-09-27-L).
    if(!yedekMi && x.yer != null) r.yer = x.yer; else delete r.yer;
    r.photo = x.o.foto || (ek && ek.photo) || '';
    // KATILIM (2026-10-02, kullanıcı: "sonradan transfer olan oyuncu, takıma katıldıktan sonra
    // performans puanı alır"): oyuncunun bu takıma geldiği an. Puan Tablosu bundan ÖNCE oynanmış
    // maçlarda oyuncuyu kadroda saymaz. Havuzdaki alisTs satın alma/atama anıdır.
    if(x.o.alisTs) r.katilim = Number(x.o.alisTs) || r.katilim;
    if(!r.katilim) delete r.katilim;
    return r;
  }
  return { starting: ilk.map(function(x){ return cikti(x, false); }),
           bench:    yed.map(function(x){ return cikti(x, true); }) };
}
var magazaHavuz = {};
function sahaOyuncuUygun(id){ var o = id && magazaHavuz[id]; return !!o && !sahaCezaBilgi(o); }
function kdUygunKadro(kd){
  var ilk = kdIlkDizi(kd), yed = sahaDizi(kd && kd.yedek).filter(Boolean);
  var uygunYed = yed.filter(sahaOyuncuUygun), disari = [];
  var grup = function(id){ var o = magazaHavuz[id]; return sahaMevkiGrup(o && o.mevki); };
  for(var i = 0; i < ilk.length; i++){
    var id = ilk[i]; if(!id || sahaOyuncuUygun(id)) continue;
    disari.push(id);
    var g = i === 0 ? 0 : grup(id);
    var aday = uygunYed.filter(function(y){ return grup(y) === g; });
    if(!aday.length && g !== 0) aday = uygunYed.filter(function(y){ return grup(y) !== 0; });
    aday.sort(function(a, b){ return ((magazaHavuz[b]||{}).guc||0) - ((magazaHavuz[a]||{}).guc||0); });
    var sec = aday[0] || '';
    if(sec) uygunYed.splice(uygunYed.indexOf(sec), 1);
    ilk[i] = sec;
  }
  return { ilk11:ilk, yedek:uygunYed.concat(disari, yed.filter(function(y){ return !sahaOyuncuUygun(y) && disari.indexOf(y) < 0; })) };
}
module.exports={sahaSquadKur,kdUygunKadro,sahaKanonik,set:function(h){magazaHavuz=h;}};