// Duran top hedef halkası: dış halka, dönen dört tırnak, ortada nokta ve yumuşak ışıma
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_mix;
uniform vec4 renk : source_color = vec4(1.0, 0.8, 0.16, 1.0);
uniform float guc = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) + TIME * 0.9; float e = max(fwidth(r), 0.004);
	float nb = 0.5 + 0.5 * sin(TIME * 4.2); float ic = 0.60 - 0.03 * nb;
	float h = smoothstep(ic - 0.035 - e, ic - 0.035, r) - smoothstep(ic + 0.035, ic + 0.035 + e, r);
	float t = (smoothstep(0.74 - e, 0.74, r) - smoothstep(0.84, 0.84 + e, r)) * smoothstep(0.62, 0.70, abs(cos(a * 2.0)));
	float n = 1.0 - smoothstep(0.085, 0.085 + e, r);
	float g = smoothstep(ic + 0.02, 0.0, r) * 0.16 + exp(-pow((r - ic) * 9.0, 2.0)) * 0.35;
	float k = max(max(h, t), n);
	float kont = (smoothstep(ic - 0.07 - e, ic - 0.06, r) - smoothstep(ic + 0.06, ic + 0.07 + e, r)) * 0.55;
	ALBEDO = mix(vec3(0.0), renk.rgb * (1.5 + 0.9 * k), clamp(k + g, 0.0, 1.0) / max(0.001, clamp(k + g + kont * (1.0 - k), 0.0, 1.0)));
	ALPHA = clamp(k + g + kont * (1.0 - k), 0.0, 1.0) * guc * (1.0 - smoothstep(0.92, 1.0, r));
}
