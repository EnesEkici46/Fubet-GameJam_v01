class_name ElUzatma
extends SkeletonModifier3D
## Sağ kolu bir yöne uzatır, avucu o yöne açar. Animasyonun üstüne biner; bacaklar yürümeye devam eder.

const UZANMA := 0.1
const TUTMA := 0.5
const INDIRME := 0.22

## Avucun içinin dünyadaki yeri; sirke buradan çıkar.
var avuc := Vector3.ZERO
var yon := Vector3.FORWARD
var _hareket: Tween


func _ready() -> void:
	active = false
	influence = 0.0


## Dünya yönü alır. Kol zaten uzanmışsa yalnız yönü ve süreyi yeniler.
func uzat(yeni_yon: Vector3) -> void:
	yon = yeni_yon.normalized()
	active = true
	if _hareket:
		_hareket.kill()
	_hareket = create_tween()
	_hareket.tween_property(self, "influence", 1.0, UZANMA)
	_hareket.tween_interval(TUTMA)
	_hareket.tween_property(self, "influence", 0.0, INDIRME)
	_hareket.tween_callback(func() -> void: active = false)


func _process_modification_with_delta(_delta: float) -> void:
	var iskelet := get_skeleton()
	var cevir := iskelet.global_basis.orthonormalized().inverse()
	var ileri := cevir * yon
	var yukari := cevir * Vector3.UP
	_cevir(iskelet, "upperarm_r", "lowerarm_r", (ileri - yukari * 0.15).normalized())
	_cevir(iskelet, "lowerarm_r", "hand_r", (ileri + yukari * 0.05).normalized())
	# El: parmaklar yukarı, avuç ileri.
	var el := iskelet.find_bone("hand_r")
	var durus := iskelet.get_bone_global_pose(el)
	var parmak := (_yer(iskelet, "middle_01_r") - durus.origin).normalized()
	var yan := _yer(iskelet, "index_01_r") - _yer(iskelet, "pinky_01_r")
	var ic := yan.cross(parmak).normalized()
	var simdiki := Basis(parmak, ic, parmak.cross(ic))
	var parmak_hedef := (yukari + ileri * 0.25).normalized()
	var ic_hedef := (ileri - parmak_hedef * ileri.dot(parmak_hedef)).normalized()
	var hedef := Basis(parmak_hedef, ic_hedef, parmak_hedef.cross(ic_hedef))
	durus.basis = hedef * simdiki.inverse() * durus.basis
	iskelet.set_bone_global_pose(el, durus)
	var orta := durus.origin.lerp(_yer(iskelet, "middle_01_r"), 0.7)
	avuc = iskelet.global_transform * orta + yon * 0.05


func _cevir(iskelet: Skeleton3D, kemik: String, cocuk: String, hedef: Vector3) -> void:
	var no := iskelet.find_bone(kemik)
	var durus := iskelet.get_bone_global_pose(no)
	var simdiki := (_yer(iskelet, cocuk) - durus.origin).normalized()
	durus.basis = Basis(Quaternion(simdiki, hedef)) * durus.basis
	iskelet.set_bone_global_pose(no, durus)


func _yer(iskelet: Skeleton3D, kemik: String) -> Vector3:
	return iskelet.get_bone_global_pose(iskelet.find_bone(kemik)).origin
