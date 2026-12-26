extends Node3D
## 3. bölümün sonu: birinci şahıs kaçış. Kale kapısından orman patikasıyla Fırat'a koşulur,
## surlarda bulunan tulumla nehir geçilir. Koşu kendiliğinden; oyuncu A/D ile sağa sola kaçar.
##
## Yer iki sayıyla tutulur: `s` patika boyunca kaç metre, `u` patikanın ortasından ne kadar sağda.
## Yakalanınca oyun bitmez; kız masalı baştan anlattırır ve koşu yeniden başlar.

enum { GIRIS, KOSU, KIYI, NEHIR, YENIDEN, BITTI }

const UZUNLUK := 420.0
const NEHIR_ENI := 62.0
const HIZ := 9.5
const YAN_HIZ := 6.0
const YUZME_HIZI := 6.5
const YOL := 3.4
const GOZ := 1.65
const GIRIS_SURESI := 2.6
const ORMAN_BAGIRISI := 4.0
## Kovalayanların arkadaki uzaklığı (metre) ve çarpınca kaybedilen pay.
const ARA := 9.0
const TASA_CARPMA := 3.0
const MUHAFIZA_CARPMA := 4.5
const TOPARLANMA := 0.4
const KIYI_SURESI := 5.0
const PUSULAR: Array[float] = [62.0, 100.0, 134.0, 165.0, 196.0, 226.0, 254.0, 282.0, 308.0, 334.0, 360.0, 384.0]
const GOVDE := preload("res://gorsel/karakter/kasif/kasif_muhafiz_kirmizi.fbx")
const MUHAFIZ := preload("res://gorsel/karakter/dev/dev_muhafiz_mavi.fbx")
const GECE := Color(0.13, 0.2, 0.32)
const SAFAK := Color(0.85, 0.52, 0.36)

var _durum := GIRIS
var _sure := 0.0
var _s := 0.0
var _u := 0.0
var _hiz := 0.0
var _ara := ARA
var _yatis := 0.0
var _sarsinti := 0.0
var _adim := 0.0
var _yon := 0.0
var _basladi := false
var _zar := RandomNumberGenerator.new()
## Yalnız görüntüyü etkileyen rastgelelik; taşların ve ağaçların yerini değiştirmez.
var _sus := RandomNumberGenerator.new()
var _desen: ImageTexture
var _kabart: ImageTexture
var _gok_boya := ShaderMaterial.new()
var _su_boya := ShaderMaterial.new()
var _agac_boya: ShaderMaterial
var _tas_boya: ShaderMaterial
var _zemin_boya: ShaderMaterial
var _kamera := Camera3D.new()
## Koşarken görünen eller kapalı: ağır model tümleşik grafik birimli bilgisayarlarda web hızını yarıya indiriyordu.
const ELLER_ACIK := false
var _govde := Node3D.new()
var _iskelet: Skeleton3D
var _ortam := Environment.new()
var _ay := DirectionalLight3D.new()
var _tulum := Tulum.kelek()
var _taslar: Array[Vector3] = []  # x: s, y: u, z: yarıçap
var _nehir_taslari := PackedVector3Array()  # x, z, yarıçap: suda köpük için
var _carpilan := {}
var _pusudakiler: Array[Dictionary] = []
var _kovalayanlar: Array[Dictionary] = []
var _gorev := GorevKagidi.new()
var _tehlike := ColorRect.new()
var _perde := ColorRect.new()
var _can := AudioStreamPlayer.new()
var _ayak := AudioStreamPlayer.new()
var _muzik := AudioStreamPlayer.new()
var _bagiris := AudioStreamPlayer.new()
var _bagirma_sirasi := 4.0


func _ready() -> void:
	_zar.seed = 1122
	_sus.seed = 7
	_desenleri_kur()
	_isigi_kur()
	_gogu_kur()
	_araziyi_kur()
	# Taşların ve ağaçların denenmiş dizilişi bu durumdan başlar.
	_zar.state = -8257705867836028244
	_agaclari_kur()
	_kaleyi_kur()
	_taslari_kur()
	_nehri_kur()
	_otlari_kur()
	for pusu in PUSULAR.size():
		var taraf := 1.0 if pusu % 2 == 0 else -1.0
		_pusudakiler.append({"dugum": _muhafiz(), "s0": PUSULAR[pusu], "taraf": taraf})
	for i in 4:
		_kovalayanlar.append({"dugum": _muhafiz(), "u": -2.4 + i * 1.6, "geri": [0.0, 1.6, 0.7, 2.2][i]})
		_mesale_ver(_kovalayanlar[i], i % 2 == 0)
	_kamera.fov = 78.0
	_kamera.far = 160.0
	add_child(_kamera)
	_govdeyi_kur()
	_tulum.position = Vector3(0.0, -1.0, -1.05)
	_tulum.visible = false
	_kamera.add_child(_tulum)
	_ekrani_kur()
	_sesleri_kur()
	_bastan()


## Surlardan geçilince çağrılır. Oyuncunun yukarıdan görünen gövdesi burada kullanılmaz.
func basla() -> void:
	var oyuncu: Node3D = get_tree().get_first_node_in_group("oyuncu")
	if oyuncu:
		oyuncu.visible = false
		# Süre ve kazanma kuralı oyuncunun içindeki Kacis düğümünde; o çalışmaya devam etmeli.
		oyuncu.set_physics_process(false)
		oyuncu.set_process(false)
		oyuncu.set_process_unhandled_input(false)
	_kamera.make_current()
	_basladi = true
	_can.play()
	_muzik.play()
	Olaylar.replik.emit("ben_olayim")
	# Bağırış kızın sözünün üstüne binmesin diye biraz sonra gelir.
	create_tween().tween_callback(bagir.bind(_bagiris, ["ormana_girdi"])).set_delay(ORMAN_BAGIRISI)
	Olaylar.oyun_bitti.connect(_oyun_bitti)


func _oyun_bitti(_kazandi: bool) -> void:
	_durum = BITTI
	_can.stop()
	_muzik.stop()
	_bagiris.stop()


func _bastan() -> void:
	_durum = GIRIS
	_sure = 0.0
	_s = 0.0
	_u = 0.0
	_hiz = 0.0
	_ara = ARA
	_carpilan.clear()
	_yon = PI
	for p in _pusudakiler:
		p.s = p.s0
		p.u = p.taraf * 7.5
		p.cikti = false
		p.carpti = false
		_goster(p.dugum, false)
	for k in _kovalayanlar:
		_goster(k.dugum, true)
	_gorev.text = "GÖREV\nKaç! Fırat'a koş"


# --- Patika ---

func _orta(s: float) -> float:
	var pay := smoothstep(0.0, 70.0, s) * smoothstep(UZUNLUK, UZUNLUK - 70.0, s)
	return (sin(s / 30.0) * 10.0 + sin(s / 13.0 + 1.0) * 2.5) * pay


func _boy(s: float) -> float:
	return -0.06 * clampf(s, 0.0, UZUNLUK) + sin(s / 9.0) * 0.25 * smoothstep(UZUNLUK, UZUNLUK - 30.0, s)


## Patikanın o noktadaki yönü (Y etrafında açı, 0 = -Z).
func _aci(s: float) -> float:
	return atan2(-(_orta(s + 0.5) - _orta(s - 0.5)), 1.0)


func _nokta(s: float, u: float) -> Vector3:
	return Vector3(_orta(s), _boy(s), -s) + Vector3.RIGHT.rotated(Vector3.UP, _aci(s)) * u


func _su_boyu() -> float:
	return _boy(UZUNLUK) - 0.7


# --- Oyun ---

func _process(delta: float) -> void:
	if not _basladi:
		return
	_sure += delta
	_sarsinti = move_toward(_sarsinti, 0.0, delta * 2.0)
	match _durum:
		GIRIS: _giris()
		KOSU: _kosu(delta)
		KIYI: _kiyi(delta)
		NEHIR: _nehir(delta)
		YENIDEN:
			_perde.color.a = clampf(_sure / 0.5, 0.0, 1.0)
			if _sure > 2.2:
				_bastan()
				Olaylar.ipucu.emit("")
	if _durum == GIRIS or _durum == KOSU:
		_perde.color.a = move_toward(_perde.color.a, 0.0, delta * 2.0)
	_muhafizlari_yurut(delta)
	_kamerayi_kur(delta)
	_havayi_ayarla()


## Önce arkaya bakılır: kapıdan fırlayan muhafızlar. Sonra patikaya dönülür.
func _giris() -> void:
	_yon = PI * (1.0 - smoothstep(GIRIS_SURESI - 0.9, GIRIS_SURESI, _sure))
	_ara = lerpf(16.0, ARA, minf(_sure / GIRIS_SURESI, 1.0))
	if _sure >= GIRIS_SURESI:
		_durum = KOSU
		Olaylar.ipucu.emit("KOŞ!   A / D: sağa sola kaç     S: arkana bak")


