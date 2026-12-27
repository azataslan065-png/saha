# Yalnız test (--hiz-olc): kareyi oluşturan parçaları tek tek kapatıp kare süresindeki farkı yazar
extends Node
var ana; var A := []; var i := -1; var k := 0; var t0 := 0
func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	var g = ana.gorunum; var v := get_viewport(); var w := get_tree().root
	var bul := func(ad): return w.find_children("*", "GeometryInstance3D", true, false).filter(func(n): return ad.call(n))
	var gizle := func(l): return [func(): for n in l: if is_instance_valid(n): n.visible = false, func(): for n in l: if is_instance_valid(n): n.visible = true]
	var ks = func(sh): return bul.call(func(n): return n.visible and n is GeometryInstance3D and n.material_override is ShaderMaterial and n.material_override.shader.resource_path.ends_with(sh))
	A.append(["taban", func(): pass, func(): pass])
	var cm = ks.call("cim.gdshader")[0]
	A.append(["cim yok", func(): cm.visible = false, func(): cm.visible = true])
	A.append(["dolgu isigi yok", func(): g.dolgu.light_energy = 0.0; g.dolgu.visible = false, func(): g.dolgu.visible = true])
	A.append(["golge yok", func(): ana.gunes.shadow_enabled = false, func(): ana.gunes.shadow_enabled = true])
	A.append(["golge gecissiz", func(): ana.gunes.directional_shadow_blend_splits = false, func(): ana.gunes.directional_shadow_blend_splits = true])
	A.append(["golge suzgec dusuk", func(): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW), func(): RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)])
	A.append(["yansima yok", func(): g.env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED, func(): g.env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY])
	A.append(["stadyum", func(): ana.stadyum.visible = false, func(): ana.stadyum.visible = true] if ana.stadyum is Node3D else ["-", func(): pass, func(): pass])
	var c2 = gizle.call(ana.stadyum._fig); A.append(["taraftar _fig", c2[0], c2[1]])
	A.append(["oyuncular", func(): for o in ana.oyuncular: o.visible = false, func(): for o in ana.oyuncular: o.visible = true])
	A.append(["glow yok", func(): g.env.glow_enabled = false, func(): g.env.glow_enabled = true])
	var m := v.msaa_3d; A.append(["msaa 2x", func(): v.msaa_3d = Viewport.MSAA_2X, func(): v.msaa_3d = m])
	A.append(["taban2", func(): pass, func(): pass])
var isin := 25; var S := []
func _process(_d):
	if isin > 0: isin -= 1; return
	if i < 0: i = 0; A[0][1].call(); k = 0; return
	k += 1; var t := Time.get_ticks_usec()
	if k > 6: S.append(t - t0)
	t0 = t
	if k == 21:
		S.sort(); print("HIZ %-28s %d ms" % [A[i][0], S[7] / 1000]); S.clear(); A[i][2].call(); i += 1; k = 0
		if i >= A.size(): get_tree().quit(); return
		A[i][1].call()
