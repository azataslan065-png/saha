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
varying flat vec3 iki_r;
varying flat vec2 ds;
varying vec3 yr;
void vertex(){
	vec4 r = INSTANCE_CUSTOM; vec3 yer = MODEL_MATRIX[3].xyz; bool b = kulup < 0.5 && yer.x > 0.0;
	float et = cosku * ((cosku_taraf == 0.0 || sign(yer.x) == cosku_taraf) ? 1.0 : 0.15);
	float r1 = fract(r.x * 17.0), r2 = fract(r.y * 23.0);
	float zip = r.z < et * 0.85 ? abs(sin(TIME * (5.0 + r1 * 2.5) + r2 * 6.28)) * et * 0.30 : 0.0;
	float salla = sin(TIME * (0.8 + r1) + r2 * 6.28) * 0.03 * VERTEX.y;
	yr = VERTEX; VERTEX.x += salla; VERTEX.y += zip;
	vec3 ana = b ? b1 : a1; vec3 iki = b ? b2 : a2;
	iki_r = iki * (0.8 + 0.2 * r1); ds = vec2(floor(fract(r.x * 71.0 + r.y * 13.0) * 5.2), fract(r.y * 97.0 + r.z * 7.0) * 6.28);
	renk = forma > 0.5 ? (r.w < 0.72 ? ana : iki) * (0.85 + 0.25 * r1) : vec3(1.0);
}
void fragment(){
	vec4 t = texture(tex, UV);
	vec3 c = renk; float k = 1.0;
	if (forma > 0.5) {   // çizgili / bantlı / yarım formalar ve kumaş kıvrımı
		float d = ds.x == 1.0 ? step(0.5, fract(yr.x * 9.0 + 0.25)) : (ds.x == 2.0 ? step(abs(yr.y - 1.22), 0.055) : (ds.x == 3.0 ? step(0.0, yr.x) : 0.0)); c = mix(c, iki_r, d);
		float h = (sin(yr.y * 70.0 + sin(yr.x * 15.0 + ds.y) * 2.0) * (1.0 - smoothstep(0.95, 1.2, yr.y)) * 0.0028 + sin((yr.y - abs(yr.x) * 1.3) * 50.0 + ds.y) * 0.0022); vec3 px = dFdx(VERTEX), py = dFdy(VERTEX); float yk = 1.0 - smoothstep(0.006, 0.016, length(px) + length(py)); h *= yk;
		vec3 r1 = cross(py, NORMAL), r2 = cross(NORMAL, px); float det = dot(px, r1); NORMAL = normalize(max(abs(det), 1e-9) * NORMAL - sign(det) * (clamp(dFdx(h), -0.7 * length(px), 0.7 * length(px)) * r1 + clamp(dFdy(h), -0.7 * length(py), 0.7 * length(py)) * r2)); k = 1.0 + clamp(h * 44.0, -0.18, 0.07);
	}
	ALBEDO = t.rgb * c * k * mix(0.55, 1.0, isik);
	ROUGHNESS = 0.85;
}
