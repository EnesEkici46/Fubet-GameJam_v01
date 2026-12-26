class_name Nobetci
extends Node3D
## Yolundaki noktaları dolaşan nöbetçi. Görüş alanına giren oyuncuyu yakalar.
## Oyuncu nöbetçi kıyafeti giydiyse ancak çok yakından tanır.

signal boguldu

## Her durak: {"yer": Vector3, "bekle": saniye, "bak": Vector3 (beklerken baktığı yön)}
var duraklar: Array[Dictionary] = []
var bogulabilir := false
## Oyuncu bu alandayken nöbetçi aldırmaz (mahkûmun kendi hücresi). XZ düzleminde.
var guvenli_alan := Rect2()
var yurume_hizi := 2.0
var gorus := 8.0
var kilikli_gorus := 2.5

static var kilik := false

const GORUS_ACISI := deg_to_rad(35.0)
const FARK_ETME := 0.6
const GOZ := Vector3.UP * 1.2
const ISIN := 14
const KOSMA_HIZI := 6.5
const YAKALAMA := 1.2
## Boyun kilidi: süresi ve oyuncunun nöbetçinin ne kadar arkasında durduğu.
const KILIT_SURESI := 2.2
const KILIT_ARASI := 0.34
const MERAK_SURESI := 4.0

var _durak := 0
var _bekleme := 0.0
var _suphe := 0.0
var _alarm := 0.0
var _alarm_yeri := Vector3.ZERO
var _calisiyor := false
var _baygin := false
var _bogulma := -1.0
var _oyuncu: CharacterBody3D
var _govde := Node3D.new()
var _koni := ImmediateMesh.new()
var _koni_boyasi := StandardMaterial3D.new()
var _unlem := Label3D.new()
var _bogma_alani: Eylem
var _canlandirici: KarakterCanlandirici
var _onceki_yer := Vector3.ZERO
var _yol_bul: Callable
var _yol := PackedVector3Array()
var _yol_yasi := 0.0
var _merakta := false
var _merak_yeri := Vector3.ZERO
var _merak_bekle := 0.0
var _merak_bul: Callable

const KARAKTER_SERT := preload("res://gorsel/karakter/dev/dev_muhafiz_mavi.fbx")
const KARAKTER_KIRMIZI := preload("res://gorsel/karakter/usta/usta_muhafiz_kirmizi.fbx")
## Kıyafeti alınan nöbetçi: yalnız şortla kalır.
const KARAKTER_SOYULMUS := preload("res://gorsel/karakter/usta/usta.fbx")


func _ready() -> void:
	add_child(_govde)
	_modeli_kur()
	_koni_boyasi.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_koni_boyasi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_koni_boyasi.cull_mode = BaseMaterial3D.CULL_DISABLED
	var koni := MeshInstance3D.new()
	koni.mesh = _koni
	koni.top_level = true
	add_child(koni)
	_unlem.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_unlem.no_depth_test = true
	_unlem.font_size = 96
	_unlem.outline_size = 24
	_unlem.position.y = 2.6
	add_child(_unlem)
	if bogulabilir:
		_bogma_alani = Eylem.yap("E: Arkadan boğ", _bogmaya_basla)
		_bogma_alani.etkin = false
		add_child(_bogma_alani)
	position = duraklar[0].yer
	_onceki_yer = position
	_bekleme = duraklar[0].get("bekle", 0.0)
	_govde.rotation.y = _aci(duraklar[0].get("bak", Vector3.FORWARD))
	Olaylar.oyun_basladi.connect(basla)
	Olaylar.oyun_bitti.connect(func(_kazandi: bool) -> void: _calisiyor = false)


func _physics_process(delta: float) -> void:
	# Hız fizik adımında ölçülür; kare başına ölçülünce aradaki karelerde 0 çıkar ve hareket titrer.
	_canlandirici.hiz = 0.0 if _baygin else position.distance_to(_onceki_yer) / maxf(delta, 0.001)
	_onceki_yer = position
	if _baygin or not _calisiyor:
		return
	_oyuncu = get_tree().get_first_node_in_group("oyuncu")
	if not _oyuncu:
		return
	if _bogulma >= 0.0:
		_bogul(delta)
		return
	if _yol_bul:
		_kovala(delta)
		return
	_alarm -= delta
	if _alarm > 0.0:
		_don(_alarm_yeri - position, delta)
	elif _merakta:
		_meraklan(delta)
	else:
		_yuru(delta)
	_gozle(delta)
	_koniyi_ciz()
	if _bogma_alani:
		var fark := _oyuncu.global_position - global_position
		fark.y = 0.0
		_bogma_alani.etkin = fark.length() < 2.0 and _on().dot(fark.normalized()) < 0.35