func _kosu(delta: float) -> void:
	_hiz = move_toward(_hiz, HIZ, delta * 9.0)
	_yana_git(delta, YAN_HIZ, YOL)
	_s += _hiz * delta
	_ara = minf(_ara + TOPARLANMA * delta, ARA)
	_yon = lerpf(_yon, PI if Input.is_action_pressed("geri") else 0.0, minf(delta * 12.0, 1.0))
	if _s > 45.0 and _s < 46.0:
		Olaylar.ipucu.emit("")
	_taslara_bak()
	# Arkadan kovalayanlar aralıklarla bağırır; başka bir bağırışın üstüne binmez.
	_bagirma_sirasi -= delta
	if _bagirma_sirasi <= 0.0 and not _bagiris.playing:
		_bagirma_sirasi = randf_range(5.0, 8.0)
		bagir(_bagiris, KOVALAMA_BAGIRISLARI)
	_adim += _hiz * delta
	if _adim > 2.6:
		_adim = 0.0
		_ayak.pitch_scale = randf_range(0.85, 1.15)
		_ayak.play()
	if _ara <= 0.8:
		_yakalandi()
	elif _s >= UZUNLUK - 1.0:
		_durum = KIYI
		_sure = 0.0
		_ara = ARA + 3.0
		_gorev.text = "GÖREV\nTulumla Fırat'ı geç"
		Olaylar.ipucu.emit("E: Tulumu şişir, nehre atla!")


func _kiyi(delta: float) -> void:
	_hiz = 0.0
	_yon = lerpf(_yon, 0.0, minf(delta * 8.0, 1.0))
	_ara -= delta * (ARA + 2.0) / KIYI_SURESI
	if _ara <= 1.0:
		_yakalandi()


func _nehir(delta: float) -> void:
	_hiz = move_toward(_hiz, YUZME_HIZI, delta * 4.0)
	# Akıntı sağa sürükler.
	_u = minf(_u + 0.9 * delta, 7.0)
	_yana_git(delta, 4.0, 7.0)
	_s += _hiz * delta
	_yon = lerpf(_yon, PI if Input.is_action_pressed("geri") else 0.0, minf(delta * 8.0, 1.0))
	_taslara_bak()
	if _s >= UZUNLUK + NEHIR_ENI:
		_durum = BITTI
		_tulum.visible = false
		Olaylar.cikisa_ulasildi.emit()


func _unhandled_input(olay: InputEvent) -> void:
	if _durum == KIYI and olay.is_action_pressed("etkilesim"):
		_durum = NEHIR
		_tulum.visible = true
		_tulum.scale = Vector3.ONE * 0.3
		create_tween().tween_property(_tulum, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_can.stop()
		bagir(_bagiris, ["suya_atladi"])
		Olaylar.replik.emit("soguk")
		create_tween().tween_callback(func() -> void:
			if _durum == NEHIR:
				bagir(_bagiris, ["kiyidan_gidin"])).set_delay(5.5)
		Olaylar.ipucu.emit("A / D: kayalardan kaç, akıntıya kapılma")


func _yana_git(delta: float, hizi: float, sinir: float) -> void:
	var girdi := Input.get_axis("sol", "sag")
	if absf(_yon) > PI / 2.0:
		girdi = -girdi  # Arkaya bakarken de ekranda basılan yöne gitsin.
	_u = clampf(_u + girdi * hizi * delta, -sinir, sinir)
	_yatis = lerpf(_yatis, -girdi * 0.06, minf(delta * 8.0, 1.0))


func _taslara_bak() -> void:
	for i in _taslar.size():
		var tas := _taslar[i]
		if absf(tas.x - _s) < tas.z + 0.2 and absf(tas.y - _u) < tas.z + 0.3 and i not in _carpilan:
			_carpilan[i] = true
			_carp(TASA_CARPMA)


func _carp(kayip: float) -> void:
	_sarsinti = 1.0
	_hiz *= 0.35
	if _durum == KOSU:
		_ara -= kayip


func _yakalandi() -> void:
	_durum = YENIDEN
	_sure = 0.0
	_gorev.text = ""
	Olaylar.replik.emit("bastan")


# --- Muhafızlar ---

## Oyuncunun kendi modeli (kılıklı) kameraya bağlanır; yalnız kolları ve elleri görünür.
## Gövdenin bütün kemikleri kameranın arkasında bir noktaya toplanır, kollar her karede elle yerleştirilir.
func _govdeyi_kur() -> void:
	if not ELLER_ACIK:
		return
	var karakter: Node3D = GOVDE.instantiate()
	_govde.add_child(karakter)
	var canlandirici := KarakterCanlandirici.new()
	canlandirici.name = "Canlandirici"
	canlandirici.hiz = 6.0
	karakter.add_child(canlandirici)
	# Yalnız kolun göründüğü iki parça kalır (ten ve kaftan); gerisi web'de boşuna yük olur.
	for parca: MeshInstance3D in karakter.find_children("*", "MeshInstance3D", true, false):
		if parca.name not in [&"Beden", &"Kaftan"]:
			parca.queue_free()
			continue
		parca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parca.extra_cull_margin = 100.0
	var iskeletler := karakter.find_children("*", "Skeleton3D", true, false)
	if not iskeletler.is_empty():
		_iskelet = iskeletler[0]
	_govde.visible = false
	_kamera.add_child(_govde)


## faz: adım açısı, siddet: 0 dururken, 1 tam koşuda. Kollar sırayla öne arkaya sallanır.
func _kollari_yerlestir(faz: float, siddet: float) -> void:
	if _iskelet == null:
		return
	var m := _iskelet.global_transform.affine_inverse() * _kamera.global_transform
	var toplanma := Transform3D(Basis().scaled(Vector3.ONE * 0.001), m * Vector3(0.0, -0.7, 0.9))
	for no in _iskelet.get_bone_count():
		if _iskelet.get_bone_parent(no) < 0:
			_iskelet.set_bone_global_pose_override(no, toplanma, 1.0, true)
	for i in 2:
		var taraf := -1.0 if i == 0 else 1.0
		var ek := "_l" if i == 0 else "_r"
		var ust := _iskelet.find_bone("upperarm" + ek)
		var alt := _iskelet.find_bone("lowerarm" + ek)
		var el := _iskelet.find_bone("hand" + ek)
		if ust < 0 or alt < 0 or el < 0:
			continue
		var ust_d := _iskelet.get_bone_global_rest(ust)
		var alt_d := _iskelet.get_bone_global_rest(alt)
		var el_d := _iskelet.get_bone_global_rest(el)
		var salinim := sin(faz * 0.5 + i * PI) * siddet
		var omuz := m * Vector3(taraf * 0.27, -0.2 - (1.0 - siddet) * 0.1, 0.12)
		var ust_yon := (m.basis * Vector3(-taraf * 0.05, -0.7 + salinim * 0.15, -0.6 - salinim * 0.4)).normalized()
		var alt_yon := (m.basis * Vector3(taraf * 0.02, 0.4 + salinim * 0.3, -1.0)).normalized()
		var ust_donus := Basis(Quaternion((alt_d.origin - ust_d.origin).normalized(), ust_yon))
		var alt_donus := Basis(Quaternion((el_d.origin - alt_d.origin).normalized(), alt_yon))
		_iskelet.set_bone_global_pose_override(ust, Transform3D(ust_donus * ust_d.basis, omuz), 1.0, true)
		var dirsek := omuz + ust_yon * ust_d.origin.distance_to(alt_d.origin)
		_iskelet.set_bone_global_pose_override(alt, Transform3D(alt_donus * alt_d.basis, dirsek), 1.0, true)


func _muhafiz() -> Node3D:
	var dugum := Node3D.new()
	var karakter: Node3D = MUHAFIZ.instantiate()
	karakter.rotation.y = PI
	dugum.add_child(karakter)
	var canlandirici := KarakterCanlandirici.new()
	canlandirici.name = "Canlandirici"
	canlandirici.hiz = 6.0
	karakter.add_child(canlandirici)
	# Model ağır: gölgesini ince bir kapsül düşürür.
	for parca: MeshInstance3D in karakter.find_children("*", "MeshInstance3D", true, false):
		parca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var kapsul := CapsuleMesh.new()
	kapsul.radius = 0.3
	kapsul.height = 1.75
	kapsul.radial_segments = 8
	kapsul.rings = 2
	var golge := MeshInstance3D.new()
	golge.mesh = kapsul
	golge.position.y = 0.88
	golge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	dugum.add_child(golge)
	add_child(dugum)
	return dugum


## Meşale her karede sağ ele taşınır ama hep dik durur. Işık yalnız iki muhafızda var.
func _mesale_ver(k: Dictionary, isikli: bool) -> void:
	var mesale := Node3D.new()
	var sap := CylinderMesh.new()
	sap.top_radius = 0.035
	sap.bottom_radius = 0.022
	sap.height = 0.6
	sap.radial_segments = 6
	var tahta := StandardMaterial3D.new()
	tahta.albedo_color = Color(0.2, 0.12, 0.07)
	sap.material = tahta
	var alev := SphereMesh.new()
	alev.radius = 0.11
	alev.height = 0.5
	alev.radial_segments = 10
	alev.rings = 8
	var boya := ShaderMaterial.new()
	boya.shader = _golgelendirici(ALEV)
	alev.material = boya
	for parca: Array in [[sap, 0.2], [alev, 0.68]]:
		var gorsel := MeshInstance3D.new()
		gorsel.mesh = parca[0]
		gorsel.position.y = parca[1]
		gorsel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesale.add_child(gorsel)
	k.dugum.add_child(mesale)
	k.mesale = mesale
	k.isik = null
	if isikli:
		var isik := OmniLight3D.new()
		isik.position.y = 0.8
		isik.light_color = Color(1.0, 0.56, 0.22)
		isik.omni_range = 11.0
		mesale.add_child(isik)
		k.isik = isik
	k.iskelet = k.dugum.find_children("*", "Skeleton3D", true, false)[0]
	k.el = k.iskelet.find_bone("hand_r")


func _mesaleyi_tasi(k: Dictionary) -> void:
	var el: Vector3 = (k.iskelet.global_transform * k.iskelet.get_bone_global_pose(k.el)).origin
	k.mesale.position = k.dugum.to_local(el)
	if k.isik:
		k.isik.light_energy = 2.6 + sin(_sure * 17.0 + k.geri * 5.0) * 0.35 + sin(_sure * 29.0 + k.geri) * 0.25


func _goster(dugum: Node3D, acik: bool) -> void:
	dugum.visible = acik
	dugum.process_mode = Node.PROCESS_MODE_INHERIT if acik else Node.PROCESS_MODE_DISABLED


func _muhafizlari_yurut(delta: float) -> void:
	for p in _pusudakiler:
		var fark: float = p.s - _s
		var yakin := fark < 34.0 and fark > -3.0 and _durum != NEHIR
		if p.dugum.visible != yakin:
			_goster(p.dugum, yakin)
		if not yakin:
			continue
		if fark < 28.0 and _durum == KOSU and not p.cikti:
			p.cikti = true
			bagir(_bagiris, ["dur_orada", "gecemezsin"])
			_bagirma_sirasi = maxf(_bagirma_sirasi, 3.0)
		if not p.cikti:
			_yerlestir(p.dugum, p.s, p.u, PI)
			continue
		var once: float = p.u
		if fark > 0.0:
			# Ağaçların arasından fırlar, patikaya girince oyuncuya doğru yavaş kayar.
			p.u = move_toward(p.u, _u, (4.4 if absf(p.u) > YOL else 1.7) * delta)
		p.s -= 2.5 * delta
		_yerlestir(p.dugum, p.s, p.u, PI + clampf((p.u - once) / maxf(delta, 0.001) * 0.2, -0.8, 0.8))
		if not p.carpti and absf(fark) < 0.8 and absf(p.u - _u) < 0.95:
			p.carpti = true
			_carp(MUHAFIZA_CARPMA)
	# Öne bakarken arkadakiler çizilmez ama yürütmeye devam edilir.
	for k in _kovalayanlar:
		var s: float = _s - _ara - k.geri
		if _durum == NEHIR or _durum == BITTI:
			s = UZUNLUK - 2.0 - k.geri
			k.dugum.find_child("Canlandirici", true, false).hiz = 0.0
		else:
			k.dugum.find_child("Canlandirici", true, false).hiz = 6.0
			k.u = lerpf(k.u, clampf(_u * 0.6 + (k.geri - 1.1) * 1.8, -YOL, YOL), delta)
		_yerlestir(k.dugum, s, k.u, 0.0)
		_mesaleyi_tasi(k)


func _yerlestir(dugum: Node3D, s: float, u: float, ek: float) -> void:
	dugum.position = _nokta(s, u)
	dugum.rotation.y = _aci(s) + ek


func _kamerayi_kur(_delta: float) -> void:
	var yer := _nokta(_s, _u)
	var salinim := sin(_adim / 2.6 * TAU) * 0.07 * _hiz / HIZ
	if _durum == NEHIR or (_durum == BITTI and _s > UZUNLUK):
		var gecis := smoothstep(UZUNLUK, UZUNLUK + 5.0, _s)
		yer.y = lerpf(yer.y + GOZ, _su_boyu() + 1.15 + sin(_sure * 2.0) * 0.08, gecis)
		salinim = 0.0
	else:
		yer.y += GOZ + salinim
	yer += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0.0) * _sarsinti * 0.09
	_kamera.position = yer
	# Koşarken karakterin kendi kolları görünür; arkaya bakarken ve nehirde gizli.
	_govde.visible = ELLER_ACIK and _durum in [KOSU, KIYI] and _yon < 0.4
	if _govde.visible:
		_kollari_yerlestir(_adim / 2.6 * TAU, _hiz / HIZ)
	_kamera.rotation = Vector3(-0.07 + _sarsinti * 0.12, _aci(_s + 5.0 * cos(_yon)) + _yon, _yatis + sin(_sure * 1.3) * 0.02)
	_tehlike.color.a = clampf(1.0 - (_ara - 1.0) / 6.0, 0.0, 1.0) * 0.38 if _durum in [KOSU, KIYI, YENIDEN] else 0.0


