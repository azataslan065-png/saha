shader_type spatial;
// Çim: 5,25 m biçilmiş şeritler, yakında doku ve normal kırılması, uzakta gürültüyle ton farkı.
// Saha çizgileri gerçek ölçülerde, dünya koordinatından ve kenar yumuşatmalı.
// Temas gölgesi: oyuncu ayağı ve top altında yalnız ortam ışığını kısar (AO) → güneş gölgesiyle çift kararma olmaz.
uniform vec3 acik : source_color = vec3(0.19, 0.42, 0.15);
uniform vec3 koyu : source_color = vec3(0.15, 0.35, 0.115);
uniform vec4 temas[24];   // x,z konum · z yarıçap · w yükseklik
varying vec3 dunya;

void vertex(){ dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float cizgi(float d, float w){ float a = fwidth(d) * 1.2; return 1.0 - smoothstep(w - a, w + a, abs(d)); }

void fragment(){
	vec2 p = dunya.xz;
	vec2 a = abs(p);
	float serit = mod(floor((p.x + 52.5) / 5.25), 2.0);
	vec3 c = mix(acik, koyu, serit);
	// uzak ton farkı + yakın çim lifi (fwidth ile uzakta söner → titreşmez)
	c *= 0.9 + 0.14 * gur(p * 0.3) + 0.05 * gur(p * 2.7);
	float lif_g = 1.0 - smoothstep(0.02, 0.08, fwidth(p.x * 40.0) * 0.1);
	float lif = gur(p * vec2(55.0, 9.0)) * 0.6 + gur(p * vec2(9.0, 55.0)) * 0.4;
	c *= mix(1.0, 0.86 + 0.26 * lif, lif_g);
	// saha çizgileri (12 cm)
	float w = 0.06;
	float L = 0.0;
	L = max(L, cizgi(a.x - 52.5, w) * step(a.y, 34.0 + w));
	L = max(L, cizgi(a.y - 34.0, w) * step(a.x, 52.5 + w));
	L = max(L, cizgi(p.x, w) * step(a.y, 34.0));
	L = max(L, cizgi(length(p) - 9.15, w));
	L = max(L, 1.0 - smoothstep(0.15, 0.15 + fwidth(length(p)) * 1.5, length(p)));
	float cx = 52.5 - 16.5;                                   // ceza sahası 16,5 x 40,32
	L = max(L, cizgi(a.x - cx, w) * step(a.y, 20.16));
	L = max(L, cizgi(a.y - 20.16, w) * step(cx, a.x) * step(a.x, 52.5));
	float kx = 52.5 - 5.5;                                    // kale alanı 5,5 x 18,32
	L = max(L, cizgi(a.x - kx, w) * step(a.y, 9.16));
	L = max(L, cizgi(a.y - 9.16, w) * step(kx, a.x) * step(a.x, 52.5));
	vec2 pn = vec2(a.x - 41.5, p.y);                          // penaltı noktası 11 m ve yay
	L = max(L, 1.0 - smoothstep(0.11, 0.11 + fwidth(length(pn)) * 1.5, length(pn)));
	L = max(L, cizgi(length(pn) - 9.15, w) * step(a.x, cx));
	L = max(L, cizgi(length(vec2(a.x - 52.5, a.y - 34.0)) - 1.0, w) * step(a.x, 52.5) * step(a.y, 34.0));
	c = mix(c, vec3(0.92), L * 0.95);
	ALBEDO = c;
	ROUGHNESS = mix(0.9, 0.7, L);
	SPECULAR = 0.3;
	// yakında hafif normal kırılması (biçilmiş çim yönü)
	NORMAL_MAP = vec3(0.5 + (lif - 0.5) * 0.25 * lif_g, 0.5 + (serit - 0.5) * 0.12, 1.0);
	float ao = 1.0;
	for (int i = 0; i < 24; i++) {
		vec4 t = temas[i];
		float r = t.z * (1.0 + t.w * 0.6);
		float k = 1.0 - smoothstep(0.0, r, distance(p, t.xy));
		ao *= 1.0 - k * k * 0.8 * exp(-t.w * 2.5);
	}
	AO = ao;
	AO_LIGHT_AFFECT = 0.0;
}
