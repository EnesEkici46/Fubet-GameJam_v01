extends "res://dunya/zindan/zindan.gd"
## 2. bölüm: gece, kalenin içi. Sirke burada yok, güç kedidir (dunya/kedi/kedi.gd).
## Harita ve parçalar zindanla aynı düzende; ek harfler:
##
##   K  kafesteki kedi   d  kedi deliği   m  mandal   G  mandalla açılan arka kapı (2 harf)
##   Q  kutu (üç tane, önünde notuyla)   N  kuralı anlatan not   B  konağın ön kapısı (alarmda açılır, 2 harf)   T  tezgâh   q  kuyu
##
## Akış: çarşı -> kilerdeki kediyi kurtar -> avlu kapısındaki nöbetçiyi miyavla oyala -> kediyi delikten
## yolla, arka kapıyı açsın -> doğru kutudaki 2. anahtar -> çıkıştaki nöbetçiyi oyala, merdiven.
## Yanlış kutuda çan çalar, nöbetçiler oyuncuyu yakalar.

const KUTU_NOTU := "Ey yabancı!\nAnahtar bu üç kutudan birinde.\nHer kutunun önünde bir not var.\nİkisi yalancı, yalnız biri doğru söyler.\nYanlış kutuyu açarsan çan çalar!"
## Oyuncu aynı görevde bu kadar saniye kalırsa yolu gösteren ok çıkar.
const OK_BEKLEME := 60.0
## Miyavı bu kadar metre yakındaki nöbetçiler duyar.
const DUYMA := 9.0
## Sıradaki görevler: sağ üstteki yazı ve yardım okunun götürdüğü harita karesi.
var hedefler := [
	["Kilerdeki kafesten kediyi kurtar", Vector2i(33, 29)],
	["Avlu kapısındaki nöbetçiyi oyala: sol tıkla kediyi başka yere yolla", Vector2i(19, 26)],
	["Konağın arka kapısı sürgülü: kediyi delikten mandala yolla", Vector2i(4, 21)],
	["Konağın girişindeki notu oku", Vector2i(4, 17)],
	["Kutuların önündeki notları oku, doğru kutuyu bul", Vector2i(5, 13)],
	["Anahtarı al, çıkıştaki nöbetçiyi oyalayıp kaç", Vector2i(28, 8)],
]
const MANDAL_YAKINI := 1.6
## Konağın içi, harita kareleriyle.
const KONAK := Rect2i(1, 8, 11, 12)
const AVLU_SONU := 24
const GENIS := {
	"T": [Vector2i.LEFT, Vector2i.RIGHT],
	"M": [Vector2i.LEFT, Vector2i.RIGHT, Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)],
	"q": [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN],
	"S": [Vector2i.DOWN],
	"Q": [Vector2i(0, 3)],
}