## Koşu boyunca gece şafağa döner.
func _havayi_ayarla() -> void:
	var gun := smoothstep(UZUNLUK * 0.45, UZUNLUK + NEHIR_ENI, _s)
	var gok := GECE.lerp(SAFAK, gun)
	var ust := Color(0.03, 0.055, 0.12).lerp(Color(0.3, 0.36, 0.52), gun)
	var isik := Color(0.68, 0.79, 1.0).lerp(Color(1.0, 0.72, 0.45), gun)
	_ortam.background_color = gok
	_ortam.fog_light_color = gok
	_ortam.fog_density = lerpf(0.02, 0.009, gun)
	# Patika alçaldıkça sis de iner; ilerideki çukurlarda birikir.
	_ortam.fog_height = _boy(_s) - 0.4
	_ortam.ambient_light_color = Color(0.5, 0.62, 0.95).lerp(Color(0.95, 0.8, 0.75), gun)
	_ortam.ambient_light_energy = lerpf(2.6, 1.3, gun)
	_ay.light_color = isik
	_ay.rotation_degrees.x = lerpf(-32.0, -17.0, gun)
	var isiga := _ay.basis.z
	for boya: ShaderMaterial in [_gok_boya, _su_boya]:
		boya.set_shader_parameter("ufuk", gok)
		boya.set_shader_parameter("ust", ust)
		boya.set_shader_parameter("isik_rengi", isik)
		boya.set_shader_parameter("isiga", isiga)
	_gok_boya.set_shader_parameter("gun", gun)


# --- Kurulum ---

func _isigi_kur() -> void:
	_ortam.background_mode = Environment.BG_COLOR
	_ortam.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_ortam.ambient_light_energy = 2.6
	_ortam.fog_enabled = true
	_ortam.fog_height_density = 0.12
	_ortam.fog_sun_scatter = 0.03
	# Eşik 1: yalnız alevler ve kale pencereleri ışır.
	_ortam.glow_enabled = true
	_ortam.glow_intensity = 0.9
	_ortam.glow_bloom = 0.0
	_ortam.glow_hdr_threshold = 1.0
	var dugum := WorldEnvironment.new()
	dugum.environment = _ortam
	add_child(dugum)
	_ay.rotation_degrees = Vector3(-32.0, 140.0, 0.0)
	_ay.light_energy = 2.3
	_ay.shadow_enabled = true
	_ay.shadow_blur = 1.6
	_ay.shadow_opacity = 0.85
	_ay.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_ay.directional_shadow_max_distance = 55.0
	add_child(_ay)


func _golgelendirici(kod: String) -> Shader:
	var golgelendirici := Shader.new()
	golgelendirici.code = kod
	return golgelendirici


## Bütün yüzeyler aynı iki dokuyu kullanır: gürültü ve ondan çıkan kabartma.
func _desenleri_kur() -> void:
	var gurultu := FastNoiseLite.new()
	gurultu.seed = 11
	gurultu.frequency = 0.022
	gurultu.fractal_octaves = 5
	gurultu.fractal_gain = 0.6
	var resim := gurultu.get_seamless_image(256, 256)
	var kabartma: Image = resim.duplicate()
	kabartma.convert(Image.FORMAT_RGBA8)
	kabartma.bump_map_to_normal_map(6.0)
	resim.generate_mipmaps()
	kabartma.generate_mipmaps()
	_desen = ImageTexture.create_from_image(resim)
	_kabart = ImageTexture.create_from_image(kabartma)
	_agac_boya = _desenli(AGAC)
	_tas_boya = _desenli(TAS)
	_zemin_boya = _desenli(ZEMIN)
	_zemin_boya.set_shader_parameter("su_boyu", _su_boyu())
	_tas_boya.set_shader_parameter("su_boyu", _su_boyu())


func _desenli(kod: String) -> ShaderMaterial:
	var boya := ShaderMaterial.new()
	boya.shader = _golgelendirici(kod)
	boya.set_shader_parameter("desen", _desen)
	boya.set_shader_parameter("kabart", _kabart)
	return boya


## Kamerayla gezen kubbe: ufukta sisin rengi, tepede koyu gök, ay (sonra güneş) ve yıldızlar.
func _gogu_kur() -> void:
	_gok_boya.shader = _golgelendirici(GOK)
	var kure := SphereMesh.new()
	kure.radius = 150.0
	kure.height = 300.0
	kure.radial_segments = 32
	kure.rings = 16
	kure.material = _gok_boya
	var gorsel := MeshInstance3D.new()
	gorsel.mesh = kure
	gorsel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gorsel.extra_cull_margin = 16000.0
	add_child(gorsel)



func _ucgen(yuzey: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, renk: Color) -> void:
	yuzey.set_color(renk)
	yuzey.set_normal((c - a).cross(b - a).normalized())
	yuzey.add_vertex(a)
	yuzey.add_vertex(b)
	yuzey.add_vertex(c)


