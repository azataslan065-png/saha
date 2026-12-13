// TASLAK (futbol-ligi/.github/scripts/ses-ogg.js olarak eklenecek; kullanıcı onayı bekliyor)
// SAHA Godot sürümü için ses dönüştürme: test veritabanındaki ses adreslerini ve ortak/ses/kayit kliplerini ogg'a çevirir,
// medya kapısına yükler, eşlemeyi yazar: <ORTAM>sahaGorunum/sesOgg/<sha1(kaynak)[0..20]> = { u, k }. Mevcut kayıtlara dokunmaz.
const admin = require('firebase-admin');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');
const API = 'AIzaSyDzWf2yD0rlOUJCSHkHJg-JLvBssX1dNUY';
const KAPI = 'https://lig-medya.azataslan065.workers.dev/yukle';
const ORTAM = process.env.ORTAM === 'kok' ? '' : 'test/';
const UST = ORTAM === '' ? 'kok' : 'test';
function anahtar(){
  let t = process.env.SA || '';
  try{ return JSON.parse(t); }catch(e){}
  const govde = (t.match(/-----BEGIN PRIVATE KEY-----([\s\S]*?)-----END PRIVATE KEY-----/) || [])[1];
  let duz = t.replace(/\r\n|\r|\n/g, '');
  if(govde != null){
    const b64 = govde.replace(/\\n/g, '').replace(/[^A-Za-z0-9+\/=]/g, '');
    const pem = '-----BEGIN PRIVATE KEY-----\\n' + b64.match(/.{1,64}/g).join('\\n') + '\\n-----END PRIVATE KEY-----\\n';
    duz = duz.replace(/-----BEGIN PRIVATE KEY-----[\s\S]*?-----END PRIVATE KEY-----(\\n)*/, pem);
  }
  return JSON.parse(duz);
}
admin.initializeApp({ credential: admin.credential.cert(anahtar()), databaseURL: 'https://superlig-208e3-default-rtdb.europe-west1.firebasedatabase.app' });
const db = admin.database();
const h = (s) => crypto.createHash('sha1').update(s).digest('hex').slice(0, 20);
const temiz = (u) => String(u).split('#')[0];
const dogrudan = (u) => /\.(ogg|mp3|wav)(\?|$)/i.test(temiz(u));
let jeton = null;
async function jetonAl(){
  if(jeton) return jeton;
  const r = await fetch('https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=' + API, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ returnSecureToken: true }) });
  const j = await r.json(); if(!j.idToken) throw new Error('anonim oturum açılamadı');
  return (jeton = j.idToken);
}
function cevir(giris, cikis){ execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', giris, '-vn', '-ac', '1', '-ar', '32000', '-c:a', 'libvorbis', '-q:a', '3', cikis]); }
async function yukle(dosya, ad){
  const r = await fetch(KAPI, { method: 'POST', headers: { Authorization: 'Bearer ' + await jetonAl(), 'Content-Type': 'audio/ogg', 'X-Yol': 'saha-ses/ogg/' + UST + '/' + ad + '.ogg' }, body: fs.readFileSync(dosya) });
  const j = await r.json().catch(() => ({}));
  if(!j.ok) throw new Error('yükleme: ' + (j.hata || r.status));
  return j.url;
}
(async () => {
  const kok = (await db.ref(ORTAM + 'sahaGorunum').once('value')).val() || {};
  const mevcut = kok.sesOgg || {};
  const kaynak = [];
  (function gez(x, yol){
    if(!x || typeof x !== 'object') return;
    for(const [k, v] of Object.entries(x)){
      if(k === 'sesOgg') continue;
      if(typeof v === 'string' && /^https?:\/\//.test(v) && (k === 'url' || k === 'tusSesi') && /ses|muzik|anons|isim|taraftar/i.test(yol)) kaynak.push({ anahtar: h(temiz(v)), url: temiz(v), yol: yol + '/' + k });
      else if(v && typeof v === 'object') gez(v, yol + '/' + k);
    }
  })(kok, 'sahaGorunum');
  const kd = path.join(process.env.GITHUB_WORKSPACE || '.', 'ortak/ses/kayit');
  try{ (JSON.parse(fs.readFileSync(path.join(kd, 'liste.json'), 'utf8')).klipler || []).forEach((k) => { if(k.d) kaynak.push({ anahtar: h('kayit/' + k.d), dosya: path.join(kd, k.d), yol: 'kayit/' + k.d }); }); }catch(e){ console.log('liste.json okunamadı:', e.message); }
  console.log('Kaynak:', kaynak.length, '| eşlemede:', Object.keys(mevcut).length);
  const tmp = fs.mkdtempSync('/tmp/ses-');
  let yeni = 0, atla = 0, hata = 0; const u = {};
  for(const x of kaynak){
    if((x.url && dogrudan(x.url)) || (mevcut[x.anahtar] && mevcut[x.anahtar].u)){ atla++; continue; }
    try{
      let giris = x.dosya;
      if(x.url){ const r = await fetch(x.url); if(!r.ok) throw new Error('indirme ' + r.status); giris = path.join(tmp, x.anahtar + '.in'); fs.writeFileSync(giris, Buffer.from(await r.arrayBuffer())); }
      const cikis = path.join(tmp, x.anahtar + '.ogg'); cevir(giris, cikis);
      u[x.anahtar] = { u: await yukle(cikis, x.anahtar), k: x.url || x.yol }; yeni++;
      if(yeni % 20 === 0){ await db.ref(ORTAM + 'sahaGorunum/sesOgg').update(u); for(const k in u) delete u[k]; }
    }catch(e){ hata++; console.log('HATA', x.yol, e.message); }
  }
  if(Object.keys(u).length) await db.ref(ORTAM + 'sahaGorunum/sesOgg').update(u);
  console.log('Bitti | yeni:', yeni, '| atlanan:', atla, '| hata:', hata);
  process.exit(0);
})().catch((e) => { console.error(e.message); process.exit(1); });
