shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Tribün (saha.html taraftarTribunBoya): her koltukta bir taraftar; gövde takımın iki renginden (%72 ana), baş + saç, arada atkı ve bayrak.
// Nötr statta sahanın iki yarısı iki takımın, kulüp stadında hepsi ev sahibinin. Coşku arttıkça zıplar.
uniform vec3 a1 : source_color = vec3(0.8, 0.07, 0.18);
uniform vec3 a2 : source_color = vec3(1.0);
uniform vec3 b1 : source_color = vec3(0.95, 0.76, 0.1);
uniform vec3 b2 : source_color = vec3(0.1, 0.45, 0.2);
uniform float sira = 13.0;
uniform float koltuk = 788.0;
uniform float kulup = 0.0;
uniform float cosku = 0.15;
uniform float cosku_taraf = 0.0;   // -1: x<0 tarafı, 1: x>0 tarafı, 0: hepsi
varying float wx;
void vertex(){ wx = (MODEL_MATRIX * vec4(VERTEX, 1.0)).x; }
float h1(vec2 p){ p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.31); }
void fragment(){
	vec2 g = vec2(UV.x * koltuk, (1.0 - UV.y) * sira);
	vec2 h = floor(g); vec2 f = fract(g);
	float r1 = h1(h + 1.7), r2 = h1(h + 9.1), r3 = h1(h + 23.4), r4 = h1(h + 41.9);
	bool b = kulup < 0.5 && wx > 0.0;
	float et = cosku * ((cosku_taraf == 0.0 || sign(wx) == cosku_taraf) ? 1.0 : 0.15);
	float zip = et * 0.22 * abs(sin(TIME * (5.0 + r1 * 3.0) + r2 * 6.28)) * step(r3, 0.25 + et);
	float y = f.y + (r2 < 0.45 ? 0.1 : 0.0) + zip;
	vec3 ana = b ? b1 : a1; vec3 iki = b ? b2 : a2;
	vec3 gov = (r1 < 0.72 ? ana : iki) * (0.6 + 0.5 * r4);
	vec3 ten = r3 < 0.25 ? vec3(0.74, 0.46, 0.27) : (r3 < 0.5 ? vec3(0.58, 0.34, 0.17) : (r3 < 0.75 ? vec3(0.43, 0.2, 0.09) : vec3(0.69, 0.4, 0.19)));
	vec3 c = mix(ana, iki, step(0.72, r1)) * 0.35;
	float gx = abs(f.x - 0.5);
	if (y > 0.36 && gx < 0.42) c = gov;
	if (y > 0.1 && y < 0.38 && gx < 0.25) c = ten;
	if (y > 0.04 && y < 0.15 && gx < 0.25) c = vec3(0.02, 0.014, 0.01) * (1.0 + r4 * 3.0);
	if (r4 < 0.12 && y > 0.0 && y < 0.12) c = iki;
	float uz = clamp(fwidth(g.x) - 0.6, 0.0, 1.0);   // uzakta titreşmesin: sıranın ortalama rengi
	vec3 ort = mix(ana, iki, 0.28) * 0.72;
	ALBEDO = mix(c, ort, uz * 0.75);
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * 0.2;
}
