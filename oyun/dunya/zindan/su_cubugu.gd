class_name SuCubugu
extends CanvasLayer
## Sarnıcın su sayacı: solda, görev kâğıdıyla aynı yırtık kâğıtta mürekkeple çizilmiş basamaklı kuyu.
## Su basamak basamak iner, dipteki anahtar hedefi gösterir. Yalnız oyuncu sarnıçtayken görünür.

const KAGIT_BOYU := Vector2(150, 316)
## Kuyunun kâğıttaki yeri ve bir basamağın boyu.
const KUYU := Vector2(50, 62)
const EN := 74.0
const BASAMAK_BOYU := 38.0
const MUREKKEP := GorevKagidi.MUREKKEP
const SU := Color(0.27, 0.43, 0.47)
const KIRMIZI := Color(0.62, 0.2, 0.13)

## Oyuncu bu z'nin kuzeyindeyse sarnıçtadır.
var sinir_z: float
var basamak := 6

var _cizim := Control.new()
## Ekranda görünen su; gerçek seviyeye kayarak gider.
var _gorunen := 6.0
var _uyari := 0.0
var _zaman := 0.0
var _bitti := false


func _ready() -> void:
	_gorunen = basamak
	_cizim.size = KAGIT_BOYU
	_cizim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cizim.draw.connect(_ciz)
	add_child(_cizim)


## `tasti`: çark sınırı aştı, su başa döndü; su kızıla döner.
func goster(seviye: int, tasti := false) -> void:
	var gecis := create_tween()
	gecis.tween_property(self, "_gorunen", float(seviye), 0.8).set_trans(Tween.TRANS_SINE)
	if tasti:
		_uyari = 1.0
		create_tween().tween_property(self, "_uyari", 0.0, 1.8)
	if seviye == 0:
		gecis.tween_interval(1.2)
		gecis.tween_property(_cizim, "modulate:a", 0.0, 0.6)
		gecis.tween_callback(func() -> void: _bitti = true)


func _process(delta: float) -> void:
	var oyuncu: Node3D = get_tree().get_first_node_in_group("oyuncu")
	visible = not _bitti and oyuncu != null and oyuncu.global_position.z < sinir_z
	if visible:
		_zaman += delta
		_cizim.position = Vector2(28, (_cizim.get_viewport_rect().size.y - KAGIT_BOYU.y) / 2.0)
		_cizim.queue_redraw()


func _ciz() -> void:
	GorevKagidi.kagit_ciz(_cizim, Rect2(Vector2.ZERO, KAGIT_BOYU))
	var murekkep := MUREKKEP.lerp(KIRMIZI, _uyari)
	_yaz("SU", Vector2(0, 42), KAGIT_BOYU.x, 28, murekkep)
	var dip := KUYU.y + basamak * BASAMAK_BOYU
	_anahtar(Vector2(KUYU.x + EN / 2.0 - 17.0, dip - 14.0))
	_su(dip)
	# Basamak çizgileri ve sayıları; suyun yüzü hangi çizgideyse kalan su odur.
	for i in basamak + 1:
		var y := dip - i * BASAMAK_BOYU
		var secili := i == roundi(_gorunen)
		_yaz(str(i), Vector2(12, y + 7), 26, 22 if secili else 17, Color(murekkep, 1.0 if secili else 0.5))
		if i > 0 and i < basamak:
			_cizgi(Vector2(KUYU.x, y), Vector2(KUYU.x + (18.0 if i % 2 else 26.0), y), 1.5, Color(murekkep, 0.75), i)
	# Kuyunun duvarları: elle çizilmiş gibi iki kat, hafif titrek.
	for kat in 2:
		var kay := Vector2(kat * 1.6, kat * -1.2)
		var renk := Color(murekkep, 1.0 - kat * 0.55)
		_cizgi(Vector2(KUYU.x, KUYU.y - 8) + kay, Vector2(KUYU.x, dip) + kay, 2.4, renk, 11 + kat)
		_cizgi(Vector2(KUYU.x + EN, KUYU.y - 8) + kay, Vector2(KUYU.x + EN, dip) + kay, 2.4, renk, 21 + kat)
		_cizgi(Vector2(KUYU.x - 5, dip) + kay, Vector2(KUYU.x + EN + 5, dip) + kay, 2.8, renk, 31 + kat)


## Sulu boya gibi iki kat: açık kat yüzeyde, koyu kat dibe doğru. Yüzeyde mürekkep dalga.
func _su(dip: float) -> void:
	var boy := _gorunen * BASAMAK_BOYU
	if boy < 2.0:
		return
	var renk := SU.lerp(KIRMIZI, _uyari * 0.8)
	var yuz := PackedVector2Array()
	for i in 13:
		var x := EN * i / 12.0
		yuz.append(Vector2(KUYU.x + x, dip - boy + sin(x * 0.17 + _zaman * 2.0) * 1.8))
	_boya(yuz, dip, Color(renk, 0.62))
	if boy > 30.0:
		var alt := PackedVector2Array()
		for i in 13:
			var x := EN * i / 12.0
			alt.append(Vector2(KUYU.x + x, dip - boy * 0.55 + sin(x * 0.11 + 1.3) * 5.0))
		_boya(alt, dip, Color(renk.darkened(0.25), 0.4))
	_cizim.draw_polyline(yuz, Color(MUREKKEP.lerp(KIRMIZI, _uyari), 0.9), 2.0, true)


func _boya(yuz: PackedVector2Array, dip: float, renk: Color) -> void:
	var alan := yuz.duplicate()
	alan.append(Vector2(KUYU.x + EN, dip))
	alan.append(Vector2(KUYU.x, dip))
	_cizim.draw_colored_polygon(alan, renk)


func _anahtar(yer: Vector2) -> void:
	var renk := Color(0.55, 0.36, 0.1)
	_cizim.draw_arc(yer + Vector2(6, 0), 5.5, 0.0, TAU, 20, renk, 2.6, true)
	_cizim.draw_line(yer + Vector2(11, 0), yer + Vector2(34, 0), renk, 2.6, true)
	_cizim.draw_line(yer + Vector2(32, 0), yer + Vector2(32, 7), renk, 2.6, true)
	_cizim.draw_line(yer + Vector2(26, 0), yer + Vector2(26, 5), renk, 2.6, true)


## Cetvelsiz çizilmiş gibi hafif titrek çizgi. Tohum sabit: çizgi kıpırdamaz.
func _cizgi(bas: Vector2, son: Vector2, kalinlik: float, renk: Color, tohum: int) -> void:
	var rastgele := RandomNumberGenerator.new()
	rastgele.seed = tohum
	var yan := (son - bas).normalized().orthogonal()
	var adet := maxi(2, int(bas.distance_to(son) / 16.0))
	var noktalar := PackedVector2Array()
	for i in adet + 1:
		noktalar.append(bas.lerp(son, float(i) / adet) + yan * rastgele.randf_range(-0.9, 0.9))
	_cizim.draw_polyline(noktalar, renk, kalinlik, true)


func _yaz(metin: String, konum: Vector2, en: float, boyut: int, renk: Color) -> void:
	_cizim.draw_string(ThemeDB.fallback_font, konum, metin, HORIZONTAL_ALIGNMENT_CENTER, en, boyut, renk)