func _kutu(yuzey: SurfaceTool, boyut: Vector3, yer: Vector3, renk: Color) -> void:
	var y := boyut / 2.0
	for eksen in 3:
		for yon: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[eksen] = yon
			var u := Vector3.ZERO
			u[(eksen + 1) % 3] = 1.0
			var v := n.cross(u)
			var k: Array[Vector3] = []
			for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				k.append(yer + (n + u * c.x + v * c.y) * y)
			_ucgen(yuzey, k[0], k[1], k[2], renk)
			_ucgen(yuzey, k[0], k[2], k[3], renk)


func _yuzeyi_ekle(yuzey: SurfaceTool, boya: Material) -> void:
	var gorsel := MeshInstance3D.new()
	yuzey.set_material(boya)
	gorsel.mesh = yuzey.commit()
	add_child(gorsel)


## Zeminin yüksekliği: patika düz, kenarları tümsek; kıyıda suya iner.
func _zemin(s: float, u: float) -> Vector3:
	var yer := _nokta(s, u)
	var kenar := smoothstep(YOL, YOL + 9.0, absf(u))
	yer.y += kenar * (1.2 + sin(s * 0.21 + u * 0.4) * 0.8) * smoothstep(UZUNLUK, UZUNLUK - 20.0, s)
	yer.y -= smoothstep(UZUNLUK, UZUNLUK + 6.0, s) * 2.2
	return yer


## Renk karışımı gölgelendiricide: UV = (u, s), köşe renginin kırmızısı kum payı.
func _araziyi_kur() -> void:
	var enler: Array[float] = [-70.0, -45.0, -30.0, -16.0, -11.0, -8.0, -5.8, -4.6, -3.2, 0.0, 3.2, 4.6, 5.8, 8.0, 11.0, 16.0, 30.0, 45.0, 70.0]
	var en := enler.size()
	var bas := -30.0
	while bas < UZUNLUK + 8.0:
		var yuzey := SurfaceTool.new()
		yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 21:
			var s := bas + i * 2.0
			var kum := smoothstep(UZUNLUK - 16.0, UZUNLUK - 3.0, s)
			for u in enler:
				var yer := _zemin(s, u)
				var egim := (_zemin(s, u + 0.4) - yer).cross(_zemin(s + 0.4, u) - yer).normalized()
				_kose(yuzey, yer, egim, Vector2(u, s), Color(kum, 0.0, 0.0))
		for i in 20:
			for j in en - 1:
				var a := i * en + j
				for k: int in [a, a + en, a + en + 1, a, a + en + 1, a + 1]:
					yuzey.add_index(k)
		_yuzeyi_ekle(yuzey, _zemin_boya)
		bas += 40.0


func _kose(yuzey: SurfaceTool, yer: Vector3, normal: Vector3, uv: Vector2, renk: Color) -> void:
	yuzey.set_normal(normal)
	yuzey.set_uv(uv)
	yuzey.set_color(renk)
	yuzey.add_vertex(yer)


## İki ağaç türü (çam, meşe) ve çalı; her 40 metrelik dilim ayrı çizilir ki arkadakiler elensin.
func _agaclari_kur() -> void:
	var sekiller: Array[Mesh] = [_cam(), _mese(), _cali()]
	var dilim := 0
	while dilim * 40.0 < UZUNLUK - 8.0:
		var yerler: Array[Array] = [[], [], []]
		for i in 120:
			var s := dilim * 40.0 + _zar.randf() * 40.0
			var taraf := 1.0 if i % 2 == 0 else -1.0
			var uzak := _zar.randf()
			var u := taraf * (5.4 + uzak * uzak * 34.0)
			if s > UZUNLUK - 9.0 or (s < 6.0 and absf(u) < 14.0):
				continue
			var tur := 2 if i % 5 == 4 else (0 if _zar.randf() < 0.55 else 1)
			var boy := _zar.randf_range(0.8, 1.35)
			var yon := Basis(Vector3.UP, _zar.randf() * TAU).scaled(Vector3(boy, boy * _zar.randf_range(0.9, 1.2), boy))
			yerler[tur].append(Transform3D(yon, _zemin(s, u) + Vector3.DOWN * 0.15))
		for tur in 3:
			var coklu := MultiMesh.new()
			coklu.transform_format = MultiMesh.TRANSFORM_3D
			coklu.mesh = sekiller[tur]
			coklu.instance_count = yerler[tur].size()
			for i in yerler[tur].size():
				coklu.set_instance_transform(i, yerler[tur][i])
			var gorsel := MultiMeshInstance3D.new()
			gorsel.multimesh = coklu
			add_child(gorsel)
		dilim += 1


## Patika kenarında ot öbekleri, kıyıda sazlar. Yalnız yakındakiler çizilir, gölge düşürmezler.
func _otlari_kur() -> void:
	var y := SurfaceTool.new()
	y.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var yon := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 8.0 + _sus.randf_range(-0.3, 0.3))
		var yan := yon.cross(Vector3.UP) * 0.022
		var dip := yon * _sus.randf_range(0.02, 0.14)
		var uc := dip + yon * _sus.randf_range(0.06, 0.2) + Vector3.UP * _sus.randf_range(0.22, 0.46)
		_kose(y, dip - yan, Vector3.UP, Vector2.ZERO, Color.WHITE)
		_kose(y, uc, Vector3.UP, Vector2.ONE, Color.WHITE)
		_kose(y, dip + yan, Vector3.UP, Vector2.ZERO, Color.WHITE)
	y.set_material(_desenli(OT))
	var tutam := y.commit()
	for dilim in 22:
		var coklu := MultiMesh.new()
		coklu.transform_format = MultiMesh.TRANSFORM_3D
		coklu.mesh = tutam
		coklu.instance_count = 230
		for i in coklu.instance_count:
			var s := dilim * 19.2 + _sus.randf() * 19.2
			var uzak := _sus.randf()
			var boy := _sus.randf_range(0.6, 1.3)
			var kiyi := smoothstep(UZUNLUK - 14.0, UZUNLUK, s)
			var u := (3.3 + kiyi * 2.5 + uzak * uzak * 9.0) * (1.0 if i % 2 == 0 else -1.0)
			boy *= 1.0 + kiyi * 1.8
			var yon := Basis(Vector3.UP, _sus.randf() * TAU).scaled(Vector3(boy, boy, boy))
			coklu.set_instance_transform(i, Transform3D(yon, _zemin(s, u) + Vector3.DOWN * 0.04))
		var gorsel := MultiMeshInstance3D.new()
		gorsel.multimesh = coklu
		gorsel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gorsel.visibility_range_end = 48.0
		add_child(gorsel)


func _sekil(ciz: Callable) -> Mesh:
	var yuzey := SurfaceTool.new()
	yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
	ciz.call(yuzey)
	yuzey.index()
	yuzey.set_material(_agac_boya)
	return yuzey.commit()


## Izgara biçiminde köşeleri üçgenlere çevirir; ön yüz normalin baktığı taraftır.
func _izgara(y: SurfaceTool, yerler: Array[Vector3], normaller: Array[Vector3], uvler: Array[Vector2], renkler: Array[Color], en: int) -> void:
	for i in range(0, yerler.size() - en, en):
		for j in en - 1:
			for u: Array in [[i + j, i + j + 1, i + j + en + 1], [i + j, i + j + en + 1, i + j + en]]:
				var yuz := (yerler[u[2]] - yerler[u[0]]).cross(yerler[u[1]] - yerler[u[0]])
				if yuz.length_squared() < 0.0000001:
					continue
				if yuz.dot(normaller[u[0]] + normaller[u[1]] + normaller[u[2]]) < 0.0:
					u.reverse()
				for k: int in u:
					_kose(y, yerler[k], normaller[k], uvler[k], renkler[k])


## Gövde ya da dal. Köşe renginin alfası 0: kabuk, 1: yaprak.
func _dal(y: SurfaceTool, a: Vector3, b: Vector3, alt: float, ust: float, kenar: int, renk: Color) -> void:
	var yerler: Array[Vector3] = []
	var normaller: Array[Vector3] = []
	var uvler: Array[Vector2] = []
	var renkler: Array[Color] = []
	var yan := (b - a).normalized().cross(Vector3(0.31, 0.1, 0.94)).normalized()
	for uc in 2:
		for i in kenar + 1:
			var n := yan.rotated((b - a).normalized(), TAU * (i % kenar) / kenar)
			yerler.append((a if uc == 0 else b) + n * (alt if uc == 0 else ust))
			normaller.append(n)
			uvler.append(Vector2(float(i) / kenar, uc * a.distance_to(b)))
			renkler.append(Color(renk, 0.0))
	_izgara(y, yerler, normaller, uvler, renkler, kenar + 1)


