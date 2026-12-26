extends Etkilesim
## Maymuncukla açılan kapı. E'ye basınca kilit açma mini oyununu ister, başarılıysa açılır.

@export_range(1, 3) var zorluk := 1
var acik := false


func _ready() -> void:
	Olaylar.kilit_acma_bitti.connect(_kilit_bitti)


func etkilesim(_oyuncu: Node3D) -> void:
	if not acik:
		Olaylar.kilit_acma_istendi.emit(self, zorluk)


func _kilit_bitti(kapi: Node, basarili: bool) -> void:
	if kapi == self and basarili:
		ac()


func ac() -> void:
	acik = true
	etkin = false
	$Govde/Sekil.set_deferred("disabled", true)
	create_tween().tween_property($Govde, "rotation:y", deg_to_rad(-100.0), 0.5)