var cikis_anahtari := 2
## Duvara asılan, çarpışmasız süsler: model, harita karesi, duvarın yönü, yükseklik, ölçek.
## Kamera yalnız üst (UP) ve sol (LEFT) duvarların yüzünü görür.
const DUVAR_SUSLERI := [
	# Konak
	["banner_red", Vector2(3.5, 8), Vector2i.UP, 0.1, 0.6], ["banner_red", Vector2(6.5, 8), Vector2i.UP, 0.1, 0.6],
	["sword_shield", Vector2(5, 8), Vector2i.UP, 1.6, 0.42], ["shelves", Vector2(10, 8), Vector2i.UP, 0.1, 0.65],
	["banner_red", Vector2(1, 9), Vector2i.LEFT, 0.1, 0.6], ["shelves", Vector2(1, 13.5), Vector2i.LEFT, 0.1, 0.65],
	["sword_shield", Vector2(1, 15.3), Vector2i.LEFT, 1.4, 0.4], ["banner_red", Vector2(1, 18.6), Vector2i.LEFT, 0.1, 0.6],
	# Avlu
	["banner_red", Vector2(15, 8), Vector2i.UP, 0.1, 0.6], ["sword_shield", Vector2(16.5, 8), Vector2i.UP, 1.4, 0.42],
	["banner_red", Vector2(21, 8), Vector2i.UP, 0.1, 0.6], ["banner_red", Vector2(26.3, 8), Vector2i.UP, 0.1, 0.6],
	["banner_red", Vector2(30.7, 8), Vector2i.UP, 0.1, 0.6], ["sword_shield", Vector2(34.5, 8), Vector2i.UP, 1.4, 0.42],
	["banner_red", Vector2(13, 15), Vector2i.LEFT, 0.0, 0.42], ["banner_red", Vector2(13, 19), Vector2i.LEFT, 0.0, 0.42],
	["banner_red", Vector2(1.3, 21), Vector2i.UP, 0.0, 0.42], ["banner_red", Vector2(6, 21), Vector2i.UP, 0.0, 0.42],
	["sword_shield", Vector2(11.4, 21), Vector2i.UP, 0.85, 0.36], ["banner_red", Vector2(1, 22.5), Vector2i.LEFT, 0.1, 0.6],
	# Çarşı
	["banner_red", Vector2(4, 26), Vector2i.UP, 0.0, 0.42], ["shelves", Vector2(6.5, 26), Vector2i.UP, 0.0, 0.5],
	["banner_red", Vector2(12.5, 26), Vector2i.UP, 0.0, 0.42], ["banner_red", Vector2(18, 26), Vector2i.UP, 0.0, 0.42],
	["banner_red", Vector2(21.4, 26), Vector2i.UP, 0.0, 0.42], ["banner_red", Vector2(1, 30.5), Vector2i.LEFT, 0.1, 0.6],
	["shelves", Vector2(1, 34), Vector2i.LEFT, 0.1, 0.65], ["banner_red", Vector2(1, 36.5), Vector2i.LEFT, 0.1, 0.6],
	# Kiler
	["shelves", Vector2(32, 26), Vector2i.UP, 0.0, 0.5], ["shelves", Vector2(34, 26), Vector2i.UP, 0.0, 0.5],
	["keyring_hanging", Vector2(27.5, 26), Vector2i.UP, 1.2, 0.6], ["shelves", Vector2(27, 28), Vector2i.LEFT, 0.0, 0.5],
	["shelves", Vector2(27, 34), Vector2i.LEFT, 0.0, 0.5],
]
## Modelin arka yüzünün kendi sıfır noktasına uzaklığı; duvara tam yaslansın diye.
const MODEL_ARKASI := {"banner_red": 0.38, "shelves": 0.25, "sword_shield": -0.08, "keyring_hanging": -0.16}
## Rafların iki tahtasındaki eşyalar: model, rafa göre yer, rafa göre ölçek.
const RAF_ESYALARI := [
	["bottle_a_green", Vector3(-0.6, 1.2, 0.5), 0.9], ["plate_food_b", Vector3(0.35, 1.2, 0.55), 0.6],
	["bottle_c_green", Vector3(-0.35, 2.7, 0.5), 0.75], ["bottle_a_brown", Vector3(0.55, 2.7, 0.5), 0.9],
]
## Tezgâhların üstündeki mallar; sırayla dağıtılır.
const MALLAR := [
	["plate_food_a", "bottle_a_brown", "plate_food_b", "bottle_b_green", "plate_food_a"],
	["bottle_a_green", "bottle_b_green", "bottle_c_green", "bottle_a_brown", "bottle_c_green"],
	["box_small", "coin_stack_small", "candle_triple", "box_small", "plate"],
]

var _tezgah_sayisi := 0
var _kedi: Kedi
var _kapak := Node3D.new()
var _kol := Node3D.new()
var _mandal_yeri := Vector3.ZERO
var _arka_kapi: Node3D
var _arka_engel: CollisionShape3D
var _arka_acik := false
var _alarmda := false
var _kutu_acildi := false
var _yol_izgarasi := AStarGrid2D.new()
## Kedinin yolu: nöbetçininkine ek olarak delikten geçer.
var _kedi_izgarasi := AStarGrid2D.new()
var _nobetciler: Array[Nobetci] = []
var _kutular: Array[Dictionary] = []
var _on_kapi: Node3D
var _hedef := 0
var _hedef_suresi := 0.0
var _hedef_yazisi := GorevKagidi.new()
var _ok := MeshInstance3D.new()


func _init() -> void:
	hucre_sonu = 0
	sarnic_sonu = 0
	harita = [
		"                           ####",
		"                           #^^#",
		"                           #^^#",
		"                           #^^#",
		"                           #^^#",
		"                           #^^#",
		"                           #^^#",
		"############################AA########",
		"#...........-.....t.....t.......t....-",
		"#.Q..Q..Q...-t.......................-",
		"#...........-......................f.-",
		"#t..........-.v......................-",
		"#...........B............k.......c...-",
		"#...........B....o................c..-",
		"#...........+..............o.........-",
		"#....M......+.........q..............-",
		"#.h......h..+...................k....-",
		"#t.N..m...S.+t.........b.............-",
		"#...........+.................cc.....-",
		"#...........+........................-",
		"+++GG++++d+++........................-",
		"#.......t........o......cc...........-",
		"#..........r......................v..-",
		"#.............f....................f.-",
		"#cc..................................-",
		"+++++++++++++++++++..+++++++++++++++++",
		"#........t......t......t..+..vt.....c-",
		"#t........................+..........-",
		"#.........................+......K...-",
		"#..T....k.................+.......s..-",
		"#...............T.........O..s......v-",
		"#........####v............O.........v-",
		"#........####c............+..........-",
		"#..T....v####.....####..T.+.....s..b.-",
		"#................c####....+..........-",
		"#......s..........####v...+c.......f.-",
		"#..............T..........+cc........-",
		"#.........................++++++++++++",
		"#.....P....k.........................-",
		"#.f.....................f......T.....-",
		"#..................................f.-",
		"--------------------------------------",
	]