## Çamın bir dal katı: uçları sarkan, girintili çıkıntılı etek. UV.y uca doğru 1 olur.
func _etek(y: SurfaceTool, ust: float, boy: float, yaricap: float, renk: Color) -> void:
	const EN := 14
	var yerler: Array[Vector3] = []
	var normaller: Array[Vector3] = []
	var uvler: Array[Vector2] = []
	var renkler: Array[Color] = []
	var donus := _sus.randf() * TAU
	var uzunluk: Array[float] = []
	var sarkma: Array[float] = []
	for i in EN:
		uzunluk.append(yaricap * (_sus.randf_range(0.92, 1.2) if i % 2 == 0 else _sus.randf_range(0.55, 0.72)))
		sarkma.append(_sus.randf_range(-0.12, 0.16) + (0.0 if i % 2 == 0 else -0.2))
	for halka in 3:
		for i in EN + 1:
			var k := i % EN
			var yon := Vector3.RIGHT.rotated(Vector3.UP, donus + TAU * k / EN)
			var pay: float = [0.04, 0.55, 1.0][halka]
			var inis: float = [0.0, 0.42, 1.0][halka]
			yerler.append(yon * uzunluk[k] * pay + Vector3.UP * (ust - (boy + sarkma[k]) * inis))
			normaller.append((yon * (0.75 if k % 2 == 0 else 0.45) + Vector3.UP * 0.6).normalized())
			uvler.append(Vector2(0.0, pay))
			var ton: Color = renk * [0.55, 0.85, 1.2][halka]
			renkler.append(Color(ton, 1.0))
	_izgara(y, yerler, normaller, uvler, renkler, EN + 1)


## Yaprak yumağı: eğri büğrü küre. UV.x = 1, kenarı gölgelendiricide tırtıklanır.
func _yumak(y: SurfaceTool, orta: Vector3, boyut: Vector3, renk: Color) -> void:
	const EN := 9
	var yerler: Array[Vector3] = []
	var normaller: Array[Vector3] = []
	var uvler: Array[Vector2] = []
	var renkler: Array[Color] = []
	var kayma := _sus.randf() * TAU
	for halka in 6:
		var dikey := PI * halka / 5.0
		for i in EN + 1:
			var yatay := TAU * (i % EN) / EN
			var n := Vector3(sin(dikey) * cos(yatay), cos(dikey), sin(dikey) * sin(yatay))
			var egri := 1.0 + 0.16 * sin(n.x * 5.0 + kayma) * cos(n.z * 4.0 - kayma) + 0.1 * sin(n.y * 6.0 + kayma * 2.0)
			yerler.append(orta + n * boyut * egri)
			normaller.append((n + Vector3.UP * 0.15).normalized())
			uvler.append(Vector2(1.0, 0.0))
			renkler.append(Color(renk * (0.78 + 0.3 * n.y), 1.0))
	_izgara(y, yerler, normaller, uvler, renkler, EN + 1)


func _cam() -> Mesh:
	return _sekil(func(y: SurfaceTool) -> void:
		_dal(y, Vector3.DOWN * 0.2, Vector3(0.05, 6.4, 0.0), 0.25, 0.05, 7, Color(0.3, 0.22, 0.16))
		for kat in 6:
			var pay := kat / 5.0
			_etek(y, lerpf(3.0, 7.4, pay), lerpf(1.5, 1.15, pay), lerpf(1.95, 0.55, pay), Color(0.12, 0.25, 0.17).lerp(Color(0.18, 0.34, 0.21), pay)))


func _mese() -> Mesh:
	return _sekil(func(y: SurfaceTool) -> void:
		var kabuk := Color(0.36, 0.28, 0.2)
		var catal := Vector3(0.12, 1.9, 0.05)
		_dal(y, Vector3.DOWN * 0.2, catal, 0.36, 0.23, 8, kabuk)
		var uclar: Array[Vector3] = [Vector3(1.25, 3.3, 0.35), Vector3(-1.15, 3.5, 0.55), Vector3(0.1, 3.4, -1.25), Vector3(0.15, 4.5, 0.2), Vector3(-0.35, 3.2, 1.2)]
		for i in uclar.size():
			_dal(y, catal + Vector3.DOWN * 0.08, uclar[i], 0.16, 0.06, 5, kabuk)
			var r := _sus.randf_range(1.0, 1.25)
			_yumak(y, uclar[i] + Vector3.UP * 0.25, Vector3(r, r * 0.78, r), Color(0.27, 0.34, 0.15) * _sus.randf_range(0.85, 1.12)))


func _cali() -> Mesh:
	return _sekil(func(y: SurfaceTool) -> void:
		for i in 4:
			var yon := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + _sus.randf())
			var r := _sus.randf_range(0.38, 0.6)
			_yumak(y, yon * 0.42 + Vector3.UP * r * 0.75, Vector3(r, r * 0.95, r), Color(0.23, 0.32, 0.15) * _sus.randf_range(0.85, 1.15)))


## Geride kalan kale: kapı, iki kule ve sur.
func _kaleyi_kur() -> void:
	var yuzey := SurfaceTool.new()
	yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tas := Color(0.5, 0.43, 0.34)
	for x in range(-16, 17):
		for y in 5:
			if absi(x) <= 1 and y < 2:
				continue
			_kutu(yuzey, Vector3(1.96, 1.96, 2.0), Vector3(x * 2.0, y * 2.0 + 1.0, 14.0 + _zar.randf_range(-0.08, 0.08)), tas * _zar.randf_range(0.85, 1.1))
		if x % 2 == 0:
			_kutu(yuzey, Vector3(1.5, 1.2, 1.6), Vector3(x * 2.0, 10.6, 14.0), tas * 0.95)
	for x: float in [-6.5, 6.5]:
		for y in 7:
			_kutu(yuzey, Vector3(5.0, 1.96, 5.0) * Vector3(_zar.randf_range(0.98, 1.02), 1.0, 1.0), Vector3(x, y * 2.0 + 1.0, 13.0), tas * _zar.randf_range(0.85, 1.05))
	# Kapı ardına kadar açık: iki ahşap kanat dışarı, kulelerin iç yüzüne yaslanmış; üstlerinde demir kuşaklar.
	var ahsap := Color(0.33, 0.21, 0.12)
	for x: float in [-1.0, 1.0]:
		for i in 4:
			_kutu(yuzey, Vector3(0.24, 3.9, 0.7), Vector3(x * 3.35, 1.95, 12.6 - i * 0.72), ahsap * _zar.randf_range(0.82, 1.12))
		for y: float in [0.7, 2.0, 3.3]:
			_kutu(yuzey, Vector3(0.3, 0.16, 2.95), Vector3(x * 3.33, y, 11.52), Color(0.13, 0.12, 0.12))
		# Menteşe direği.
		_kutu(yuzey, Vector3(0.34, 4.0, 0.34), Vector3(x * 3.3, 2.0, 13.05), ahsap * 0.7)
	# Kapı kemerinin içi: geçidin yan duvarları ve tavanı.
	for x: float in [-1.0, 1.0]:
		_kutu(yuzey, Vector3(1.0, 4.0, 9.0), Vector3(x * 3.5, 2.0, 19.5), tas * 0.7)
	_kutu(yuzey, Vector3(8.0, 1.0, 9.0), Vector3(0.0, 4.5, 19.5), tas * 0.6)
	_yuzeyi_ekle(yuzey, _tas_boya)
	# Işıyan parçalar: geçidin ucundaki avlu ışığı, kapı fenerleri ve kule pencereleri.
	var parlak := SurfaceTool.new()
	parlak.begin(Mesh.PRIMITIVE_TRIANGLES)
	_kutu(parlak, Vector3(6.0, 4.0, 0.5), Vector3(0.0, 2.0, 24.2), Color(0.07, 0.035, 0.018))
	for x: float in [-6.5, 6.5]:
		_kutu(parlak, Vector3(0.3, 0.6, 0.25), Vector3(x * 0.55, 3.2, 10.4), Color(1.0, 0.42, 0.12))
		for y: float in [7.2, 11.0]:
			_kutu(parlak, Vector3(0.45, 1.1, 0.2), Vector3(x + 0.6, y, 10.45), Color(1.0, 0.42, 0.12))
	var isima := StandardMaterial3D.new()
	isima.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	isima.vertex_color_use_as_albedo = true
	isima.albedo_color = Color(2.2, 2.2, 2.2)
	_yuzeyi_ekle(parlak, isima)
	var isik := OmniLight3D.new()
	isik.position = Vector3(0.0, 3.5, 9.0)
	isik.light_color = Color(1.0, 0.65, 0.35)
	isik.light_energy = 3.0
	isik.omni_range = 16.0
	add_child(isik)


func _taslari_kur() -> void:
	var yuzey := SurfaceTool.new()
	yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := 40.0
	while s < UZUNLUK - 16.0:
		var bos := true
		for pusu in PUSULAR:
			# Muhafızla karşılaşılan yerde taş olmasın; ikisi birden geçilemeyebilir.
			if s > pusu - 14.0 and s < pusu + 2.0:
				bos = false
		if bos:
			var u: float = [-2.3, 0.0, 2.3][_zar.randi() % 3]
			_tas(yuzey, s, u, _zar.randf_range(0.6, 0.85), _nokta(s, u))
		s += _zar.randf_range(7.0, 10.0)
	for k: Vector2 in [Vector2(14, -1.5), Vector2(22, 3.5), Vector2(29, -4.0), Vector2(36, 1.0), Vector2(44, 5.0), Vector2(50, -1.0)]:
		var yer := _nokta(UZUNLUK + k.x, k.y)
		yer.y = _su_boyu()
		_tas(yuzey, UZUNLUK + k.x, k.y, 1.0, yer)
		_nehir_taslari.append(Vector3(yer.x, yer.z, 1.0))
	_yuzeyi_ekle(yuzey, _tas_boya)


