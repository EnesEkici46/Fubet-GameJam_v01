extends Etkilesim
## E ile alınan anahtar. Sayıyı çekirdekteki Kacis tutar.

const MODEL := preload("res://gorsel/esya/key.glb")
var yerden_al := false


func _ready() -> void:
	# Kutu yerine hazır anahtar modeli; altın rengi ve hafif parıltı verilir.
	$Gorsel.mesh = null
	var model: Node3D = MODEL.instantiate()
	model.scale = Vector3.ONE * 0.6
	model.rotation_degrees = Vector3(0.0, 0.0, 35.0)
	$Gorsel.add_child(model)
	var altin := StandardMaterial3D.new()
	altin.albedo_color = Color(1.0, 0.8, 0.2)
	altin.metallic = 0.4
	altin.roughness = 0.35
	altin.emission_enabled = true
	altin.emission = Color(0.6, 0.45, 0.05)
	altin.emission_energy_multiplier = 1.2
	for parca: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		parca.material_override = altin


func yere_koy() -> void:
	yerden_al = true
	set_process(false)
	$Gorsel.position.y = 0.09
	$Gorsel.rotation.x = PI / 2


func _process(delta: float) -> void:
	$Gorsel.rotate_y(delta * 2.0)


func etkilesim(oyuncu: Node3D) -> void:
	if not etkin:
		return
	etkin = false
	if yerden_al:
		await oyuncu.yerden_al($Gorsel)
		if not oyuncu.get_node("Kacis").suruyor:
			return
	Olaylar.anahtar_toplandi.emit()
	queue_free()