func _ready() -> void:
	super()
	_susle()
	$SirkeGucu.set_process_unhandled_input(false)
	_kutulari_yaz()
	_izgarayi_kur(_yol_izgarasi, ".PskytOGr")
	_izgarayi_kur(_kedi_izgarasi, ".PskytOdr")
	_hedefi_kur()


## Zindandan geçilince çağrılır; oyun zaten sürdüğü için `oyun_basladi` yeniden gelmez.
func basla() -> void:
	for nobetci in _nobetciler:
		nobetci.basla()
	Olaylar.replik.emit("kedi_istegi")


## Duvar süsleri ve konağın sıcak ışığı. Hepsi görünüş; çarpışma ve yol ızgarası değişmez.
func _susle() -> void:
	for sus: Array in DUVAR_SUSLERI:
		var yon := Vector3(sus[2].x, 0.0, sus[2].y)
		var geri: float = 0.43 + MODEL_ARKASI[sus[0]] * sus[4]
		var model := _model(sus[0], konum(sus[1].x, sus[1].y) + yon * geri + Vector3.UP * sus[3], sus[4], atan2(-yon.x, -yon.z))
		if sus[0] == "shelves":
			for i in RAF_ESYALARI.size():
				var esya: Array = RAF_ESYALARI[i]
				_model(esya[0], model.transform * esya[1], esya[2] * sus[4], i * 0.9)
	_isik(konum(6, 10.5) + Vector3.UP * 2.4, Color(1.0, 0.72, 0.4), 1.6, 6.5)


## Zindandakiyle aynı çarpışmalı ama konağa yakışan eşyalar. Çizdiyse true döner.
func _esya(x: int, z: int, tur: String) -> bool:
	if tur not in "cvh":
		return false
	_zemin(x, z)
	var yer := konum(x, z)
	var sira := x + z * 2
	match tur:
		"c":
			var secim: Array = [["crates_stacked", 0.42], ["box_large", 0.52], ["trunk_medium_a", 0.88], ["barrel_small_stack", 0.48]][sira % 4]
			_model(secim[0], yer, secim[1], _zar.randf_range(-0.12, 0.12))
			_engel(Vector3(0.8, 1.0, 0.8), yer + Vector3.UP * 0.5)
		"v":
			if sira % 2:
				_model("keg", yer, 0.45, PI / 4.0)
			else:
				_model("barrel_large", yer, 0.45, _zar.randf_range(0.0, TAU))
				_model("bottle_a_green", yer + Vector3(0.1, 0.9, 0.0), 0.4)
				_model("candle_lit", yer + Vector3(-0.15, 0.9, 0.1), 0.4)
			_engel(Vector3(0.8, 1.0, 0.8), yer + Vector3.UP * 0.5)
		"h":
			_model("chair", yer, 0.68, 0.6 if x < 6 else -0.6)
			_engel(Vector3(0.5, 1.0, 0.5), yer + Vector3.UP * 0.5)
	return true


## Konağın yemek masası: donanmış uzun masa, iki sandalye, altında kilim.
func _masa(yer: Vector3) -> void:
	for i in 6:
		_kutu(Vector3(0.6, 0.02, 2.6), yer + Vector3(-1.5 + i * 0.6, 0.02, 0.25), "kilim" if i % 2 else "saman", 0.03)
	_model("table_long", yer, 1.0, PI / 2.0).scale = Vector3(0.55, 0.86, 0.6)
	for i: float in [-0.6, 0.6]:
		_model("chair", yer + Vector3(i, 0.0, 0.78), 0.68, PI)
	_engel(Vector3(2.4, 1.0, 1.7), yer + Vector3(0.0, 0.5, 0.25))
	_model("candle_triple", yer + Vector3(0.0, 0.86, -0.15), 0.5)
	_isik(yer + Vector3(0.0, 1.9, 0.3), Color(1.0, 0.75, 0.4), 1.4, 4.0)
	_model("plate_food_a", yer + Vector3(-0.75, 0.86, 0.15), 0.45)
	_model("plate_food_b", yer + Vector3(0.65, 0.86, 0.2), 0.45, 0.8)
	_model("bottle_a_brown", yer + Vector3(0.35, 0.86, -0.3), 0.45)
	_model("bottle_b_green", yer + Vector3(-0.35, 0.86, -0.3), 0.4)
	_model("coin_stack_small", yer + Vector3(1.0, 0.86, -0.25), 0.3)


