class_name SirkeDuvari
extends StaticBody3D
## Sütlü harçla örülmüş beyaz duvar. Sirkenin değdiği yer köpürüp erir ve bir kişilik geçit açılır;
## duvarın geri kalanı yerinde durur.

const SES := preload("res://ses/gecit_acil.ogg")
const ERIME := preload("res://dunya/sirke/erime.gdshader")
## Geçidin yarı genişliği (metre). Oyuncunun yarıçapı 0,35.
const YARI_GECIT := 0.55
const SURE := 1.5

var acik := false
var _en := 0.0
var _boya := ShaderMaterial.new()


func _ready() -> void:
	_boya.set_shader_parameter("ters", global_transform.affine_inverse())


## Duvarı kurar: en X yönünde. Görünmeyen çarpışma kısmı daha yüksektir.
func kur(en: float, boy: float) -> void:
	_en = en
	_boya.shader = ERIME
	_engel("Sekil", -en / 2.0, en / 2.0)
	var sira := roundi(boy / 0.4)
	var adet := roundi(en / 0.5)
	for y in sira:
		for x in adet:
			_tas(Vector3(en / adet - 0.05, boy / sira - 0.05, 1.0 + randf_range(0.0, 0.12)),
					Vector3((x + 0.5) * en / adet - en / 2.0, (y + 0.5) * boy / sira, 0.0))


## `yer`: sirkenin çarptığı nokta (dünya konumu).
func sirke_degdi(yer: Vector3) -> void:
	if acik:
		return
	acik = true
	Olaylar.replik.emit("duvar")
	var degen := to_local(yer)
	var pay := maxf(_en / 2.0 - YARI_GECIT, 0.0)
	var orta := clampf(degen.x, -pay, pay)
	var ses := AudioStreamPlayer.new()
	ses.stream = SES
	add_child(ses)
	ses.play()
	_boya.set_shader_parameter("merkez", Vector2(orta, degen.y))
	_boya.set_shader_parameter("yari", YARI_GECIT + 0.06)
	_boya.set_shader_parameter("kor", 1.0)
	var erime := create_tween()
	erime.tween_method(func(d: float) -> void: _boya.set_shader_parameter("erime", d), 0.02, 1.0, SURE).set_trans(Tween.TRANS_SINE)
	erime.tween_method(func(d: float) -> void: _boya.set_shader_parameter("kor", d), 1.0, 0.0, 1.5)
	_birikinti(orta)
	for i in 14:
		_kopuk(orta)
	for i in 24:
		_akan_damla(orta, i * SURE / 24.0)
	await get_tree().create_timer(SURE * 0.85).timeout
	$Sekil.queue_free()
	_engel("Sol", -_en / 2.0, orta - YARI_GECIT)
	_engel("Sag", orta + YARI_GECIT, _en / 2.0)


## İki X arasına görünmez engel koyar.
func _engel(ad: String, bas: float, son: float) -> void:
	if son - bas < 0.02:
		return
	var sekil := BoxShape3D.new()
	sekil.size = Vector3(son - bas, 6.0, 1.0)
	var engel := CollisionShape3D.new()
	engel.name = ad
	engel.shape = sekil
	engel.position = Vector3((bas + son) / 2.0, 3.0, 0.0)
	add_child(engel)


func _tas(boyut: Vector3, yer: Vector3) -> void:
	var kutu := BoxMesh.new()
	kutu.size = boyut
	kutu.material = _boya
	var tas := MeshInstance3D.new()
	tas.mesh = kutu
	tas.position = yer
	add_child(tas)


func _kure(yaricap: float, renk: Color, yer: Vector3) -> MeshInstance3D:
	var kure := SphereMesh.new()
	kure.radius = yaricap
	kure.height = yaricap * 2.0
	kure.radial_segments = 12
	kure.rings = 5
	var malzeme := StandardMaterial3D.new()
	malzeme.albedo_color = renk
	malzeme.roughness = 0.3
	kure.material = malzeme
	var gorsel := MeshInstance3D.new()
	gorsel.mesh = kure
	gorsel.position = yer
	add_child(gorsel)
	return gorsel


## Eriyen taş geçidin dibinde birikir, sonra yere çekilir.
func _birikinti(orta: float) -> void:
	var golet := _kure(1.0, Color(0.62, 0.7, 0.42), Vector3(orta, 0.0, 0.0))
	golet.scale = Vector3(0.05, 0.01, 0.05)
	var hareket := create_tween()
	hareket.tween_interval(SURE * 0.3)
	hareket.tween_property(golet, "scale", Vector3(0.62, 0.07, 0.8), SURE * 0.8).set_ease(Tween.EASE_OUT)
	hareket.tween_interval(1.5)
	hareket.tween_property(golet, "scale", Vector3(0.7, 0.005, 0.9), 2.0)
	hareket.tween_callback(golet.queue_free)


## Kenardan aşağı süzülen erimiş taş.
func _akan_damla(orta: float, gecikme: float) -> void:
	var acilma := gecikme / SURE
	var damla := _kure(randf_range(0.03, 0.07), Color(0.88, 0.95, 0.65),
			Vector3(orta + randf_range(-1.0, 1.0) * YARI_GECIT * acilma, randf_range(0.5, 1.3), randf_range(-0.55, 0.55)))
	damla.visible = false
	var hareket := create_tween()
	hareket.tween_interval(gecikme)
	hareket.tween_callback(damla.show)
	hareket.tween_property(damla, "position:y", 0.03, randf_range(0.35, 0.7)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	hareket.parallel().tween_property(damla, "scale", Vector3(0.7, 1.8, 0.7), 0.3)
	hareket.tween_property(damla, "scale", Vector3(1.6, 0.05, 1.6), 0.3)
	hareket.tween_callback(damla.queue_free)


func _kopuk(orta: float) -> void:
	var kopuk := _kure(randf_range(0.05, 0.13), Color(0.95, 1.0, 0.85),
			Vector3(orta + randf_range(-0.5, 0.5), randf_range(0.1, 1.2), randf_range(-0.6, 0.6)))
	kopuk.scale = Vector3.ONE * 0.05
	var hareket := create_tween()
	hareket.tween_property(kopuk, "scale", Vector3.ONE, randf_range(0.2, 0.6))
	hareket.parallel().tween_property(kopuk, "position:y", kopuk.position.y + 0.5, 0.9)
	hareket.tween_property(kopuk, "scale", Vector3.ONE * 0.01, 0.4)
	hareket.tween_callback(kopuk.queue_free)
