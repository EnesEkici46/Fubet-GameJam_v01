class_name Eylem
extends Etkilesim
## E'ye basınca verilen fonksiyonu çağıran küçük alan. Her iş için ayrı sahne açmamak için.

var yapilacak: Callable


static func yap(metin: String, is_: Callable, yaricap := 0.6) -> Eylem:
	var eylem := Eylem.new()
	eylem.ipucu = metin
	eylem.yapilacak = is_
	var kure := SphereShape3D.new()
	kure.radius = yaricap
	var sekil := CollisionShape3D.new()
	sekil.shape = kure
	sekil.position.y = 0.8
	eylem.add_child(sekil)
	return eylem


func etkilesim(oyuncu: Node3D) -> void:
	yapilacak.call(oyuncu)