func _kare(x: int, z: int, tur: String) -> void:
	if _esya(x, z, tur):
		return
	super(x, z, tur)
	var yer := konum(x, z)
	match tur:
		"Q": _sandik(yer)
		"K": _kafesi_kur(yer)
		"N":
			_kursu(yer)
			_etiket("Not", yer + Vector3.UP * 1.5)
			_isik(yer + Vector3.UP * 1.8, Color(1.0, 0.9, 0.6), 1.6, 4.0)
			_eylem("E: Notu oku", yer, func(_o: Node3D) -> void:
				$Kagit.goster(KUTU_NOTU)
				Olaylar.replik.emit("kahya")
				if _arka_acik:
					_hedefe_gec(4))
		"d": _delik(yer)
		"m":
			_mandal_yeri = yer
			_mandali_kur(yer)
			_isik(yer + Vector3.UP * 1.4, Color(1.0, 0.9, 0.4), 1.6, 3.5)
			_etiket("Mandal", yer + Vector3.UP * 1.4)
		"G":
			if harf(x - 1, z) != "G":
				_arka_kapiyi_kur(x, z)
		"B":
			if harf(x, z - 1) != "B":
				_konak_kapisi(x, z)
		"T": _tezgah(yer)
		"q":
			_silindir(1.0, 0.8, yer + Vector3.UP * 0.4, "duvar")
			_silindir(0.75, 0.04, yer + Vector3.UP * 0.82, "demir")
			for i: float in [-0.9, 0.9]:
				_kutu(Vector3(0.12, 2.0, 0.12), yer + Vector3(i, 1.0, 0.0), "tahta")
			_kutu(Vector3(2.0, 0.12, 0.12), yer + Vector3.UP * 2.0, "tahta")
			_engel(Vector3(1.8, 1.4, 1.8), yer + Vector3.UP * 0.7)


func _etiket(metin: String, yer: Vector3) -> void:
	var yazi := Label3D.new()
	yazi.text = metin
	yazi.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	yazi.no_depth_test = true
	yazi.font_size = 72
	yazi.outline_size = 18
	yazi.position = yer
	add_child(yazi)


const PIRINC := Color("e6aa50")
const CEVIZ := Color("80452a")
const CELIK := Color("46505a")


func _mandali_kur(yer: Vector3) -> void:
	var direk := Node3D.new()
	add_child(direk)
	direk.position = yer
	Kedi._kutu(direk, Vector3(0.65, 0.12, 0.48), Vector3.UP * 0.06, CELIK)
	Kedi._kutu(direk, Vector3(0.32, 0.75, 0.22), Vector3.UP * 0.42, CEVIZ)
	for y in [0.18, 0.6, 0.78]:
		Kedi._kutu(direk, Vector3(0.36, 0.07, 0.26), Vector3.UP * y, PIRINC)
	direk.add_child(_kol)
	_kol.position = Vector3(0, 0.55, 0.13)
	_kol.rotation.x = -0.65
	Kedi._kutu(_kol, Vector3(0.45, 0.14, 0.14), Vector3.ZERO, CELIK)
	Kedi._kutu(_kol, Vector3(0.08, 0.08, 0.38), Vector3.BACK * 0.19, PIRINC)
	Kedi._kutu(_kol, Vector3(0.48, 0.12, 0.13), Vector3.BACK * 0.38, Color("bd3923"))
	for x in [-0.23, 0.23]:
		Kedi._kutu(_kol, Vector3(0.06, 0.15, 0.16), Vector3(x, 0, 0.38), PIRINC)


func _kafesi_kur(yer: Vector3) -> void:
	var kafes := Node3D.new()
	kafes.position = yer
	add_child(kafes)
	Kedi._kutu(kafes, Vector3(1.16, 0.09, 1.16), Vector3.UP * 0.045, CEVIZ)
	Kedi._kutu(kafes, Vector3(0.94, 0.03, 0.94), Vector3.UP * 0.105, Color("a45835"))
	for yan in [-0.52, 0.52]:
		for y in [0.13, 1.04]:
			Kedi._kutu(kafes, Vector3(1.12, 0.07, 0.07), Vector3(0, y, yan), CEVIZ)
			Kedi._kutu(kafes, Vector3(0.07, 0.07, 1.12), Vector3(yan, y, 0), CEVIZ)
		for z in [-0.52, 0.52]:
			Kedi._kutu(kafes, Vector3(0.08, 1, 0.08), Vector3(yan, 0.57, z), CELIK)
			for y in [0.15, 1.05]:
				Kedi._kutu(kafes, Vector3(0.11, 0.11, 0.11), Vector3(yan, y, z), PIRINC)
		for z in [-0.32, -0.11, 0.11, 0.32]:
			Kedi._kutu(kafes, Vector3(0.035, 0.88, 0.035), Vector3(yan, 0.59, z), CELIK)
	kafes.add_child(_kapak)
	_kapak.position = Vector3(-0.47, 0, 0.52)
	for y in [0.2, 0.98]:
		Kedi._kutu(_kapak, Vector3(0.94, 0.055, 0.05), Vector3(0.47, y, 0), CELIK)
		Kedi._kutu(_kapak, Vector3(0.09, 0.14, 0.09), Vector3(0, y, 0), PIRINC)
	for x in [-0.44, -0.22, 0.0, 0.22, 0.44]:
		Kedi._kutu(kafes, Vector3(0.03, 0.88, 0.03), Vector3(x, 0.59, -0.52), CELIK)
		Kedi._kutu(kafes, Vector3(0.03, 0.03, 1.04), Vector3(x, 1.04, 0), CELIK)
		Kedi._kutu(_kapak, Vector3(0.03, 0.78, 0.03), Vector3(x + 0.47, 0.59, 0), CELIK)
	Kedi._kutu(_kapak, Vector3(0.16, 0.18, 0.08), Vector3(0.87, 0.59, 0), PIRINC)
	Kedi._kutu(_kapak, Vector3(0.035, 0.07, 0.02), Vector3(0.87, 0.59, 0.045), RENK.demir)
	_kedi = Kedi.new()
	_kedi.position = yer + Vector3.UP * 0.12
	_kedi.yol_bul = _kedi_yolu
	_kedi.miyavladi.connect(_miyavlandi)
	add_child(_kedi)
	_kedi.kafeste_bekle()
	_engel(Vector3(1.0, 1.2, 1.0), yer + Vector3.UP * 0.6)
	_isik(yer + Vector3.UP * 1.8, Color(1.0, 0.85, 0.5), 1.6, 4.0)
	_eylem("E: Kediyi kurtar", yer, _kediyi_kurtar)


