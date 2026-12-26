extends "res://dunya/kale_ici/kale_ici.gd"
## 3. bölüm: surların üstü, açık hava. Haritadaki boşluk uçurumdur. Doğudaki merdiven sur dibindeki
## avluya iner; çıkış kapısı orada, yer seviyesindedir.
## Harita zindan ve kale içiyle aynı düzende; ek harfler:
##
##   u  tulum   a  3. anahtar (çıkış kapısının yanında, kuzeyindeki duvara asılı)   F  sancak
##
## Akış: kuledeki tulumu al -> merdivenden in -> kapının yanındaki anahtarı al (ara sahne) -> çanlar çalar,
## muhafızlar bağırıp doğrudan üstüne gelir -> hemen yanındaki kapıdan çık
## -> birinci şahıs kaçış başlar (dunya/kacis/firat.gd).

## Sur yolunun yerden yüksekliği.
const YUKSEK := 7.0
## Merdivenin başladığı ve bittiği sütunlar, avlunun kuzeyindeki yüksek surun satırı.
const INIS_BASI := 18.5
const INIS_SONU := 32.5
const SUR_SATIRI := 5
## Anahtarı alınca karakterin durup çevresine baktığı süre; çanlar bunun sonunda başlar.
const BAKINMA := 3.8
## Ara sahnede elin duvardaki anahtara vardığı an.
const ALMA_ANI := 0.85
## Anahtarın cebe girip gözden kaybolduğu an.
const CEBE_ATMA := 3.25
## Alarmda nöbetçiler: kılıktayken görüş uzaklığı ve yürüme hızının çarpanı.
const ALARM_GORUSU := 5.0
const ALARM_HIZI := 1.6
## Ara sahnede kameranın boyutu (küçük = yakın) ve siyah şeritlerin kalınlığı.
const ARA_SAHNE_KAMERASI := 3.2
const SERIT := 90.0
const KACIS := preload("res://dunya/kacis/firat.gd")

var _tulum: Tulum
var _tulum_var := false
var _anahtar_yeri := Vector3.ZERO
var _can := AudioStreamPlayer.new()
var _bagiris := AudioStreamPlayer.new()
var _alarm_suresi := -1.0
var _anahtar_alindi := false
var _asili_anahtar: Node3D
var _bekleyen_anahtar: Node3D
var _el: BoneAttachment3D


func _init() -> void:
	hucre_sonu = 0
	sarnic_sonu = 0
	cikis_anahtari = 3
	hedefler = [
		["Fırat için tulum lazım: kuledeki tulumu al", Vector2i(14, 15)],
		["Merdivenden in: son anahtar çıkış kapısının yanında asılı", Vector2i(37, 6)],
		["MUHAFIZLAR GELİYOR! Kapıdan kaç", Vector2i(39, 6)],
	]
	harita = [
		"                                      -..-",
		"                                      -..-",
		"                                      -..-",
		"----------                            -..-",
		"-f......F-                            -..-",
		"-........----------####################AA####",
		"-...........c....................f...a...f.F-",
		"-...........................................-",
		"-...cc......................................-",
		"-..........................................v-",
		"-........----..------------------...........-",
		"-F......f--c.....f-             -.k.......cc-",
		"---....----.......-             -...........-",
		"  -....-  -.......-             -fv.......f.-",
		"  -..k.-  -.......-             -------------",
		"  -....-  -...u...-",
		"  -c...-  -.......-",
		"  -....-  -.......-",
		"  -...f-  -f.....F-",
		"  -....-  ---------",
		"--++..++--",
		"-F......c-",
		"-..s.....-",
		"-........-",
		"-...P....-",
		"-........-",
		"-fv.....f-",
		"----------",
	]


func _ready() -> void:
	super()
	$Bitis.position = konum(39.5, 3.4) + Vector3.UP
	# Kapının arkasındaki geçidin ucu kapalı: tulumsuz geçen dünyanın dışına düşmesin.
	_engel(Vector3(6.0, 6.0, 1.0), konum(39.5, -1.0) + Vector3.UP * 2.0)
	_isik(konum(39.5, 3.4) + Vector3.UP * 2.0, Color(0.55, 0.72, 1.0), 2.5, 6.0)
	_can.stream = KACIS.can_sesi()
	_can.pitch_scale = KACIS.CAN_HIZI
	_can.volume_db = -6.0
	_bagiris.volume_db = 2.0
	add_child(_bagiris)
	add_child(_can)
	Olaylar.anahtar_alindi.connect(_anahtar_sayisi_degisti)
	Olaylar.oyun_bitti.connect(func(_kazandi: bool) -> void: _can.stop())


