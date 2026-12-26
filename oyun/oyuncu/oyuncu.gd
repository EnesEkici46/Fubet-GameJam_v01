extends CharacterBody3D
## Oyuncu: WASD ile yürür, E ile yanındaki şeyi kullanır. Kamera yukarıdan, sabit açılı bakar.
## Görünüş `Model/Karakter` düğümüdür (şu an `gorsel/karakter/kasif`). Başka karakter için o düğümü
## değiştir; modelin önü -Z yönüne baksın. Yürüme ve bekleme hareketi `Canlandirici` düğümünden gelir.

const KILIKLI := preload("res://gorsel/karakter/kasif/kasif_muhafiz_kirmizi.fbx")

@export var hiz := 5.0
@export var donus_hizi := 12.0
@export var yercekimi := 20.0
@export_group("Kamera")
## 30 derece eğim ve 45 derece dönüş, klasik 2:1 izometrik görünümü verir.
@export var kamera_acisi := Vector3(-30.0, 45.0, 0.0)
@export var kamera_uzakligi := 40.0
@export var kamera_takip_hizi := 8.0
## Ekrana sığan alanın yüksekliği (metre). Fare tekerleği bunu değiştirir.
@export var kamera_boyutu := 16.0
@export var en_yakin := 8.0
@export var en_uzak := 30.0

var hareket_edebilir := false
## Kameranın baktığı noktayı kaydırır (ara sahnede yüze yaklaşmak için).
var kamera_kaymasi := Vector3.ZERO
var _yakindakiler: Array[Etkilesim] = []
var _secili: Etkilesim
var _son_ipucu := ""
var _onumdeki: Node
var _el := ElUzatma.new()
var _kilit: BoyunKilidi
## Boyun kilidinde kamera bu boyuta yaklaşır, bitince eskisine döner.
const KILIT_KAMERASI := 6.5
var _onceki_kamera := 0.0

@onready var _model: Node3D = $Model
@onready var _kamera: Camera3D = $Kamera
@onready var _algi: Area3D = $Algi


func _ready() -> void:
	Girdi.hazirla()
	add_to_group("oyuncu")
	_soy($Model/Karakter)
	_eli_tak($Model/Karakter)
	floor_snap_length = 0.5
	_kamera.rotation_degrees = kamera_acisi
	_kamera.size = kamera_boyutu
	_kamera.global_position = _kamera_hedefi()
	_algi.area_entered.connect(_alana_girdi)
	_algi.area_exited.connect(_alandan_cikti)
	Olaylar.oyun_basladi.connect(_hareketi_ayarla.bind(true))
	Olaylar.oyun_bitti.connect(_oyun_bitti)
	Olaylar.kilit_acma_istendi.connect(_kilit_basladi)
	Olaylar.kilit_acma_bitti.connect(_kilit_bitti)


## Karakteri yalnız şortla bırakır (tişört ayrı parçadır).
static func _soy(karakter: Node) -> void:
	var tisort := karakter.find_child("Tisort", true, false)
	if tisort:
		tisort.visible = false


## El uzatma hareketini karakterin iskeletine takar; model değişince yenisine taşır.
func _eli_tak(karakter: Node) -> void:
	if _el.get_parent():
		_el.get_parent().remove_child(_el)
	karakter.find_children("*", "Skeleton3D", true, false)[0].add_child(_el)


## Nöbetçi kılığına girer: modeli muhafız kıyafetli hâliyle değiştirir.
func kilik_giy() -> void:
	var eski := $Model/Karakter
	var yeni: Node3D = KILIKLI.instantiate()
	yeni.transform = eski.transform
	_eli_tak(yeni)
	$Model.remove_child(eski)
	eski.queue_free()
	yeni.name = "Karakter"
	$Model.add_child(yeni)
	var canlandirici := KarakterCanlandirici.new()
	canlandirici.name = "Canlandirici"
	yeni.add_child(canlandirici)


## Karakterde adı verilen hareketi oynatır (ör. "bog"); `hareket_birak()` ile biter.
func hareket_oynat(ad: String) -> void:
	$Model/Karakter/Canlandirici.oynat(ad)


func yerden_al(gorsel: Node3D) -> void:
	hareket_edebilir = false
	var hedef := gorsel.global_position
	hedef.y = global_position.y
	var yon := global_position.direction_to(hedef)
	if yon.is_zero_approx():
		yon = Vector3.FORWARD
	var aci := atan2(-yon.x, -yon.z)
	var yaklas := create_tween().set_parallel()
	yaklas.tween_property(_model, "rotation:y", lerp_angle(_model.rotation.y, aci, 1.0), 0.2)
	yaklas.tween_property(self, "global_position", hedef - yon * 0.45 - yon.cross(Vector3.UP) * 0.22, 0.2)
	await yaklas.finished
	hareket_oynat("yerden_al")
	var dik := _model.position.y
	var egil := create_tween().set_trans(Tween.TRANS_SINE)
	egil.tween_property(_model, "position:y", dik - 0.45, 0.6)
	await egil.finished
	var el := BoneAttachment3D.new()
	el.bone_name = "hand_r"
	var iskelet := $Model/Karakter.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	iskelet.add_child(el)
	gorsel.reparent(el, false)
	gorsel.position = Vector3.ZERO
	var kalk := create_tween().set_trans(Tween.TRANS_SINE)
	kalk.tween_interval(0.13)
	kalk.tween_property(_model, "position:y", dik, 0.67)
	await kalk.finished
	el.queue_free()
	hareket_birak()
	hareket_edebilir = $Kacis.suruyor


