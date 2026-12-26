class_name Girdi
## Tuşları kodla tanımlar; böylece ortak project.godot dosyasına dokunmak gerekmez.

static func hazirla() -> void:
	_ekle("sol", [KEY_A, KEY_LEFT])
	_ekle("sag", [KEY_D, KEY_RIGHT])
	_ekle("ileri", [KEY_W, KEY_UP])
	_ekle("geri", [KEY_S, KEY_DOWN])
	_ekle("etkilesim", [KEY_E])
	_ekle("kilit_cevir", [KEY_SPACE])
	_ekle("iptal", [KEY_ESCAPE])


static func _ekle(ad: String, tuslar: Array) -> void:
	if InputMap.has_action(ad):
		return
	InputMap.add_action(ad)
	for tus: Key in tuslar:
		var olay := InputEventKey.new()
		olay.physical_keycode = tus
		InputMap.action_add_event(ad, olay)
