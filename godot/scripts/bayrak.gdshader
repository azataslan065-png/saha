// Tribün bayrağı (v1.1.0): kumaş dalgası direkten uca büyür, kıvrımların ışığı dalganın kendi eğiminden hesaplanır; ince kumaş arkadan ışık geçirir.
// Desen: 0 yatay iki parça, 1 üç dikey şerit, 2 çapraz bant, 3 ortada daire, 4 damalı dört parça
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec3 c1 : source_color = vec3(1.0, 0.1, 0.1);
uniform vec3 c2 : source_color = vec3(1.0);
uniform float faz = 0.0;
uniform int desen = 0;
uniform float isik = 1.0;
uniform float olcek = 1.0;   // kumaşın boyu / 2,6 m (yan hakem bayrağı küçük)
varying float kivrim;
float dalga(vec2 u, float t){ return (sin(u.x * 6.2 - t * 5.2 + u.y * 1.6) * 0.20 + sin(u.x * 11.5 - t * 7.7 - u.y * 2.4) * 0.07 + sin(u.x * 2.1 - t * 2.0) * 0.14) * (0.12 + 0.88 * u.x); }
void vertex(){
	float t = TIME + faz; vec2 u = UV; float e = 0.03; float d = dalga(u, t);
	float dx = (dalga(u + vec2(e, 0.0), t) - d) / (e * 2.6), dy = (dalga(u + vec2(0.0, e), t) - d) / (e * -1.7);
	VERTEX.z += d * olcek; VERTEX.y += (sin(u.x * 3.0 - t * 3.6) * 0.07 * u.x - 0.20 * u.x * u.x) * olcek; VERTEX.x -= 0.16 * u.x * u.x * (0.6 + 0.4 * sin(t * 1.3)) * olcek;
	NORMAL = normalize(vec3(-dx, -dy, 1.0)); kivrim = d;
}
void fragment(){
	float k;
	if (desen == 0) k = step(0.5, UV.y);
	else if (desen == 1) k = step(0.333, UV.x) * step(UV.x, 0.667);
	else if (desen == 2) k = step(abs(UV.x - UV.y), 0.16);
	else if (desen == 3) k = step(length((UV - 0.5) * vec2(1.53, 1.0)), 0.27);
	else k = abs(step(0.5, UV.x) - step(0.5, UV.y));
	vec3 c = mix(c1, c2, k);
	float dikis = smoothstep(0.0, 0.012, min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y)));
	float dok = 0.96 + 0.04 * sin(UV.x * 900.0) * sin(UV.y * 600.0) * (1.0 - smoothstep(0.0, 0.004, fwidth(UV.x)));
	ALBEDO = c * 0.82 * mix(0.72, 1.0, dikis) * dok * clamp(0.86 + kivrim * 1.5, 0.55, 1.12) * isik;
	ROUGHNESS = 0.92; BACKLIGHT = c * 0.28;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
