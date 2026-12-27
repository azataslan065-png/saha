# HIZ TABANLI HAREKET BULANIKLIĞI (yalnız Ultra / Forward+): hareket vektörleri boyunca 9 örnek, 180° perde. Çok küçük hızda dokunmaz.
@tool
extends CompositorEffect
const KOD := """#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform image2D renk;
layout(set = 0, binding = 1) uniform sampler2D hiz;
layout(set = 0, binding = 2) uniform sampler2D kopya;
layout(push_constant, std430) uniform P { vec2 boyut; float guc; float azami; } p;
float gur(vec2 v){ return fract(52.9829189 * fract(dot(v, vec2(0.06711056, 0.00583715)))); }
void main(){
	ivec2 i = ivec2(gl_GlobalInvocationID.xy); if (any(greaterThanEqual(i, ivec2(p.boyut)))) return;
	vec2 uv = (vec2(i) + 0.5) / p.boyut; vec2 v = textureLod(hiz, uv, 0.0).xy * p.guc;
	// komşudaki en hızlı hareket: hızlı ayak kendi sınırının dışına da taşar
	for (int k = 0; k < 4; k++) { vec2 o = vec2(k < 2 ? (k == 0 ? -1.0 : 1.0) : 0.0, k > 1 ? (k == 2 ? -1.0 : 1.0) : 0.0) * 3.0 / p.boyut; vec2 w = textureLod(hiz, uv + o, 0.0).xy * p.guc; if (dot(w, w) > dot(v, v) * 1.5) v = w; }
	float u = length(v * p.boyut); if (u < 1.2) return; v *= min(1.0, p.azami / u);
	vec3 t = vec3(0.0); float a = 0.0; float j = gur(vec2(i)) - 0.5; vec2 v0 = textureLod(hiz, uv, 0.0).xy * p.guc;
	for (int k = 0; k < 9; k++) { vec2 q = uv + v * ((float(k) + j) / 8.0 - 0.5); if (any(lessThan(q, vec2(0.0))) || any(greaterThan(q, vec2(1.0)))) continue;
		vec2 w = textureLod(hiz, q, 0.0).xy * p.guc; float g = max(0.02, clamp(dot(normalize(v + 1e-7), w) / max(length(v), 1e-6), 0.0, 1.0)); if (k == 4) g = max(g, 0.35); t += textureLod(kopya, q, 0.0).rgb * g; a += g; }
	imageStore(renk, i, vec4(t / max(a, 1e-4), 1.0));
}"""
const KOPYA := """#version 450
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;
layout(rgba16f, set = 0, binding = 0) uniform restrict readonly image2D a; layout(rgba16f, set = 0, binding = 1) uniform restrict writeonly image2D b;
void main(){ ivec2 i = ivec2(gl_GlobalInvocationID.xy); if (any(greaterThanEqual(i, imageSize(a)))) return; imageStore(b, i, imageLoad(a, i)); }"""
var rd: RenderingDevice; var sh := [RID(), RID()]; var bh := [RID(), RID()]; var orn: RID; var guc := 0.22
func _init():
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; needs_motion_vectors = true
	RenderingServer.call_on_render_thread(_kur)
func _kur():
	rd = RenderingServer.get_rendering_device(); if rd == null: return
	for i in 2:
		var s := RDShaderSource.new(); s.language = RenderingDevice.SHADER_LANGUAGE_GLSL; s.source_compute = [KOD, KOPYA][i]; var sp := rd.shader_compile_spirv_from_source(s)
		if sp.compile_error_compute != "": push_error("hareket_izi: " + sp.compile_error_compute); return
		sh[i] = rd.shader_create_from_spirv(sp); bh[i] = rd.compute_pipeline_create(sh[i])
	var ss := RDSamplerState.new(); ss.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; ss.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; orn = rd.sampler_create(ss)
func _notification(w):
	if w == NOTIFICATION_PREDELETE and rd:
		for s in sh: if s.is_valid(): rd.free_rid(s)
func _u(tur: int, b: int, ids: Array) -> RDUniform:
	var u := RDUniform.new(); u.uniform_type = tur as RenderingDevice.UniformType; u.binding = b
	for i in ids: u.add_id(i)
	return u
func _render_callback(_t, veri: RenderData):
	if rd == null or not bh[1].is_valid(): return
	var b: RenderSceneBuffersRD = veri.get_render_scene_buffers(); if b == null: return
	var n := b.get_internal_size(); if n.x == 0: return
	if not b.has_texture("iz", "kopya") or b.get_texture_format("iz", "kopya").width != n.x:
		b.clear_context("iz"); b.create_texture("iz", "kopya", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT, RenderingDevice.TEXTURE_SAMPLES_1, n, 1, 1, true, false)
	var kp := b.get_texture("iz", "kopya"); var rk := b.get_color_layer(0); var hz := b.get_velocity_layer(0); var gx := ceili(n.x / 8.0); var gy := ceili(n.y / 8.0)
	var S := RenderingDevice.UNIFORM_TYPE_IMAGE; var T := RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	var c := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(c, bh[1]); rd.compute_list_bind_uniform_set(c, UniformSetCacheRD.get_cache(sh[1], 0, [_u(S, 0, [rk]), _u(S, 1, [kp])]), 0); rd.compute_list_dispatch(c, gx, gy, 1); rd.compute_list_end()
	c = rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(c, bh[0]); rd.compute_list_bind_uniform_set(c, UniformSetCacheRD.get_cache(sh[0], 0, [_u(S, 0, [rk]), _u(T, 1, [orn, hz]), _u(T, 2, [orn, kp])]), 0)
	var pc := PackedFloat32Array([n.x, n.y, guc, n.y * 0.013]).to_byte_array(); rd.compute_list_set_push_constant(c, pc, pc.size()); rd.compute_list_dispatch(c, gx, gy, 1); rd.compute_list_end()
