shader_type canvas_item;
render_mode blend_disabled;
// Ten dokusu (futbolcu-sistem.js `ten`): taban × ten rengi, varsa yüz fotoğrafı, yüz gölgeleri, sakal, saç dibi, kaş. TEXTURE = taban
uniform sampler2D m1 : filter_linear;
uniform sampler2D m2 : filter_linear;
uniform sampler2D har : filter_nearest;
uniform sampler2D foto : filter_nearest;
uniform bool foto_var = false;
uniform vec3 tr = vec3(1.0);   // ten / (201,155,120)
uniform vec3 sac = vec3(0.1);  // 0-255
uniform vec3 sak = vec3(0.0);
uniform float d = 0.75;
uniform float bd = 1.0;
uniform float sd = 0.95;
uniform float yg = 1.0;
uniform vec4 yz = vec4(0.0);   // X, Y, S, R (ham ayar)
void fragment(){
	vec3 b0 = texture(TEXTURE, UV).rgb * 255.0; vec3 c = b0 * tr; vec3 h = texture(har, UV).rgb * 255.0; vec3 M1 = texture(m1, UV).rgb * 255.0; vec3 M2 = texture(m2, UV).rgb * 255.0; float w0 = 0.0;
	if (foto_var){ w0 = h.b / 255.0 * yg; if (w0 > 0.01){ w0 = min(w0, 1.0); float hx = h.r / 255.0 * 0.2 - 0.1 - yz.x * 0.012; float hy = h.g / 255.0 * 0.24 - 0.14 + 0.03 - yz.y * 0.012; float a = yz.w * 0.14; float s = 1.0 + yz.z * 0.12;
		vec2 q = vec2((hx * cos(a) + hy * sin(a)) / s, (-hx * sin(a) + hy * cos(a)) / s - 0.03); vec2 f = vec2((q.x + 0.075) / 0.15, (0.065 - q.y) / 0.19);
		if (f.x >= 0.0 && f.x < 1.0 && f.y >= 0.0 && f.y < 1.0){ float L = clamp(dot(b0, vec3(0.3, 0.59, 0.11)) / 164.0, 0.6, 1.05); c += (texture(foto, f).rgb * 255.0 * L - c) * w0; } } }
	if (h.b > 2.0){
		float X = h.r / 255.0 * 0.2 - 0.1; float Y = h.g / 255.0 * 0.24 - 0.14; float A = abs(X); float wf = h.b / 255.0 * (foto_var ? 1.0 - clamp(w0, 0.0, 1.0) * 0.8 : 1.0);
		float so = exp(-(pow((A - 0.0312) / 0.025, 2.0) + pow((Y - 0.015) / 0.017, 2.0))); float ny = exp(-(pow((A - 0.014) / 0.007, 2.0) + pow((Y + 0.004) / 0.02, 2.0)));
		float bn = exp(-(pow((A - 0.011) / 0.011, 2.0) + pow((Y + 0.039) / 0.006, 2.0))); float da = exp(-(pow(X / 0.03, 2.0) + pow((Y + 0.079) / 0.007, 2.0)));
		float ya = exp(-(pow((A - 0.05) / 0.022, 2.0) + pow((Y + 0.024) / 0.02, 2.0))) * wf; float gl = 1.0 - wf * (so * 0.2 + ny * 0.1 + bn * 0.17 + da * 0.12); c = c * gl + vec3(5.0, -2.0, -3.0) * ya; }
	float be = dot(M1, sak) * d / 255.0; if (be > 0.004) c += (sac * 0.8 - c) * pow(min(be, 1.0), 0.6) * 0.9;
	float f = M2.g * sd / 255.0; if (f > 0.004) c += (sac * 0.85 - c) * pow(min(f, 1.0), 0.7) * 0.93;
	float br = min(M2.r * bd / 255.0, 1.0); if (br > 0.004) c += (sac * 0.7 - c) * br * br * (3.0 - 2.0 * br) * 0.86;
	COLOR = vec4(clamp(c / 255.0, 0.0, 1.0), 1.0);
}
