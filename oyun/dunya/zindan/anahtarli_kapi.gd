extends "res://cekirdek/etkilesim/kilitli_kapi.gd"
## Maymuncukla değil, toplanan anahtarla açılan kapı. Kısımların sonuna konur.

@export var gereken_anahtar := 1
var _anahtar := 0


func _ready() -> void:
	Olaylar.anahtar_alindi.connect(func(sayi: int) -> void: _anahtar = sayi)


func ipucu_metni() -> String:
	return "E: Kapıyı aç" if _anahtar >= gereken_anahtar else "Kilitli: %d. anahtar gerek" % gereken_anahtar


func etkilesim(_oyuncu: Node3D) -> void:
	if not acik and _anahtar >= gereken_anahtar:
		ac()