func basla() -> void:
	_calisiyor = true


## Ses duydu: oraya yürür, bir süre bakar, sonra yerine döner. Kılığa bakışı değişmez.
func merak(yer: Vector3, yol_bul: Callable) -> void:
	if _baygin or _yol_bul:
		return
	_merak_bul = yol_bul
	_merak_yeri = yer
	_merak_bekle = MERAK_SURESI
	_yol = yol_bul.call(position, yer)
	_merakta = true


func _meraklan(delta: float) -> void:
	if _merak_bekle > 0.0 and position.distance_to(_merak_yeri) < 1.3:
		_yol.clear()
	if not _yol.is_empty():
		var hedef := Vector3(_yol[0].x, position.y, _yol[0].z)
		_don(hedef - position, delta)
		position = position.move_toward(hedef, yurume_hizi * 1.3 * delta)
		if position.distance_to(hedef) < 0.05:
			_yol.remove_at(0)
		return
	if _merak_bekle <= 0.0:
		_merakta = false
		_bekleme = duraklar[_durak].get("bekle", 0.0)
		return
	_don(_merak_yeri - position, delta)
	_merak_bekle -= delta
	if _merak_bekle <= 0.0:
		_yol = _merak_bul.call(position, duraklar[_durak].yer)
		_yol.append(duraklar[_durak].yer)


## Alarm: nöbetçi oyuncunun peşine düşer. `yol_bul(nereden, nereye)` geçilecek noktaları verir.
func kovala(yol_bul: Callable) -> void:
	_yol_bul = yol_bul
	_koni.clear_surfaces()
	_unlem.text = "!"
	_unlem.modulate = Color(1.0, 0.3, 0.2)


func _kovala(delta: float) -> void:
	_yol_yasi -= delta
	if _yol_yasi <= 0.0:
		_yol_yasi = 0.3
		_yol = _yol_bul.call(position, _oyuncu.global_position)
	var hedef := _oyuncu.global_position
	while not _yol.is_empty() and position.distance_to(_yol[0]) < 0.3:
		_yol.remove_at(0)
	if not _yol.is_empty():
		hedef = _yol[0]
	_don(hedef - position, delta * 2.0)
	position = position.move_toward(hedef, KOSMA_HIZI * delta)
	if global_position.distance_to(_oyuncu.global_position) < YAKALAMA:
		Olaylar.yakalandi.emit()


## Gürültü: nöbetçi durup sese döner, bu sırada kılığa da kanmaz.
func gurultu(yer: Vector3) -> void:
	_alarm_yeri = to_global(to_local(yer))
	_alarm = 3.0


func _yuru(delta: float) -> void:
	var durak := duraklar[_durak]
	var fark: Vector3 = durak.yer - position
	if fark.length() > 0.05:
		position = position.move_toward(durak.yer, yurume_hizi * delta)
		_don(fark, delta)
		_govde.position.y = absf(sin(Time.get_ticks_msec() * 0.008)) * 0.06
		_bekleme = durak.get("bekle", 0.0)
		return
	if _bekleme > 0.0:
		_bekleme -= delta
		_don(durak.get("bak", _on()), delta)
		return
	_durak = (_durak + 1) % duraklar.size()


func _gozle(delta: float) -> void:
	var goruyor := _goruyor()
	_suphe = clampf(_suphe + (delta / FARK_ETME if goruyor else -delta), 0.0, 1.0)
	_unlem.text = "" if _suphe <= 0.0 and _alarm <= 0.0 and not _merakta else ("!" if _suphe > 0.5 else "?")
	_unlem.modulate = Color(1.0, 0.3, 0.2) if _suphe > 0.5 else Color(1.0, 0.9, 0.3)
	if _suphe >= 1.0:
		Olaylar.yakalandi.emit()


func _uzaklik() -> float:
	return kilikli_gorus if kilik and _alarm <= 0.0 else gorus


func _goruyor() -> bool:
	var fark := _oyuncu.global_position - global_position
	if guvenli_alan.has_point(Vector2(_oyuncu.global_position.x, _oyuncu.global_position.z)):
		return false
	fark.y = 0.0
	if fark.length() > _uzaklik() or _on().angle_to(fark) > GORUS_ACISI:
		return false
	return not _isin(global_position + GOZ, _oyuncu.global_position + GOZ)


