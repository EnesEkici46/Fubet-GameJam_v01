class_name GorevKagidi
extends Label
## Sağ üstteki görev yazısı: yırtık kenarlı eski bir kâğıt parçasının üstünde koyu mürekkep.
## Yalnız `text` verilir; yer, boyut ve renk burada ayarlanır. Metin boşsa kâğıt görünmez.

const KAGIT := Color(0.84, 0.76, 0.6)
const KENAR := Color(0.5, 0.39, 0.25)
const MUREKKEP := Color(0.16, 0.11, 0.08)
## Kâğıdın yazıdan taşan payı.
const PAY := Vector2(20, 14)

var _kagit := Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -324
	offset_right = -40
	offset_top = 28
	offset_bottom = 28
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_font_size_override("font_size", 22)
	add_theme_color_override("font_color", MUREKKEP)
	add_theme_constant_override("outline_size", 0)
	_kagit.show_behind_parent = true
	_kagit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kagit.draw.connect(_ciz)
	add_child(_kagit)
	resized.connect(_kagit.queue_redraw)


func _process(_delta: float) -> void:
	_kagit.visible = text != ""


func _ciz() -> void:
	var alan := Rect2(Vector2.ZERO, size).grow_individual(PAY.x, PAY.y, PAY.x, PAY.y)
	kagit_ciz(_kagit, alan)


## Yırtık kenarlı kâğıdı verilen düğümün üstüne çizer. Aynı kâğıdı su sayacı da kullanır.
static func kagit_ciz(dugum: CanvasItem, alan: Rect2) -> void:
	var golge := _yirtik(alan)
	for i in golge.size():
		golge[i] += Vector2(3, 4)
	dugum.draw_colored_polygon(golge, Color(0, 0, 0, 0.35))
	dugum.draw_colored_polygon(_yirtik(alan), KENAR)
	dugum.draw_colored_polygon(_yirtik(alan.grow(-2.5)), KAGIT)


## Dikdörtgenin çevresini küçük, rastgele girintilerle dolaşır. Tohum sabit: kâğıt kıpırdamaz.
static func _yirtik(alan: Rect2) -> PackedVector2Array:
	var rastgele := RandomNumberGenerator.new()
	rastgele.seed = 1122
	var noktalar := PackedVector2Array()
	var koseler: Array[Vector2] = [alan.position, Vector2(alan.end.x, alan.position.y), alan.end, Vector2(alan.position.x, alan.end.y)]
	for k in 4:
		var bas := koseler[k]
		var son := koseler[(k + 1) % 4]
		var ice := (son - bas).normalized().orthogonal() * -1.0
		var adet := int(bas.distance_to(son) / 11.0)
		for i in range(1, adet):
			noktalar.append(bas.lerp(son, float(i) / adet) + ice * rastgele.randf_range(0.0, 4.5))
	return noktalar
