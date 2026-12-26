extends CanvasLayer
## Tam ekran hikâye videosu. Kullanım: await VIDEO.oynat(self, "acilis")
## Video sürerken oyun durur (süre, nöbetçiler, sesler). Boşluk, Enter ya da Esc ile geçilir.

signal bitti

## Altyazı: [başlangıç, bitiş, söz]. Saniyeler videonun içindeki konuşmadan ölçüldü.
const ALTYAZI := {
	"acilis": [
		[1.0, 6.1, "Babaanne: Bir varmış, bir yokmuş. Harput'ta bir kale yapılıyormuş."],
		[6.4, 11.0, "Babaanne: E derken su bitmiş. Kovayı bir çekmişler, bomboş."],
		[11.0, 12.0, "Kız: Aaa!"],
		[12.0, 16.0, "Babaanne: Ne yapsınlar, harca süt dökmüşler. Kova kova."],
		[16.0, 19.3, "Kız: Süt mü? Kale süt mü içmiş?"],
		[19.4, 22.9, "Babaanne: İçmiş ya. Adı da Süt Kalesi kalmış."],
		[23.9, 28.0, "Babaanne: Kalenin en altında da bir sirkeci çırağı varmış."],
	],
	"bolum1_sonu": [
		[7.8, 10.4, "Kız: A, bitti! Sirkesi bitti!"],
		[10.4, 12.4, "Babaanne: Bitti ya, bitti."],
		[12.4, 14.8, "Kız: E ama daha iki anahtar var."],
	],
	"final": [
		[2.4, 4.1, "Kız: Geçtim mi?"],
		[4.1, 5.9, "Babaanne: Geçtin ya."],
		[7.6, 8.9, "Babaanne: Kızım?"],
		[10.5, 13.4, "Babaanne: Uyumuş. İyi geceler."],
	],
}

var _gecen := 0.0
var _kapandi := false
var _oynatici := VideoStreamPlayer.new()
var _yazi := Label.new()
var _altyazi := Label.new()
var _satirlar: Array = []


static func oynat(dugum: Node, ad: String) -> void:
	var agac := dugum.get_tree()
	var ekran: CanvasLayer = load("res://video/video.gd").new()
	ekran._oynatici.stream = load("res://video/%s.ogv" % ad)
	ekran._satirlar = ALTYAZI.get(ad, [])
	agac.root.add_child(ekran)
	await ekran.bitti


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	# Arkadaki sahne görünmüyor; çizilmezse video tarayıcıda da akıcı oynar.
	get_viewport().disable_3d = true
	var zemin := ColorRect.new()
	zemin.color = Color.BLACK
	zemin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(zemin)
	var oran := AspectRatioContainer.new()
	oran.ratio = 16.0 / 9.0
	oran.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zemin.add_child(oran)
	_oynatici.expand = true
	oran.add_child(_oynatici)
	_yazi.text = "Boşluk: geç"
	_yazi.add_theme_font_size_override("font_size", 18)
	_yazi.add_theme_color_override("font_color", Color(0.93, 0.88, 0.76, 0.75))
	_yazi.add_theme_color_override("font_outline_color", Color.BLACK)
	_yazi.add_theme_constant_override("outline_size", 5)
	_yazi.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 20)
	zemin.add_child(_yazi)
	_altyazi.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_altyazi.offset_left = 140.0
	_altyazi.offset_right = -140.0
	_altyazi.offset_top = -100.0
	_altyazi.offset_bottom = -44.0
	_altyazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_altyazi.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_altyazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_altyazi.add_theme_font_size_override("font_size", 28)
	_altyazi.add_theme_color_override("font_outline_color", Color.BLACK)
	_altyazi.add_theme_constant_override("outline_size", 9)
	zemin.add_child(_altyazi)
	_oynatici.finished.connect(_kapat)
	_oynatici.play()


func _process(delta: float) -> void:
	_gecen += delta
	_yazi.visible = _gecen < 5.0
	var an := _oynatici.stream_position
	_altyazi.text = ""
	for satir: Array in _satirlar:
		if an >= satir[0] and an < satir[1]:
			_altyazi.text = satir[2]
			_altyazi.add_theme_color_override("font_color", Color(1.0, 0.78, 0.82) if satir[2].begins_with("Kız") else Color(0.96, 0.88, 0.7))
	# Video açılamazsa oyun siyah ekranda kalmasın.
	if _gecen > 1.0 and not _oynatici.is_playing():
		_kapat()


func _input(olay: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	# İlk anda gelen tuş, menüyü başlatan tuştur.
	if _gecen > 0.4 and olay is InputEventKey and olay.pressed and not olay.echo \
			and olay.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		_kapat()


func _kapat() -> void:
	if _kapandi:
		return
	_kapandi = true
	get_viewport().disable_3d = false
	get_tree().paused = false
	bitti.emit()
	queue_free()
