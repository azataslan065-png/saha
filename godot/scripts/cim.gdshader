shader_type spatial;
// Çim: biçilmiş şeritler + gürültü + saha çizgileri (dünya koordinatından, kenar yumuşatmalı).
uniform vec3 acik = vec3(0.056, 0.335, 0.075);
uniform vec3 koyu = vec3(0.038, 0.235, 0.052);
uniform float islak = 0.0;   // yağmurda koyu ve parlak çim
uniform float kar = 0.0;     // karla kaplı zemin: lekeli kar örtüsü, yer yer çim; çizgiler soluk yeşil
varying vec3 dunya;
void vertex(){ dunya = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz; }
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float gur(vec2 p){ vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x), mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x), f.y); }
float cizgi(float d, float w){ float a = fwidth(d) * 1.2; return 1.0 - smoothstep(w - a, w + a, abs(d)); }
void fragment(){
	vec2 p = dunya.xz;
	float serit = mod(floor((p.x + 52.5) / 7.5), 2.0);
	vec3 c = mix(acik, koyu, serit);
	c *= 0.90 + 0.14 * gur(p * 0.35) + 0.06 * gur(p * 3.1);
	float w = 0.06;
	float L = 0.0;
	vec2 a = abs(p);
	// dış çizgiler
	L = max(L, cizgi(a.x - 52.5, w) * step(a.y, 34.0 + w));
	L = max(L, cizgi(a.y - 34.0, w) * step(a.x, 52.5 + w));
	// orta çizgi ve orta yuvarlak
	L = max(L, cizgi(p.x, w) * step(a.y, 34.0));
	L = max(L, cizgi(length(p) - 9.15, w));
	L = max(L, 1.0 - smoothstep(0.18, 0.18 + fwidth(length(p)) * 1.5, length(p)));
	// ceza sahası (16.5 x 40.32) ve kale alanı (5.5 x 18.32)
	float cx = 52.5 - 16.5;
	L = max(L, cizgi(a.x - cx, w) * step(a.y, 20.16));
	L = max(L, cizgi(a.y - 20.16, w) * step(cx, a.x) * step(a.x, 52.5));
	float kx = 52.5 - 5.5;
	L = max(L, cizgi(a.x - kx, w) * step(a.y, 9.16));
	L = max(L, cizgi(a.y - 9.16, w) * step(kx, a.x) * step(a.x, 52.5));
	// penaltı noktası ve yay
	vec2 pn = vec2(a.x - 41.5, p.y);
	L = max(L, 1.0 - smoothstep(0.15, 0.15 + fwidth(length(pn)) * 1.5, length(pn)));
	L = max(L, cizgi(length(pn) - 9.15, w) * step(a.x, cx));
	// korner yayları
	L = max(L, cizgi(length(vec2(a.x - 52.5, a.y - 34.0)) - 1.0, w) * step(a.x, 52.5) * step(a.y, 34.0));
	if (kar > 0.0) {
		float n = gur(p * 0.22) * 0.6 + gur(p * 1.3) * 0.3 + gur(p * 7.0) * 0.1;
		float ort = smoothstep(0.34, 0.58, n) * kar * 0.92;
		c = mix(c, vec3(0.62, 0.65, 0.67) * (0.92 + 0.1 * gur(p * 4.0)), ort);
		c = mix(c, vec3(0.5, 0.62, 0.5), L * 0.85);
	} else {
		c = mix(c, vec3(0.93), L * 0.92);
	}
	c *= 1.0 - 0.2 * islak;
	ALBEDO = c;
	ROUGHNESS = mix(0.92, 0.32, islak);
	SPECULAR = mix(0.25, 0.55, islak);
}
