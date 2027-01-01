// Duran top yolu: topun gideceği yay, hedefe doğru akan kesik çizgi
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_mix;
uniform vec4 renk : source_color = vec4(1.0, 0.8, 0.16, 1.0);
uniform float guc = 1.0;
void fragment() {
	float k = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.75, UV.y); float d = fract(UV.x * 0.62 - TIME * 1.5);
	float c = smoothstep(0.0, 0.10, d) * smoothstep(0.62, 0.52, d);
	ALBEDO = mix(renk.rgb, vec3(1.0), 0.35) * 1.15;
	ALPHA = k * c * guc * smoothstep(0.0, 0.06, UV2.x) * mix(0.35, 0.85, UV2.x);
}
