shader_type canvas_item;
// Tekrar geçişleri: tip 1 geri sarma, 2 hızlı yaklaşma, 3 stat ışıkları, 4 takım bayrağı, 5 altıgen file, 6 sinema perdesi. p: 0→1, görüntü 0,5'te değişir.
uniform sampler2D ekran : hint_screen_texture, filter_linear, repeat_disable;
uniform int tip = 1;
uniform float p = 0.0;
uniform float en = 2.0;
uniform vec3 r1 : source_color = vec3(0.78, 0.06, 0.18);
uniform vec3 r2 : source_color = vec3(1.0);
float h1(float n){ return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 v){ return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
vec3 al(vec2 u){ return textureLod(ekran, clamp(u, vec2(0.002), vec2(0.998)), 0.0).rgb; }
vec2 ayna(vec2 u){ return abs(mod(u + 1.0, 2.0) - 1.0); }

vec3 geri_sar(vec2 u, float q){
	float k = floor(p * 34.0); float s = pow(q, 1.6);
	float bant = floor(u.y * 46.0); float kay = (h2(vec2(bant, k)) - 0.5) * 0.16 * s * step(0.45, h2(vec2(bant * 0.31, k + 3.0)));
	float dalga = sin(u.y * 9.0 + p * 60.0) * 0.012 * s;
	vec2 v = vec2(u.x + kay + dalga, fract(u.y + s * p * 7.0));
	v.x = ayna(vec2(v.x, 0.0)).x; float c = 0.011 * s;
	vec3 r = vec3(al(v + vec2(c, 0.0)).r, al(v).g, al(v - vec2(c, 0.0)).b);
	float g = dot(r, vec3(0.3, 0.59, 0.11)); r = mix(r, vec3(g) * vec3(0.86, 0.98, 1.08), 0.7 * s);
	r *= 1.0 - 0.28 * s * step(0.5, fract(u.y * 150.0));
	float iz = 0.0; for (int i = 0; i < 4; i++){ float y = fract(h1(float(i) + 2.0) + p * (2.2 + float(i) * 0.7)); float d = abs(u.y - y); iz += smoothstep(0.028, 0.0, d) * step(0.35, h2(vec2(floor(u.x * 90.0), k + float(i)))); }
	return r + vec3(0.75) * min(iz, 1.0) * s;
}
vec3 yaklas(vec2 u, float q){
	float s = q * q; vec2 d = u - 0.5; float ol = p < 0.5 ? 1.0 - 0.72 * s : 1.0 + 0.5 * s; vec3 t = vec3(0.0); float w = 0.0;
	float ac = (p < 0.5 ? 1.0 : -1.0) * 0.16 * s; d.x *= en; d = mat2(vec2(cos(ac), sin(ac)), vec2(-sin(ac), cos(ac))) * d; d.x /= en;
	float j = h2(u * 731.0 + p);
	for (int i = 0; i < 18; i++){ float a = (float(i) + j) / 18.0; float g = 1.0 - a * 0.42 * s; vec3 c = al(ayna(0.5 + d * ol * g)); float e = 0.4 + a; t += c * e; w += e; }
	t /= w; return t * (1.0 + 0.35 * s) + vec3(0.9, 0.95, 1.0) * 0.22 * s * smoothstep(0.15, 0.9, length(d));
}
vec3 isik(vec2 u, float q){
	float s = pow(q, 1.7); vec2 a = vec2(u.x * en, u.y); vec3 c = al(u + (u - 0.5) * -0.03 * s); float t = 0.0;
	for (int i = 0; i < 4; i++){
		vec2 m = vec2((float(i) + 0.5) / 4.0 * en, -0.03); vec2 d = a - m; float l = length(d); float an = atan(d.y, d.x);
		t += 0.055 * s / (l * l * 2.2 + 0.012) + s * 0.75 * pow(abs(sin(an * 5.0 + float(i) * 1.3 + p * 1.6)), 14.0) / (0.35 + l * 1.4) + s * 0.05 / (abs(d.y - 0.03) * 9.0 + 0.05) / (1.0 + l * 2.5);
	}
	vec3 w = vec3(1.0, 0.965, 0.88); c = c * (1.0 + 2.2 * s) + w * t; return mix(c, w, smoothstep(0.62, 0.96, q));
}
vec3 bayrak(vec2 u, float q){
	float son = 1.0 + 0.24; float on = mix(-0.24, son, smoothstep(0.0, 0.5, p)); float ar = mix(-0.24, son, smoothstep(0.5, 1.0, p));
	float dl = sin(u.y * 7.0 + p * 11.0) * 0.035 + sin(u.y * 15.0 - p * 9.0) * 0.012 - (u.y - 0.5) * 0.16;
	float x0 = ar + dl; float x1 = on + dl; vec3 c = al(u);
	c *= 1.0 - 0.45 * smoothstep(0.07, 0.0, max(u.x - x1, x0 - u.x)) ;
	if (u.x > x0 && u.x < x1){
		float f = u.x * 15.0 + sin(u.y * 5.0 + p * 7.0) * 1.3 - p * 17.0; float k = sin(f) * 0.6 + sin(f * 0.47 + u.y * 4.0) * 0.4; float eg = cos(f);
		float se = u.y + k * 0.03; vec3 z = (mod(floor(se * 5.0 + 0.0), 2.0) < 0.5) ? r1 : r2;
		z *= 0.6 + 0.3 * k + 0.16; z += vec3(0.16) * pow(max(0.0, eg * 0.5 + 0.5), 5.0);
		z *= 0.965 + 0.035 * sin(u.x * en * 1100.0) * sin(u.y * 1100.0);
		c = z * mix(0.6, 1.0, smoothstep(0.0, 0.02, min(u.x - x0, x1 - u.x)));
	}
	return c;
}
// Futbol oyunu yayını tarzı altıgen süpürme: karolar soldan sağa eğik bir dalgayla dönerek kapanır, parıltı geçer, aynı yönde dönerek açılır.
vec4 karo(vec2 a, out vec2 id){   // xy: hücre içi konum, z: kenara uzaklık (0 orta, 0.5 kenar)
	vec2 s = vec2(1.0, 1.7320508); vec2 h = s * 0.5; vec2 g1 = mod(a, s) - h; vec2 g2 = mod(a - h, s) - h; vec2 g = dot(g1, g1) < dot(g2, g2) ? g1 : g2;
	id = a - g; vec2 b = abs(g); return vec4(g, max(dot(b, normalize(s)), b.x), 0.0);
}
vec3 file(vec2 u, float q){
	const float N = 5.2; vec2 m = vec2((u.x - 0.5) * en, u.y - 0.5); vec3 c = al(0.5 + (u - 0.5) * (1.0 - 0.05 * q));
	float uz = en * 0.5 + 0.5 * 0.45; vec3 koyu = mix(vec3(0.012, 0.02, 0.045), r1, 0.10);
	// önden ve arkadan giden saydam büyük karolar (derinlik)
	vec2 iy; vec4 y = karo(m * 2.3 + vec2(-p * 2.2, 0.3), iy); float ye = (iy.x / 2.3 + iy.y / 2.3 * 0.45) / uz * 0.5 + 0.5;
	float yk = smoothstep(0.0, 0.10, p * 1.9 - ye * 0.92 + 0.10) * smoothstep(0.0, 0.12, ye * 0.92 + 0.12 - (p * 1.9 - 0.86));
	c = mix(c, mix(r1, vec3(1.0), 0.25), yk * (0.16 + 0.5 * smoothstep(0.455, 0.49, y.z)) * step(y.z, 0.492));
	vec2 id; vec4 k = karo(m * N, id); float e = (id.x / N + id.y / N * 0.45) / uz * 0.5 + 0.5; float t = h2(floor(id * 3.0 + 0.5));   // e: eğik eksen 0..1
	float gi = clamp((p * 2.0 - e * 0.56 - t * 0.05) / 0.32, 0.0, 1.0); float ci = clamp((p * 2.0 - 1.07 - e * 0.56 - t * 0.05) / 0.32, 0.0, 1.0);
	float ac = smoothstep(0.0, 1.0, gi) * (1.0 - smoothstep(0.0, 1.0, ci));                       // 0 yan, 1 tam karşıya dönük
	float w = sin(ac * 1.5707963);
	if (w > 0.01){
		vec2 g = vec2(k.x / w, k.y / mix(0.86, 1.0, w)); vec2 b = abs(g); float d = max(dot(b, vec2(0.5, 0.8660254)), b.x);
		float sin_ = 0.5 + 0.012 * w;
		if (d < sin_){
			float ton = clamp(e * 0.75 + t * 0.35, 0.0, 1.0); vec3 z = mix(koyu, mix(r1 * 0.62, r1, t), smoothstep(0.35, 1.0, ton) * 0.9);
			if (t > 0.90) z = mix(r2, r1, 0.12);
			z *= 0.72 + 0.55 * (0.5 - g.y) + 0.18 * (g.x);                                   // ışık üstten
			float ic = smoothstep(0.36, 0.352, d); z *= mix(1.0, 0.86, ic); z += vec3(0.10) * smoothstep(0.012, 0.0, abs(d - 0.356));   // iç çerçeve
			z += mix(r1, vec3(1.0), 0.7) * smoothstep(0.462, 0.49, d) * 0.42;                          // ince parlak kenar
			z += vec3(1.0) * pow(1.0 - w, 2.0) * 0.8;                                            // dönerken parlar
			float px = m.x + m.y * 0.45 - mix(-en * 0.9, en * 0.9, clamp((p - 0.26) / 0.48, 0.0, 1.0)); z += mix(r2, vec3(1.0), 0.6) * exp(-px * px * 26.0) * 0.55 + vec3(1.0) * exp(-px * px * 900.0) * 0.35;   // geçen parıltı
			c = z;
		}
	}
	// öndeki ve arkadaki ışık çizgileri
	float eks = (m.x + m.y * 0.45) / uz * 0.5 + 0.5; float on = p * 2.0 / 0.72 - 0.12; float ar = (p * 2.0 - 1.07) / 0.72 - 0.10; float cz = pow(abs(sin(u.y * 41.0 + floor(u.y * 13.0))), 40.0);
	c += mix(r1, vec3(1.0), 0.65) * (exp(-pow((eks - on) * 9.0, 2.0)) + exp(-pow((eks - ar) * 9.0, 2.0))) * (0.16 + 0.65 * cz) * smoothstep(0.0, 0.08, q);
	return c;
}
vec3 perde(vec2 u, float q){
	float k = smoothstep(0.0, 1.0, min(q * 1.12, 1.0)); float y = abs(u.y - 0.5) * 2.0; float ac = 1.0 - k;
	vec2 v = vec2(0.5 + (u.x - 0.5) * (1.0 - 0.10 * k), 0.5 + (u.y - 0.5) * (1.0 - 0.10 * k)); vec3 c = al(v);
	float g = dot(c, vec3(0.3, 0.59, 0.11)); c = mix(c, vec3(g) * vec3(1.05, 1.0, 0.9), k * 0.6) * (1.0 - 0.35 * k);
	c = mix(c, vec3(0.012, 0.016, 0.02), smoothstep(ac - 0.004, ac + 0.004, y));
	float cz = exp(-abs(y - ac) * 90.0) * k * step(0.02, k); float uc = exp(-pow((u.x - 0.5) * 2.3, 2.0));
	c += mix(r1, vec3(1.0), 0.55) * cz * uc * 0.9;
	float par = smoothstep(0.86, 1.0, k); float x = u.x - mix(-0.3, 1.3, clamp((p - 0.38) / 0.24, 0.0, 1.0));
	return c + vec3(0.85, 0.95, 1.0) * par * exp(-abs(u.y - 0.5) * 130.0) * exp(-x * x * 14.0) * 1.6;
}
void fragment(){
	vec2 u = UV; float q = 1.0 - abs(2.0 * p - 1.0); vec3 c;
	if (tip == 1) c = geri_sar(u, q); else if (tip == 2) c = yaklas(u, q); else if (tip == 3) c = isik(u, q);
	else if (tip == 4) c = bayrak(u, q); else if (tip == 5) c = file(u, q); else c = perde(u, q);
	COLOR = vec4(c, 1.0);
}
