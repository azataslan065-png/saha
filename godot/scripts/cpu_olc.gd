# Yalnız test (--cpu-olc): maç sürerken işlemci süresi, çizim sayısı ve tekil takılmalar
extends Node
var ana; var F := []; var P := []; var t0 := 0; var n := 0; var uz := []; var S := {}
func _ready(): process_mode = Node.PROCESS_MODE_ALWAYS
func _process(_d):
	n += 1; if n < 120: t0 = Time.get_ticks_usec(); return
	F.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0); P.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	if n == 1300:
		F.sort(); P.sort()
		print("CPU process p50=%.2f p95=%.2f en=%.2f ms | physics p50=%.2f p95=%.2f en=%.2f ms" % [F[F.size() / 2], F[int(F.size() * 0.95)], F[-1], P[P.size() / 2], P[int(P.size() * 0.95)], P[-1]])
		print("CPU çizim=%d nesne=%d üçgen=%d düğüm=%d doku=%.0fMB tampon=%.0fMB" % [Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])
		var v := get_viewport().get_viewport_rid(); for t in [["görünen", 0], ["gölge", 1]]: print("CPU %s: üçgen=%d çizim=%d" % [t[0], RenderingServer.viewport_get_render_info(v, t[1], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), RenderingServer.viewport_get_render_info(v, t[1], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
		var L := {}
		for m in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			if not m.is_visible_in_tree() or m.mesh == null: continue
			var u := 0; for i in m.mesh.get_surface_count(): u += m.mesh.surface_get_array_len(i)
			var k: String = String(m.name) + "|" + (m.mesh.resource_path.get_file() if m.mesh.resource_path != "" else m.mesh.get_class()); var e: Array = L.get(k, [0, 0]); L[k] = [e[0] + 1, e[1] + u]
		var K := L.keys(); K.sort_custom(func(a, b): return L[a][1] > L[b][1]); for k in K.slice(0, 14): print("CPU  köşe %-46s adet=%d toplam=%d" % [k, L[k][0], L[k][1]])
		get_tree().quit()
