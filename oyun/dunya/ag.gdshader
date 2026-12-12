shader_type spatial;
// Kale ağı: alfa kesmeli (alpha scissor) → gölge VERİR.
// Desen dokudan değil, UV'den (metre) hesaplanır: mip/uzaklık yüzünden ağ kaybolmaz ya da titreşmez.
// Gölge geçişinde çizgi gölge haritasında seçilemeyecek kadar inceyse, kapsama oranı kadar
// sabit (Bayer) dither ile kesilir → PCF süzgeciyle ince, yarı saydam ve titremesiz ağ gölgesi.
render_mode cull_disabled, depth_draw_opaque;

uniform float hucre = 0.12;          // ağ gözü (m)
uniform float kalinlik = 0.012;      // ip kalınlığı (m)
uniform vec3 renk : source_color = vec3(0.93, 0.93, 0.95);
uniform float golge_acik = 1.0;      // düşük performans modunda 0 → ağ gölgesi kapanır
// dalgalanma (top ağa çarpınca)
uniform vec3 carp_nokta = vec3(0.0, -100.0, 0.0);   // yerel uzay
uniform vec3 carp_yon = vec3(0.0);                  // yerel uzay, büyüklük = şiddet (m)
uniform float carp_zaman = 100.0;                   // çarpmadan beri geçen süre (s)
uniform float sabit = 0.0;                          // 1: kenar/çerçeve (UV2.x) kımıldamaz

float kapsama(vec2 uv, vec2 fw){
	// her eksende ipin hücre içindeki payı; çözülemeyecek kadar küçükse ortalama kapsamaya kayar
	vec2 g = abs(fract(uv / hucre) - 0.5) * hucre;      // ip merkezine uzaklık (m)
	vec2 yari = vec2(kalinlik * 0.5);
	vec2 genis = max(fw * 0.75, vec2(1e-5));
	vec2 l = 1.0 - smoothstep(yari - genis, yari + genis, hucre * 0.5 - g);
	return 1.0 - (1.0 - l.x) * (1.0 - l.y);
}

float bayer4(vec2 p){
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.y * 4 + i.x]) + 0.5) / 16.0;
}

void vertex(){
	float t = carp_zaman;
	float d = distance(VERTEX, carp_nokta);
	float kilit = 1.0 - UV2.x;                        // kenar sabit, orta serbest
	float dalga = exp(-d * 1.6) * exp(-t * 3.2) * sin(t * 22.0 - d * 7.0);
	float itme = exp(-d * 1.1) * exp(-t * 2.2) * clamp(t * 12.0, 0.0, 1.0);
	VERTEX += carp_yon * (itme * 0.9 + dalga * 0.25) * kilit;
}

void fragment(){
	vec2 fw = fwidth(UV);
	float c = kapsama(UV, fw);
	ALBEDO = renk;
	ROUGHNESS = 0.8;
	if (IN_SHADOW_PASS) {
		if (golge_acik < 0.5) discard;
		// gölge haritasında çizgi çözülebiliyorsa çizgi, değilse kapsama oranı kadar dither
		if (c < bayer4(FRAGCOORD.xy)) discard;
		ALPHA = 1.0;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	} else {
		// ekranda: ip en az ~0,8 piksel; uzakta ağ ince bir pus olarak kalır, kaybolmaz
		vec2 g = abs(fract(UV / hucre) - 0.5) * hucre;
		vec2 px = max(vec2(kalinlik * 0.5), fw * 0.42);
		float ip = max(step(hucre * 0.5 - g.x, px.x), step(hucre * 0.5 - g.y, px.y));
		ALPHA = ip;
		ALPHA_SCISSOR_THRESHOLD = 0.5;
	}
}