## Kırık yüzlü kaya. Çarpışma yarıçapı `_taslar` içinde; görüntü ona uyar.
func _tas(yuzey: SurfaceTool, s: float, u: float, yaricap: float, yer: Vector3) -> void:
	_taslar.append(Vector3(s, u, yaricap))
	# Bu iki döngü eskisi kadar sayı çeker; sonraki taşların yeri buna bağlı.
	var gri := Color(0.66, 0.64, 0.61) * _zar.randf_range(0.85, 1.1)
	var cikinti: Array[float] = []
	for i in 21:
		cikinti.append(_zar.randf())
	const EN := 9
	var kose: Array[Vector3] = []
	var donus := cikinti[0] * TAU
	var egik := Vector3(cikinti[1] - 0.5, 0.0, cikinti[2] - 0.5) * yaricap * 0.5
	for halka in 5:
		for i in EN:
			var yon := Vector3.RIGHT.rotated(Vector3.UP, donus + TAU * (i + 0.35 * (halka % 2)) / EN)
			var dis: float = [1.08, 1.06, 0.9, 0.62, 0.22][halka] * lerpf(0.84, 1.1, cikinti[(i * 2 + halka * 5) % 21])
			var boy: float = [-0.35, 0.22, 0.62, 0.95, 1.1][halka]
			if halka > 0:
				boy *= lerpf(0.8, 1.12, cikinti[(i + halka * 7) % 21])
			kose.append(yer + yon * yaricap * dis + Vector3.UP * yaricap * boy + egik * maxf(boy, 0.0))
	var tepe := yer + Vector3.UP * yaricap * 1.08 + egik
	for halka in 5:
		for i in EN:
			var a := halka * EN + i
			var b := halka * EN + (i + 1) % EN
			var ton := gri * (0.9 + 0.2 * cikinti[(i * 4 + halka * 3) % 21])
			if halka == 4:
				_ucgen(yuzey, tepe, kose[b], kose[a], ton)
			else:
				_ucgen(yuzey, kose[b + EN], kose[b], kose[a], ton)
				_ucgen(yuzey, kose[b + EN], kose[a], kose[a + EN], ton * 0.96)


func _nehri_kur() -> void:
	var duzlem := PlaneMesh.new()
	duzlem.size = Vector2(320.0, NEHIR_ENI + 12.0)
	_su_boya.shader = _golgelendirici(SU)
	_su_boya.set_shader_parameter("desen", _desen)
	_su_boya.set_shader_parameter("kabart", _kabart)
	_su_boya.set_shader_parameter("taslar", _nehir_taslari)
	_su_boya.set_shader_parameter("kiyi", Vector2(-(UZUNLUK + 2.2), -(UZUNLUK + NEHIR_ENI + 3.4)))
	duzlem.material = _su_boya
	var su := MeshInstance3D.new()
	su.mesh = duzlem
	su.position = Vector3(0.0, _su_boyu(), -(UZUNLUK + 2.0 + NEHIR_ENI / 2.0))
	su.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(su)
	# Karşı kıyı: kumsal, tepeler ve seyrek ağaçlar.
	var yuzey := SurfaceTool.new()
	yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 17:
		for j in 41:
			var x := (j - 20) * 7.0
			_kose(yuzey, _karsi(x, i), (_karsi(x + 1.0, i) - _karsi(x, i)).cross(_karsi(x, i + 0.2) - _karsi(x, i)).normalized(), Vector2(12.0, i * 4.0), Color(1.0 - smoothstep(2.5, 5.0, i), 0.0, 0.0))
	for i in 16:
		for j in 40:
			var a := i * 41 + j
			for k: int in [a, a + 41, a + 42, a, a + 42, a + 1]:
				yuzey.add_index(k)
	_yuzeyi_ekle(yuzey, _zemin_boya)
	for sekil: Mesh in [_mese(), _cali()]:
		var coklu := MultiMesh.new()
		coklu.transform_format = MultiMesh.TRANSFORM_3D
		coklu.mesh = sekil
		coklu.instance_count = 60
		for i in coklu.instance_count:
			var boy := _sus.randf_range(0.8, 1.4)
			var yon := Basis(Vector3.UP, _sus.randf() * TAU).scaled(Vector3(boy, boy, boy))
			coklu.set_instance_transform(i, Transform3D(yon, _karsi(_sus.randf_range(-90.0, 90.0), _sus.randf_range(4.0, 10.0)) + Vector3.DOWN * 0.2))
		var gorsel := MultiMeshInstance3D.new()
		gorsel.multimesh = coklu
		gorsel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(gorsel)
	_minareyi_kur()


func _minare_boyasi(renk: Color, sira: float, boy: float) -> ShaderMaterial:
	var boya := _desenli(MINARE)
	boya.set_shader_parameter("renk", renk)
	boya.set_shader_parameter("sira", sira)
	boya.set_shader_parameter("boy", boy)
	return boya


## Harput'un eğri minaresi: karşı kıyıda, yüzerken tam karşıda görünür. Tuğla gövde belirgin eğiktir.
func _minareyi_kur() -> void:
	# Tuğla gövde, kesme taş kaide ve kurşun külah: örgü ve kabartma kodla çizilir (MINARE).
	var tugla := _minare_boyasi(Color(0.42, 0.21, 0.13), 30.0, 0.16)
	var tas := _minare_boyasi(Color(0.4, 0.35, 0.28), 9.0, 0.55)
	var kursun := _minare_boyasi(Color(0.13, 0.15, 0.17), 0.0, 1.0)
	var minare := Node3D.new()
	minare.position = _karsi(10.0, 5.5) + Vector3.DOWN * 0.6
	minare.rotation = Vector3(0.0, 0.4, deg_to_rad(8.0))
	minare.scale = Vector3.ONE * 1.8
	add_child(minare)
	# [alt yarıçap, üst yarıçap, boy, taban yüksekliği, boya, kenar sayısı]
	var parcalar: Array[Array] = [
		[2.3, 2.1, 4.0, 0.0, tas, 4],
		[1.75, 1.5, 1.2, 4.0, tugla, 8],
		[1.3, 1.15, 9.0, 5.2, tugla, 14],
		[1.75, 1.75, 0.35, 14.2, tas, 14],
		[1.6, 1.6, 0.9, 14.55, tas, 14],
		[0.95, 0.9, 3.2, 14.55, tugla, 12],
		[1.05, 0.0, 2.6, 17.75, kursun, 12],
		[0.06, 0.06, 1.0, 20.3, kursun, 6],
	]
	for p in parcalar:
		var sekil := CylinderMesh.new()
		sekil.bottom_radius = p[0]
		sekil.top_radius = p[1]
		sekil.height = p[2]
		sekil.radial_segments = p[5]
		sekil.material = p[4]
		var gorsel := MeshInstance3D.new()
		gorsel.mesh = sekil
		gorsel.position.y = p[3] + p[2] / 2.0
		if p[5] == 4:
			gorsel.rotation.y = PI / 4.0
		gorsel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		minare.add_child(gorsel)
	# Gövdeyi saran açık renkli tuğla kuşaklar.
	for i in 4:
		var kusak := CylinderMesh.new()
		kusak.bottom_radius = 1.33 - i * 0.03
		kusak.top_radius = 1.33 - i * 0.03
		kusak.height = 0.35
		kusak.radial_segments = 14
		kusak.material = tas
		var gorsel := MeshInstance3D.new()
		gorsel.mesh = kusak
		gorsel.position.y = 6.6 + i * 2.1
		gorsel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		minare.add_child(gorsel)


## Karşı kıyıda bir nokta; `sira` suyun içinden tepelere 0-16.
func _karsi(x: float, sira: float) -> Vector3:
	var tepe := 0.9 + sin(x * 0.043 + 0.6) * 0.45 + sin(x * 0.101) * 0.25 + sin(x * 0.21 + sira * 0.5) * 0.12
	var y := _su_boyu() - 0.8 + sira * 0.5 + maxf(sira - 4.0, 0.0) * maxf(tepe, 0.1)
	return Vector3(x, y, -(UZUNLUK + NEHIR_ENI - 3.0 + sira * 4.0))


func _ekrani_kur() -> void:
	var katman := CanvasLayer.new()
	katman.layer = 0
	add_child(katman)
	for ortu: ColorRect in [_tehlike, _perde]:
		ortu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ortu.mouse_filter = Control.MOUSE_FILTER_IGNORE
		katman.add_child(ortu)
	_tehlike.color = Color(0.7, 0.05, 0.02, 0.0)
	_perde.color = Color(0.02, 0.02, 0.03, 0.0)
	katman.add_child(_gorev)


func _sesleri_kur() -> void:
	_can.stream = can_sesi()
	_can.pitch_scale = CAN_HIZI
	_can.volume_db = -12.0
	add_child(_can)
	_ayak.stream = _ses(0.12, func(t: float) -> float: return randf_range(-1.0, 1.0) * exp(-t * 45.0) * 0.6, false)
	_ayak.volume_db = -10.0
	add_child(_ayak)
	var muzik: AudioStreamMP3 = load("res://ses/muzik_kacis.mp3").duplicate()
	muzik.loop = true
	_muzik.stream = muzik
	_muzik.volume_db = -8.0
	add_child(_muzik)
	_bagiris.volume_db = 2.0
	add_child(_bagiris)


