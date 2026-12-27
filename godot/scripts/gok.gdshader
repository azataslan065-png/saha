shader_type sky;
// HDRI gökyüzü (assets/goruntu/gok_*.hdr: panoramanın üst yarısı). İki hava arasında karışır; ufkun altı ufuk rengine söner.
uniform sampler2D ga : filter_linear, repeat_enable;
uniform sampler2D gb : filter_linear, repeat_enable;
uniform float oran = 0.0;
uniform vec4 ka = vec4(1.0, 1.0, 1.0, 0.0);   // renk çarpanı, azimut kaydırma
uniform vec4 kb = vec4(1.0, 1.0, 1.0, 0.0);
vec3 al(sampler2D g, vec4 k, vec3 d){ float u = atan(d.z, d.x) / TAU + k.w; float y = clamp(asin(clamp(d.y, -1.0, 1.0)) / (PI * 0.5), 0.004, 0.996); return textureLod(g, vec2(u, 1.0 - y), 0.0).rgb * k.rgb; }
void sky(){
	vec3 d = EYEDIR; vec3 c = al(ga, ka, d); if (oran > 0.001) c = mix(c, al(gb, kb, d), oran);
	COLOR = d.y >= 0.0 ? c : c * mix(1.0, 0.25, clamp(-d.y * 4.0, 0.0, 1.0));
}
