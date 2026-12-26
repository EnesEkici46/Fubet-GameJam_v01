class_name Tulum
extends Node3D
## Şişirilmiş keçi derisi. Surlarda bulunur; Fırat'ta iki tanesi sopalarla bağlanıp sal (kelek) olur.


func _init() -> void:
	var deri := StandardMaterial3D.new()
	deri.albedo_color = Color(0.6, 0.41, 0.24)
	deri.roughness = 0.55
	var koyu := StandardMaterial3D.new()
	koyu.albedo_color = Color(0.4, 0.26, 0.15)
	koyu.roughness = 0.7
	var ip := StandardMaterial3D.new()
	ip.albedo_color = Color(0.85, 0.75, 0.5)
	ip.roughness = 0.9
	# Gövde: havayla gerilmiş, ortası şişkin deri. Arka ucu biraz daha dolgun.
	_kure(Vector3(0.33, 0.29, 0.52), Vector3.ZERO, deri)
	_kure(Vector3(0.27, 0.25, 0.3), Vector3(0.0, 0.01, 0.3), deri)
	_kure(Vector3(0.25, 0.23, 0.26), Vector3(0.0, 0.0, -0.3), deri)
	# Karın boyunca dikiş: koyu bir şerit ve üstünde ip ilmekleri.
	_kure(Vector3(0.05, 0.06, 0.47), Vector3(0.0, -0.25, 0.0), koyu)
	for i in 7:
		_halka(0.035, 0.012, Vector3(0.0, -0.3, -0.36 + i * 0.12), Vector3(0.0, 0.0, PI / 2.0), ip)
	# Boyun: daralıp iple sıkıca büzülmüş, ucu dışarı açılan deri.
	_koni(0.17, 0.07, 0.24, Vector3(0.0, 0.03, -0.58), Vector3(PI / 2.0, 0.0, 0.0), deri)
	_halka(0.075, 0.025, Vector3(0.0, 0.03, -0.69), Vector3(PI / 2.0, 0.0, 0.0), ip)
	_koni(0.06, 0.11, 0.1, Vector3(0.0, 0.03, -0.76), Vector3(PI / 2.0, 0.0, 0.0), koyu)
	# Dört bacak kütüğü: uçları iple bağlı, havayla dikilmiş.
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.3, 0.3]:
			var dip := Vector3(x * 0.2, 0.2, z)
			var egim := Vector3(-signf(z) * 0.3, 0.0, -x * 0.6)
			_koni(0.08, 0.045, 0.24, dip + Vector3(x * 0.07, 0.1, signf(z) * 0.03), egim, deri)
			_halka(0.05, 0.016, dip + Vector3(x * 0.12, 0.19, signf(z) * 0.055), egim, ip)
			_koni(0.035, 0.055, 0.06, dip + Vector3(x * 0.14, 0.23, signf(z) * 0.065), egim, koyu)
	# Gövdeyi saran iki bağ ve taşıma ipi.
	for z: float in [-0.2, 0.2]:
		_halka(0.305, 0.022, Vector3(0.0, 0.0, z), Vector3(PI / 2.0, 0.0, 0.0), ip)
	_koni(0.014, 0.014, 0.42, Vector3(0.0, 0.3, 0.0), Vector3(PI / 2.0, 0.0, 0.0), ip)


func _kure(olcek: Vector3, yer: Vector3, boya: Material) -> void:
	var sekil := SphereMesh.new()
	sekil.radius = 1.0
	sekil.height = 2.0
	sekil.radial_segments = 18
	sekil.rings = 9
	sekil.material = boya
	var gorsel := _ekle(sekil, yer, Vector3.ZERO)
	gorsel.scale = olcek


## Halkanın ekseni dönüşsüz hâlde yukarı bakar.
func _halka(yaricap: float, kalinlik: float, yer: Vector3, donus: Vector3, boya: Material) -> void:
	var sekil := TorusMesh.new()
	sekil.inner_radius = yaricap - kalinlik
	sekil.outer_radius = yaricap + kalinlik
	sekil.rings = 16
	sekil.ring_segments = 6
	sekil.material = boya
	_ekle(sekil, yer, donus)


## Alt ve üst yarıçapı ayrı silindir; ekseni dönüşsüz hâlde yukarı bakar.
func _koni(alt: float, ust: float, boy: float, yer: Vector3, donus: Vector3, boya: Material) -> void:
	var sekil := CylinderMesh.new()
	sekil.bottom_radius = alt
	sekil.top_radius = ust
	sekil.height = boy
	sekil.radial_segments = 12
	sekil.material = boya
	_ekle(sekil, yer, donus)


func _ekle(sekil: Mesh, yer: Vector3, donus: Vector3) -> MeshInstance3D:
	var gorsel := MeshInstance3D.new()
	gorsel.mesh = sekil
	gorsel.position = yer
	gorsel.rotation = donus
	add_child(gorsel)
	return gorsel


## İki tulum ve üstlerine bağlı sopalar.
static func kelek() -> Node3D:
	var sal := Node3D.new()
	for x: float in [-0.36, 0.36]:
		var tulum := Tulum.new()
		tulum.position.x = x
		sal.add_child(tulum)
	var tahta := StandardMaterial3D.new()
	tahta.albedo_color = Color(0.45, 0.32, 0.2)
	for i in 5:
		var sopa := CylinderMesh.new()
		sopa.top_radius = 0.04
		sopa.bottom_radius = 0.045
		sopa.height = 1.5
		sopa.radial_segments = 7
		sopa.material = tahta
		var gorsel := MeshInstance3D.new()
		gorsel.mesh = sopa
		gorsel.position = Vector3(0.0, 0.34, -0.4 + i * 0.2)
		gorsel.rotation = Vector3(0.0, 0.05 * (i % 3 - 1), PI / 2.0)
		sal.add_child(gorsel)
	return sal
