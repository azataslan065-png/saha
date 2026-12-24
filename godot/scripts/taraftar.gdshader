shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Tribündeki taraftar figürleri (saha.html KALABALIK): COLOR.r parça (0 forma, 0.25 ten, 0.5 saç, 0.75 atkı), kollar coşkuda kalkar.
uniform vec3 a1 : source_color = vec3(0.8, 0.07, 0.18);
uniform vec3 a2 : source_color = vec3(1.0);
uniform vec3 b1 : source_color = vec3(0.95, 0.76, 0.1);
uniform vec3 b2 : source_color = vec3(0.1, 0.45, 0.2);
uniform float kulup = 0.0;
uniform float cosku = 0.15;
uniform float cosku_taraf = 0.0;
varying flat vec3 renk;
void vertex(){
	vec4 r = INSTANCE_CUSTOM; float wx = MODEL_MATRIX[3].x;
	bool b = kulup < 0.5 && wx > 0.0;
	float et = cosku * ((cosku_taraf == 0.0 || sign(wx) == cosku_taraf) ? 1.0 : 0.15);
	float z = abs(sin(TIME * (5.0 + r.x * 3.0) + r.y * 6.28)) * step(r.z, 0.2 + et);
	VERTEX.y += z * et * 0.3;
	if (COLOR.g > 0.5) VERTEX.y += (step(r.z, et) * 0.62 + z * 0.05) * step(0.5, COLOR.b);   // el: aşağıda ya da havada
	VERTEX.x += sin(TIME * 1.6 + r.y * 6.28) * 0.02 * VERTEX.y;
	vec3 ana = b ? b1 : a1; vec3 iki = b ? b2 : a2; float t = 0.75 + 0.3 * r.y;
	vec3 ten = r.x < 0.25 ? vec3(0.74, 0.46, 0.27) : (r.x < 0.5 ? vec3(0.58, 0.34, 0.17) : (r.x < 0.75 ? vec3(0.43, 0.2, 0.09) : vec3(0.69, 0.4, 0.19)));
	vec3 g = (r.w < 0.72 ? ana : iki) * t;
	renk = COLOR.r < 0.1 ? g : (COLOR.r < 0.35 ? ten : (COLOR.r < 0.6 ? vec3(0.03, 0.018, 0.012) * (0.6 + r.y * 2.0) : (r.y < 0.3 ? iki : g)));
	NORMAL = normalize(vec3(0.0, 0.75, 0.66));
}
void fragment(){ ALBEDO = renk; ROUGHNESS = 1.0; EMISSION = renk * 0.25; }
