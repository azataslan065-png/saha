window.__haric=null;
window.__dump=function(sec){ if(!window.__haric){ window.__haric=new Set(); scene.children.forEach(function(c,i){ if((i>=42&&i<=44)||(i>=122&&i<=152)||(i>=205&&i!==232&&i!==234)) window.__haric.add(c); }); } sec={tema:sec,ev:0}; return new Promise(function(ok){
 stadyumUygula(sec); setTimeout(function(){ try{
  var D=window._sahaTribunDokular||[], G=new THREE.Group(), L=[];
  scene.children.forEach(function(c,i){ if(!c.visible||window.__haric.has(c)) return; c.updateMatrixWorld(true); c.traverse(function(x){ if(!x.isMesh||x.isSkinnedMesh||x.isInstancedMesh||!x.visible) return; var p=x,g=true; while(p&&p!==scene){ if(!p.visible)g=false; p=p.parent; } if(!g) return;
    var m=[].concat(x.material); if(m[0].type==='MeshStandardMaterial'||x.geometry.attributes.position.count<3) return;
    var ad='s'+i; D.forEach(function(d){ if(d.dokular.indexOf(m[0].map)>=0) ad='tribun_'+d.tur+'_'+d.sira+'_'+i; });
    var q=m[0]; var img=q.map&&q.map.image; var geo=x.geometry; if(!geo.index){ }
    var mat; if(ad.indexOf('tribun')===0) mat=new THREE.MeshBasicMaterial({color:0xffffff});
    else { mat=new (q.type==='MeshBasicMaterial'?THREE.MeshBasicMaterial:THREE.MeshStandardMaterial)({color:q.color,map:q.map,side:q.side,transparent:q.transparent,opacity:q.opacity,vertexColors:q.vertexColors}); if(q.alphaTest) mat.alphaTest=q.alphaTest; if(mat.roughness!==undefined){mat.roughness=1;mat.metalness=0;} }
    var y=new THREE.Mesh(geo,mat); y.matrixAutoUpdate=false; y.matrix.copy(x.matrixWorld); y.matrix.decompose(y.position,y.quaternion,y.scale); y.matrixAutoUpdate=true; y.name=ad+'_'+L.length; G.add(y);
    var b=new THREE.Box3().setFromObject(x); L.push([y.name,q.type.slice(4,9),q.color.getHexString(),img?img.width+'x'+img.height:'-',q.map?q.map.repeat.x+','+q.map.repeat.y+','+q.map.offset.x.toFixed(2):'',q.transparent?'t'+q.opacity:'',geo.attributes.position.count,[b.min.x,b.min.y,b.min.z,b.max.x,b.max.y,b.max.z].map(function(v){return v.toFixed(1)}).join(' ')].join('|')); }); });
  new THREE.GLTFExporter().parse(G,function(buf){ var u=new Uint8Array(buf),s='',K=32768; for(var i=0;i<u.length;i+=K) s+=String.fromCharCode.apply(null,u.subarray(i,i+K)); ok(JSON.stringify({liste:L,glb:btoa(s),stad:{cevre:STAD.cevre,AX:STAD.AX}})); },{binary:true,onlyVisible:false});
 }catch(e){ ok('HATA '+e.stack); } },4000); }); };
