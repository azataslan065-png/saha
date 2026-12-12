# Saha zemini ve iki kale.
extends Node3D
const Kale = preload("res://dunya/kale.gd")

var zemin_mat: ShaderMaterial
var kaleler := {}

func kur():
	var z := MeshInstance3D.new(); z.name = "Zemin"
	var pm := PlaneMesh.new(); pm.size = Vector2(160, 120); z.mesh = pm
	zemin_mat = ShaderMaterial.new(); zemin_mat.shader = load("res://dunya/cim.gdshader")
	zemin_mat.set_shader_parameter("maske", load("res://varliklar/saha/maske.png"))
	zemin_mat.set_shader_parameter("lif_renk", load("res://varliklar/saha/cim_renk.png"))
	zemin_mat.set_shader_parameter("lif_normal", load("res://varliklar/saha/cim_normal.png"))
	z.material_override = zemin_mat
	z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(z)
	for yon in [1, -1]:
		var k = Kale.new(); k.name = "Kale_" + ("Sag" if yon > 0 else "Sol")
		k.position = Vector3(yon * Ayar.SAHA_X, 0, 0)
		add_child(k); k.kur(yon, Ayar.ag_golgesi)
		kaleler[yon] = k
