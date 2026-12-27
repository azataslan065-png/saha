(function(){
var D=__VERI__;
function al(p){var o=D;p.split('/').filter(Boolean).forEach(function(k){o=(o&&typeof o==='object')?o[k]:undefined;});return o===undefined?null:o;}
function Snap(k,v){this.key=k;this._v=v;}Snap.prototype={val:function(){return this._v;},exists:function(){return this._v!==null;},forEach:function(f){var v=this._v||{};for(var k in v)if(f(new Snap(k,v[k])))return true;},child:function(p){var o=this._v;p.split('/').forEach(function(k){o=o&&o[k];});return new Snap(p,o===undefined?null:o);},numChildren:function(){return Object.keys(this._v||{}).length;}};
function Reference(p){this.p=p||'';this.key=(p||'').split('/').pop();}
function Query(){}
var R=Reference.prototype;
R._g=function(){if(this.p==='.info/connected')return true;if(this.p.indexOf('.info')===0)return 0;return al(this.p);};
R.child=function(x){return new Reference(this.p+'/'+x);};
R.once=function(e,cb){var s=this;return new Promise(function(c){setTimeout(function(){var sn=new Snap(s.key,s._g());if(typeof cb==='function')cb(sn);c(sn);},5);});};
R.on=function(e,cb){var s=this;if(e==='value')setTimeout(function(){try{cb(new Snap(s.key,s._g()));}catch(x){console.log('on',s.p,x);}},5);return cb;};
R.off=function(){};['set','update','remove','setWithPriority'].forEach(function(k){R[k]=function(){return Promise.resolve();};});
R.push=function(){var r=new Reference(this.p+'/x'+Math.random());r.then=undefined;return r;};R.transaction=function(){return Promise.resolve({committed:true,snapshot:new Snap('',null)});};
R.onDisconnect=function(){return {set:R.set,update:R.set,remove:R.set,cancel:R.set};};['orderByChild','orderByKey','orderByValue','limitToLast','limitToFirst','equalTo','startAt','endAt'].forEach(function(k){R[k]=function(){return this;};});
var db={ref:function(p){return new Reference(p||'');},goOnline:function(){},goOffline:function(){}};
var u={uid:'x',getIdToken:function(){return Promise.resolve('t');},isAnonymous:true};
var au={currentUser:u,onAuthStateChanged:function(f){setTimeout(function(){f(u);},10);return function(){};},signInAnonymously:function(){return Promise.resolve({user:u});},setPersistence:function(){return Promise.resolve();},signOut:function(){return Promise.resolve();},onIdTokenChanged:function(f){setTimeout(function(){f(u);},10);return function(){};},getRedirectResult:function(){return Promise.resolve({});}};
var fd=function(){return db;};fd.Reference=Reference;fd.Query=Query;fd.ServerValue={TIMESTAMP:{'.sv':'timestamp'},increment:function(n){return n;}};
var fa=function(){return au;};fa.Auth={Persistence:{LOCAL:'l',NONE:'n',SESSION:'s'}};fa.GoogleAuthProvider=function(){};
window.firebase={apps:[],initializeApp:function(){this.apps.push({});return {};},database:fd,auth:fa,app:function(){return {};}};
})();
