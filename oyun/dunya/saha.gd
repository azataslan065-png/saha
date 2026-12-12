# Saha zemini (105 x 68 + çevre) ve iki kale.
extends Node3D

const Kale = preload("res://dunya/kale.gd")
var cim_mat: ShaderMaterial
var kaleler := {}     # +1 / -1

func kur():
	var m := MeshInstance3D.new(); m.name = "Zemin"
	var p := PlaneMesh.new(); p.size = Vector2(150, 110); p.subdivide_width = 0; p.subdivide_depth = 0
	m.mesh = p
	cim_mat = ShaderMaterial.new(); cim_mat.shader = load("res://dunya/cim.gdshader")
	m.material_override = cim_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	for sx in [1, -1]:
		var k = Kale.new(); k.name = "Kale_%s" % ("Sag" if sx > 0 else "Sol")
		k.position = Vector3(sx * Ayar.SAHA_X, 0, 0)
		add_child(k); k.kur(sx, Ayar.ag_golgesi)
		kaleler[sx] = k