func _kediyi_kurtar(_oyuncu: Node3D) -> void:
	if _kedi.acik:
		return
	_kedi.acik = true
	var acilis := create_tween().set_trans(Tween.TRANS_SINE)
	acilis.tween_property(_kapak, "rotation:y", -1.85, 0.38)
	await acilis.finished
	await _kedi.kafesten_cik()
	Olaylar.replik.emit("sut_var_mi")
	_hedefe_gec(1)
	Olaylar.ipucu.emit("Sol tık: kedi oraya koşup miyavlar. Nöbetçiler sese gider.")


## Arka kapı kapalıyken konağın içine yollanan kedi, nereye tıklanırsa tıklansın mandala gider.
func _kedi_yolu(nereden: Vector3, nereye: Vector3) -> PackedVector3Array:
	if not _arka_acik and KONAK.has_point(_kare_no(nereye)):
		nereye = _mandal_yeri + Vector3.BACK
	return _yol_bul(nereden, nereye, _kedi_izgarasi)


func _miyavlandi(yer: Vector3) -> void:
	if not _arka_acik and yer.distance_to(_mandal_yeri) < MANDAL_YAKINI:
		_kedi.mandali_indir(_kol, _arka_kapiyi_ac)
		return
	for nobetci in _nobetciler:
		if nobetci.position.distance_to(yer) < DUYMA:
			nobetci.merak(yer, _yol_bul)


## Duvarın dibindeki delik: yalnız kedi geçer.
func _delik(yer: Vector3) -> void:
	_kutu(Vector3(1.0, 0.8, 1.0), yer + Vector3.UP * 1.1, "duvar")
	for i: float in [-0.4, 0.4]:
		_kutu(Vector3(0.2, 0.7, 1.0), yer + Vector3(i, 0.35, 0.0), "duvar")
	_engel(Vector3(1.0, CARPISMA_BOYU, 1.0), yer + Vector3.UP * CARPISMA_BOYU / 2.0)
	_etiket("Delik", yer + Vector3(0.0, 1.0, 0.8))


func _arka_kapiyi_kur(x: int, z: int) -> void:
	_arka_kapi = _kanat(konum(x - 0.5, z), Vector3(2.0, 1.5, 0.2), Vector3(1.0, 0.75, 0.0))
	_arka_engel = _engel(Vector3(2.0, CARPISMA_BOYU, 0.5), konum(x + 0.5, z) + Vector3.UP * CARPISMA_BOYU / 2.0)
	_eylem("E: Kapıyı dene", konum(x + 0.5, z + 0.6), func(_o: Node3D) -> void:
		if not _arka_acik:
			Olaylar.replik.emit("delik")
			Olaylar.ipucu.emit("Kapı içeriden sürgülü. Yandaki delikten ancak bir kedi geçer."))


func _arka_kapiyi_ac() -> void:
	_arka_acik = true
	_arka_engel.set_deferred("disabled", true)
	create_tween().tween_property(_arka_kapi, "rotation:y", deg_to_rad(100.0), 0.5)
	for x in [3, 4]:
		_kedi_izgarasi.set_point_solid(Vector2i(x, 20), false)
	Olaylar.ipucu.emit("Kedi mandalı açtı!")
	Olaylar.replik.emit("ben_actim")
	_hedefe_gec(3)


## Menteşesi `yer` noktasında duran tahta kapı kanadı.
func _kanat(yer: Vector3, boyut: Vector3, sapma: Vector3) -> Node3D:
	var mentese := Node3D.new()
	mentese.position = yer
	add_child(mentese)
	Kedi._kutu(mentese, boyut, sapma, RENK.tahta)
	# İki demir kuşak.
	for y: float in [0.25, 0.75]:
		Kedi._kutu(mentese, Vector3(boyut.x + 0.03, 0.12, boyut.z + 0.03), Vector3(sapma.x, boyut.y * y, sapma.z), RENK.demir)
	return mentese


