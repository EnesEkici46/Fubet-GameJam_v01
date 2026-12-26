class_name Etkilesim
extends Area3D
## Oyuncunun yanına gelip E ile kullandığı her şeyin temeli (anahtar, kapı, sandık...).
## Yeni bir şey eklemek için bu sınıftan türet ve `etkilesim` fonksiyonunu yaz.

@export var ipucu := "E: Kullan"
var etkin := true


func ipucu_metni() -> String:
	return ipucu


func etkilesim(_oyuncu: Node3D) -> void:
	pass