func hareket_birak() -> void:
	$Model/Karakter/Canlandirici.birak()



## Kurbanın arkasına (`yer`) kayar, onunla aynı yöne döner ve kolunu boynuna dolar. Bırakana kadar yürüyemez.
func boyun_kilidine_al(kurban: Node3D, yer: Vector3, aci: float) -> void:
	hareket_edebilir = false
	yer.y = global_position.y
	var gecis := create_tween().set_parallel()
	gecis.tween_property(self, "global_position", yer, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	gecis.tween_property(_model, "rotation:y", _model.rotation.y + angle_difference(_model.rotation.y, aci), 0.18)
	hareket_oynat("bog")
	_onceki_kamera = kamera_boyutu
	kamera_boyutu = minf(kamera_boyutu, KILIT_KAMERASI)
	_kilit = BoyunKilidi.tak($Model/Karakter, kurban)


func boyun_kilidini_birak() -> void:
	if _kilit:
		_kilit.queue_free()
		_kilit = null
		kamera_boyutu = _onceki_kamera
	hareket_birak()
	hareket_edebilir = true


func _physics_process(delta: float) -> void:
	var yon := Vector3.ZERO
	if hareket_edebilir:
		var girdi := Input.get_vector("sol", "sag", "ileri", "geri")
		yon = Vector3(girdi.x, 0.0, girdi.y).rotated(Vector3.UP, _kamera.global_rotation.y)
	velocity.x = yon.x * hiz
	velocity.z = yon.z * hiz
	velocity.y = 0.0 if is_on_floor() else velocity.y - yercekimi * delta
	move_and_slide()
	$Model/Karakter/Canlandirici.hiz = Vector2(velocity.x, velocity.z).length()
	if _el.active:
		# Sirke atarken yürüdüğü yöne değil, nişan aldığı yöne bakar.
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-_el.yon.x, -_el.yon.z), minf(donus_hizi * 2.0 * delta, 1.0))
	elif yon.length_squared() > 0.01:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(-yon.x, -yon.z), donus_hizi * delta)
	_engeli_bul()
	# Kamera karakterle aynı adımda ilerler; ayrı adımda ilerleyince karakter ekranda titrer.
	_kamera.global_position = _kamera.global_position.lerp(_kamera_hedefi(), minf(kamera_takip_hizi * delta, 1.0))


func _process(delta: float) -> void:
	_kamera.size = lerpf(_kamera.size, kamera_boyutu, minf(10.0 * delta, 1.0))
	_yakini_sec()


func _unhandled_input(olay: InputEvent) -> void:
	if olay is InputEventMouseButton and olay.pressed:
		if olay.button_index == MOUSE_BUTTON_WHEEL_UP:
			kamera_boyutu = maxf(kamera_boyutu * 0.88, en_yakin)
		elif olay.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			kamera_boyutu = minf(kamera_boyutu / 0.88, en_uzak)
	if hareket_edebilir and _secili and olay.is_action_pressed("etkilesim"):
		_secili.etkilesim(self)


## Sağ elini o yöne uzatır, avucunu açar.
func elini_uzat(yon: Vector3) -> void:
	_el.uzat(yon)


## Uzanan elin avuç içi (dünya konumu).
func avuc_yeri() -> Vector3:
	return _el.avuc


func _kamera_hedefi() -> Vector3:
	return global_position + kamera_kaymasi + _kamera.global_basis.z * kamera_uzakligi


## Oyuncu ile kamera arasına bir bina giriyorsa ona haber verir; bina kendini keser.
func _engeli_bul() -> void:
	var bas := global_position + Vector3.UP
	var sorgu := PhysicsRayQueryParameters3D.create(bas, bas + _kamera.global_basis.z * 60.0)
	sorgu.exclude = [get_rid()]
	var sonuc := get_world_3d().direct_space_state.intersect_ray(sorgu)
	var bina: Node = sonuc.collider if sonuc else null
	while bina and not bina.has_method("arkadan_goster"):
		bina = bina.get_parent()
	if bina == _onumdeki:
		return
	if is_instance_valid(_onumdeki):
		_onumdeki.arkadan_goster(false)
	_onumdeki = bina
	if bina:
		bina.arkadan_goster(true)


## En yakındaki kullanılabilir şeyi seçer ve ekrandaki ipucunu günceller.
func _yakini_sec() -> void:
	_secili = null
	var en_yakin := INF
	for e in _yakindakiler:
		if not is_instance_valid(e) or not e.etkin:
			continue
		var uzaklik := global_position.distance_squared_to(e.global_position)
		if uzaklik < en_yakin:
			en_yakin = uzaklik
			_secili = e
	var metin := _secili.ipucu_metni() if _secili and hareket_edebilir else ""
	if metin != _son_ipucu:
		_son_ipucu = metin
		Olaylar.ipucu.emit(metin)


func _alana_girdi(alan: Area3D) -> void:
	if alan is Etkilesim:
		_yakindakiler.append(alan)


func _alandan_cikti(alan: Area3D) -> void:
	_yakindakiler.erase(alan)


func _hareketi_ayarla(acik: bool) -> void:
	hareket_edebilir = acik


func _oyun_bitti(_kazandi: bool) -> void:
	hareket_edebilir = false


func _kilit_basladi(_kapi: Node, _zorluk: int) -> void:
	hareket_edebilir = false


func _kilit_bitti(_kapi: Node, _basarili: bool) -> void:
	hareket_edebilir = $Kacis.suruyor
