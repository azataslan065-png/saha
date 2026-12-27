const fs=require('fs');const s=fs.readFileSync('/tmp/kok.html','utf8');
const al=(ad)=>{const i=s.indexOf('function '+ad+'(');let d=0,j=s.indexOf('{',i);for(let k=j;;k++){if(s[k]=='{')d++;if(s[k]=='}'){d--;if(!d)return s.slice(i,k+1);}}};
global.atob=b=>Buffer.from(b,'base64').toString('latin1');
eval(al('_ozetB64Coz')+al('ozetCoz')+';global.coz=ozetCoz');
const t=JSON.parse(fs.readFileSync('/tmp/gt/oda_son.json'));const v=t.sahaOdalar.ozet_ornek_m1;
console.log(Object.fromEntries(Object.entries(v).filter(([k])=>k!='anlar')));
for(const a of v.anlar){const o=coz(a);const f=o.veri[0],l=o.veri[o.veri.length-1];console.log(o.tur,o.metin,'dk',o.dk,'kare',o.veri.length,'L',f.length,'top',[f[0],f[1],f[2]].map(x=>+x.toFixed(2)),'→',[l[0],l[1],l[2]].map(x=>+x.toFixed(2)),'kam',Array.from(f.slice(-7)).map(x=>+x.toFixed(1)),'gk',f[3].toFixed(1),f[4].toFixed(1),'soz',o.soz.length,'ses',(o.ses||[]).slice(0,3),'an',!!f.an,'hk',f.hk&&Array.from(f.hk).map(x=>+x.toFixed(1)).slice(0,3),'sk',o.sk,o.gt,'ek',o.veri.filter(x=>x.ek).length);}
