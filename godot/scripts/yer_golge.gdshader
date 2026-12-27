shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix, cull_disabled;
// Ayak altı temas karartması + projektör gölgeleri (gece dört köşe direkten dört yumuşak gölge). Her oyuncuya bir dörtgen.
uniform float projektor = 0.0;
uniform float temas = 0.55;
varying vec2 q; varying flat vec2 yer; varying flat float guc;
void vertex(){ q = VERTEX.xz; yer = MODEL_MATRIX[3].xz; guc = INSTANCE_CUSTOM.x; }
float kap(vec2 p, vec2 b, float r0, float r1){ float t = clamp(dot(p, b) / dot(b, b), 0.0, 1.0); float r = mix(r0, r1, t); float d = length(p - b * t); return (1.0 - smoothstep(r * 0.35, r, d)) * (1.0 - t * t * 0.55); }
void fragment(){
	float k = exp(-dot(q, q) * 7.0) * temas; float s = 0.0;
	if (projektor > 0.01) for (int i = 0; i < 4; i++) { vec2 l = vec2(i < 2 ? -72.0 : 72.0, (i & 1) == 0 ? -58.0 : 58.0); vec2 d = yer - l; float u = length(d); s = 1.0 - (1.0 - s) * (1.0 - kap(q, d / u * min(3.4, u * 1.75 / 40.0), 0.26, 0.42) * 0.30); }
	ALBEDO = vec3(0.004, 0.010, 0.006); ALPHA = (1.0 - (1.0 - k) * (1.0 - s * projektor)) * guc;
}