func _konak_kapisi(x: int, z: int) -> void:
	_on_kapi = _kanat(konum(x, z - 0.5), Vector3(0.2, 1.7, 2.0), Vector3(0.0, 0.85, 1.0))
	_engel(Vector3(0.5, CARPISMA_BOYU, 2.0), konum(x, z + 0.5) + Vector3.UP * CARPISMA_BOYU / 2.0)
	_kutu(Vector3(1.0, 0.3, 2.2), konum(x, z + 0.5) + Vector3.UP * 1.85, "duvar")


func _tezgah(yer: Vector3) -> void:
	_model("table_long", yer, 1.0, PI / 2.0).scale = Vector3(0.48, 0.9, 0.64)
	var mallar: Array = MALLAR[_tezgah_sayisi % MALLAR.size()]
	_tezgah_sayisi += 1
	for i: float in [-1.2, 1.2]:
		_kutu(Vector3(0.1, 2.0, 0.1), yer + Vector3(i, 1.0, -0.4), "tahta")
	for i in 5:
		_kutu(Vector3(0.52, 0.06, 1.3), yer + Vector3(-1.04 + i * 0.52, 2.0, 0.0), "toprak" if i % 2 else "kumas", 0.05, Basis(Vector3.RIGHT, 0.2))
		_model(mallar[i], yer + Vector3(-1.0 + i * 0.5, 0.9, 0.2), 0.3 if mallar[i] == "box_small" else 0.45, i * 0.7)
	_engel(Vector3(2.6, 1.7, 1.0), yer + Vector3.UP * 0.85)


## Üstünde not ve mum duran küçük masa.
func _kursu(yer: Vector3) -> void:
	_model("table_small", yer).scale = Vector3(0.75, 0.75, 0.6)
	var egim := Basis(Vector3.RIGHT, 0.25)
	_kutu(Vector3(0.46, 0.03, 0.44), yer + Vector3(-0.08, 0.82, 0.0), "mum", 0.0, egim)
	for i in 3:
		_kutu(Vector3(0.32 - i * 0.06, 0.02, 0.03), yer + Vector3(-0.08, 0.84, 0.0) + egim * Vector3(0.0, 0.0, -0.12 + i * 0.11), "demir", 0.0, egim)
	_model("candle_lit", yer + Vector3(0.26, 0.75, -0.15), 0.35)
	_engel(Vector3(0.6, 1.0, 0.5), yer + Vector3.UP * 0.5)


func _sandik(yer: Vector3) -> void:
	var sandik := _model("chest", yer, 0.7)
	_engel(Vector3(1.1, 1.0, 0.7), yer + Vector3.UP * 0.5)
	# Kapağın menteşesi kendi sıfır noktasında; açılırken x ekseninde döner.
	var kapak: Node3D = sandik.find_child("chest_lid", true, false)
	var no := _kutular.size() + 1
	var not_yeri := yer + Vector3.BACK * 3.0
	_kursu(not_yeri)
	# Kutuyla notun altına kilim.
	for i in 6:
		_kutu(Vector3(1.7, 0.02, 0.6), yer + Vector3(0.0, 0.02, 0.2 + i * 0.6), "kilim" if i % 2 else "saman", 0.03)
	_eylem("E: %d. kutunun notunu oku" % no, not_yeri, func(_o: Node3D) -> void: _notu_oku(no))
	var ad := Label3D.new()
	ad.text = str(no)
	ad.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ad.no_depth_test = true
	ad.font_size = 80
	ad.outline_size = 20
	ad.position = yer + Vector3.UP * 1.5
	add_child(ad)
	var eylem := Eylem.yap("E: %d. kutuyu aç" % no, func(_o: Node3D) -> void: _kutuyu_ac(no), 0.5)
	eylem.position = yer
	add_child(eylem)
	_kutular.append({"yer": yer, "kapak": kapak, "eylem": eylem, "anahtarli": false, "yazi": ""})


## Okunan not, kutunun açma yazısında da görünür; oyuncu hepsini ezberlemek zorunda kalmasın.
func _notu_oku(no: int) -> void:
	var kutu := _kutular[no - 1]
	$Kagit.goster("%d. KUTU\n\n\"%s\"" % [no, kutu.yazi])
	kutu.eylem.ipucu = "E: %d. kutuyu aç     (notu: \"%s\")" % [no, kutu.yazi]


