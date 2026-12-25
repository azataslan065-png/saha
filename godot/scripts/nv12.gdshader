shader_type canvas_item;
render_mode blend_disabled, unshaded;
// Görüntüyü H.264 kodlayıcının istediği düzene çevirir: çıktı dokusu (en/4) x (boy*3/2) RGBA8 - baytları doğrudan NV12 (ya da I420)
uniform sampler2D kaynak : filter_nearest;
uniform vec2 boy = vec2(1280.0, 720.0);
uniform bool semi = true;
vec3 px(float x, float y){ return texture(kaynak, (vec2(x, y) + 0.5) / boy).rgb; }
float Y(vec3 c){ return (16.0 + dot(c, vec3(65.481, 128.553, 24.966))) / 255.0; }
vec2 UVk(float x, float y){ vec3 c = (px(x, y) + px(x + 1.0, y) + px(x, y + 1.0) + px(x + 1.0, y + 1.0)) * 0.25; return vec2(128.0 + dot(c, vec3(-37.797, -74.203, 112.0)), 128.0 + dot(c, vec3(112.0, -93.786, -18.214))) / 255.0; }
void fragment(){
	vec2 p = floor(FRAGCOORD.xy); float x = p.x * 4.0;
	if (p.y < boy.y) COLOR = vec4(Y(px(x, p.y)), Y(px(x + 1.0, p.y)), Y(px(x + 2.0, p.y)), Y(px(x + 3.0, p.y)));
	else if (semi){ float y = (p.y - boy.y) * 2.0; vec2 a = UVk(x, y), b = UVk(x + 2.0, y); COLOR = vec4(a, b); }
	else { float q = (p.y - boy.y) * boy.x + x; float n = boy.x * boy.y * 0.25; bool v = q >= n; if (v) q -= n; float e = boy.x * 0.5; float y = floor(q / e); float k = (q - y * e) * 2.0; y *= 2.0;
		vec2 a = UVk(k, y), b = UVk(k + 2.0, y), c = UVk(k + 4.0, y), d = UVk(k + 6.0, y); COLOR = v ? vec4(a.y, b.y, c.y, d.y) : vec4(a.x, b.x, c.x, d.x); }
}
