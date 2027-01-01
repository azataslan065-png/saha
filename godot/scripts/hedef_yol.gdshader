// Duran top yolu: topun gideceği yay, hedefe doğru akan kesik çizgi
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, blend_mix;
uniform vec4 renk : source_color = vec4(1.0, 0.8, 0.16, 1.0);
uniform float guc = 1.0;
void fragment() {
	float yn = abs(UV.y - 0.5) * 2.0; float k = 1.0 - smoothstep(0.52, 0.66, yn); float kn = 1.0 - smoothstep(0.80, 1.0, yn);   // açık renk çizgi, çimde de gökte de okunsun diye koyu kenar
	 float d = fract(UV.x * 0.62 - TIME * 1.5);
	float c = smoothstep(0.0, 0.10, d) * smoothstep(0.62, 0.52, d);
	ALBEDO = mix(vec3(0.0), mix(renk.rgb, vec3(1.0), 0.25) * 2.0, k);
	ALPHA = max(k, kn * 0.38) * c * guc * smoothstep(0.02, 0.10, UV2.x) * mix(0.72, 1.0, UV2.x);
}
