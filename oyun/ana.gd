# SAHA FUTBOL — ana sahne. Şimdilik: dünya (saha, kale, ışık) + kamera. Sonraki adımlar DEVAM.md'de.
extends Node3D
const Saha = preload("res://dunya/saha.gd")
const Isik = preload("res://dunya/isik.gd")

var saha
var isik
var kamera: Camera3D
var odak := Vector3.ZERO
var oyuncular: Array = []
var top: Node3D

func _ready():
	isik = Isik.new(); isik.name = "Isik"; add_child(isik); isik.kur("gunduz")
	saha = Saha.new(); saha.name = "Saha"; add_child(saha); saha.kur()
	isik.zemin_mat = saha.zemin_mat
	kamera = Camera3D.new(); kamera.name = "Kamera"; kamera.fov = 34.0; kamera.near = 0.2; kamera.far = 500.0
	add_child(kamera); kamera.current = true
	kamera.position = Vector3(0, 17, 40); kamera.look_at(Vector3.ZERO)

func _process(_dt: float):
	isik.odakla(kamera, odak)
	isik.temas_guncelle(oyuncular, top)
