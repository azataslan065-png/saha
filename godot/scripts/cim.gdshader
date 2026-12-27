shader_type spatial;
// Çim: biçme yönüne ve bakışa göre açılıp koyulaşan şeritler, bıçak dokusu (assets/goruntu/cim.png: karanlık, nx, ny, ton), aşınma,
// boyanın bıçaklara tutunduğu çizgiler. Saha ölçüleri dünya koordinatından.
uniform sampler2D doku : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 acik = vec3(0.074, 0.205, 0.038);
uniform vec3 koyu = vec3(0.034, 0.124, 0.022);
uniform float islak = 0.0;
uniform float kar = 0.0;
varying vec3 dunya;
void vertex(){ dunya = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float gur(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
float cizgi(float d, float w){ float a = fwidth(d) * 0.9; return 1.0 - smoothstep(w - a, w + a, abs(d)); }
void fragment(){
	vec2 p = dunya.xz; vec2 a = abs(p);
	vec4 t = texture(doku, p / 1.5); vec4 t2 = texture(doku, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 4.7);
	vec4 t3 = texture(doku, mat2(vec2(0.28, 0.96), vec2(-0.96, 0.28)) * p / 13.0);
	float kr = smoothstep(0.30, 0.95, t.r);
	float n1 = gur(p * 0.16), n2 = gur(p * 0.9);
	// şeritler: 5,5 m; biçme yönü sırayla +z / -z. Bıçaklar kameradan uzağa yatıyorsa gökyüzünü yansıtır (açık), kameraya yatıyorsa koyu görünür
	float s = (52.5 - a.x) / 5.5; float tek = mod(floor(s), 2.0) * 2.0 - 1.0; float sk = min(fract(s), 1.0 - fract(s)) * 5.5;
	float ge = smoothstep(0.0, 0.10 + fwidth(s) * 5.5, sk + (t.r - 0.5) * 0.10); if (a.x > 52.5 || a.y > 34.9) tek = 0.0;
	vec3 v = normalize(CAMERA_POSITION_WORLD - dunya); float egim = v.z / (abs(v.y) + 0.55);
	float se = clamp(tek * ge * (0.30 + 0.55 * clamp(egim, -1.0, 1.0) * sign(egim) ), -1.0, 1.0);
	float ton = 0.5 + 0.5 * se;
	vec3 c = mix(koyu, acik, ton);
	c = mix(c, c * vec3(1.20, 1.02, 0.85), smoothstep(0.55, 0.85, n1) * 0.35);                     // yer yer sararma
	c *= 0.86 + 0.28 * (0.6 * n1 + 0.4 * n2);
	c *= mix(0.38, 1.22, kr) * (0.80 + 0.42 * t.a) * mix(0.66, 1.22, smoothstep(0.35, 0.95, t2.r)) * mix(0.80, 1.12, smoothstep(0.4, 0.9, t3.r)) * (0.90 + 0.22 * t2.a);                         // bıçak araları koyu
	c = mix(c, vec3(0.20, 0.19, 0.075), smoothstep(0.93, 0.99, t.a) * 0.5);                          // kuru bıçak
	// aşınma: kale ağzı ve orta nokta
	float as = exp(-dot((a - vec2(50.5, 0.0)) * vec2(0.42, 0.24), (a - vec2(50.5, 0.0)) * vec2(0.42, 0.24))) * 0.75 + exp(-dot(p, p) * 0.10) * 0.28;
	c = mix(c, vec3(0.17, 0.155, 0.065) * (0.55 + 0.7 * t.r), clamp(as * smoothstep(0.35, 0.75, n2 * 0.6 + t2.r * 0.5), 0.0, 0.7));
	c *= mix(0.74, 1.0, 1.0 - smoothstep(0.0, 0.15, max(a.x - 55.6, a.y - 36.6)));                    // saha kenarı: koyu, şeritsiz çim halı
	float w = 0.06; float L = 0.0;
	L = max(L, cizgi(a.x - 52.5, w) * step(a.y, 34.0 + w));
	L = max(L, cizgi(a.y - 34.0, w) * step(a.x, 52.5 + w));
	L = max(L, cizgi(p.x, w) * step(a.y, 34.0));
	float lp = length(p); L = max(L, cizgi(lp - 9.15, w)); L = max(L, 1.0 - smoothstep(0.11, 0.11 + fwidth(lp) * 1.5, lp));
	float cx = 36.0;
	L = max(L, cizgi(a.x - cx, w) * step(a.y, 20.16 + w)); L = max(L, cizgi(a.y - 20.16, w) * step(cx, a.x) * step(a.x, 52.5));
	float kx = 47.0;
	L = max(L, cizgi(a.x - kx, w) * step(a.y, 9.16 + w)); L = max(L, cizgi(a.y - 9.16, w) * step(kx, a.x) * step(a.x, 52.5));
	float lq = length(vec2(a.x - 41.5, p.y)); L = max(L, 1.0 - smoothstep(0.11, 0.11 + fwidth(lq) * 1.5, lq)); L = max(L, cizgi(lq - 9.15, w) * step(a.x, cx));
	L = max(L, cizgi(length(a - vec2(52.5, 34.0)) - 1.0, w) * step(a.x, 52.5) * step(a.y, 34.0));
	float yakin = 1.0 - clamp(fwidth(p.x) * 18.0, 0.0, 1.0);
	L *= mix(0.86, smoothstep(0.22, 0.55, t.r * 0.75 + t2.r * 0.25 + 0.06), yakin);                   // boya bıçakların ucunda; aralar yeşil kalır
	float pur = 0.88;
	if (kar > 0.0) {
		float n = gur(p * 0.22) * 0.55 + gur(p * 1.3) * 0.25 + t2.r * 0.2; float ort = smoothstep(0.42, 0.62, n + (0.6 - t.r) * 0.22) * kar * 0.90;
		c = mix(c, vec3(0.60, 0.64, 0.70) * (0.62 + 0.30 * t2.r + 0.16 * n2), ort); c = mix(c, vec3(0.86, 0.22, 0.05), L * 0.85); pur = mix(pur, 0.6, ort);
	} else c = mix(c, vec3(0.60, 0.61, 0.58), L);
	float su = islak * smoothstep(0.66, 0.88, gur(p * 0.21 + 7.0) * 0.75 + gur(p * 1.1) * 0.25) * smoothstep(0.75, 0.35, t.r);         // ıslakta birikinti parıltısı
	c *= 1.0 - 0.30 * islak;
	vec3 nn = normalize(vec3((t.g * 2.0 - 1.0) * 0.85 + tek * 0.0, 1.35, (t.b * 2.0 - 1.0) * 0.85 - tek * ge * 0.10));
	nn = normalize(mix(vec3(0.0, 1.0, 0.0), nn, (0.25 + 0.75 * yakin) * (1.0 - 0.8 * su)));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = c;
	ROUGHNESS = mix(mix(pur, 0.60, islak), 0.12, su);
	SPECULAR = mix(0.22, 0.42, islak);
	AO = mix(1.0, 0.55 + 0.45 * t.r, yakin); AO_LIGHT_AFFECT = 0.25;
}
