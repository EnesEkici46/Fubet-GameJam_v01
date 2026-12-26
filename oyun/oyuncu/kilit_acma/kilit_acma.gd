extends CanvasLayer
## Kilit açma mini oyunu. A ve D ile maymuncuğun açısını seç, Boşluk'u basılı tutup kilidi çevir.
## Açı doğruysa kilit sonuna kadar döner. Yanlışsa bir yerde takılır; zorlamaya devam edersen maymuncuk kırılır.
## Başlatmak için: Olaylar.kilit_acma_istendi.emit(kapi, zorluk). Sonuç: Olaylar.kilit_acma_bitti(kapi, basarili).

const TAM_DONUS := 90.0
const DONUS_HIZI := 150.0
const GERI_HIZI := 320.0
const MAYMUNCUK_HIZI := 100.0
const DEMIR := Color(0.17, 0.16, 0.15)
const DEMIR_ACIK := Color(0.33, 0.31, 0.28)
const PIRINC := Color(0.72, 0.55, 0.2)
const KEMIK := Color(0.9, 0.86, 0.75)
const KIRMIZI := Color(0.85, 0.2, 0.15)

@export var maymuncuk_hakki := 3

var _aktif := false
var _kapi: Node
var _hedef := 0.0  ## Doğru açı (derece, yukarıdan sağa artı).
var _tam := 4.0  ## Bu kadar yakınsa kilit tam döner.
var _dis := 30.0  ## Bundan uzaksa kilit neredeyse hiç dönmez.
var _kirilma_suresi := 0.8
var _maymuncuk_acisi := 0.0
var _kilit_acisi := 0.0
var _saglamlik := 1.0
var _kalan := 0
var _birakmali := false
var _titreme := 0.0
var _flas := 0.0

@onready var _cizim: Control = $Cizim
@onready var _sayac: Label = $Sayac


func _ready() -> void:
	Girdi.hazirla()
	visible = false
	set_process(false)
	_cizim.draw.connect(_ciz)
	Olaylar.kilit_acma_istendi.connect(_basla)
	Olaylar.oyun_bitti.connect(_oyun_bitti)


func _basla(kapi: Node, zorluk: int) -> void:
	if _aktif:
		return
	_aktif = true
	_kapi = kapi
	_hedef = randf_range(-80.0, 80.0)
	_maymuncuk_acisi = 0.0
	_tam = 5.0 - zorluk
	_dis = 40.0 - zorluk * 7.0
	_kirilma_suresi = 0.95 - zorluk * 0.15
	_kalan = maymuncuk_hakki
	_kilit_acisi = 0.0
	_saglamlik = 1.0
	_birakmali = true  # Kapıyı açan tuş hâlâ basılıysa kilidi çevirmesin.
	_sayaci_yaz()
	visible = true
	set_process(true)


func _process(delta: float) -> void:
	_flas = maxf(_flas - delta * 3.0, 0.0)
	var basili := Input.is_action_pressed("kilit_cevir")
	if not basili:
		_birakmali = false
	_titreme = 0.0
	if basili and not _birakmali:
		var sinir := _donus_siniri()
		_kilit_acisi = minf(_kilit_acisi + DONUS_HIZI * delta, sinir)
		if _kilit_acisi >= TAM_DONUS:
			_bitir(true)
			return
		if _kilit_acisi >= sinir:
			_saglamlik -= delta / _kirilma_suresi
			_titreme = 1.0
			if _saglamlik <= 0.0:
				_kir()
	else:
		_kilit_acisi = move_toward(_kilit_acisi, 0.0, GERI_HIZI * delta)
		if _kilit_acisi < 1.0:
			_maymuncuk_acisi = clampf(
					_maymuncuk_acisi + Input.get_axis("sol", "sag") * MAYMUNCUK_HIZI * delta, -90.0, 90.0)
	_cizim.queue_redraw()


func _unhandled_input(olay: InputEvent) -> void:
	if not _aktif:
		return
	if olay.is_action_pressed("iptal"):
		_bitir(false)
	get_viewport().set_input_as_handled()


## Maymuncuk doğru açıya ne kadar yakınsa kilit o kadar döner.
func _donus_siniri() -> float:
	var fark := absf(_maymuncuk_acisi - _hedef)
	if fark <= _tam:
		return TAM_DONUS
	return lerpf(TAM_DONUS * 0.85, 6.0, clampf((fark - _tam) / (_dis - _tam), 0.0, 1.0))


func _kir() -> void:
	_kalan -= 1
	_saglamlik = 1.0
	_kilit_acisi = 0.0
	_birakmali = true
	_flas = 1.0
	_sayaci_yaz()
	if _kalan <= 0:
		_bitir(false)
		Olaylar.ipucu.emit("Maymuncuklar kırıldı")


func _bitir(basarili: bool) -> void:
	var kapi := _kapi
	_kapat()
	Olaylar.kilit_acma_bitti.emit(kapi, basarili)


func _oyun_bitti(_kazandi: bool) -> void:
	if _aktif:
		_kapat()


func _kapat() -> void:
	_aktif = false
	_kapi = null
	visible = false
	set_process(false)


func _sayaci_yaz() -> void:
	_sayac.text = "Maymuncuk: %d" % _kalan


func _ciz() -> void:
	var m := _cizim.size / 2.0
	# Demir kilit gövdesi ve perçinler.
	_cizim.draw_circle(m, 170.0, DEMIR)
	_cizim.draw_arc(m, 170.0, 0.0, TAU, 64, DEMIR_ACIK, 6.0, true)
	for i in 8:
		_cizim.draw_circle(m + Vector2.UP.rotated(TAU * i / 8.0) * 145.0, 7.0, DEMIR_ACIK)
	# Dönen pirinç göbek ve anahtar deliği.
	var donus := deg_to_rad(_kilit_acisi)
	_cizim.draw_circle(m, 85.0, PIRINC.lerp(KIRMIZI, _flas))
	_cizim.draw_arc(m, 85.0, 0.0, TAU, 48, DEMIR, 4.0, true)
	var delik := Vector2.UP.rotated(donus)
	_cizim.draw_line(m - delik * 38.0, m + delik * 38.0, DEMIR, 12.0, true)
	_cizim.draw_circle(m - delik * 20.0, 13.0, DEMIR)
	# Germe demiri (kilidi çeviren parça).
	var germe := Vector2.DOWN.rotated(donus)
	_cizim.draw_line(m + germe * 20.0, m + germe * 210.0, DEMIR_ACIK, 8.0, true)
	_cizim.draw_line(m + germe * 210.0, m + germe * 210.0 + germe.orthogonal() * 40.0, DEMIR_ACIK, 8.0, true)
	# Maymuncuk; zorlanınca titrer ve kızarır.
	var sarsinti := sin(Time.get_ticks_msec() * 0.08) * 2.5 * _titreme
	var yon := Vector2.UP.rotated(deg_to_rad(_maymuncuk_acisi + sarsinti) + donus)
	var renk := KEMIK.lerp(KIRMIZI, 1.0 - _saglamlik)
	_cizim.draw_line(m + yon * 10.0, m + yon * 250.0, renk, 5.0, true)
	_cizim.draw_circle(m + yon * 250.0, 9.0, renk)
