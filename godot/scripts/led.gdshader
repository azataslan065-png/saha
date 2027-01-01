shader_type spatial;
render_mode unshaded, cull_disabled;
// LED bantları ve kenar panoları: doku atlasında 8 bölme; her pano kendi sırasından başlar, yazılar yavaşça sağa akar.
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform float satir = 0.0;        // atlasta satır (0: üst bant, 1: kenar pano)
uniform float bolme = 4.0;        // bir panoda görünen bölme sayısı
uniform float hiz = 0.012;
uniform float gol = 0.0;
uniform vec3 gol_renk : source_color = vec3(0.61, 0.88, 0.36);
uniform float parlak = 1.0;
uniform sampler2D gol_doku : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 yer;
void vertex(){ yer = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float sira = UV.x * bolme + UV2.x * bolme;
	if (satir > 0.5) sira = (abs(yer.x) > 55.4 ? yer.z * sign(yer.x) : -yer.x * sign(yer.z)) / 9.42 * bolme;   // kenar panoları: yazı sahayı kesintisiz dolanır, pano birleşiminde logo ikiye bölünmez
	float u = fract(sira / 8.0 - TIME * hiz);
	vec2 q = vec2(sira / 8.0, (satir + clamp(1.0 - UV.y, 0.02, 0.98)) / 3.0); vec3 c = textureGrad(atlas, vec2(u, q.y), dFdx(q), dFdy(q)).rgb;   // sarma yerinde mip dikişi olmasın
	if (gol > 0.5) c = texture(gol_doku, vec2(UV.x * floor(bolme * 0.5), 1.0 - UV.y)).rgb;   // gol animasyonu: her bölme aynı içeriği gösterir
	ALBEDO = c * parlak;
}