func basla() -> void:
	super()
	Olaylar.replik.emit("karissin")


## Zemin doğuya doğru merdivenle alçalır; bütün parçalar yerini buradan alır.
func konum(x: float, z: float) -> Vector3:
	return super(x, z) + Vector3.DOWN * YUKSEK * clampf((x - INIS_BASI) / (INIS_SONU - INIS_BASI), 0.0, 1.0)


func _zemin(x: int, z: int) -> void:
	if x < INIS_BASI or x > INIS_SONU:
		super(x, z)
		return
	for i in 2:
		_kutu(Vector3(0.52, 0.5, 1.0), konum(x - 0.25 + i * 0.5, z) + Vector3.DOWN * 0.25, "tas", 0.1)


func _engelleri_kur() -> void:
	for z in harita.size():
		var x := 0
		while x < harita[z].length():
			var bas := x
			while harf(x, z) in YUKSEKLIK:
				x += 1
			if x > bas:
				var orta := konum((bas + x - 1) / 2.0, z)
				orta.y = (CARPISMA_BOYU - YUKSEK) / 2.0
				_engel(Vector3(x - bas, CARPISMA_BOYU + YUKSEK, 1.0), orta)
			else:
				x += 1
	var derin := harita.size() + 4.0
	var z_orta := harita.size() / 2.0
	_engel(Vector3(INIS_BASI + 2.0, 0.4, derin), konum(INIS_BASI / 2.0 - 1.0, z_orta) + Vector3.DOWN * 0.2)
	_engel(Vector3(_en + 2.0 - INIS_SONU, 0.4, derin), konum((INIS_SONU + _en + 2.0) / 2.0, z_orta) + Vector3.DOWN * 0.2)
	# Basamaklar görünüş; ayak takılmasın diye çarpışma tek eğik düzlem.
	var egim := atan2(YUKSEK, INIS_SONU - INIS_BASI)
	_engel(Vector3(Vector2(INIS_SONU - INIS_BASI, YUKSEK).length(), 0.4, derin),
			konum((INIS_BASI + INIS_SONU) / 2.0, z_orta) + Vector3.DOWN * 0.2 / cos(egim), Basis(Vector3.BACK, -egim))


## Kapının üstü de surla aynı boyda kapanır.
func _kapi(x: int, z: int, tur: String) -> void:
	super(x, z, tur)
	var bas := 3.5
	var tepe := YUKSEK + 0.9
	while bas < tepe:
		var boy := minf(1.0, tepe - bas)
		for i in 2:
			_kutu(Vector3(0.97, boy - 0.03, 1.1), konum(x + i, z) + Vector3.UP * (bas + boy / 2.0), "duvar", 0.12)
		bas += boy


## 2. bölümün duvar süsleri bu haritaya uymaz.
func _susle() -> void:
	pass


## Bu bölümde kutu yok.
func _kutulari_yaz() -> void:
	pass


func _kare(x: int, z: int, tur: String) -> void:
	super(x, z, tur)
	var yer := konum(x, z)
	match tur:
		"u":
			_kutu(Vector3(1.0, 0.5, 1.3), yer + Vector3.UP * 0.25, "tahta")
			_engel(Vector3(1.0, 1.0, 1.3), yer + Vector3.UP * 0.5)
			_tulum = Tulum.new()
			_tulum.position = yer + Vector3.UP * 0.82
			add_child(_tulum)
			_isik(yer + Vector3.UP * 2.0, Color(1.0, 0.85, 0.5), 1.8, 4.5)
			_eylem("E: Tulumu al", yer, _tulumu_al)
		"a":
			_anahtar_yeri = yer
			_anahtari_as(konum(x, z - 0.42))
		"F":
			_silindir(0.05, 3.4, yer + Vector3.UP * 1.7, "tahta")
			for i in 4:
				_kutu(Vector3(0.3, 0.7 - i * 0.12, 0.04), yer + Vector3(0.2 + i * 0.3, 2.9, 0.03 * (i % 2)), "kilim")
			_engel(Vector3(0.4, 2.0, 0.4), yer + Vector3.UP)


