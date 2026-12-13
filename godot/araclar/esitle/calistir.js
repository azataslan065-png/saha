const e=require('./saha_esitle.js'); const d=require('./ornek.json');
e.set(d.havuz);
const uk=e.kdUygunKadro(d.kadro);
const sq=e.sahaSquadKur(uk,d.havuz,d.eski,d.profil,d.diz);
console.log(JSON.stringify(uk)); console.log(e.sahaKanonik(sq));
