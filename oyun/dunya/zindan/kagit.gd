extends CanvasLayer
## Ekranda okunan parşömen: hücredeki not, duvar yazısı ve kutu notları. E, Esc ya da tıklama kapatır.

const PARSOMEN := preload("res://gorsel/kagit/parsomen.webp")
const BOYUT := Vector2(800.0, 512.0)
const MUREKKEP := Color(0.24, 0.12, 0.06)
const SOLUK := Color(0.5, 0.2, 0.13)

@onready var _kagit: ColorRect = $Kagit
@onready var _yazi: Label = $Kagit/Yazi
@onready var _kapat: Label = $Kagit/Kapat


func _ready() -> void:
	visible = false
	# Arkadaki oyun hafifçe kararır, parşömen öne çıkar.
	var perde := ColorRect.new()
	perde.color = Color(0.03, 0.02, 0.02, 0.5)
	perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	perde.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(perde)
	move_child(perde, 0)
	_kagit.color = Color.TRANSPARENT
	_kagit.offset_left = -BOYUT.x / 2.0
	_kagit.offset_right = BOYUT.x / 2.0
	_kagit.offset_top = -BOYUT.y / 2.0
	_kagit.offset_bottom = BOYUT.y / 2.0
	var resim := TextureRect.new()
	resim.texture = PARSOMEN
	resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	resim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_kagit.add_child(resim)
	_kagit.move_child(resim, 0)
	# Yazı çerçevenin içinde kalır, sağ alttaki mührün üstüne gelmez.
	_yazi.offset_left = 90.0
	_yazi.offset_right = -90.0
	_yazi.offset_top = 48.0
	_yazi.offset_bottom = -92.0
	_yazi.add_theme_font_size_override("font_size", 30)
	_yazi.add_theme_color_override("font_color", MUREKKEP)
	_kapat.offset_top = -74.0
	_kapat.offset_bottom = -44.0
	_kapat.add_theme_font_size_override("font_size", 20)
	_kapat.add_theme_color_override("font_color", SOLUK)


func goster(metin: String) -> void:
	_yazi.text = metin
	visible = true


func _input(olay: InputEvent) -> void:
	if not visible or not olay.is_pressed() or olay.is_echo():
		return
	if olay is InputEventMouseButton or olay.is_action("etkilesim") or olay.is_action("iptal"):
		visible = false
		get_viewport().set_input_as_handled()
