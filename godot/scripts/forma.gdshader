shader_type spatial;
// Forma deseni (adım 7b) — saha.html FORMA_DESEN: 0 düz, 1 dikey çizgili, 2 yatay çizgili, 3 yarım, 4 göğüs bandı, 5 çapraz şerit.
// Desen modelin yerel konumuna göre çizilir (dokunun UV düzeninden bağımsız); kumaş kıvrımları dokudan gelir.
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform vec3 renk_a : source_color = vec3(0.85, 0.27, 0.23);
uniform vec3 renk_b : source_color = vec3(1.0);
uniform int desen = 0;
varying vec3 yerel;
void vertex(){ yerel = VERTEX; }
float bant(float d, float w){ float a = fwidth(d) * 1.2; return 1.0 - smoothstep(w - a, w + a, abs(d)); }
void fragment(){
	float b = 0.0;
	if(desen == 1) b = step(0.5, fract(yerel.x * 7.0 + 0.25));
	else if(desen == 2) b = step(0.5, fract(yerel.y * 7.0));
	else if(desen == 3) b = step(0.0, -yerel.x);
	else if(desen == 4) b = bant(yerel.y - 1.30, 0.065) * step(abs(yerel.x), 0.26);
	else if(desen == 5) b = bant((yerel.x * 0.85 + (yerel.y - 1.22)), 0.07) * step(abs(yerel.x), 0.26);
	vec3 t = texture(doku, UV).rgb;
	float kivrim = dot(t, vec3(0.333));
	ALBEDO = mix(renk_a, renk_b, b) * (0.45 + 0.75 * kivrim);
	ROUGHNESS = 0.85;
}
