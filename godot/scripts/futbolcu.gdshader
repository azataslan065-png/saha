shader_type spatial;
// Yeni futbolcunun forma, şort ve tozluğu tek ağda: köşe rengi bölgeyi (r) ve sırtı (g) söyler, UV2 = bağlama duruşundaki yer (x, y)
render_mode cull_disabled, diffuse_burley;
uniform sampler2D doku : source_color, filter_linear_mipmap;      // kırmızı: ana renk, yeşil: şerit/dikiş
uniform sampler2D kabarti : hint_normal, filter_linear_mipmap;
uniform sampler2D kumas : hint_normal, filter_linear_mipmap, repeat_enable;   // örgü ayrıntısı (Poly Haven bi_stretch, CC0)
uniform sampler2D rakam : filter_linear_mipmap;
uniform vec3 renk_a : source_color = vec3(0.8, 0.1, 0.1);
uniform vec3 renk_b : source_color = vec3(1.0);
uniform vec3 sort_renk : source_color = vec3(1.0);
uniform vec3 tozluk_renk : source_color = vec3(0.8, 0.1, 0.1);
uniform vec3 yazi : source_color = vec3(1.0);
uniform int desen = 0;
uniform int numara = 0;
varying vec2 yer;
varying vec2 bolge;
void vertex() { yer = UV2; bolge = COLOR.rg; }
float hane(int d, vec2 p) { if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0) return 0.0; return texture(rakam, vec2((float(d) + p.x) / 10.0, 1.0 - p.y)).r; }
float sayi(vec2 p, float h) {
	float w = h * 0.62;
	if (numara < 10) return hane(numara, vec2(p.x / w + 0.5, p.y / h + 0.5));
	return max(hane(numara / 10, vec2(p.x / w + 1.0, p.y / h + 0.5)), hane(numara % 10, vec2(p.x / w, p.y / h + 0.5)));
}
void fragment() {
	vec3 t = texture(doku, UV).rgb;
	float k = smoothstep(0.35, 0.65, clamp(t.g / max(t.r + t.g, 0.02), 0.0, 1.0));
	float isik = clamp(max(t.r, t.g) * 1.05, 0.35, 1.0);
	vec3 c;
	if (bolge.r > 0.83) {
		float d = 0.0; float x = yer.x; float y = yer.y;
		if (desen == 1) d = step(0.5, fract(x * 7.0 + 0.25)) * step(abs(x), 0.2);
		else if (desen == 2) d = step(0.5, fract(y * 7.5));
		else if (desen == 3) d = step(0.0, x);
		else if (desen == 4) d = step(abs(y - 1.27), 0.055);
		else if (desen == 5) d = step(abs(x * 0.8 + (y - 1.25)), 0.05);
		c = mix(renk_a, renk_b, max(d, k));
		if (numara > 0) {
			if (bolge.g > 0.5) { if (desen > 0) c = mix(c, renk_a, step(length((yer - vec2(0.0, 1.24)) / vec2(0.16, 0.17)), 1.0)); c = mix(c, yazi, sayi(vec2(-x, y - 1.24), 0.25)); }
			else c = mix(c, yazi, sayi(vec2(x + 0.085, y - 1.335), 0.07));
		}
	} else if (bolge.r > 0.5) c = mix(sort_renk, sort_renk * 0.72, k * 0.6);
	else c = mix(tozluk_renk, mix(renk_b, tozluk_renk * 0.7, step(distance(renk_b, tozluk_renk), 0.15)), step(0.425, yer.y) * 0.9);
	// kumaş: örgü dokusu, kırışık gölgesi, kenarda hav parlaması
	vec3 kn = texture(kumas, UV * 26.0).rgb * 2.0 - 1.0; vec3 bn = texture(kabarti, UV).rgb * 2.0 - 1.0; float yk = clamp(fwidth(UV.x) * 900.0, 0.0, 1.0);
	float kiv = clamp(1.0 - length(bn.xy) * 0.55, 0.55, 1.0); float hav = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.90) * mix(0.93 + 0.14 * kn.x, 1.0, yk);
	ALBEDO = c * isik * kiv * 0.86 + c * hav * 0.18;
	vec2 bb = bn.xy * 1.55 + kn.xy * 0.45 * (1.0 - yk); NORMAL_MAP = vec3(clamp(bb, vec2(-0.95), vec2(0.95)) * 0.5 + 0.5, 1.0); NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = 0.78 - 0.10 * kn.y * (1.0 - yk); SPECULAR = 0.28; AO = kiv; AO_LIGHT_AFFECT = 0.25;
}
