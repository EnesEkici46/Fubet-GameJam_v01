extends Node
## Kaçışın kuralları: anahtar sayısı, süre, kazanma ve kaybetme.
## Sahnede bir tane bulunur (oyuncu sahnesinin içinde). Başka alanlar yalnız Olaylar sinyalleriyle konuşur.

@export var gereken_anahtar := 3
@export var sure_saniye := 600.0
## Sahnede başlangıç ekranı (arayüz) yoksa oyun kendiliğinden başlar; varsa oyunu arayüz başlatır.
@export var otomatik_basla := true

var anahtar := 0
var kalan := 0.0
var suruyor := false
var _son_saniye := -1


func _ready() -> void:
	Olaylar.oyun_basladi.connect(_basla)
	Olaylar.anahtar_toplandi.connect(_anahtar_alindi)
	Olaylar.yakalandi.connect(_bitir.bind(false))
	Olaylar.cikisa_ulasildi.connect(_cikis_denendi)
	if otomatik_basla:
		_ekran_yoksa_basla.call_deferred()


func _ekran_yoksa_basla() -> void:
	if not get_tree().get_first_node_in_group("baslangic_ekrani"):
		Olaylar.oyun_basladi.emit()


func _process(delta: float) -> void:
	if not suruyor:
		return
	kalan -= delta
	var saniye := ceili(maxf(kalan, 0.0))
	if saniye != _son_saniye:
		_son_saniye = saniye
		Olaylar.sure_degisti.emit(float(saniye))
	if kalan <= 0.0:
		_bitir(false)


func _basla() -> void:
	anahtar = 0
	kalan = sure_saniye
	_son_saniye = -1
	suruyor = true
	Olaylar.anahtar_alindi.emit(anahtar)


func _anahtar_alindi() -> void:
	if not suruyor:
		return
	anahtar += 1
	Olaylar.anahtar_alindi.emit(anahtar)


func _cikis_denendi() -> void:
	if not suruyor:
		return
	if anahtar >= gereken_anahtar:
		_bitir(true)
	else:
		Olaylar.ipucu.emit("Kapı kilitli: %d anahtar daha gerek" % (gereken_anahtar - anahtar))


func _bitir(kazandi: bool) -> void:
	if not suruyor:
		return
	suruyor = false
	Olaylar.oyun_bitti.emit(kazandi)
