shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_disabled, shadows_disabled;
// Kale ağı: ince bükümlü ip; uzakta ipin kapladığı pay kadar saydam örtüye döner (titreşmez). Ağ ortasında hafif sarkar.
uniform vec2 boyut = vec2(7.32, 2.44);
uniform float goz = 0.12;
void vertex(){ vec2 k = sin(UV * PI); VERTEX.z += k.x * k.y * 0.10; VERTEX.y -= k.x * 0.05 * UV.y; }
void fragment(){
	vec2 m = UV * boyut / goz; m += sin(m.yx * 2.1) * 0.05; vec2 g = 0.5 - abs(fract(m) - 0.5); vec2 fw = fwidth(m);
	float w = 0.028; vec2 c = clamp((w + fw * 0.5 - g) / max(fw, vec2(1e-4)), 0.0, 1.0) * min(vec2(1.0), 2.0 * w / fw + 0.25);
	vec2 uz = vec2(2.0 * w + 0.03); c = mix(c, uz, clamp(fw * 1.6 - 0.35, 0.0, 1.0));
	float bk = 0.80 + 0.20 * sin((m.x + m.y) * 60.0) * (1.0 - clamp(fw.x * 20.0, 0.0, 1.0));
	ALBEDO = vec3(0.72, 0.74, 0.76) * bk; ROUGHNESS = 0.9; ALPHA = clamp(1.0 - (1.0 - c.x) * (1.0 - c.y), 0.0, 1.0) * 0.92;
}
