class_name KediHareketi
extends Node
## Kedi iskeletini oynatır: yavaşken Tripo'nun yürüyüşü, hızlıyken kodla koşu, dururken nefes ve bakınma.
## Kullanan yalnız `hiz` değerini (m/sn) yazar. Modelin önü +Z.

const YURUYUS := "preset_quadruped_walk"
const BEL := Vector3(0.0, 0.42, -0.1)

var hiz := 0.0
var pati := 0.0

var _iskelet: Skeleton3D
var _yuruyus: Animation
## kemik no -> yürüyüşteki iz no
var _izler := {}
var _an := 0.0
var _adim := 0.0
var _sure := randf() * 10.0


func _ready() -> void:
	_iskelet = get_parent().find_children("*", "Skeleton3D", true, false)[0]
	var oynatici: AnimationPlayer = get_parent().find_children("*", "AnimationPlayer", true, false)[0]
	_yuruyus = oynatici.get_animation(YURUYUS)
	for iz in _yuruyus.get_track_count():
		_izler[_iskelet.find_bone(_yuruyus.track_get_path(iz).get_subname(0))] = iz


func _process(delta: float) -> void:
	if not _iskelet.is_visible_in_tree():
		return
	_sure += delta
	_an = fmod(_an + delta * hiz * 1.3, _yuruyus.length)
	_adim = fmod(_adim + delta * lerpf(14.0, 21.0, clampf(hiz / 7.0, 0.0, 1.0)), TAU)
	poz_ver(smoothstep(0.0, 1.0, hiz), smoothstep(2.5, 5.0, hiz))


## yuru ve kos 0-1 arası karışım; kos yürüyüşün üstüne biner.
func poz_ver(yuru: float, kos: float) -> void:
	for kemik in _iskelet.get_bone_count():
		var durus := _iskelet.get_bone_rest(kemik).basis.get_rotation_quaternion()
		if kemik in _izler:
			durus = durus.slerp(_yuruyus.rotation_track_interpolate(_izler[kemik], _an), yuru * (1.0 - kos))
		_iskelet.set_bone_pose_rotation(kemik, durus)

	# Koşu: arka bacaklar öne gelirken sırt kamburlaşır, geri iterken uzar.
	var arka := _adim + PI
	var kambur := sin(arka) * kos
	_cevir("tripo__Spine_0", 0.2 * kambur)
	_cevir("tripo__Spine_1", 0.2 * kambur)
	_cevir("tripo__Head_1", -0.2 * kambur + 0.12 * kos)
	_on_bacak("bone_6", "tripo__0_Right_Limb_", _adim, kos)
	_on_bacak("bone_11", "tripo__0_Left_Limb_", _adim - 0.7, kos)
	_arka_bacak("tripo__1_Right_Limb_", arka, kos)
	_arka_bacak("tripo__1_Left_Limb_", arka - 0.45, kos)
	_cevir("bone_25", (-0.55 + 0.18 * sin(_adim - 1.0)) * kos)
	_cevir("tripo__Tail_0", (-0.15 + 0.2 * sin(_adim - 1.8)) * kos)

	# Kalça kökte olduğu için bel çevresinde döner; iki bacak da havadayken gövde yükselir.
	var kok := _iskelet.find_bone("tripo__Root")
	var egim := Quaternion(Vector3.RIGHT, -0.18 * kambur - 0.48 * pati)
	_cevir("bone_6", -1.15 * pati)
	_cevir("tripo__0_Right_Limb_1", -0.35 * pati)
	_cevir("bone_11", -0.45 * pati)
	_cevir("tripo__Head_1", 0.35 * pati)
	_iskelet.set_bone_pose_rotation(kok, egim * _iskelet.get_bone_pose_rotation(kok))
	_iskelet.set_bone_pose_position(kok, BEL + egim * (_iskelet.get_bone_rest(kok).origin - BEL)
			+ Vector3.UP * (0.035 * sin(_adim * 2.0 - 0.6) * kos))

	# Kuyruk hep salınır; dururken nefes alıp etrafa bakınır.
	var dur := (1.0 - yuru) * (1.0 - kos) * (1.0 - pati)
	_cevir("bone_25", 0.16 * sin(_sure * 1.9), Vector3.BACK)
	_cevir("tripo__Tail_0", 0.22 * sin(_sure * 1.9 - 0.9), Vector3.BACK)
	_cevir("tripo__Spine_1", 0.018 * sin(_sure * 2.4) * dur)
	var bakis := sin(_sure * 0.8) * smoothstep(-0.2, 0.5, sin(_sure * 0.31)) * dur
	_cevir("tripo__Head_1", 0.4 * bakis, Vector3.UP)
	_cevir("tripo__Head_2", 0.2 * bakis, Vector3.UP)


func _on_bacak(omuz: String, ad: String, faz: float, kos: float) -> void:
	var havada := maxf(cos(faz), 0.0)
	_cevir(omuz, -0.75 * sin(faz) * kos)
	_cevir(ad + "0", -0.7 * havada * kos)
	_cevir(ad + "1", 1.25 * havada * kos)
	_cevir(ad + "2", (0.5 * havada + 0.25 * maxf(-sin(faz), 0.0)) * kos)


func _arka_bacak(ad: String, faz: float, kos: float) -> void:
	var havada := maxf(cos(faz), 0.0)
	var itis := maxf(-sin(faz), 0.0)
	_cevir(ad + "0", (-0.7 * sin(faz) - 0.25 * havada) * kos)
	_cevir(ad + "1", (0.85 * havada - 0.3 * itis) * kos)
	_cevir(ad + "2", (-0.7 * havada + 0.45 * itis) * kos)
	_cevir(ad + "3", (0.5 * havada + 0.3 * itis) * kos)


## Kemiği modelin eksenine göre çevirir. Yan eksende artı açı aşağı bakan kemiği geriye götürür.
func _cevir(ad: String, aci: float, eksen := Vector3.RIGHT) -> void:
	var kemik := _iskelet.find_bone(ad)
	var ust := _iskelet.get_bone_global_rest(_iskelet.get_bone_parent(kemik)).basis.get_rotation_quaternion()
	var donus := ust.inverse() * Quaternion(eksen, aci) * ust
	_iskelet.set_bone_pose_rotation(kemik, donus * _iskelet.get_bone_pose_rotation(kemik))
