shader_type spatial;
// Futbolcu gövdesi + forma. Bölge, bağlama pozundaki (T-poz) köşe konumundan seçilir (CUSTOM0 = dinlenme konumu):
// forma (gövde + kısa kol), şort, tozluk, krampon; geri kalanı ten dokusu. Kenarlar piksel başına keskin.
uniform sampler2D ten : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D ten_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D ten_puruz : hint_roughness_g, filter_linear_mipmap;
uniform vec3 forma_rengi : source_color = vec3(0.85, 0.1, 0.1);
uniform vec3 forma_ikinci : source_color = vec3(0.95, 0.95, 0.95);   // yaka, kol ucu
uniform vec3 sort_rengi : source_color = vec3(0.95, 0.95, 0.95);
uniform vec3 tozluk_rengi : source_color = vec3(0.85, 0.1, 0.1);
uniform vec3 krampon_rengi : source_color = vec3(0.1, 0.1, 0.12);
varying vec3 dinlenme;

void vertex(){ dinlenme = CUSTOM0.xyz; }

float kumas(vec3 p){
	// örgü dokusu hissi: ince çapraz desen
	return 0.93 + 0.07 * sin(p.x * 900.0 + p.y * 900.0) * sin(p.y * 900.0 - p.z * 900.0);
}

void fragment(){
	vec3 p = dinlenme;
	float ax = abs(p.x);
	vec3 deri = texture(ten, UV).rgb;
	vec3 c = deri;
	float bez = 0.0;            // 1: kumaş
	float kol = step(0.19, ax) * step(1.25, p.y);
	// forma: gövde (bel–yaka) ve kısa kol
	// yaka: boyun ekseni çevresinde halka (boyun ~ x 0, z -0,03); içi ten, kenarı ikinci renk
	float boyun_r = length(vec2(p.x, p.z + 0.03));
	float boyun = step(1.43, p.y) * step(boyun_r, 0.082 + max(0.0, 1.5 - p.y) * 0.4);
	float govde = (1.0 - kol) * step(0.975, p.y) * step(p.y, 1.56) * (1.0 - boyun);
	float kolluk = kol * step(ax, 0.36);
	float forma = max(govde, kolluk);
	float yaka = govde * step(1.43, p.y) * step(boyun_r, 0.1 + max(0.0, 1.5 - p.y) * 0.4);
	float serit = max(kolluk * step(0.335, ax), yaka);
	c = mix(c, mix(forma_rengi, forma_ikinci, serit), forma);
	// şort, tozluk, krampon
	float sort = (1.0 - kol) * step(0.63, p.y) * step(p.y, 0.975);
	c = mix(c, sort_rengi, sort);
	float tozluk = step(0.105, p.y) * step(p.y, 0.5);
	c = mix(c, tozluk_rengi * (0.95 + 0.05 * step(0.47, p.y)), tozluk);
	// ayağın kendisi çizilmez: üstünü krampon kabuğu (futbolcu.gd → _krampon_kur) örter
	if (p.y < 0.1 && ax < 0.3) { discard; }
	float krampon = 0.0;
	c = mix(c, krampon_rengi, krampon);
	bez = max(max(forma, sort), tozluk);
	ALBEDO = c * mix(1.0, kumas(p), bez);
	ROUGHNESS = mix(texture(ten_puruz, UV).g, 0.78, bez);
	ROUGHNESS = mix(ROUGHNESS, 0.35, krampon);
	NORMAL_MAP = mix(texture(ten_normal, UV).rgb, vec3(0.5, 0.5, 1.0), max(bez, krampon) * 0.8);
	SPECULAR = mix(0.5, 0.25, bez);
}
