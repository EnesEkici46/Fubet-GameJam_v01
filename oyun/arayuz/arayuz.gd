extends CanvasLayer
## Oyunun arayüzü: üstte anahtar ve süre, altta ipucu; başlangıç ve bitiş ekranları.
## Başlangıç ekranı varken oyunu bu sahne başlatır (Olaylar.oyun_basladi). Yeniden oynarken ekran atlanır.

## Hikâye videoları: açılış başlarken, final kazanınca oynar.
const VIDEO := preload("res://video/video.gd")
const KEMIK := Color(0.93, 0.88, 0.76)
const ALTIN := Color(0.95, 0.76, 0.25)
const KOYU := Color(0.05, 0.04, 0.04, 0.88)

static var _baslangici_atla := false

var _gereken := 3
var _anahtar: Label
var _sure: Label
var _kalan := 1.0
var _sirke: Label
var _ipucu: Label
var _menu: TextureRect
var _ekran: Control
var _baslik: Label
var _aciklama: Label
var _dugme: Button
var _bitti := false
var _basladi := false


func _ready() -> void:
	add_to_group("baslangic_ekrani")
	# Oyundaki bütün yazılar (arayüz, kâğıt, çark adları) bu yazı tipini kullanır.
	# Rakamlar ayrı dosyadan gelir: asıl yazı tipinin rakamları eski usul, "0" ile "o" karışıyor.
	var yazi_tipi: FontFile = preload("res://arayuz/yazitipi/rakam.ttf")
	yazi_tipi.fallbacks = [preload("res://arayuz/yazitipi/imfell.ttf")]
	ThemeDB.fallback_font = yazi_tipi
	# Arayüz yazıları temadan okur. Tema CanvasLayer'dan aşağı inmediği için en üstteki her
	# Control'e ayrıca verilir (sonradan eklenenler dahil, ör. kilit açma ekranı).
	var tema := Theme.new()
	tema.default_font = ThemeDB.fallback_font
	var tema_ver := func(dugum: Node) -> void:
		if dugum is Control and not dugum.get_parent() is Control:
			dugum.theme = tema
	get_tree().node_added.connect(tema_ver)
	for dugum in get_tree().root.find_children("*", "Control", true, false):
		tema_ver.call(dugum)
	_gostergeyi_kur()
	_ekrani_kur()
	Olaylar.anahtar_alindi.connect(func(sayi: int) -> void: _anahtar.text = "%d / %d" % [sayi, _gereken])
	Olaylar.sure_degisti.connect(_sureyi_yaz)
	Olaylar.sirke_degisti.connect(func(kalan: int, en_cok: int) -> void: _sirke.text = "Sirke  %d / %d" % [kalan, en_cok])
	Olaylar.ipucu.connect(func(metin: String) -> void: _ipucu.text = metin)
	Olaylar.oyun_bitti.connect(_oyun_bitti)
	if _baslangici_atla:
		_basla.call_deferred()
	else:
		_menu = _resimli_ekran(preload("res://arayuz/menu/zindan.jpg"), "HARPUT\nMASALI", 92, "Harput Kalesi'nden Kaçış", "OYUNA BAŞLA")


func _unhandled_input(olay: InputEvent) -> void:
	if (_menu or _ekran.visible or _bitti) and (olay.is_action_pressed("ui_accept") or (olay is InputEventKey and olay.pressed and olay.physical_keycode == KEY_R and _bitti)):
		get_viewport().set_input_as_handled()
		_dugmeye_basildi()


func _basla() -> void:
	_basladi = true
	if _menu:
		await VIDEO.oynat(self, "acilis")
	_ekran.visible = false
	if _menu:
		_menu.queue_free()
		_menu = null
		_tuslari_goster()
	Olaylar.oyun_basladi.emit()


func _dugmeye_basildi() -> void:
	if _bitti:
		_baslangici_atla = true
		get_tree().reload_current_scene()
	elif not _basladi:
		_basla()


func _oyun_bitti(kazandi: bool) -> void:
	_bitti = true
	_ipucu.text = ""
	if kazandi:
		await VIDEO.oynat(self, "final")
		_ekrani_goster("KAÇTIN!", "Sirke Adam gün doğmadan Harput Kalesi'nden kurtuldu.", "Yeniden oyna (R)")
	else:
		var neden := "Gün doğdu" if _kalan <= 0.0 else "Nöbetçiler seni buldu"
		_resimli_ekran(preload("res://arayuz/menu/yakalandin.jpg"), "YAKALANDIN", 64, neden, "YENİDEN DENE", 130.0)


func _sureyi_yaz(kalan: float) -> void:
	_kalan = kalan
	var saniye := int(kalan)
	_sure.text = "%d:%02d" % [saniye / 60, saniye % 60]
	_sure.add_theme_color_override("font_color", Color(0.9, 0.3, 0.2) if saniye <= 30 else KEMIK)


func _gostergeyi_kur() -> void:
	_anahtar = _yazi("0 / %d" % _gereken, 26, KEMIK)
	_anahtar.position = Vector2(76, 14)
	add_child(_anahtar)
	var simge := Control.new()
	simge.position = Vector2(24, 32)
	simge.draw.connect(_anahtar_ciz.bind(simge))
	add_child(simge)
	_sirke = _yazi("", 24, Color(0.75, 0.9, 0.3))
	_sirke.position = Vector2(24, 50)
	add_child(_sirke)
	_sure = _yazi("", 28, KEMIK)
	_sure.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_sure.offset_top = 14
	_sure.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_sure)
	_ipucu = _yazi("", 22, KEMIK)
	_ipucu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_ipucu.offset_top = -72
	_ipucu.offset_bottom = -36
	_ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_ipucu)


