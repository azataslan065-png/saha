shader_type spatial;
render_mode cull_disabled;
// Tribün basamakları: beton, oturma yerleri ve merdiven boşlukları. Seyirci figürleri (taraftar.gdshader) üstüne oturur;
// düşük kalitede figür yoktur, seyirci atlastan doğrudan basamağa çizilir (boyali = 1).
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform sampler2D atlas_b : filter_linear_mipmap;
uniform sampler2D beton : filter_linear_mipmap, repeat_enable;
uniform vec3 a1 : source_color = vec3(0.8, 0.07, 0.18);
uniform vec3 a2 : source_color = vec3(1.0);
uniform vec3 b1 : source_color = vec3(0.95, 0.76, 0.1);
uniform vec3 b2 : source_color = vec3(0.1, 0.45, 0.2);
uniform float sira = 13.0;
uniform float koltuk = 788.0;
uniform float kulup = 0.0;
uniform float isik = 1.0;   // projektör sahaya bakar: gece tribün loş
uniform float cosku = 0.15;
uniform float cosku_taraf = 0.0;   // -1: x<0 tarafı, 1: x>0 tarafı, 0: hepsi
uniform float boyali = 0.0;
varying vec3 dunya;
void vertex(){ dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h1(vec2 p){ p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.31); }
void fragment(){
	vec2 g = vec2(UV.x * koltuk, (1.0 - UV.y) * sira); vec2 h = floor(g); vec2 f = fract(g);
	float r1 = h1(h + 1.7), r2 = h1(h + 9.1);
	bool b = kulup < 0.5 && dunya.x > 0.0;
	vec4 bt = texture(beton, vec2(dunya.x + dunya.z, dunya.y * 1.3 + (dunya.z - dunya.x) * 0.4) * 0.35);
	vec3 bet = vec3(0.30, 0.305, 0.31) * (0.55 + 0.9 * bt.r);
	bool yol = mod(h.x, 28.0) < 2.0;
	float gol = 1.0;
	vec3 c = bet; float pur = 0.85;
	if (yol) { c = bet * (0.95 + 0.25 * step(0.92, f.y)); }                      // merdiven: basamak ucu açık renk
	else {
		vec3 kol = mix(b ? b1 : a1, vec3(0.11, 0.13, 0.16), kulup > 0.5 ? 0.25 : 0.55) * (0.72 + 0.12 * r1);
		float gx = abs(f.x - 0.5); float aa = fwidth(g.x) + 0.02;
		float sirt = (1.0 - smoothstep(0.42 - aa, 0.42 + aa, gx)) * smoothstep(0.50, 0.56, f.y);   // arkalık (basamağın dik yüzü)
		float otur = (1.0 - smoothstep(0.40 - aa, 0.40 + aa, gx)) * smoothstep(0.26, 0.32, f.y) * (1.0 - step(0.5, f.y));
		c = mix(bet * mix(0.45, 1.0, smoothstep(0.0, 0.3, abs(f.y - 0.5))), kol, max(sirt, otur) * (1.0 - 0.35 * smoothstep(0.7, 1.0, 1.0 - f.y) * sirt));
		pur = mix(0.85, 0.42, max(sirt, otur)); gol = mix(0.6, 1.0, abs(f.y - 0.5) * 2.0);
		if (boyali > 0.5 && r2 < 0.93) {
			float et = cosku * ((cosku_taraf == 0.0 || sign(dunya.x) == cosku_taraf) ? 1.0 : 0.15);
			float su = floor(r1 * 6.99); float po = r2 < 0.55 ? 2.0 : (r2 < et ? 6.0 : 4.0 + step(0.5, fract(TIME * (1.6 + r1) + r2)));
			vec2 q = vec2((f.x - 0.5) * 0.50 + 0.5, 0.10 + (1.0 - fract(f.y + 0.02)) * 0.52); vec2 u = vec2((po + q.x) / 8.0, (su + q.y) / 7.0);
			vec4 t = textureLod(atlas, u, max(0.0, log2(fwidth(g.x) * 60.0))); vec4 m = textureLod(atlas_b, u, max(0.0, log2(fwidth(g.x) * 60.0)));
			vec3 ana = b ? b1 : a1; vec3 iki = b ? b2 : a2; vec3 fo = r1 < 0.66 ? ana : (r1 < 0.8 ? iki : vec3(0.12) + 0.5 * r2);
			c = mix(c, t.rgb * mix(vec3(1.0), fo, clamp(m.r, 0.0, 1.0)) * mix(1.0, 0.18, m.g), smoothstep(0.3, 0.6, t.a)); pur = 0.95;
		}
	}
	float ust = clamp((1.0 - UV.y), 0.0, 1.0);
	float golge = mix(1.0, 0.62, ust * ust);          // üst sıralar çatının gölgesinde
	ALBEDO = c * golge * gol * isik;
	ROUGHNESS = pur; SPECULAR = 0.35; AO = golge * gol; AO_LIGHT_AFFECT = 0.4;
}
