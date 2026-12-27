# Yalnız test (--hiz-olc): ekran kartı süresi; her seçenek "taban" ile dönüşümlü ölçülür (gürültü elenir), aynı donmuş karede. Görüntüler /tmp/foto/h_*.png
extends Node
var ana; var A := []; var T := {}; var _v: RID
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS; DirAccess.make_dir_recursive_absolute("/tmp/foto")
	var g = ana.gorunum; var v := get_viewport(); var z: DirectionalLight3D = ana.gunes; _v = v.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(_v, true)
	var y := func(ad: String, a: Callable, b: Callable): A.append([ad, a, b])
	y.call("msaa2", func(): v.msaa_3d = Viewport.MSAA_2X, func(): v.msaa_3d = Viewport.MSAA_4X)
	y.call("fsr85", func(): v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; v.scaling_3d_scale = 0.85, func(): v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; v.scaling_3d_scale = 1.0)
	y.call("bil85", func(): v.scaling_3d_scale = 0.85, func(): v.scaling_3d_scale = 1.0)
	y.call("fsr77", func(): v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; v.scaling_3d_scale = 0.77, func(): v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; v.scaling_3d_scale = 1.0)
	y.call("golgeLow", func(): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW), func(): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM))
	y.call("golgeSert", func(): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD), func(): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM))
	y.call("bolme2", func(): z.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, func(): z.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS)
	y.call("gecissiz", func(): z.directional_shadow_blend_splits = false, func(): z.directional_shadow_blend_splits = true)
	y.call("atlas2k", func(): RenderingServer.directional_shadow_atlas_set_size(2048, true), func(): RenderingServer.directional_shadow_atlas_set_size(4096, true))
	var d: float = g.dolgu.light_energy; y.call("dolgusuz", func(): g.dolgu.visible = false, func(): g.dolgu.visible = d > 0.01)
	y.call("glowsuz", func(): g.env.glow_enabled = false, func(): g.env.glow_enabled = true)
	y.call("golgesiz", func(): z.shadow_enabled = false, func(): z.shadow_enabled = true)
	var c: MeshInstance3D = ana.get_tree().root.find_children("*", "MeshInstance3D", true, false).filter(func(n): return n.material_override is ShaderMaterial and n.material_override == ana.cim_mat)[0] if true else null
	y.call("cimsiz", func(): c.visible = false, func(): c.visible = true)
	var k0: String = ana.cim_mat.shader.code
	var ks := func(ad: String, kod: String): var sh := Shader.new(); sh.code = kod; var o: Shader = ana.cim_mat.shader; y.call(ad, func(): ana.cim_mat.shader = sh, func(): ana.cim_mat.shader = o)
	ks.call("c_unshaded", k0.replace("shader_type spatial;", "shader_type spatial;\nrender_mode unshaded;"))
	ks.call("c_speksiz", k0.replace("shader_type spatial;", "shader_type spatial;\nrender_mode specular_disabled;"))
	ks.call("c_golgesiz", k0.replace("shader_type spatial;", "shader_type spatial;\nrender_mode shadows_disabled;"))
	ks.call("c_anizosuz", k0.replace("filter_linear_mipmap_anisotropic", "filter_linear_mipmap"))
	ks.call("c_sade", "shader_type spatial;\nrender_mode unshaded;\nvoid fragment(){ ALBEDO = vec3(0.05, 0.2, 0.04); }")
	var tk: String = ana.stadyum._fig_mat.shader.code; var ts := Shader.new(); ts.code = tk.replace("specular_disabled", "specular_disabled, shadows_disabled"); var to: Shader = ana.stadyum._fig_mat.shader
	y.call("t_golgesiz", func(): ana.stadyum._fig_mat.shader = ts, func(): ana.stadyum._fig_mat.shader = to)
	y.call("tribunsuz", func(): ana.stadyum.visible = false, func(): ana.stadyum.visible = true)
	y.call("temassiz", func(): g.golge.visible = false, func(): g.golge.visible = true)
	var sec := OS.get_environment("SEC"); if sec != "": A = A.filter(func(x): return x[0] in sec.split(","))
	for i in 60: await get_tree().process_frame
	get_tree().paused = true
	await _foto("taban")
	for x in A:
		x[1].call(); await _foto(x[0]); x[2].call()
	var F := {}
	for tur in 3:
		for x in A:
			var a: float = await _olc(); x[1].call(); var b: float = await _olc(); x[2].call()
			if not F.has(x[0]): F[x[0]] = []
			F[x[0]].append([a, b])
	for k in F:
		var L: Array = F[k].map(func(p): return p[1] / p[0]); L.sort(); print("HIZ %-10s taban=%6.1f ms  oran=%%%d" % [k, F[k][1][0], roundi(L[L.size() / 2] * 100.0)])
	get_tree().quit()
func _foto(ad: String):
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/foto/h_" + ad + ".png")
func _olc() -> float:
	var L := []; for i in 3: await get_tree().process_frame
	for i in 6: await get_tree().process_frame; L.append(RenderingServer.viewport_get_measured_render_time_gpu(_v))
	L.sort(); return L[2]