func _tulumu_al(_oyuncu: Node3D) -> void:
	if _tulum_var:
		return
	_tulum_var = true
	_tulum.queue_free()
	# Anahtar ancak tulum alındıktan sonra alınabilir: yoksa kovalanırken kapıdan çıkılamaz.
	if _bekleyen_anahtar:
		add_child(_bekleyen_anahtar)
		_bekleyen_anahtar = null
	_hedefe_gec(1)
	Olaylar.replik.emit("tulum")
	Olaylar.ipucu.emit("Tulum sende. Şimdi merdivenden in: anahtar çıkış kapısının yanında.")


## 3. anahtar alınınca karakter durur, anahtara ve çevresine bakar; sonra çanlar çalar.
func _anahtar_sayisi_degisti(sayi: int) -> void:
	if sayi < 3 or _anahtar_alindi:
		return
	_anahtar_alindi = true
	var oyuncu := get_tree().get_first_node_in_group("oyuncu")
	if not oyuncu or not oyuncu.has_method("hareket_oynat"):
		_alarmi_baslat()
		return
	# Ara sahne: çan hemen çalar, kamera yüze yaklaşır, üstten ve alttan siyah şerit girer.
	_can.play()
	var eski_boyut: float = oyuncu.kamera_boyutu
	oyuncu.hareket_edebilir = false
	oyuncu.kamera_boyutu = ARA_SAHNE_KAMERASI
	oyuncu.kamera_kaymasi = Vector3.UP * 1.15
	var seritler := _seritleri_kur()
	# Karakter anahtarın önüne geçer, duvara döner; uzanır, alır, bakar, cebine atar.
	oyuncu.velocity = Vector3.ZERO
	oyuncu.global_position = Vector3(_anahtar_yeri.x, oyuncu.global_position.y, _anahtar_yeri.z + 0.28)
	if oyuncu.has_node("Model"):
		oyuncu.get_node("Model").rotation.y = 0.0
	oyuncu.hareket_oynat("anahtar_al")
	# El anahtara varınca anahtar ele geçer, cebe girerken kaybolur.
	var iskeletler: Array = oyuncu.find_children("*", "Skeleton3D", true, false)
	create_tween().tween_callback(func() -> void:
		if iskeletler.is_empty() or iskeletler[0].find_bone("hand_r") < 0:
			_asili_anahtar.queue_free()
			return
		_el = BoneAttachment3D.new()
		_el.bone_name = "hand_r"
		iskeletler[0].add_child(_el)
		_asili_anahtar.scale = Vector3.ONE * 0.7).set_delay(ALMA_ANI)
	create_tween().tween_callback(func() -> void:
		if is_instance_valid(_asili_anahtar):
			_asili_anahtar.queue_free()
		if is_instance_valid(_el):
			_el.queue_free()).set_delay(CEBE_ATMA)
	Olaylar.ipucu.emit("Son anahtar...")
	await get_tree().create_timer(BAKINMA).timeout
	if not is_inside_tree():
		return
	oyuncu.hareket_birak()
	oyuncu.kamera_boyutu = eski_boyut
	oyuncu.kamera_kaymasi = Vector3.ZERO
	var kapanis := create_tween()
	kapanis.tween_property(seritler, "offset:y", -SERIT, 0.4)
	kapanis.tween_callback(seritler.queue_free)
	oyuncu.hareket_edebilir = true
	_alarmi_baslat()


func _process(delta: float) -> void:
	super(delta)
	if is_instance_valid(_el) and is_instance_valid(_asili_anahtar):
		_asili_anahtar.global_position = _el.global_position + Vector3.DOWN * 0.2


## Anahtar, başlangıcın kuzeyindeki duvara çakılı bir çividen sarkar; dönmez.
func _anahtari_as(yer: Vector3) -> void:
	var anahtar := _koy(ANAHTAR, yer)
	anahtar.set_process(false)
	_bekleyen_anahtar = anahtar
	# Görsel anahtardan ayrılır: E'ye basınca değil, el ona varınca kaybolur.
	var gorsel: Node3D = anahtar.get_node("Gorsel")
	anahtar.remove_child(gorsel)
	add_child(gorsel)
	_asili_anahtar = gorsel
	gorsel.position = yer + Vector3(0.0, 1.05, -0.02)
	gorsel.rotation = Vector3.ZERO
	if gorsel.get_child_count() > 0:
		(gorsel.get_child(0) as Node3D).rotation_degrees = Vector3(0.0, 0.0, 180.0)
	_kutu(Vector3(0.05, 0.05, 0.12), yer + Vector3(0.0, 1.32, -0.03), "demir")
	remove_child(anahtar)
	_isik(yer + Vector3(0.0, 1.6, 0.6), Color(1.0, 0.85, 0.4), 1.6, 3.5)


