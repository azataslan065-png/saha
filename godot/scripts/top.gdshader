shader_type spatial;
// Klasik siyah-beyaz top: nesne uzayında 12 beşgen merkezi (ikosahedron köşeleri).
uniform vec3 govde = vec3(0.95);   // karlı havada turuncu
varying vec3 yer;
void vertex(){ yer = normalize(VERTEX); }
void fragment(){
	float p = 1.618034;
	vec3 k[12] = vec3[](vec3(0,1,p),vec3(0,-1,p),vec3(0,1,-p),vec3(0,-1,-p),vec3(1,p,0),vec3(-1,p,0),vec3(1,-p,0),vec3(-1,-p,0),vec3(p,0,1),vec3(-p,0,1),vec3(p,0,-1),vec3(-p,0,-1));
	float en = 0.0;
	for(int i=0;i<12;i++){ en = max(en, dot(yer, normalize(k[i]))); }
	float siyah = smoothstep(0.90, 0.915, en);
	ALBEDO = mix(govde, vec3(0.06), siyah);
	ROUGHNESS = 0.38;
	SPECULAR = 0.6;
}