func _isin(bas: Vector3, son: Vector3) -> Dictionary:
	var sorgu := PhysicsRayQueryParameters3D.create(bas, son)
	sorgu.exclude = [_oyuncu.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(sorgu)


func _koniyi_ciz() -> void:
	_koni_boyasi.albedo_color = Color(1.0, 0.85, 0.3, 0.22).lerp(Color(1.0, 0.15, 0.1, 0.45), _suphe)
	_koni.clear_surfaces()
	_koni.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _koni_boyasi)
	var onceki := Vector3.ZERO
	for i in ISIN + 1:
		var yon := _on().rotated(Vector3.UP, lerpf(-GORUS_ACISI, GORUS_ACISI, float(i) / ISIN))
		var son := global_position + GOZ + yon * _uzaklik()
		var carpma := _isin(global_position + GOZ, son)
		if carpma:
			son = carpma.position
		son.y = global_position.y + 0.06
		if i > 0:
			_koni.surface_add_vertex(global_position + Vector3.UP * 0.06)
			_koni.surface_add_vertex(onceki)
			_koni.surface_add_vertex(son)
		onceki = son
	_koni.surface_end()


## Oyuncu arkaya geçip boyun kilidine alır; nöbetçi çırpınır, sonra bayılır.
func _bogmaya_basla(kim: Node3D) -> void:
	_bogulma = 0.0
	_bogma_alani.etkin = false
	_koni.clear_surfaces()
	_unlem.text = ""
	_canlandirici.oynat("bogul")
	kim.boyun_kilidine_al($Govde/Karakter, global_position - _on() * KILIT_ARASI, _govde.rotation.y)


func _bogul(delta: float) -> void:
	_bogulma += delta
	# Gücü tükendikçe çırpınması azalır.
	_govde.rotation.z = sin(_bogulma * 22.0) * 0.05 * (1.0 - _bogulma / KILIT_SURESI)
	if _bogulma < KILIT_SURESI:
		return
	_baygin = true
	_govde.rotation.z = 0.0
	_canlandirici.oynat("yigil", 1.3, true)
	_oyuncu.boyun_kilidini_birak()
	add_child(Eylem.yap("E: Kıyafetlerini al", _kiyafeti_ver, 0.8))
	boguldu.emit()
	Olaylar.replik.emit("ninni")


func _kiyafeti_ver(oyuncu: Node3D) -> void:
	kilik = true
	for cocuk in get_children():
		if cocuk is Eylem:
			cocuk.etkin = false
	# Oyuncu muhafız kılığına girer; nöbetçi yerde yalnız şortuyla kalır.
	if oyuncu.has_method("kilik_giy"):
		oyuncu.kilik_giy()
	var eski := $Govde/Karakter
	var soyulmus: Node3D = KARAKTER_SOYULMUS.instantiate()
	soyulmus.transform = eski.transform
	var tisort := soyulmus.find_child("Tisort", true, false)
	if tisort:
		tisort.visible = false
	_govde.remove_child(eski)
	eski.queue_free()
	soyulmus.name = "Karakter"
	_govde.add_child(soyulmus)
	_canlandirici = KarakterCanlandirici.new()
	_canlandirici.baslangic = "yigil"
	soyulmus.add_child(_canlandirici)
	Olaylar.ipucu.emit("Nöbetçi kılığındasın. Çok yaklaşmazsan tanımazlar.")


func _on() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, _govde.rotation.y)


func _aci(yon: Vector3) -> float:
	return atan2(-yon.x, -yon.z)


func _don(yon: Vector3, delta: float) -> void:
	_govde.rotation.y = lerp_angle(_govde.rotation.y, _aci(yon), minf(6.0 * delta, 1.0))


func _modeli_kur() -> void:
	_govde.name = "Govde"
	# Gövde: muhafız kıyafetli karakter modeli (önü -Z'ye bakacak şekilde döndürülür) ve canlandırıcısı.
	# Boğulabilen nöbetçi kırmızı, diğerleri mavi kaftanlıdır.
	var karakter: Node3D = (KARAKTER_KIRMIZI if bogulabilir else KARAKTER_SERT).instantiate()
	karakter.name = "Karakter"
	karakter.rotation.y = PI
	_govde.add_child(karakter)
	_canlandirici = KarakterCanlandirici.new()
	_canlandirici.kare_hizi = 15.0
	karakter.add_child(_canlandirici)
	# Ekranda olmayan nöbetçinin modeli çizilmez (ağır model, web'de hızı düşürüyor).
	var gorunur := VisibleOnScreenNotifier3D.new()
	gorunur.aabb = AABB(Vector3(-1.5, 0.0, -1.5), Vector3(3.0, 2.4, 3.0))
	add_child(gorunur)
	_govde.visible = false
	gorunur.screen_entered.connect(func() -> void: _govde.visible = true)
	gorunur.screen_exited.connect(func() -> void: _govde.visible = false)
