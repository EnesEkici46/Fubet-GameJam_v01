class_name BoyunKilidi
extends SkeletonModifier3D
## Arkadan boyun kilidi: sağ kol kurbanın boğazının önünden dolanır, sol el sağ bileği kavrar.
## Kollar her karede kurbanın boyun kemiğine göre yerleşir; gövde ve bacaklar animasyondan gelir.

const SARILMA := 0.25

var _kurban: Skeleton3D


## `kurban` ile aynı yöne bakan karakterin iskeletine takılır.
static func tak(karakter: Node, kurban: Node) -> BoyunKilidi:
	var kilit := BoyunKilidi.new()
	kilit._kurban = kurban.find_children("*", "Skeleton3D", true, false)[0]
	kilit.influence = 0.0
	karakter.find_children("*", "Skeleton3D", true, false)[0].add_child(kilit)
	kilit.create_tween().tween_property(kilit, "influence", 1.0, SARILMA)
	return kilit


func _process_modification_with_delta(_delta: float) -> void:
	if not is_instance_valid(_kurban) or not _kurban.is_inside_tree():
		return
	var iskelet := get_skeleton()
	var cevir := iskelet.global_transform.affine_inverse()
	var boyun := cevir * (_kurban.global_transform * _yer(_kurban, "neck_01").lerp(_yer(_kurban, "head"), 0.45))
	# İskelet uzayında: X karakterin solu, -Y ön, Z yukarı.
	var on := Vector3(0.0, -1.0, 0.0)
	var sag := Vector3(-1.0, 0.0, 0.0)
	var yukari := Vector3(0.0, 0.0, 1.0)
	_yonelt(iskelet, "upperarm_r", "lowerarm_r", boyun + sag * 0.15 + on * 0.06)
	_yonelt(iskelet, "lowerarm_r", "hand_r", boyun - sag * 0.1 + on * 0.13)
	_yonelt(iskelet, "hand_r", "middle_01_r", boyun - sag * 0.2 + on * 0.02)
	var bilek := _yer(iskelet, "hand_r")
	_yonelt(iskelet, "upperarm_l", "lowerarm_l", boyun - sag * 0.3 - on * 0.02 - yukari * 0.14)
	_yonelt(iskelet, "lowerarm_l", "hand_l", bilek)
	_yonelt(iskelet, "hand_l", "middle_01_l", bilek + sag * 0.1)


func _yonelt(iskelet: Skeleton3D, kemik: String, cocuk: String, hedef: Vector3) -> void:
	var no := iskelet.find_bone(kemik)
	var durus := iskelet.get_bone_global_pose(no)
	var simdiki := (_yer(iskelet, cocuk) - durus.origin).normalized()
	durus.basis = Basis(Quaternion(simdiki, (hedef - durus.origin).normalized())) * durus.basis
	iskelet.set_bone_global_pose(no, durus)


static func _yer(iskelet: Skeleton3D, kemik: String) -> Vector3:
	return iskelet.get_bone_global_pose(iskelet.find_bone(kemik)).origin