## Muhafız bağırışları (ses/muhafiz): adlardan biri rastgele seçilir, iki kayıttan biri çalınır.
const KOVALAMA_BAGIRISLARI := ["yakalayin_sunu", "bulun_onu", "kacirmayin", "gozden_kacirmayin", "caliliga_bakin", "dur_diyorum", "patikayi_tutun"]
static func bagir(oynatici: AudioStreamPlayer, adlar: Array) -> void:
	# Babaanne ya da kız konuşurken bağırılmaz; iki ses üst üste binmesin.
	if Hikaye.konusuyor():
		return
	var ad: String = adlar.pick_random()
	# "kacirmayin" ikinci kaydında baştaki ses yutulmuş.
	var kayit := 1 if ad == "kacirmayin" else randi_range(1, 2)
	oynatici.stream = load("res://ses/muhafiz/%s_%d.ogg" % [ad, kayit])
	oynatici.play()


## Alarm çanı: kilise çanı kaydı, döngülü. Telaş versin diye CAN_HIZI kadar hızlı çalınır.
const CAN_HIZI := 1.35
static func can_sesi() -> AudioStream:
	var can: AudioStreamMP3 = load("res://ses/can.mp3").duplicate()
	can.loop = true
	return can


static func _ses(sure: float, dalga: Callable, dongu: bool) -> AudioStreamWAV:
	var adet := int(sure * 22050.0)
	var veri := PackedByteArray()
	veri.resize(adet * 2)
	for i in adet:
		veri.encode_s16(i * 2, int(clampf(dalga.call(i / 22050.0), -1.0, 1.0) * 32000.0))
	var ses := AudioStreamWAV.new()
	ses.format = AudioStreamWAV.FORMAT_16_BITS
	ses.mix_rate = 22050
	ses.data = veri
	if dongu:
		ses.loop_mode = AudioStreamWAV.LOOP_FORWARD
		ses.loop_end = adet
	return ses


# --- Gölgelendiriciler ---

## Zemin: toprak patika, kuru ot, orman tabanı ve kum; sınırlar gürültüyle bozulur.
const ZEMIN := """
shader_type spatial;
uniform sampler2D desen : filter_linear_mipmap, repeat_enable;
uniform sampler2D kabart : filter_linear_mipmap, repeat_enable;
uniform float su_boyu;
varying vec3 dunya;
varying vec3 dik;
void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dik = NORMAL;
}
void fragment() {
	vec2 p = dunya.xz;
	vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;
	float ince = texture(desen, p * 0.42).r;
	float orta = texture(desen, q * 0.11).r;
	float genis = texture(desen, q.yx * 0.021).r;
	float n = ince * 0.55 + orta * 0.45;
	float u = abs(UV.x) + (orta - 0.5) * 2.6 + (ince - 0.5) * 1.0;
	float ot = smoothstep(2.7, 3.7, u);
	float orman = smoothstep(4.6, 7.6, u);
	// Ayak ve teker izi: patikanın iki yanında koyu, basılmış toprak.
	float iz = smoothstep(0.55, 0.0, abs(abs(UV.x + (genis - 0.5) * 1.5) - 1.15));
	vec3 toprak = mix(vec3(0.12, 0.08, 0.048), vec3(0.25, 0.165, 0.09), smoothstep(0.25, 0.75, n));
	toprak *= 1.0 - iz * 0.3;
	float cakil = smoothstep(0.66, 0.74, texture(desen, p * 0.9 + 0.3).r) * (1.0 - iz);
	toprak = mix(toprak, vec3(0.2, 0.175, 0.145), cakil * 0.5);
	vec3 kuru = mix(vec3(0.065, 0.066, 0.03), vec3(0.165, 0.145, 0.07), smoothstep(0.3, 0.7, n));
	vec3 taban = mix(vec3(0.026, 0.036, 0.02), vec3(0.055, 0.07, 0.026), smoothstep(0.3, 0.72, n));
	taban = mix(taban, vec3(0.085, 0.052, 0.024) * (0.5 + n), smoothstep(0.5, 0.68, genis) * 0.7);
	vec3 renk = mix(mix(toprak, kuru, ot), taban, orman);
	float kum = smoothstep(0.35, 0.65, COLOR.r + (orta - 0.5) * 0.7);
	renk = mix(renk, mix(vec3(0.2, 0.145, 0.085), vec3(0.4, 0.3, 0.18), n), kum);
	renk *= 1.0 + genis * 0.5;
	float islak = smoothstep(su_boyu + 0.75, su_boyu + 0.2, dunya.y + (orta - 0.5) * 0.4);
	ALBEDO = renk * (1.0 - islak * 0.6);
	vec2 k = (texture(kabart, p * 0.42).rg - 0.5) * 1.3 + (texture(kabart, q * 0.11).rg - 0.5) * 0.9;
	vec3 yon = normalize(normalize(dik) + vec3(k.x, 0.0, -k.y) * (1.0 - islak * 0.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(yon, 0.0)).xyz);
	ROUGHNESS = mix(0.98 - ince * 0.2, 0.3, islak);
	SPECULAR = mix(0.1, 0.5, islak);
}
"""

## Minare: tuğla ya da taş örgü. `sira` bir turdaki parça sayısı (0 ise örgüsüz), `boy` sıra yüksekliği.
const MINARE := """
shader_type spatial;
uniform sampler2D desen : filter_linear_mipmap, repeat_enable;
uniform sampler2D kabart : filter_linear_mipmap, repeat_enable;
uniform vec3 renk : source_color = vec3(0.4, 0.2, 0.13);
uniform float sira = 30.0;
uniform float boy = 0.16;
varying vec3 yerel;
void vertex() {
	yerel = VERTEX;
}
void fragment() {
	float aci = atan(yerel.z, yerel.x) / 6.2832 + 0.5;
	vec2 uv = vec2(aci * 6.0, yerel.y * 0.35);
	float leke = texture(desen, uv * 0.6).r;
	vec3 ton = renk * mix(0.7, 1.3, leke);
	float derz = 0.0;
	if (sira > 0.5) {
		float satir = floor(yerel.y / boy);
		vec2 t = vec2(aci * sira + mod(satir, 2.0) * 0.5, yerel.y / boy);
		vec2 ic = fract(t);
		vec2 no = floor(t);
		// Her tuğlanın tonu biraz farklı; derzler koyu ve içeri çökük.
		float rastgele = fract(sin(dot(no, vec2(12.9898, 78.233))) * 43758.5453);
		ton *= mix(0.78, 1.2, rastgele);
		derz = 1.0 - smoothstep(0.0, 0.07, min(ic.x, 1.0 - ic.x)) * smoothstep(0.0, 0.12, min(ic.y, 1.0 - ic.y));
		ton = mix(ton, renk * 0.32, derz);
	}
	// Yağmurun bıraktığı koyu izler aşağı doğru uzar.
	ton *= mix(0.72, 1.0, smoothstep(0.35, 0.6, texture(desen, vec2(aci * 9.0, yerel.y * 0.04)).r));
	ALBEDO = ton;
	vec2 k = texture(kabart, uv * 1.5).rg - 0.5;
	vec3 yukari = (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	NORMAL = normalize(NORMAL + cross(yukari, NORMAL) * k.x * 1.6 + yukari * (k.y * 0.8 - derz * 0.5));
	ROUGHNESS = mix(0.82, 0.98, derz);
	SPECULAR = 0.2;
}
"""