## Yazılar öyle kurulur ki yalnız biri doğru olsun ve tek çözüm çıksın. Anahtar hep 2. kutudadır
## (tanıtımda şaşırmamak için); diğer iki yazının yeri her oyunda karışır.
func _kutulari_yaz() -> void:
	var digerleri := [1, 3]
	digerleri.shuffle()
	var sira := [2, digerleri[0], digerleri[1]]
	var yazilar := {
		sira[0]: "Anahtar bende değil.",
		sira[1]: "Anahtar bende değil.",
		sira[2]: "Anahtar %d. kutuda." % sira[1],
	}
	_kutular[sira[0] - 1].anahtarli = true
	for no: int in yazilar:
		_kutular[no - 1].yazi = yazilar[no]


func _kutuyu_ac(no: int) -> void:
	if _alarmda or _kutu_acildi:
		return
	var kutu := _kutular[no - 1]
	create_tween().tween_property(kutu.kapak, "rotation:x", -1.9, 0.4)
	if not kutu.anahtarli:
		_alarm_ver()
		return
	_kutu_acildi = true
	_hedefe_gec(5)
	for k in _kutular:
		k.eylem.etkin = false
	var anahtar := _koy(ANAHTAR, kutu.yer + Vector3.BACK * 1.05)
	anahtar.yere_koy()
	anahtar.etkin = false
	var gorsel: Node3D = anahtar.get_node("Gorsel")
	var zemin := gorsel.position.y
	gorsel.position = Vector3(0, 0.8, -0.75)
	var dusus := create_tween()
	dusus.tween_interval(0.25)
	dusus.tween_property(gorsel, "position:z", 0.0, 0.42)
	dusus.parallel().tween_property(gorsel, "position:y", zemin, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	dusus.tween_property(anahtar, "etkin", true, 0.0)
	_isik(kutu.yer + Vector3.UP * 1.6, Color(1.0, 0.85, 0.4), 1.4, 4.0)


func _alarm_ver() -> void:
	_alarmda = true
	_hedef_yazisi.text = "GÖREV\nKaç!"
	_ok.visible = false
	for z in [12, 13]:
		_yol_izgarasi.set_point_solid(Vector2i(12, z), false)
	for k in _kutular:
		k.eylem.etkin = false
	Olaylar.ipucu.emit("ALARM! Yanlış kutu!")
	Olaylar.replik.emit("can_caldi")
	var ses := AudioStreamPlayer.new()
	ses.stream = _can_sesi()
	add_child(ses)
	ses.play()
	create_tween().tween_property(_on_kapi, "rotation:y", deg_to_rad(100.0), 0.4)
	for nobetci in _nobetciler:
		nobetci.kovala(_yol_bul)


## Kodla üretilen çan sesi; dışarıdan ses dosyası gerekmez.
func _can_sesi() -> AudioStreamWAV:
	var hiz := 22050
	var veri := PackedByteArray()
	veri.resize(hiz * 2 * 3)
	for i in hiz * 3:
		var t := fmod(float(i) / hiz, 0.6)
		var d := exp(-t * 5.0) * (sin(TAU * 620.0 * t) + 0.6 * sin(TAU * 1490.0 * t) + 0.3 * sin(TAU * 2310.0 * t))
		veri.encode_s16(i * 2, int(clampf(d * 0.35, -1.0, 1.0) * 32000.0))
	var ses := AudioStreamWAV.new()
	ses.format = AudioStreamWAV.FORMAT_16_BITS
	ses.mix_rate = hiz
	ses.data = veri
	return ses


func _izgarayi_kur(izgara: AStarGrid2D, acik: String) -> void:
	izgara.region = Rect2i(0, 0, _en, harita.size())
	izgara.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	izgara.update()
	for z in harita.size():
		for x in _en:
			izgara.set_point_solid(Vector2i(x, z), not harf(x, z) in acik)
	# Bir kareden büyük eşyalar komşu kareleri de kapatır.
	for z in harita.size():
		for x in _en:
			for yan: Vector2i in GENIS.get(harf(x, z), []):
				izgara.set_point_solid(Vector2i(x, z) + yan)


func _kare_no(yer: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(yer.x) + _baslangic.x, 0, _en - 1), clampi(roundi(yer.z) + _baslangic.y, 0, harita.size() - 1))


func _yol_bul(nereden: Vector3, nereye: Vector3, izgara := _yol_izgarasi) -> PackedVector3Array:
	var yol := PackedVector3Array()
	var bas := _kare_no(nereden)
	# Eşyaya yaslanınca kapalı karede kalınır; yol en yakın açık kareden başlasın.
	if izgara.is_point_solid(bas):
		var en_yakin := INF
		var orta := bas
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var kare := orta + Vector2i(dx, dz)
				var uzaklik := konum(kare.x, kare.y).distance_to(nereden)
				if izgara.is_in_boundsv(kare) and not izgara.is_point_solid(kare) and uzaklik < en_yakin:
					en_yakin = uzaklik
					bas = kare
		yol.append(konum(bas.x, bas.y))
	for kare in izgara.get_id_path(bas, _kare_no(nereye), true).slice(1):
		yol.append(konum(kare.x, kare.y))
	return yol


