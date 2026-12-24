shader_type canvas_item;
// Futbol topu geçişi: top kameraya doğru uçar, ekranı kaplar, sonra uzaklaşır. Altıgen/beşgen dikişler küre üstünde hesaplanır.
uniform float r = 0.0;          // yarıçap (ekran yüksekliği = 1)
uniform vec2 c = vec2(0.0);     // merkez (ekran ortasına göre)
uniform mat3 don = mat3(1.0);
uniform float en = 2.0;         // en / boy
uniform float hiz = 0.0;        // hareket izi
uniform vec3 renk : source_color = vec3(0.08, 0.09, 0.11);
const float F = 1.618034;
const float I = 0.618034;
void enb(float d, float tur, inout vec3 e){ if (d > e.x){ e.y = e.x; e.x = d; e.z = tur; } else if (d > e.y) e.y = d; }
void fragment(){
	vec2 p = vec2((UV.x - 0.5) * en, UV.y - 0.5) - c;
	float l = length(p); float px = 1.5 * fwidth(l);
	float golge = (1.0 - smoothstep(r, r * 1.35 + 0.02, l)) * 0.45 * smoothstep(0.0, 0.1, r);
	float kap = 1.0 - smoothstep(r - px, r + px, l);
	vec3 ren = vec3(0.0);
	if (kap > 0.0){
		vec2 d = p / max(r, 0.0001); float z = sqrt(max(0.0, 1.0 - dot(d, d)));
		vec3 y = vec3(d.x, -d.y, z); vec3 n = don * y; vec3 a = abs(n);
		vec3 e = vec3(-9.0);
		const float KB = 0.525731 / 2.32744; const float KA = 0.577350 / 2.26728;
		enb((a.y + a.z * F) * KB, 1.0, e); enb((a.x + a.y * F) * KB, 1.0, e); enb((a.x * F + a.z) * KB, 1.0, e);
		enb((a.x + a.y + a.z) * KA, 0.0, e);
		enb((a.x * I + a.z * F) * KA, 0.0, e); enb((-a.x * I + a.z * F) * KA, 0.0, e);
		enb((a.y * I + a.x * F) * KA, 0.0, e); enb((-a.y * I + a.x * F) * KA, 0.0, e);
		enb((a.z * I + a.y * F) * KA, 0.0, e); enb((-a.z * I + a.y * F) * KA, 0.0, e);
		float fark = e.x - e.y; float dk = smoothstep(0.0025, 0.0075, fark);              // dikiş oyuğu
		float kab = smoothstep(0.0, 0.06, fark);                                          // panel bombesi
		vec3 deri = mix(vec3(0.93, 0.94, 0.95), renk, e.z);
		float isik = clamp(dot(y, normalize(vec3(-0.45, 0.65, 0.62))), 0.0, 1.0);
		ren = deri * (0.34 + 0.62 * isik) * mix(0.82, 1.0, kab) * mix(0.32, 1.0, dk);
		ren += pow(clamp(dot(reflect(vec3(0.0, 0.0, -1.0), y), normalize(vec3(-0.45, 0.65, 0.62))), 0.0, 1.0), 24.0) * 0.22;
		ren *= mix(0.55, 1.0, smoothstep(0.0, 0.45, z));
	}
	// hız çizgileri: topun çevresinde ışınsal, ince
	float ac = atan(p.y, p.x); float cz = pow(abs(sin(ac * 23.0 + sin(ac * 7.0) * 3.0)), 26.0) * hiz * smoothstep(r, r + 0.5, l) * 0.55;
	float al = max(kap, max(golge, cz));
	COLOR = vec4(mix(mix(vec3(0.0), vec3(1.0), cz / max(0.001, max(golge, cz))), ren, kap), al);
}
