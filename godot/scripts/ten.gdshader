shader_type spatial;
render_mode diffuse_lambert_wrap;
// Ten: gölge sınırında kan rengi, ince gözenek, terli kaş/omuz parlaması; Ultra'da gerçek alt yüzey saçılması
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform sampler2D gozenek : filter_linear_mipmap, repeat_enable;
uniform vec3 carpan = vec3(1.0);
uniform float ter = 0.35;
void fragment(){
	vec3 t = texture(doku, UV).rgb; float l = dot(t, vec3(0.3, 0.6, 0.1));
	vec4 g = texture(gozenek, UV * 9.0); float yk = clamp(fwidth(UV.x) * 500.0, 0.0, 1.0);
	t = mix(vec3(l), t, 0.92) * carpan; t = pow(t, vec3(1.18)) * 0.98;                       // dokular ışıksız sahneye göre açılmıştı
	float ng = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = t * mix(1.0, 0.86 + 0.28 * g.r, 1.0 - yk) * (1.0 - 0.22 * ng * ng);
	vec2 n = (g.gb * 2.0 - 1.0) * 0.22 * (1.0 - yk); NORMAL = normalize(NORMAL + vec3(n, 0.0));
	ROUGHNESS = mix(0.56, 0.40, ter) + 0.12 * (g.a - 0.5); SPECULAR = 0.42;
	SSS_STRENGTH = 0.10; BACKLIGHT = t * vec3(0.10, 0.025, 0.015);
	RIM = 0.06; RIM_TINT = 0.7;
	float cv = smoothstep(0.10, 0.42, l); AO = mix(0.62, 1.0, cv); AO_LIGHT_AFFECT = 0.5;
}
