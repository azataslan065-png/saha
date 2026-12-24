shader_type spatial;
render_mode unshaded, cull_disabled;
// LED bantları ve kenar panoları: doku atlasında 8 bölme; her pano kendi sırasından başlar, yazılar yavaşça sağa akar.
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float satir = 0.0;        // atlasta satır (0: üst bant, 1: kenar pano)
uniform float bolme = 4.0;        // bir panoda görünen bölme sayısı
uniform float hiz = 0.012;
uniform float gol = 0.0;
uniform vec3 gol_renk : source_color = vec3(0.61, 0.88, 0.36);
uniform float parlak = 1.0;
void fragment(){
	float u = fract((UV.x * bolme + UV2.x * bolme) / 8.0 - TIME * hiz);
	vec3 c = texture(atlas, vec2(u, (satir + (1.0 - UV.y)) / 3.0)).rgb;
	if (gol > 0.5) { float ug = fract(UV.x * 2.0 - TIME * 0.35); vec3 g = texture(atlas, vec2(ug, (2.0 + (1.0 - UV.y)) / 3.0)).rgb; c = mix(gol_renk * (0.6 + 0.4 * sin(TIME * 9.0)), vec3(1.0), g.r); }
	ALBEDO = c * parlak;
}