## Ağaçlar: COLOR.a 0 ise kabuk, 1 ise yaprak. Ağaç başına ve orman boyunca ton değişir.
const AGAC := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D desen : filter_linear_mipmap, repeat_enable;
uniform sampler2D kabart : filter_linear_mipmap, repeat_enable;
varying vec3 dunya;
varying vec3 yerel;
varying float ton;
void vertex() {
	vec3 kok = MODEL_MATRIX[3].xyz;
	yerel = VERTEX;
	VERTEX.x += sin(TIME * 1.2 + kok.x + VERTEX.y * 0.8) * 0.012 * VERTEX.y * COLOR.a;
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ton = 0.9 + 0.2 * sin(kok.x * 0.31 + kok.z * 0.13) + 0.12 * sin(kok.z * 2.7 + kok.x * 1.9);
}
void fragment() {
	vec3 renk = pow(COLOR.rgb, vec3(2.2));
	if (COLOR.a < 0.5) {
		vec2 uv = vec2(UV.x * 2.0, UV.y * 0.16);
		float yarik = texture(desen, uv).r;
		vec2 k = texture(kabart, uv).rg - 0.5;
		ALBEDO = renk * mix(0.35, 1.7, smoothstep(0.3, 0.7, yarik));
		vec3 yukari = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		NORMAL = normalize(NORMAL + cross(yukari, NORMAL) * k.x * 2.4 + yukari * k.y * 0.6);
		ROUGHNESS = 0.95 - yarik * 0.2;
	} else {
		vec2 p = vec2(yerel.x + yerel.y * 0.35 + yerel.z * 0.6, yerel.y - yerel.x * 0.5 + yerel.z * 0.4) + ton * 7.0;
		float ince = texture(desen, p * 0.55).r;
		float yaprak = texture(desen, p.yx * 0.23).r;
		if (UV.x < 0.5) {
			if (UV.y + (ince - 0.5) * 0.9 > 1.02) { discard; }
		} else if (abs(dot(normalize(NORMAL), VIEW)) < 0.12 + (ince - 0.42) * 1.1) {
			discard;
		}
		float n = ince * 0.6 + yaprak * 0.4;
		renk = mix(vec3(dot(renk, vec3(0.3, 0.6, 0.1))), renk, 0.75);
		renk *= ton * mix(0.6, 1.8, smoothstep(0.3, 0.7, n));
		renk = mix(renk, renk * vec3(1.35, 1.05, 0.6), smoothstep(0.95, 1.15, ton) * 0.6);
		if (!FRONT_FACING) { renk *= 0.35; }
		ALBEDO = renk;
		NORMAL = normalize(NORMAL + (texture(kabart, p * 0.55).rgb - vec3(0.5, 0.5, 1.0)) * 1.6);
		BACKLIGHT = renk * 0.18;
		ROUGHNESS = 0.9;
		SPECULAR = 0.11;
	}
}
"""

const OT := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D desen : filter_linear_mipmap, repeat_enable;
varying float ton;
void vertex() {
	vec3 kok = MODEL_MATRIX[3].xyz;
	ton = textureLod(desen, kok.xz * 0.05, 0.0).r;
	VERTEX.x += sin(TIME * 2.0 + kok.x + kok.z) * 0.05 * UV.y;
}
void fragment() {
	vec3 dip = vec3(0.025, 0.035, 0.013);
	vec3 uc = mix(vec3(0.1, 0.13, 0.045), vec3(0.24, 0.19, 0.08), smoothstep(0.35, 0.65, ton));
	ALBEDO = mix(dip, uc, UV.y);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	BACKLIGHT = ALBEDO * 0.4;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
"""

## Kaya ve kale taşı: üç yönden doku, yatay katmanlar, üstte yosun, su kenarında ıslaklık.
const TAS := """
shader_type spatial;
uniform sampler2D desen : filter_linear_mipmap, repeat_enable;
uniform sampler2D kabart : filter_linear_mipmap, repeat_enable;
uniform float su_boyu;
varying vec3 dunya;
varying vec3 dik;
void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dik = NORMAL;
}
void fragment() {
	vec3 n = normalize(dik);
	vec3 pay = pow(abs(n), vec3(4.0));
	pay /= pay.x + pay.y + pay.z;
	vec3 p = dunya * 0.38;
	float g = texture(desen, p.zy).r * pay.x + texture(desen, p.xz).r * pay.y + texture(desen, p.xy).r * pay.z;
	vec2 kx = texture(kabart, p.zy).rg - 0.5;
	vec2 ky = texture(kabart, p.xz).rg - 0.5;
	vec2 kz = texture(kabart, p.xy).rg - 0.5;
	vec3 k = vec3(0.0, -kx.y, kx.x) * pay.x + vec3(ky.x, 0.0, -ky.y) * pay.y + vec3(kz.x, -kz.y, 0.0) * pay.z;
	float katman = sin(dunya.y * 17.0 + g * 9.0) * 0.5 + 0.5;
	vec3 renk = pow(COLOR.rgb, vec3(2.2)) * mix(0.72, 1.28, smoothstep(0.2, 0.8, g));
	renk *= mix(0.72, 1.08, katman * (1.0 - pay.y) + pay.y);
	renk = mix(renk, vec3(0.05, 0.075, 0.025), smoothstep(0.45, 0.9, n.y + (g - 0.5) * 1.4) * 0.45);
	float islak = smoothstep(su_boyu + 0.45, su_boyu + 0.15, dunya.y + (g - 0.5) * 0.3);
	ALBEDO = renk * (1.0 - islak * 0.55);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + k * 1.1), 0.0)).xyz);
	ROUGHNESS = mix(0.95 - g * 0.25, 0.25, islak);
	SPECULAR = 0.35;
}
"""

## Fırat: akan kırışıklar, bakış açısına göre gök yansıması, kıyıda sığ su, taşların ardında köpük.
const SU := """
shader_type spatial;
uniform sampler2D desen : filter_linear_mipmap, repeat_enable;
uniform sampler2D kabart : filter_linear_mipmap, repeat_enable;
uniform vec3 ufuk : source_color;
uniform vec3 ust : source_color;
uniform vec3 isik_rengi : source_color;
uniform vec3 isiga;
uniform vec2 kiyi;
uniform vec3 taslar[6];
varying vec3 dunya;
void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = dunya.xz;
	float uzak = length(VERTEX);
	vec2 a = texture(kabart, p * vec2(0.05, 0.085) - vec2(TIME * 0.07, 0.0)).rg - 0.5;
	vec2 b = texture(kabart, p.yx * vec2(0.21, 0.15) - vec2(TIME * 0.03, TIME * 0.16)).rg - 0.5;
	vec2 dalga = (a * 0.75 + b * 0.55) / (1.0 + uzak * 0.02);
	vec3 n = normalize(vec3(dalga.x, 1.0, dalga.y));
	vec3 bakis = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float egim = 0.03 + 0.97 * pow(1.0 - clamp(dot(n, bakis), 0.0, 1.0), 4.0);
	vec3 r = reflect(-bakis, n);
	vec3 gok = mix(ufuk, ust, smoothstep(0.0, 0.55, abs(r.y)));
	// Karşı kıyının koyu yansıması.
	gok *= mix(0.6, 1.0, smoothstep(0.02, 0.16, abs(r.y)));
	float mesafe = min(kiyi.x - p.y, p.y - kiyi.y);
	float g = texture(desen, p * vec2(0.09, 0.3) - vec2(TIME * 0.16, 0.0)).r;
	float sig = smoothstep(4.5, 0.0, mesafe);
	vec3 su = mix(vec3(0.02, 0.085, 0.11), vec3(0.1, 0.085, 0.05), sig * 0.8);
	float kopuk = smoothstep(0.9, 0.2, mesafe + (g - 0.5) * 2.2 + sin(TIME * 1.1 + p.x * 0.4) * 0.15) * 0.6;
	for (int i = 0; i < 6; i++) {
		vec2 d = p - taslar[i].xy;
		float halka = smoothstep(1.75, 1.0, length(d));
		float iz = smoothstep(0.0, 1.0, d.x) * smoothstep(7.0, 1.0, d.x) * smoothstep(0.45 + d.x * 0.18, 0.0, abs(abs(d.y) - 0.55 - d.x * 0.14));
		kopuk = max(kopuk, max(halka, iz * 0.8) * smoothstep(0.36, 0.62, g));
	}
	kopuk = max(kopuk, smoothstep(0.78, 0.9, g) * 0.15);
	// Işığın suda kırılan pırıltısı.
	float piril = pow(max(dot(r, isiga), 0.0), 240.0) + pow(max(dot(r, isiga), 0.0), 24.0) * 0.12;
	ALBEDO = mix(su, vec3(0.62, 0.6, 0.56), kopuk);
	EMISSION = gok * egim * (1.0 - kopuk) * 0.9 + isik_rengi * piril * (1.0 - kopuk);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.6;
	SPECULAR = 0.1;
}
"""

const GOK := """
shader_type spatial;
render_mode unshaded, cull_disabled, skip_vertex_transform, fog_disabled, shadows_disabled;
uniform vec3 ufuk : source_color;
uniform vec3 ust : source_color;
uniform vec3 isik_rengi : source_color;
uniform vec3 isiga;
uniform float gun;
varying vec3 yon;
void vertex() {
	yon = VERTEX;
	VERTEX = (VIEW_MATRIX * vec4(VERTEX, 0.0)).xyz;
}
void fragment() {
	vec3 d = normalize(yon);
	vec3 renk = mix(ufuk, ust, smoothstep(0.03, 0.6, d.y));
	float a = max(dot(d, isiga), 0.0);
	renk += isik_rengi * (pow(a, 6.0) * 0.1 + pow(a, 60.0) * 0.22);
	renk = mix(renk, isik_rengi, smoothstep(0.9988, 0.9992, a) * 0.95);
	vec3 h = d * 95.0;
	vec3 hucre = floor(h);
	float sans = fract(sin(dot(hucre, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float yildiz = step(0.985, sans) * smoothstep(0.3, 0.05, length(fract(h) - 0.5));
	renk += vec3(yildiz * (1.0 - gun) * smoothstep(0.12, 0.4, d.y) * 0.7);
	ALBEDO = renk;
}
"""

const ALEV := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
varying float boy;
void vertex() {
	boy = VERTEX.y / 0.5 + 0.5;
	float faz = MODEL_MATRIX[3].x * 0.7 + TIME * 11.0;
	VERTEX.xz *= mix(1.15, 0.25, smoothstep(0.25, 1.0, boy));
	VERTEX.x += sin(faz + boy * 5.0) * 0.06 * boy;
	VERTEX.z += cos(faz * 0.8 + boy * 4.0) * 0.05 * boy;
	VERTEX.y *= 1.0 + 0.15 * sin(faz * 1.3);
}
void fragment() {
	float oz = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5) * (1.0 - boy * 0.6);
	ALBEDO = mix(vec3(2.6, 0.65, 0.08), vec3(4.0, 2.6, 0.9), oz);
}
"""