## Küçük anahtar simgesi: halka, sap ve iki diş; altında koyu kontur.
func _anahtar_ciz(simge: Control) -> void:
	for kat: Array in [[Color.BLACK, 7.0], [KEMIK, 3.0]]:
		simge.draw_arc(Vector2(8, 0), 7.0, 0.0, TAU, 24, kat[0], kat[1], true)
		simge.draw_line(Vector2(15, 0), Vector2(40, 0), kat[0], kat[1], true)
		simge.draw_line(Vector2(38, 0), Vector2(38, 8), kat[0], kat[1], true)
		simge.draw_line(Vector2(31, 0), Vector2(31, 6), kat[0], kat[1], true)


func _ekrani_kur() -> void:
	_ekran = ColorRect.new()
	_ekran.color = KOYU
	_ekran.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ekran.visible = false
	add_child(_ekran)
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ekran.add_child(orta)
	var sutun := VBoxContainer.new()
	sutun.add_theme_constant_override("separation", 22)
	orta.add_child(sutun)
	_baslik = _yazi("", 64, ALTIN)
	_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sutun.add_child(_baslik)
	_aciklama = _yazi("", 20, KEMIK)
	_aciklama.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sutun.add_child(_aciklama)
	_dugme = Button.new()
	_dugme.add_theme_font_size_override("font_size", 26)
	_dugme.custom_minimum_size = Vector2(280, 56)
	_dugme.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dugme.pressed.connect(_dugmeye_basildi)
	sutun.add_child(_dugme)


## Boyama resimli tam ekran: solda büyük başlık, altında tek satır ve tek düğme (ana menü, yakalanma).
func _resimli_ekran(resim: Texture2D, baslik: String, boyut: int, alt_yazi: String, dugme_yazisi: String, asagi := 0.0) -> TextureRect:
	var ekran := TextureRect.new()
	ekran.texture = resim
	ekran.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ekran.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ekran.mouse_filter = Control.MOUSE_FILTER_STOP
	ekran.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ekran)
	var orta := CenterContainer.new()
	orta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	orta.anchor_right = 0.68
	orta.offset_top = asagi
	ekran.add_child(orta)
	var sutun := VBoxContainer.new()
	sutun.add_theme_constant_override("separation", 14)
	orta.add_child(sutun)
	var ad := _yazi(baslik, boyut, KEMIK)
	ad.add_theme_constant_override("line_spacing", -34)
	for yazi: Label in [ad, _yazi(alt_yazi, 28, KEMIK)]:
		yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		yazi.add_theme_constant_override("outline_size", 0)
		sutun.add_child(yazi)
	var bosluk := Control.new()
	bosluk.custom_minimum_size.y = 14
	sutun.add_child(bosluk)
	var dugme := Button.new()
	dugme.text = dugme_yazisi
	dugme.custom_minimum_size = Vector2(280, 56)
	dugme.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dugme.add_theme_font_size_override("font_size", 28)
	for durum: String in ["font_color", "font_focus_color"]:
		dugme.add_theme_color_override(durum, KEMIK)
	for durum: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		dugme.add_theme_color_override(durum, Color(0.1, 0.09, 0.08))
	dugme.add_theme_stylebox_override("normal", _cerceve(Color(KEMIK, 0.0)))
	dugme.add_theme_stylebox_override("hover", _cerceve(KEMIK))
	dugme.add_theme_stylebox_override("pressed", _cerceve(KEMIK.darkened(0.15)))
	dugme.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	dugme.pressed.connect(_dugmeye_basildi)
	sutun.add_child(dugme)
	dugme.grab_focus()
	return ekran


func _cerceve(zemin: Color) -> StyleBoxFlat:
	var kutu := StyleBoxFlat.new()
	kutu.bg_color = zemin
	kutu.border_color = KEMIK
	kutu.set_border_width_all(2)
	return kutu


## Menüde yazmadığı için tuşlar oyunun ilk saniyelerinde altta görünür, sonra silinir.
func _tuslari_goster() -> void:
	var tuslar := _yazi("WASD: yürü     E: kullan     Sol tık: sirke at     Fare tekerleği: yaklaş", 20, KEMIK)
	tuslar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tuslar.offset_top = -112
	tuslar.offset_bottom = -80
	tuslar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(tuslar)
	var gecis := create_tween()
	gecis.tween_interval(12.0)
	gecis.tween_property(tuslar, "modulate:a", 0.0, 1.0)
	gecis.tween_callback(tuslar.queue_free)


func _ekrani_goster(baslik: String, aciklama: String, dugme: String) -> void:
	_baslik.text = baslik
	_aciklama.text = aciklama
	_dugme.text = dugme
	_ekran.visible = true
	_dugme.grab_focus()


func _yazi(metin: String, boyut: int, renk: Color) -> Label:
	var yazi := Label.new()
	yazi.text = metin
	yazi.add_theme_font_size_override("font_size", boyut)
	yazi.add_theme_color_override("font_color", renk)
	yazi.add_theme_color_override("font_outline_color", Color.BLACK)
	yazi.add_theme_constant_override("outline_size", 6)
	return yazi
