shader_type spatial;
// Krampon: parlak koyu saya, yanlarda renkli şerit, beyaz taban (dünyada zemine yakın kısım).
uniform vec3 saya : source_color = vec3(0.06, 0.06, 0.07);
uniform vec3 serit : source_color = vec3(0.95, 0.75, 0.1);
uniform vec3 taban : source_color = vec3(0.92, 0.92, 0.9);
varying float yuk;
varying float yan;
void vertex(){
	yuk = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	yan = NORMAL.x;
}
void fragment(){
	vec3 c = saya;
	float t = 1.0 - smoothstep(0.012, 0.018, yuk);              // taban (dünyada zemine yakın)
	float s = smoothstep(0.045, 0.05, yuk) * (1.0 - smoothstep(0.062, 0.067, yuk)) * smoothstep(0.4, 0.7, abs(yan));
	c = mix(c, serit, s);
	c = mix(c, taban, t);
	ALBEDO = c;
	ROUGHNESS = mix(0.32, 0.7, t);
	SPECULAR = 0.6;
}