## Ara sahnenin siyah şeritleri: ekranın üstünden ve altından içeri kayar.
func _seritleri_kur() -> CanvasLayer:
	var katman := CanvasLayer.new()
	katman.layer = 5
	add_child(katman)
	var boyut := get_viewport().get_visible_rect().size
	for ust in [true, false]:
		var serit := ColorRect.new()
		serit.color = Color.BLACK
		serit.size = Vector2(boyut.x, SERIT)
		serit.position = Vector2(0.0, 0.0 if ust else boyut.y - SERIT)
		katman.add_child(serit)
		serit.modulate.a = 0.0
		create_tween().tween_property(serit, "modulate:a", 1.0, 0.35)
	return katman


## Çanlar çalar; muhafızlar bağırır, hızlanır ve doğrudan oyuncunun üstüne gelir.
func _alarmi_baslat() -> void:
	_alarm_suresi = 0.0
	if not _can.playing:
		_can.play()
	for nobetci in _nobetciler:
		nobetci.kilikli_gorus = maxf(nobetci.kilikli_gorus, ALARM_GORUSU)
		nobetci.yurume_hizi *= ALARM_HIZI
		nobetci.kovala(_yol_bul)
	# Kaçış fark edildi: biri bağırır, az sonra kovalama bağırışı gelir.
	KACIS.bagir(_bagiris, ["dur_orada", "mahkum_kacti"])
	create_tween().tween_callback(func() -> void:
		KACIS.bagir(_bagiris, ["yakalayin_sunu", "bulun_onu", "kacirmayin"])).set_delay(4.0)
	_hedefe_gec(2)
	Olaylar.ipucu.emit("ÇANLAR! Muhafızlar üstüne geliyor: hemen yanındaki kapıdan çık!")


## Bu bölüm açık havada: kaya kütlesi yerine surların dış yüzü, aşağıda gece Harput.
func _kaya() -> void:
	for z in harita.size():
		for x in harita[z].length():
			if harf(x, z) == " ":
				continue
			for yon: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
				if harf(x + int(yon.x), z + int(yon.z)) == " ":
					_dis_yuz(konum(x, z), yon)
	var yuzey := SurfaceTool.new()
	yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
	_arazi(yuzey)
	yuzey.set_material(_boya)
	_gorsel(yuzey.commit(), Vector3.ZERO)


func _dis_yuz(yer: Vector3, yon: Vector3) -> void:
	var y := 0.0
	while y > -YUKSEK - yer.y - 0.5:
		var girinti := _zar.randf_range(0.0, 0.07)
		var boyut := Vector3(1.0, 0.94, 0.96) if yon.x > 0.0 else Vector3(0.96, 0.94, 1.0)
		var ton := _ton("duvar", 0.13).lerp(KARANLIK, clampf(-(yer.y + y) / YUKSEK, 0.0, 1.0) * 0.45)
		_kutu_ekle(_parca(yer), boyut, Transform3D(Basis(), yer + yon * girinti + Vector3.UP * (y - 0.5)), ton)
		y -= 1.0


## Surların dibindeki şehir: toprak zemin, düz damlı evler, ağaçlar.
func _arazi(yuzey: SurfaceTool) -> void:
	var otlar := [Color(0.13, 0.19, 0.17), Color(0.16, 0.2, 0.16), Color(0.19, 0.19, 0.16)]
	for z in range(-14, 16):
		for x in range(-14, 18):
			var kare := Vector3(x * 5.0, -YUKSEK - 0.35, z * 5.0)
			_kutu_ekle(yuzey, Vector3(5.0, 0.4, 5.0), Transform3D(Basis(), kare + Vector3.UP * _zar.randf_range(-0.3, 0.0)), otlar[_zar.randi() % 3])
			var sapma := Vector3(_zar.randf_range(-1.0, 1.0), 0.0, _zar.randf_range(-1.0, 1.0))
			if _surun_ustu(kare + sapma):
				continue
			var sans := _zar.randf()
			if sans < 0.2:
				_ev(yuzey, kare + sapma)
			elif sans < 0.5:
				_agac(yuzey, kare + sapma)


