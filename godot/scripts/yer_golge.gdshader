shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix, cull_disabled;
// Temas karartması ve projektör gölgeleri. Gövde örneği (x): dört köşe direkten kısa, uca doğru sönen, gücü birbirinden farklı gölgeler
// (ana ışığın yönündeki kol çizilmez, onun gölgesi zaten gerçek). Ayak örneği (y): tabanın hemen altında küçük, koyu elips.
uniform float projektor = 0.0;
uniform vec2 ana_yon = vec2(1.0, 0.0);   // ana ışığa giden yatay yön
varying vec2 q; varying flat vec2 yer; varying flat vec2 guc;
void vertex(){ guc = INSTANCE_CUSTOM.xy; q = (mat3(MODEL_MATRIX) * VERTEX).xz; yer = MODEL_MATRIX[3].xz; UV = VERTEX.xz; }
float kol(vec2 p, vec2 b){ float L = length(b); vec2 u = b / L; float t = dot(p, u) / L; if (t < -0.12 || t > 1.05) return 0.0; float e = dot(p, vec2(-u.y, u.x));
	float g = mix(0.10, 0.27, smoothstep(0.0, 0.62, t)) * (1.0 - smoothstep(0.78, 1.05, t) * 0.55); float y = mix(0.05, 0.24, clamp(t, 0.0, 1.0));   // bacaktan omuza genişler, uçta başa daralır
	float bac = 1.0 - 0.55 * (1.0 - smoothstep(0.02, 0.07, abs(e))) * smoothstep(0.42, 0.12, t);
	return (1.0 - smoothstep(g - y * 0.5, g + y, abs(e))) * (1.0 - clamp(t, 0.0, 1.0) * clamp(t, 0.0, 1.0)) * smoothstep(-0.12, 0.05, t) * bac; }
void fragment(){
	if (guc.y > 0.0) { float d = length(UV * vec2(2.0, 2.0)); ALBEDO = vec3(0.003, 0.007, 0.004); ALPHA = (1.0 - smoothstep(0.15, 1.0, d)) * 0.80 * guc.y; }
	else {
		float s = exp(-dot(q, q) * 4.2) * 0.26;
		if (projektor > 0.01) for (int i = 0; i < 4; i++) { vec2 l = vec2(i < 2 ? -72.0 : 72.0, (i & 1) == 0 ? -58.0 : 58.0); vec2 d = yer - l; float u = length(d); float ayni = smoothstep(0.55, 0.9, dot(-d / u, ana_yon));
			float k = (0.13 + 0.05 * float(i & 1) - 0.03 * float(i > 1 ? 1 : 0)) * clamp(1.5 - u / 160.0, 0.5, 1.15) * (1.0 - ayni); s = 1.0 - (1.0 - s) * (1.0 - kol(q, d / u * clamp(u * 1.75 / 58.0, 1.1, 2.4)) * k * projektor * 1.9); }
		ALBEDO = vec3(0.004, 0.010, 0.006); ALPHA = s * guc.x;
	}
}
