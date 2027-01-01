shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_opaque;
// Seyirci: oyunun futbolcu modellerinden çekilmiş resim atlası (8 duruş × 7 kişi). Her kişi kameraya dönen tek dörtgen; ışığı kendi
// normalinden alır. Forma takım renginde, bir kısmı günlük giysili. Coşkuda alkıştan kollar havaya geçer ve zıplar.
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform sampler2D atlas_b : filter_linear_mipmap;
uniform vec3 a1 : source_color = vec3(0.8, 0.07, 0.18);
uniform vec3 a2 : source_color = vec3(1.0);
uniform vec3 b1 : source_color = vec3(0.95, 0.76, 0.1);
uniform vec3 b2 : source_color = vec3(0.1, 0.45, 0.2);
uniform float kulup = 0.0;
uniform float isik = 1.0;   // projektör sahaya bakar: gece tribün loş
uniform float cosku = 0.15;
uniform float cosku_taraf = 0.0;
varying flat vec3 ust_renk;
varying flat vec3 alt_renk;
varying flat float gol;
varying flat float flas;
varying flat vec4 giysi;   // x: desen (0 düz, 1 çizgili, 2 bant, 3 yarım), y: atkı, z: bere, w: kişi sayısı
varying flat vec3 iki_renk;
varying flat vec3 ana_renk;
varying flat float uzak;   // türev (fwidth) yerine kişi başı uzaklık: ön derinlik geçişi ile renk geçişi aynı eşiği kullanır, seyirci siyah kalmaz
void vertex(){
	vec4 r = INSTANCE_CUSTOM; vec3 yer = MODEL_MATRIX[3].xyz; bool b = kulup < 0.5 && yer.x > 0.0;
	float et = cosku * ((cosku_taraf == 0.0 || sign(yer.x) == cosku_taraf) ? 1.0 : 0.15);
	float r1 = fract(r.x * 17.0), r2 = fract(r.y * 23.0), r3 = fract(r.z * 31.0);
	float kisi = floor(r.x * 6.999);
	float vur = step(0.5, fract(TIME * (2.0 + r1 * 0.9) + r2));                       // alkış
	float po = r3 < 0.60 ? floor(r2 * 1.999) : 2.0 + floor(r1 * 1.999);                // oturan / ayakta
	if (r.z < et * 0.85) po = 6.0 + floor(r2 * 1.999); else if (r.z < et * 1.4 + 0.06) po = 4.0 + vur;
	float zip = r.z < et * 0.85 ? abs(sin(TIME * (5.0 + r1 * 2.5) + r2 * 6.28)) * et * 0.26 : 0.0;
	float boy = length(MODEL_MATRIX[1].xyz);
	vec3 kam = CAMERA_POSITION_WORLD - yer; uzak = clamp(length(kam) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y * 0.5) * 160.0 / (2.0 * 1.9) - 0.4, 0.0, 1.0); vec2 d = normalize(kam.xz); vec3 sag = vec3(d.y, 0.0, -d.x);
	float ayna = r.y > 0.5 ? -1.0 : 1.0;
	float salla = sin(TIME * (0.8 + r1) + r2 * 6.28) * 0.018 * VERTEX.y;
	vec3 w = yer + sag * (VERTEX.x + salla) * boy + vec3(0.0, (VERTEX.y + zip) * boy, 0.0);
	VERTEX = (w - yer) / boy;   // örnekler yalnız ölçekli: ters matris gerekmez
	UV = vec2((po + (UV.x - 0.5) * ayna * 0.985 + 0.5) / 8.0, (kisi + UV.y) / 7.0);
	NORMAL = vec3(d.x, 0.0, d.y); TANGENT = sag * ayna; BINORMAL = vec3(0.0, 1.0, 0.0);
	vec3 ana = b ? b1 : a1; vec3 iki = b ? b2 : a2;
	vec3 gun = r2 < 0.3 ? vec3(0.02, 0.022, 0.03) : (r2 < 0.5 ? vec3(0.16, 0.17, 0.19) : (r2 < 0.65 ? vec3(0.42) : (r2 < 0.82 ? vec3(0.03, 0.05, 0.12) : vec3(0.14, 0.09, 0.05))));
	// forma tek ton olmasın: eski/yeni, koyu/açık, yıkanmış formalar ve montlar; ana renk biraz söndürülür (kumaş boyası, ışık değil)
	vec3 fr = mix(vec3(dot(ana, vec3(0.3, 0.6, 0.1))), ana, 0.70 + 0.22 * r2); fr *= mix(0.48, 1.0, r1 * 0.65 + r3 * 0.35);
	ust_renk = r.w < 0.56 ? fr : (r.w < 0.66 ? iki * (0.55 + 0.35 * r1) : (r.w < 0.74 ? mix(fr, vec3(0.03, 0.035, 0.045), 0.72) : gun * (0.8 + 0.5 * r1)));
	float q1 = fract(r.x * 71.0 + r.y * 13.0), q2 = fract(r.y * 97.0 + r.z * 7.0), q3 = fract(r.w * 53.0 + r.x * 29.0);   // giysi (2 Oca 2027)
	giysi = vec4(r.w < 0.66 ? floor(q1 * 5.2) : 0.0, step(q2, 0.34), step(q3, 0.20), q1 * 6.28); iki_renk = iki * (0.62 + 0.3 * r1); ana_renk = ana * (0.55 + 0.3 * r2);
	alt_renk = r1 < 0.45 ? vec3(0.035, 0.05, 0.09) : (r1 < 0.8 ? vec3(0.018, 0.018, 0.022) : vec3(0.16, 0.13, 0.09));
	flas = step(0.9988 - et * 0.003, fract(sin(floor(TIME * 7.0 + r1 * 9.0) * 12.9898 + r.x * 78.233 + r.y * 37.7) * 43758.5)) * (1.0 - fract(TIME * 7.0 + r1 * 9.0)) * step(0.62, isik < 0.7 ? 1.0 : 0.0);   // gece tribünde fotoğraf flaşları
	gol = COLOR.r;                                                                       // sıra yüksekliği (çatı gölgesi)
}
void fragment(){
	vec4 t = texture(atlas, UV); vec4 m = texture(atlas_b, UV);
	float uz = uzak;
	ALPHA = clamp(t.a + uz * 0.23, 0.0, 1.0) * step(0.02, t.a); ALPHA_SCISSOR_THRESHOLD = 0.45;   // eşik SABİT kalmalı: değişken eşik Mobil işleyicide seyirciyi siyah bırakıyor; uzaklık payı ALPHA'ya eklenir
	float ay = 1.0 - fract(UV.y * 7.0); float ao = mix(0.35, 1.0, smoothstep(0.10, 0.62, ay));   // bacaklar öndeki sıranın gölgesinde
	vec2 hu = fract(UV * vec2(8.0, 7.0)); vec2 ht = vec2(0.0, 1.0 / 7.0); float yk = 1.0 - smoothstep(0.15, 0.75, uz); vec3 ust = ust_renk; float fx = hu.x - 0.5; float kvr = 0.0; float oz = 0.0; vec3 oz_renk = vec3(0.0);
	if (yk > 0.0) {   // yakındaki seyirci: forma deseni, kumaş kıvrımı, atkı ve bere
		float d = giysi.x == 1.0 ? step(0.5, fract(fx * 17.0 + 0.25)) : (giysi.x == 2.0 ? step(abs(hu.y - 0.40), 0.030) : (giysi.x == 3.0 ? step(0.0, fx) : 0.0));
		ust = mix(ust, iki_renk, d * yk);
		kvr = (sin(hu.y * 118.0 + sin(fx * 40.0 + giysi.w) * 1.9) * smoothstep(0.36, 0.56, hu.y) + sin((hu.y - abs(fx) * 1.2) * 92.0 + giysi.w) * 0.7) * m.r * yk;
		float ustte = texture(atlas_b, UV - ht * 0.046).r, bas = texture(atlas, UV - ht * 0.052).a;
		float boyun = m.r * (1.0 - smoothstep(0.25, 0.7, ustte)) * step(abs(fx), 0.105);                      // yakanın çevresi
		float uc = m.r * step(abs(abs(fx) - 0.046), 0.019) * step(texture(atlas_b, UV - ht * 0.15).r, 0.4);     // göğse sarkan iki uç
		oz = giysi.y * max(boyun, uc) * yk; oz_renk = mix(ana_renk, iki_renk, step(0.5, fract((hu.y + abs(fx) * 0.6) * 24.0)));
		float bere = giysi.z * step(0.5, t.a) * (1.0 - smoothstep(0.3, 0.7, bas)) * step(abs(fx), 0.075) * (1.0 - step(0.15, m.r + m.g)) * yk; if (bere > oz) { oz = bere; oz_renk = giysi.w > 3.1 ? ana_renk : vec3(0.045, 0.05, 0.065); }
	}
	float ms = m.r + m.g; vec3 boya = mix(vec3(1.0), (ust * 0.90 * m.r + alt_renk * m.g) / max(ms, 0.001), clamp(ms * 1.15, 0.0, 1.0));   // bel: iki bölge karışır, beyaz kumaş açığa çıkmaz
	vec3 cr = t.rgb * mix(0.62, 0.95, clamp(ms, 0.0, 1.0)) * boya; cr = mix(cr, mix(vec3(dot(cr, vec3(0.3, 0.6, 0.1))), cr, 1.08), uz); ALBEDO = max(cr, vec3(0.0)) * ao * isik * mix(0.92, 1.05, uz);
	if (oz > 0.0) ALBEDO = mix(ALBEDO, oz_renk * (0.55 + 0.45 * dot(t.rgb, vec3(0.333))) * ao * isik, clamp(oz, 0.0, 1.0));
	ALBEDO *= 1.0 + kvr * 0.085;
	vec2 n = vec2(m.b, m.a) * 2.0 - 1.0 + vec2(kvr * 0.05, kvr * 0.16);
	NORMAL = normalize(TANGENT * n.x + BINORMAL * (n.y + mix(0.25, 0.75, uz)) + NORMAL * sqrt(max(0.05, 1.0 - dot(n, n))));
	EMISSION = vec3(1.0, 1.0, 1.05) * 2.0 * flas * 1.4 * smoothstep(0.045, 0.0, length((fract(UV * vec2(8.0, 7.0)) - vec2(0.5, 0.42)) * vec2(0.6, 1.0)));
	ROUGHNESS = 0.95; AO = ao; AO_LIGHT_AFFECT = 0.5; BACKLIGHT = vec3(0.04);
}
