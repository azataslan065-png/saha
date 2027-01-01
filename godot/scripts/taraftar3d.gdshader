// TARAFTAR SETİ (31 Ara): tribünün ön sırasındaki üç boyutlu taraftarlar (Model Üretme taraftar_seti, 8 kişi).
// Billboard taraftarlarla aynı coşku ayarlarını kullanır: golde zıplar, takımının renginde forma giyer, gece loşlaşır.
shader_type spatial;
render_mode cull_back;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float forma = 0.0;   // 1: üst (beyaz) yüzey takım rengine boyanır
uniform vec3 a1 : source_color = vec3(0.8, 0.07, 0.18);
uniform vec3 a2 : source_color = vec3(1.0);
uniform vec3 b1 : source_color = vec3(0.95, 0.76, 0.1);
uniform vec3 b2 : source_color = vec3(0.1, 0.45, 0.2);
uniform float kulup = 0.0;
uniform float isik = 1.0;
uniform float cosku = 0.15;
uniform float cosku_taraf = 0.0;
varying flat vec3 renk;
void vertex(){
	vec4 r = INSTANCE_CUSTOM; vec3 yer = MODEL_MATRIX[3].xyz; bool b = kulup < 0.5 && yer.x > 0.0;
	float et = cosku * ((cosku_taraf == 0.0 || sign(yer.x) == cosku_taraf) ? 1.0 : 0.15);
	float r1 = fract(r.x * 17.0), r2 = fract(r.y * 23.0);
	float zip = r.z < et * 0.85 ? abs(sin(TIME * (5.0 + r1 * 2.5) + r2 * 6.28)) * et * 0.30 : 0.0;
	float salla = sin(TIME * (0.8 + r1) + r2 * 6.28) * 0.03 * VERTEX.y;
	VERTEX.x += salla; VERTEX.y += zip;
	vec3 ana = b ? b1 : a1; vec3 iki = b ? b2 : a2;
	renk = forma > 0.5 ? (r.w < 0.72 ? ana : iki) * (0.85 + 0.25 * r1) : vec3(1.0);
}
void fragment(){
	vec4 t = texture(tex, UV);
	ALBEDO = t.rgb * renk * mix(0.55, 1.0, isik);
	ROUGHNESS = 0.85;
}
