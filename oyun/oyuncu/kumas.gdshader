shader_type spatial;
// Takım rengi: Mixamo forması beyaz/açık dokulu. Açık (doygunluğu düşük) bölgeler takım rengiyle boyanır,
// dokunun parlaklığı korunur (kıvrım, dikiş). Koyu ayrıntılar (şerit, yazı) ikinci renge çekilir.
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_doku : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec3 renk : source_color = vec3(0.85, 0.1, 0.1);
uniform vec3 ikinci : source_color = vec3(0.95, 0.95, 0.95);
void fragment(){
	vec3 t = texture(doku, UV).rgb;
	float parlak = dot(t, vec3(0.299, 0.587, 0.114));
	float doygun = max(max(t.r, t.g), t.b) - min(min(t.r, t.g), t.b);
	float acik = smoothstep(0.1, 0.28, parlak) * (1.0 - smoothstep(0.15, 0.3, doygun));
	float kiv = clamp(parlak / 0.85, 0.0, 1.2);           // kumaş kıvrım gölgesi
	vec3 boyali = renk * kiv;
	vec3 ayrinti = mix(ikinci * kiv * 1.2, t, doygun);    // koyu ayrıntı: ikinci renk
	ALBEDO = mix(ayrinti, boyali, acik);
	NORMAL_MAP = texture(normal_doku, UV).rgb;
	ROUGHNESS = 0.8;
	SPECULAR = 0.3;
}