func _kapi(x: int, z: int, tur: String) -> void:
	super(x, z, tur)
	if tur == "A":
		for cocuk in get_children():
			if "gereken_anahtar" in cocuk:
				cocuk.gereken_anahtar = cikis_anahtari


func _nobetcileri_koy() -> void:
	# Kılık zindandan gelir, burada sıfırlanmaz. Kapıdakiler kılığa kolay kanmaz.
	_nobetci("Carsi", [
		{"yer": konum(10, 28), "bekle": 2.0, "bak": Vector3.RIGHT}, {"yer": konum(23, 28)},
		{"yer": konum(23, 37), "bekle": 1.0, "bak": Vector3.LEFT}, {"yer": konum(14, 38)}, {"yer": konum(14, 28)},
	])
	_nobetci("Kiler", [
		{"yer": konum(29, 34), "bekle": 2.0, "bak": Vector3.RIGHT}, {"yer": konum(34, 34), "bekle": 2.0, "bak": Vector3.LEFT},
		{"yer": konum(29, 34)}, {"yer": konum(29, 28), "bekle": 1.0, "bak": Vector3.BACK},
	])
	_nobetci("Avlu", [
		{"yer": konum(16, 10)}, {"yer": konum(16, 19), "bekle": 2.0, "bak": Vector3.BACK},
		{"yer": konum(28, 20), "bekle": 1.0, "bak": Vector3.RIGHT}, {"yer": konum(25, 10)},
	])
	for kapici: Array in [["AvluKapisi", Vector2(19.5, 25), Vector3.BACK], ["Konak", Vector2(13.6, 12.5), Vector3.RIGHT],
			["Cikis", Vector2(28.5, 8.6), Vector3.BACK]]:
		_nobetci(kapici[0], [{"yer": konum(kapici[1].x, kapici[1].y), "bekle": 5.0, "bak": kapici[2]}]).kilikli_gorus = 5.0


func _nobetci(ad: String, duraklar: Array[Dictionary]) -> Nobetci:
	var nobetci := Nobetci.new()
	nobetci.name = ad
	nobetci.duraklar = duraklar
	add_child(nobetci)
	_nobetciler.append(nobetci)
	return nobetci


func _bitise_girildi(govde: Node3D) -> void:
	if govde.is_in_group("oyuncu"):
		Olaylar.replik.emit("kedi_kaldi")
		_bolume_gec.call_deferred(govde, "res://dunya/surlar/surlar.tscn")


func _hedefi_kur() -> void:
	var katman := CanvasLayer.new()
	add_child(katman)
	katman.add_child(_hedef_yazisi)
	var yuzey := SurfaceTool.new()
	yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: Array in [[Vector3(0, 0, -0.75), Vector3(0.45, 0, 0), Vector3(-0.45, 0, 0)],
			[Vector3(-0.17, 0, 0), Vector3(0.17, 0, 0), Vector3(0.17, 0, 0.55)],
			[Vector3(-0.17, 0, 0), Vector3(0.17, 0, 0.55), Vector3(-0.17, 0, 0.55)]]:
		_ucgen(yuzey, k[0], k[1], k[2], Color.WHITE)
	var boya := StandardMaterial3D.new()
	boya.albedo_color = Color(1.0, 0.82, 0.2)
	boya.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	boya.cull_mode = BaseMaterial3D.CULL_DISABLED
	boya.no_depth_test = true
	yuzey.set_material(boya)
	_ok.mesh = yuzey.commit()
	add_child(_ok)
	_hedefe_gec(0)


func _hedefe_gec(no: int) -> void:
	_hedef = maxi(_hedef, no)
	_hedef_suresi = 0.0
	_ok.visible = false
	_hedef_yazisi.text = "GÖREV\n" + hedefler[_hedef][0]


## Ok, oyuncunun önünde durur ve hedefe giden yolun birkaç adım ilerisini gösterir.
func _process(delta: float) -> void:
	var oyuncu: Node3D = get_tree().get_first_node_in_group("oyuncu")
	if not oyuncu or _alarmda:
		return
	if _kedi and _hedef == 1 and _kare_no(oyuncu.global_position).y < AVLU_SONU:
		_hedefe_gec(2)
	_hedef_suresi += delta
	if _hedef_suresi < OK_BEKLEME:
		return
	var hedef: Vector2i = hedefler[_hedef][1]
	var yol := _yol_bul(oyuncu.global_position, konum(hedef.x, hedef.y))
	var varis := konum(hedef.x, hedef.y) - oyuncu.global_position
	_ok.visible = not yol.is_empty() and Vector2(varis.x, varis.z).length() > 0.5
	if not _ok.visible:
		return
	var yon := yol[mini(1, yol.size() - 1)] - oyuncu.global_position
	yon.y = 0.0
	if yon.length() < 0.1:
		return
	_ok.global_position = oyuncu.global_position + yon.normalized() * 1.5 + Vector3.UP * 0.08
	_ok.rotation.y = atan2(-yon.x, -yon.z)
