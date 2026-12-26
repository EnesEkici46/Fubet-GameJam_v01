class_name SirkeGucu
extends Node3D
## Sirke Adam'ın gücü: sol tıkla elini uzatır, avucundan fareye doğru sirke fışkırır.
## Sirkenin çarptığı şeyde `sirke_degdi(yer)` fonksiyonu varsa o çağrılır.
## Sirke sınırsızdır; atışlar arasında yalnız `bekleme` kadar süre geçer.

@export var hiz := 14.0
@export var menzil := 9.0
@export var bekleme := 0.5

## Kolun uzanmasını bekleme süresi ve fışkırmadaki damla sayısı.
const UZANMA := 0.12
const DAMLA := 40
const SES := preload("res://ses/sut_dok.ogg")

var _kalan_bekleme := 0.0
var _acik := false
var _malzeme := StandardMaterial3D.new()


func _ready() -> void:
	_malzeme.albedo_color = Color(0.75, 0.9, 0.3)
	_malzeme.emission_enabled = true
	_malzeme.emission = Color(0.55, 0.8, 0.12)
	_malzeme.emission_energy_multiplier = 1.8
	Olaylar.oyun_basladi.connect(_basla)
	Olaylar.oyun_bitti.connect(func(_kazandi: bool) -> void: _acik = false)
	Olaylar.kilit_acma_istendi.connect(func(_kapi: Node, _zorluk: int) -> void: _acik = false)
	Olaylar.kilit_acma_bitti.connect(func(_kapi: Node, _basarili: bool) -> void: _acik = true)


func _basla() -> void:
	_acik = true


func _process(delta: float) -> void:
	_kalan_bekleme -= delta


func _unhandled_input(olay: InputEvent) -> void:
	if not (olay is InputEventMouseButton and olay.pressed and olay.button_index == MOUSE_BUTTON_LEFT):
		return
	var kamera := get_viewport().get_camera_3d()
	var hedef: Variant = Plane(Vector3.UP, 0.9).intersects_ray(
			kamera.project_ray_origin(olay.position), kamera.project_ray_normal(olay.position))
	if hedef != null:
		firlat(hedef)


func firlat(hedef: Vector3) -> void:
	var oyuncu: CharacterBody3D = get_tree().get_first_node_in_group("oyuncu")
	if not _acik or _kalan_bekleme > 0.0 or not oyuncu:
		return
	_kalan_bekleme = bekleme
	var bas := oyuncu.global_position + Vector3.UP * 0.9
	var yon := hedef - bas
	yon.y = 0.0
	if yon.length() < 0.1:
		return
	yon = yon.normalized()
	var sorgu := PhysicsRayQueryParameters3D.create(bas, bas + yon * menzil)
	sorgu.exclude = [oyuncu.get_rid()]
	var sonuc := get_world_3d().direct_space_state.intersect_ray(sorgu)
	var son: Vector3 = sonuc.position if sonuc else bas + yon * menzil
	oyuncu.elini_uzat(yon)
	await get_tree().create_timer(UZANMA).timeout
	_fiskirt(oyuncu, son)
	await get_tree().create_timer(oyuncu.avuc_yeri().distance_to(son) / hiz).timeout
	_sicrat(son)
	if sonuc and is_instance_valid(sonuc.collider) and sonuc.collider.has_method("sirke_degdi"):
		sonuc.collider.sirke_degdi(son)


## Avuçtan hedefe art arda damla yollar; damlalar hafif kavisle uçar.
func _fiskirt(oyuncu: CharacterBody3D, son: Vector3) -> void:
	for i in DAMLA:
		var ilk: Vector3 = oyuncu.avuc_yeri()
		var hedef := son + Vector3(randf_range(-0.15, 0.15), randf_range(-0.15, 0.15), randf_range(-0.15, 0.15))
		var damla := _damla(randf_range(0.03, 0.065), ilk)
		var ucus := create_tween()
		ucus.tween_method(func(t: float) -> void:
			damla.global_position = ilk.lerp(hedef, t) + Vector3.UP * 0.25 * sin(t * PI), (i % 2) * 0.05, 1.0, ilk.distance_to(hedef) / hiz)
		ucus.tween_callback(damla.queue_free)
		if i % 2:
			await get_tree().create_timer(0.016).timeout


func _damla(yaricap: float, yer: Vector3) -> MeshInstance3D:
	var kure := SphereMesh.new()
	kure.radius = yaricap
	kure.height = yaricap * 2.0
	kure.radial_segments = 8
	kure.rings = 4
	kure.material = _malzeme
	var damla := MeshInstance3D.new()
	damla.mesh = kure
	add_child(damla)
	damla.global_position = yer
	return damla


func _sicrat(yer: Vector3) -> void:
	var ses := AudioStreamPlayer.new()
	ses.stream = SES
	ses.volume_db = -6.0
	add_child(ses)
	ses.play()
	ses.finished.connect(ses.queue_free)
	for i in 8:
		var damla := _damla(randf_range(0.04, 0.09), yer)
		var hareket := create_tween().set_parallel()
		hareket.tween_property(damla, "global_position",
				yer + Vector3(randf_range(-0.7, 0.7), -0.85, randf_range(-0.7, 0.7)), 0.4).set_ease(Tween.EASE_IN)
		hareket.tween_property(damla, "scale", Vector3.ONE * 0.1, 0.5)
		hareket.chain().tween_callback(damla.queue_free)
