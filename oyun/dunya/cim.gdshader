shader_type spatial;
// Saha zemini. Çizgi/aşınma/şerit önceden pişirilmiş maskeden (varliklar/saha/maske.png, araclar/saha_dokulari.py),
// yakın plan lif dokusu iki ölçekte, uzakta söner. Temas gölgesi yalnız ortam ışığını kısar (AO) → çift kararma yok.

uniform sampler2D maske : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D lif_renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D lif_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 cim_acik : source_color = vec3(0.33, 0.53, 0.22);
uniform vec3 cim_koyu : source_color = vec3(0.26, 0.45, 0.175);
uniform vec3 asinmis : source_color = vec3(0.36, 0.34, 0.2);
uniform vec3 cizgi_rengi : source_color = vec3(0.93, 0.94, 0.92);
uniform float asinma : hint_range(0.0, 1.0) = 0.0;     // maç ilerledikçe artar
uniform float islak : hint_range(0.0, 1.0) = 0.0;      // yağmur
uniform float kar : hint_range(0.0, 1.0) = 0.0;
uniform vec4 temas[24];                                 // x, z, yarıçap, yükseklik
const vec2 KAPSAM = vec2(57.5, 39.0);

varying vec2 xz;
void vertex(){ xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }

void fragment(){
	vec2 uv = xz / (2.0 * KAPSAM) + 0.5;
	vec4 m = texture(maske, uv);
	vec3 c = mix(cim_koyu, cim_acik, m.b);
	// yakın plan lif (1 m ve 0,27 m ölçek)
	vec3 l1 = texture(lif_renk, xz * 1.0).rgb * 2.0;
	vec3 l2 = texture(lif_renk, xz * 3.7 + 0.31).rgb * 2.0;
	c *= mix(vec3(1.0), l1 * 0.6 + l2 * 0.4, 0.55);
	// aşınma: kale ağzı, penaltı noktası, orta saha
	float a = smoothstep(0.25, 0.9, m.g * asinma * 1.6);
	c = mix(c, asinmis * (0.8 + 0.4 * l1.g), a);
	// çizgi (kar örtünce kısmen kaybolur)
	float cz = m.r * (1.0 - kar * 0.65);
	c = mix(c, cizgi_rengi, cz);
	c = mix(c, vec3(0.88, 0.9, 0.93), kar * 0.85 * (1.0 - cz));
	ALBEDO = c;
	ROUGHNESS = mix(mix(0.92, 0.75, cz), 0.25, islak);
	SPECULAR = mix(0.3, 0.6, islak);
	vec3 n1 = texture(lif_normal, xz * 1.0).rgb;
	vec3 n2 = texture(lif_normal, xz * 3.7 + 0.31).rgb;
	NORMAL_MAP = normalize(mix(n1, n2, 0.5) - 0.5) * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = mix(0.6, 0.15, kar);
	float ao = 1.0;
	for (int i = 0; i < 24; i++) {
		vec4 t = temas[i];
		float r = t.z * (1.0 + t.w * 0.6);
		float k = 1.0 - smoothstep(0.0, r, distance(xz, t.xy));
		ao *= 1.0 - k * k * 0.8 * exp(-t.w * 2.5);
	}
	AO = ao;
	AO_LIGHT_AFFECT = 0.0;
}
