class_name Kedi
extends Node3D
## Oyuncunun peşinden gelen kedi. Sol tıkla gösterilen yere koşar ve miyavlar, sonra geri döner.
## Nöbetçiler kediye aldırmaz ama sesini merak eder; bunu bölüm `miyavladi` sinyaliyle bağlar.

signal miyavladi(yer: Vector3)

const HIZ := 7.0
const YURUME := 2.0
const BEKLEME := 5.0
const YAKIN := 1.7
const SES := preload("res://ses/kedi.ogg")
const MODEL := preload("res://gorsel/kedi/kedi.glb")

## yol_bul(nereden, nereye) -> kedinin geçebileceği noktalar
var yol_bul: Callable
var acik := false
var _etkilesimde := false

var _yol := PackedVector3Array()
var _gorevde := false
var _kalan := 0.0
var _yol_yasi := 0.0
var _hiz := 0.0
var _hareket: KediHareketi
var _govde := Node3D.new()
var _yazi := Label3D.new()
var _ses := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(_govde)
	_hareket = modeli_kur(_govde)
	_yazi.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_yazi.no_depth_test = true
	_yazi.font_size = 56
	_yazi.outline_size = 16
	_yazi.position.y = 1.2
	add_child(_yazi)
	_ses.stream = SES
	add_child(_ses)
	Olaylar.oyun_bitti.connect(func(_kazandi: bool) -> void: acik = false)


func _unhandled_input(olay: InputEvent) -> void:
	if not acik or _etkilesimde or not (olay is InputEventMouseButton and olay.pressed and olay.button_index == MOUSE_BUTTON_LEFT):
		return
	var kamera := get_viewport().get_camera_3d()
	var hedef: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
			kamera.project_ray_origin(olay.position), kamera.project_ray_normal(olay.position))
	if hedef != null:
		yolla(hedef)


func yolla(hedef: Vector3) -> void:
	_yol = yol_bul.call(global_position, hedef)
	_gorevde = true
	_kalan = BEKLEME
	_yazi.text = ""


func kafeste_bekle() -> void:
	_govde.rotation.y = PI
	_etkilesimde = true


func kafesten_cik() -> void:
	_hareket.hiz = YURUME
	var cikis := create_tween()
	cikis.tween_property(self, "position", position + Vector3.BACK - Vector3.UP * position.y, 0.5)
	await cikis.finished
	_hareket.hiz = 0.0
	_etkilesimde = false


func mandali_indir(kol: Node3D, ac: Callable) -> void:
	_etkilesimde = true
	_hiz = 0.0
	_hareket.hiz = 0.0
	_yazi.text = ""
	var hareket := create_tween().set_trans(Tween.TRANS_SINE)
	hareket.tween_property(_govde, "rotation:y", lerp_angle(_govde.rotation.y, 0.0, 1.0), 0.18)
	hareket.parallel().tween_property(self, "global_position", kol.global_position * Vector3(1, 0, 1) + Vector3.BACK * 0.65, 0.18)
	hareket.tween_property(_hareket, "pati", 1.0, 0.28)
	hareket.tween_interval(0.08)
	hareket.tween_property(kol, "rotation:x", 0.55, 0.22)
	hareket.parallel().tween_property(_hareket, "pati", 0.35, 0.22)
	hareket.tween_callback(ac)
	hareket.tween_property(_hareket, "pati", 0.0, 0.2)
	await hareket.finished
	_etkilesimde = false


func _process(delta: float) -> void:
	if _etkilesimde:
		return
	if not acik or _yol.is_empty():
		_hiz = move_toward(_hiz, 0.0, 20.0 * delta)
	_hareket.hiz = _hiz
	if not acik:
		return
	if not _gorevde:
		_oyuncuyu_izle(delta)
	if not _yol.is_empty():
		_yuru(delta)
		return
	if not _gorevde:
		return
	if _kalan == BEKLEME:
		_yazi.text = "Miyav!"
		_ses.play()
		miyavladi.emit(global_position)
	_kalan -= delta
	if _kalan <= 0.0:
		_gorevde = false
		_yazi.text = ""


func _oyuncuyu_izle(delta: float) -> void:
	var oyuncu: Node3D = get_tree().get_first_node_in_group("oyuncu")
	_yol_yasi -= delta
	if not oyuncu or _yol_yasi > 0.0:
		return
	_yol_yasi = 0.25
	if global_position.distance_to(oyuncu.global_position) < YAKIN:
		_yol.clear()
	else:
		_yol = yol_bul.call(global_position, oyuncu.global_position)


func _yuru(delta: float) -> void:
	var fark := _yol[0] - global_position
	fark.y = 0.0
	if fark.length() < 0.1:
		_yol.remove_at(0)
		return
	var istenen := HIZ
	var oyuncu: Node3D = get_tree().get_first_node_in_group("oyuncu")
	if oyuncu and not _gorevde:
		# Yakındayken yürür, geride kaldıkça koşar.
		istenen = clampf((global_position.distance_to(oyuncu.global_position) - YAKIN) * 4.0, YURUME, HIZ)
	_hiz = move_toward(_hiz, istenen, 20.0 * delta)
	global_position += fark.limit_length(_hiz * delta)
	_govde.rotation.y = lerp_angle(_govde.rotation.y, atan2(-fark.x, -fark.z), minf(12.0 * delta, 1.0))


## Kedi modeli (Tripo); dosyada önü +Z, oyunda -Z yönünde.
## Dönen düğümün `hiz` değeri duruş, yürüyüş ve koşuyu seçer.
static func modeli_kur(ust: Node3D) -> KediHareketi:
	var model: Node3D = MODEL.instantiate()
	model.rotation.y = PI
	ust.add_child(model)
	var hareket := KediHareketi.new()
	model.add_child(hareket)
	return hareket


static func _kutu(ust: Node3D, boyut: Vector3, yer: Vector3, renk: Color) -> MeshInstance3D:
	var kutu := BoxMesh.new()
	kutu.size = boyut
	var boya := StandardMaterial3D.new()
	boya.albedo_color = renk
	kutu.material = boya
	var gorsel := MeshInstance3D.new()
	gorsel.mesh = kutu
	gorsel.position = yer
	ust.add_child(gorsel)
	return gorsel