func _surun_ustu(yer: Vector3) -> bool:
	var kare := Vector2i(roundi(yer.x) + _baslangic.x, roundi(yer.z) + _baslangic.y)
	for dz in range(-3, 4):
		for dx in range(-3, 4):
			if harf(kare.x + dx, kare.y + dz) != " ":
				return true
	return false


func _ev(yuzey: SurfaceTool, yer: Vector3) -> void:
	var en := _zar.randf_range(2.6, 3.8)
	var boy := _zar.randf_range(1.8, 3.0)
	var kerpic := Color(0.36, 0.3, 0.25) * _zar.randf_range(0.85, 1.1)
	_kutu_ekle(yuzey, Vector3(en, boy, en), Transform3D(Basis(), yer + Vector3.UP * boy / 2.0), kerpic)
	_kutu_ekle(yuzey, Vector3(en + 0.4, 0.25, en + 0.4), Transform3D(Basis(), yer + Vector3.UP * boy), kerpic * 0.8)
	if _zar.randf() < 0.7:
		var isik := Color(1.0, 0.5, 0.12)
		_kutu_ekle(yuzey, Vector3(0.1, 0.55, 0.45), Transform3D(Basis(), yer + Vector3(en / 2.0, boy * 0.55, 0.5)), isik)
		_kutu_ekle(yuzey, Vector3(0.45, 0.55, 0.1), Transform3D(Basis(), yer + Vector3(-0.5, boy * 0.55, en / 2.0)), isik)


func _agac(yuzey: SurfaceTool, yer: Vector3) -> void:
	var boy := _zar.randf_range(1.6, 2.8)
	_kutu_ekle(yuzey, Vector3(0.25, 1.0, 0.25), Transform3D(Basis(), yer + Vector3.UP * 0.5), Color(0.22, 0.16, 0.12))
	var yesil := Color(0.12, 0.24, 0.18) * _zar.randf_range(0.8, 1.2)
	for i in 6:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 6.0) * boy * 0.42
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 6.0) * boy * 0.42
		_ucgen(yuzey, yer + Vector3.UP * (0.8 + boy), yer + b + Vector3.UP * 0.8, yer + a + Vector3.UP * 0.8, yesil)


## Alçak dış duvarların üstüne mazgal dişleri.
func _duvar(x: int, z: int, boy: float) -> void:
	if z == SUR_SATIRI and x > INIS_BASI:
		# Avlunun arkasındaki sur, tepesi sur yoluyla aynı hizada.
		boy = 0.9 - konum(x, z).y
	super(x, z, boy)
	if (boy < 1.0 or z == SUR_SATIRI) and (x + z) % 2 == 0:
		_kutu(Vector3(0.9, 0.6, 0.9), konum(x, z) + Vector3.UP * (boy + 0.3), "duvar", 0.08)


func _nobetcileri_koy() -> void:
	_nobetci("Burc", [
		{"yer": konum(2, 10), "bekle": 1.0, "bak": Vector3.FORWARD}, {"yer": konum(2, 5)},
		{"yer": konum(7, 5), "bekle": 1.0, "bak": Vector3.RIGHT}, {"yer": konum(7, 9.6)},
	])
	_nobetci("Kule", [
		{"yer": konum(12, 13), "bekle": 1.5, "bak": Vector3.FORWARD}, {"yer": konum(12, 17.5)},
		{"yer": konum(16.5, 17.5), "bekle": 1.5, "bak": Vector3.RIGHT}, {"yer": konum(16.5, 13)},
	])
	_nobetci("SurYolu", [
		{"yer": konum(18, 8), "bekle": 1.0, "bak": Vector3.LEFT}, {"yer": konum(11, 7.5), "bekle": 1.0, "bak": Vector3.RIGHT},
	])


func _bitise_girildi(govde: Node3D) -> void:
	if not govde.is_in_group("oyuncu"):
		return
	if not _tulum_var:
		Olaylar.ipucu.emit("Tulum olmadan Fırat geçilmez: kuledeki tulumu al.")
		return
	_bolume_gec.call_deferred(govde, "res://dunya/kacis/firat.tscn")
