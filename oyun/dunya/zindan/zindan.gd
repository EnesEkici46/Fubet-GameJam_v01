extends Node3D
## 1. kısım: hücre ve zindan. Harita aşağıdaki yazıdan kurulur; değiştirmek için HARITA'yı düzenle.
## Her harf 1x1 metredir. Oyuncunun başlangıcı (P) her zaman bu düğümün (0, 0, 0) noktasına denk gelir.
## Ekranda haritanın üstü sağ yukarıya, solu sol yukarıya bakar.
##
##   #  yüksek duvar   +  orta duvar    -  alçak ön duvar   .  zemin      P  başlangıç
##   W  sirkeyle eriyen beyaz duvar (2 harf, yan yana)   X  kapalı parmaklık (2 harf)   O  açık parmaklık
##   A  1. anahtarla açılan kapı (2 harf)   D, L  kolay ve zor kilitli parmaklık (şu an kullanılmıyor)
##   n  hücredeki not   y  duvar yazısı   1 2 3  yıldız, ay ve güneş çarkı   M  masa   h  tabure
##   R  silah rafı   v  fıçı   c  sandık   b  kova   S  yatak   s  saman   z  zincir
##   t  meşale   o  kırık sütun   f  ayaklı ateş   r  moloz   k  çakıl
##   ~  su   ^  yukarı (kuzeye) çıkan merdiven
##
## Akış: beyaz duvarı erit -> koridordaki nöbetçiyi arkadan boğ, kıyafetini al -> ikinci beyaz duvarı
## erit -> sarnıçta çarklarla suyu tam dibe indir -> dipteki
## 1. anahtar -> kapı, merdiven. Sirke sınırsızdır.

const HARITA: Array[String] = [
	"                   ####",
	"                   #^^#",
	"                   #^^#",
	"                   #^^#",
	"                   #^^#",
	"                   #^^#",
	"                   #^^#",
	"                   #^^#",
	"                   #^^#",
	"         ###########AA########",
	"         #..b.t...t....t....o-",
	"         #.................f.-",
	"         #t..................-",
	"         #...o...........o.b.-",
	"         #....~~~~~~~~~~~....-",
	"         #1...~~~~~~~~~~~...v-",
	"         #....~~~~~~~~~~~...v-",
	"         #....~~~~~~~~~~~.k.3-",
	"         #t...~~~~~~~~~~~....-",
	"         #....~~~~~~~~~~~...c-",
	"         #.k..~~~~~~~~~~~..cc-",
	"         #....~~~~~~~~~~~....-",
	"         #t..o...........o...-",
	"     #####.................f.-",
	"     #..k..........k.........-",
	"     #k..........2...o......o-",
	"######WW####XX#++++++++++++---",
	"#rrrr....#.....+vc.t..RR.v-",
	"#rrrrk...#t....+..........-",
	"#rrrk....#.....+t.........-",
	"#rr.....rX.....+..........-",
	"#..k.k.rrX........h....h..-",
	"#........#..........M.....-",
	"#...kk...#....v-..........-",
	"#++..++++#....c-v.h....S..-",
	"#z.k.....#...c.-c.........-",
	"#y.......#t....-cc.......f-",
	"#..s..s..#.....------------",
	"#S.......O.....-",
	"#........O.....-",
	"#....s...#.....-",
	"#......b.#.....-",
	"#++++WW++#....c-",
	"#z.......#.....-",
	"#..n.....#t....-",
	"#..s.....#.....-",
	"#...P....X.....-",
	"#S.s.....X....b-",
	"#....s...#.....-",
	"#.s.....b#t....-",
	"#---------..vv.-",
	"         -------",
]
## Hücredeki notun yazısı. Beyaz duvarın ipucunu verir.
const NOT_YAZISI := "Duvarların hepsi aynı renk değil.\n\nJoscelin, Urfa Kontu"
const DUVAR_YAZISI := "Yıldızlar suyu dört basamak indirir,\nay üç basamak geri getirir,\ngüneş beş basamak kurutur.\n\nSarnıç altı basamaktır.\nDibe tam inmeyen eli boş döner."
const CARKLAR := {"1": "YILDIZ", "2": "AY", "3": "GÜNEŞ"}
## Her çarkın suyu kaç basamak değiştirdiği. Su 0 ile SU_BASAMAK arasında kalmalı, hedef tam 0.
const CARK_ETKISI := {"1": -4, "2": 3, "3": -5}
const SU_BASAMAK := 6
const HAVUZ_DERINLIGI := 1.6
const YUKSEKLIK := {"#": 2.5, "+": 1.5, "-": 0.7}
const KAPI_HARFLERI := "DLOXA"
const CARPISMA_BOYU := 6.0
const MERDIVEN_BOYU := 3.0
const PARCA := 6
## Bu sütunun solu hücre (kirli zemin), bu satırın üstü sarnıç (yosunlu duvar).
var hucre_sonu := 9
var sarnic_sonu := 26
const KAYA_GENISLIGI := 4

const KARANLIK := Color(0.05, 0.08, 0.11)
const RENK := {
	"duvar": Color(0.62, 0.53, 0.42), "harc": Color(0.4, 0.34, 0.27), "hucre": Color(0.45, 0.39, 0.31), "yosun": Color(0.36, 0.42, 0.24), "mum": Color(0.9, 0.85, 0.7), "tas": Color(0.56, 0.48, 0.38), "kaya": Color(0.5, 0.41, 0.31),
	"moloz": Color(0.42, 0.4, 0.37), "tahta": Color(0.45, 0.28, 0.14), "demir": Color(0.2, 0.22, 0.25),
	"saman": Color(0.82, 0.64, 0.25), "kumas": Color(0.8, 0.76, 0.66), "toprak": Color(0.72, 0.36, 0.18), "kilim": Color(0.6, 0.12, 0.1),
}

## Hazır modellerin rengi bununla çarpılır: kızıl tahta kahverengiye, beyazlar kirli tona döner.
const MODEL_TONU := Color(0.72, 0.66, 0.52)

## Doku, gölge, su, sis ve parlama ayarları; her biri orada tek anahtarla kapanır.
const GORUNUM := preload("res://dunya/zindan/gorunum.gd")
const ILK_BOLUM := "res://dunya/zindan/zindan.tscn"
## Kaybedince dönülecek bölüm ve oraya girerkenki durum; sahne yeniden yüklenince de kalır.
static var son_bolum := ""
static var son_anahtar := 0
static var son_kilik := false
static var _eldeki_anahtar := 0

const ANAHTAR := preload("res://cekirdek/etkilesim/anahtar.tscn")
const KILITLI_KAPI := preload("res://cekirdek/etkilesim/kilitli_kapi.tscn")
const ANAHTARLI_KAPI := preload("res://dunya/zindan/anahtarli_kapi.tscn")

## Başka bölümler bu sınıftan türeyip kendi haritasını buraya yazar (kale_ici.gd gibi).
var harita: Array[String] = HARITA
var _baslangic := Vector2i.ZERO
var _en := 0
var _havuz_alani := Rect2()
var _su_yuzeyi: MeshInstance3D
var _su_engeli: CollisionShape3D
var _su_bosaldi := false
var _su_seviyesi := SU_BASAMAK
var _su_cubugu: SuCubugu
var _su_nobetcisi: Nobetci
var _parcalar := {}
var _modeller := {}
var _boya := StandardMaterial3D.new()
var _alev: Material
var _su: Material
# Sabit tohum: taşların şekli her açılışta aynı olsun.
var _zar := RandomNumberGenerator.new()

@onready var _govde: StaticBody3D = $Govde


func _ready() -> void:
	_zar.seed = 1122
	_boya.vertex_color_use_as_albedo = true
	_boya.vertex_color_is_srgb = true
	_boya.roughness = 0.95
	GORUNUM.tas(_boya)
	GORUNUM.ortam($Ortam, $Ay)
	_alev = GORUNUM.alev()
	for z in harita.size():
		_en = maxi(_en, harita[z].length())
		var x := harita[z].find("P")
		if x >= 0:
			_baslangic = Vector2i(x, z)
	for z in harita.size():
		for x in harita[z].length():
			_kare(x, z, harita[z][x])
	_engelleri_kur()
	_merdiven()
	_kaya()
	_parcalari_bitir()
	_nobetcileri_koy()
	if scene_file_path == ILK_BOLUM:
		# Deneme kolaylığı: oyun "-- bolum3" ile açılırsa gerçek arayüzle doğrudan 3. bölümden başlar.
		if son_bolum == "" and "bolum3" in OS.get_cmdline_user_args():
			son_bolum = "res://dunya/surlar/surlar.tscn"
			son_anahtar = 2
			son_kilik = true
		add_child(preload("res://dunya/zindan/gorev.gd").new())
		Olaylar.oyun_basladi.connect(_kalinan_yere_don)
		Olaylar.oyun_bitti.connect(func(kazandi: bool) -> void:
			if kazandi:
				son_bolum = "")
	Olaylar.anahtar_alindi.connect(func(sayi: int) -> void: _eldeki_anahtar = sayi)


func konum(x: float, z: float) -> Vector3:
	return Vector3(x - _baslangic.x, 0.0, z - _baslangic.y)


func harf(x: int, z: int) -> String:
	if z < 0 or z >= harita.size() or x < 0 or x >= harita[z].length():
		return " "
	return harita[z][x]


func _kare(x: int, z: int, tur: String) -> void:
	var yer := konum(x, z)
	if tur in " ^":
		return
	if tur in YUKSEKLIK:
		_duvar(x, z, YUKSEKLIK[tur])
		return
	if tur == "~":
		if harf(x - 1, z) != "~" and harf(x, z - 1) != "~":
			_havuz(x, z)
		return
	_zemin(x, z)
	if tur in KAPI_HARFLERI:
		if harf(x - 1, z) != tur and harf(x, z - 1) != tur:
			_kapi(x, z, tur)
		return
	match tur:
		"M": _masa(yer)
		"W":
			if harf(x - 1, z) != "W":
				_beyaz_duvar(x, z)
		"n":
			_kutu(Vector3(0.35, 0.02, 0.45), yer + Vector3.UP * 0.03, "kumas", 0.0, Basis(Vector3.UP, 0.4))
			_eylem("E: Notu oku", yer, func(_o: Node3D) -> void:
				$Kagit.goster(NOT_YAZISI)
				Olaylar.replik.emit("kont"))
		"y":
			for i in 3:
				_kutu(Vector3(0.05, 0.05, 0.7 - i * 0.12), yer + Vector3(-0.34, 1.7 - i * 0.22, 0.0), "kumas")
			_eylem("E: Duvardaki yazıyı oku", yer, func(_o: Node3D) -> void: $Kagit.goster(DUVAR_YAZISI))
		"1", "2", "3": _cark(x, z, tur)
		"h":
			_model("stool", yer, 0.65, _zar.randf_range(0.0, TAU)).scale.y = 0.9
			_engel(Vector3(0.5, 1.0, 0.5), yer + Vector3.UP * 0.5)
		"c":
			var yon_c := _zar.randf_range(-0.12, 0.12)
			if _zar.randf() < 0.5:
				_model("box_large", yer, 0.5, yon_c)
			else:
				_model("box_small", yer, 0.72, yon_c)
			_engel(Vector3(0.8, 1.0, 0.8), yer + Vector3.UP * 0.5)
		"b":
			_silindir(0.22, 0.4, yer + Vector3.UP * 0.2, "tahta")
			_silindir(0.235, 0.05, yer + Vector3.UP * 0.3, "demir")
			_engel(Vector3(0.45, 1.0, 0.45), yer + Vector3.UP * 0.5)
		"o":
			_kutu(Vector3(0.95, 0.25, 0.95), yer + Vector3.UP * 0.12, "duvar")
			_silindir(0.36, 1.1, yer + Vector3.UP * 0.75, "duvar")
			_kutu(Vector3(0.55, 0.3, 0.5), yer + Vector3.UP * 1.3, "moloz", 0.1, _egik(0.4))
			_engel(Vector3(0.9, 2.0, 0.9), yer + Vector3.UP)
		"f":
			_kutu(Vector3(0.1, 0.9, 0.1), yer + Vector3.UP * 0.45, "demir")
			_silindir(0.3, 0.2, yer + Vector3.UP * 0.95, "demir")
			_alev_koy(yer + Vector3.UP * 1.25, 0.2)
			_isik(yer + Vector3.UP * 2.0, Color(1.0, 0.6, 0.27), 2.6, 7.5)
			_engel(Vector3(0.6, 1.2, 0.6), yer + Vector3.UP * 0.6)
		"s": _saman(yer, 12)
		"k":
			for i in 6:
				var c := _zar.randf_range(0.08, 0.24)
				_kutu(Vector3(c, c * 0.7, c), yer + Vector3(_zar.randf_range(-0.45, 0.45), c * 0.3, _zar.randf_range(-0.45, 0.45)), "moloz", 0.2, _egik(0.6))
		"t": _mesale(x, z)
		"S":
			# Hücrede yer yatağı, nöbetçide karyola.
			_model("bed_floor" if x < hucre_sonu else "bed_frame", yer + Vector3.BACK * 0.4, 0.66)
			_engel(Vector3(1.0, 1.0, 2.0), yer + Vector3(0.0, 0.5, 0.4))
			_saman(yer + Vector3(0.6, 0.0, 0.4), 8)
		"z":
			for i in 7:
				_kutu(Vector3(0.1, 0.16, 0.1), yer + Vector3(-0.42 + maxf(i - 4, 0) * 0.16, maxf(1.4 - i * 0.28, 0.08), 0.0), "demir")
		"v":
			_model("barrel_large", yer, 0.45, _zar.randf_range(0.0, TAU))
			_engel(Vector3(0.8, 1.0, 0.8), yer + Vector3.UP * 0.5)
		"R":
			_model("sword_shield", yer + Vector3(0.0, 1.05, -0.34), 0.43)
			_model("trunk_medium_a", yer + Vector3.BACK * 0.02, 0.8)
			_engel(Vector3(1.0, 1.0, 0.8), yer + Vector3.UP * 0.5)
		"r":
			for i in 4:
				var boy := _zar.randf_range(0.3, 0.75)
				var sapma := Vector3(_zar.randf_range(-0.35, 0.35), boy * 0.35, _zar.randf_range(-0.35, 0.35))
				_kutu(Vector3(boy, boy * 0.8, boy), yer + sapma, "moloz", 0.15, _egik(0.5))
			_engel(Vector3(1.0, 1.0, 1.0), yer + Vector3.UP * 0.5)


func _duvar(x: int, z: int, boy: float) -> void:
	var b := boy + _zar.randf_range(-0.12, 0.12) * (2.0 if boy < 1.0 else 1.0)
	_kutu(Vector3(1.0, b, 1.0), konum(x, z) + Vector3.UP * b / 2.0, "harc", 0.05)
	_kutu(Vector3(1.06, 0.18, 1.06), konum(x, z) + Vector3.UP * b, "kaya", 0.12, _egik(0.03))
	# Kameranın gördüğü iki yüze taş örgü. Suya yakın alt sıralar yosunlu.
	for yon: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		if harf(x + int(yon.x), z + int(yon.z)) in " #+-":
			continue
		var kenar := Vector3(yon.z, 0.0, yon.x)
		var sira := 0
		var y := 0.04
		while y + 0.3 < b:
			var h := 0.4 if sira % 2 else 0.34
			var bol := 0.5 + _zar.randf_range(-0.15, 0.15)
			for parca: Vector2 in [Vector2(0.0, bol), Vector2(bol, 1.0)]:
				var en := parca.y - parca.x - 0.04
				var derin := _zar.randf_range(0.06, 0.13)
				var boyut := Vector3(derin, h - 0.04, en) if yon.x > 0.0 else Vector3(en, h - 0.04, derin)
				var tas := konum(x, z) + yon * 0.5 + kenar * ((parca.x + parca.y) / 2.0 - 0.5) + Vector3.UP * (y + h / 2.0)
				var yosunlu := z < sarnic_sonu and sira < 2 and _zar.randf() < 0.3
				_kutu(boyut, tas, "yosun" if yosunlu else "duvar", 0.13)
			y += h
			sira += 1


func _havuz(x: int, z: int) -> void:
	var en := 0
	while harf(x + en, z) == "~":
		en += 1
	var boy := 0
	while harf(x, z + boy) == "~":
		boy += 1
	var orta := konum(x + (en - 1) / 2.0, z + (boy - 1) / 2.0)
	_havuz_alani = Rect2(orta.x - en / 2.0, orta.z - boy / 2.0, en, boy)
	var yuzey := PlaneMesh.new()
	yuzey.size = Vector2(en, boy)
	_su = GORUNUM.su(yuzey.size, orta, -HAVUZ_DERINLIGI)
	yuzey.material = _su
	_su_yuzeyi = _gorsel(yuzey, orta + Vector3.DOWN * 0.35)
	_su_engeli = _engel(Vector3(en, 6.0, boy), orta)
	_su_cubugu = SuCubugu.new()
	_su_cubugu.basamak = SU_BASAMAK
	_su_cubugu.sinir_z = konum(0, sarnic_sonu).z - 0.6
	add_child(_su_cubugu)
	for i: float in [-1.0, 1.0]:
		_kutu(Vector3(0.3, 0.6, boy + 0.3), orta + Vector3(i * en / 2.0, -0.18, 0.0), "duvar")
		_kutu(Vector3(en + 0.3, 0.6, 0.3), orta + Vector3(0.0, -0.18, i * boy / 2.0), "duvar")
		_kutu(Vector3(0.2, HAVUZ_DERINLIGI, boy), orta + Vector3(i * (en / 2.0 - 0.08), -HAVUZ_DERINLIGI / 2.0 - 0.1, 0.0), "yosun", 0.05)
		_kutu(Vector3(en, HAVUZ_DERINLIGI, 0.2), orta + Vector3(0.0, -HAVUZ_DERINLIGI / 2.0 - 0.1, i * (boy / 2.0 - 0.08)), "yosun", 0.05)
	for i in en:
		for j in boy:
			_kutu(Vector3(0.97, 0.2, 0.97), konum(x + i, z + j) + Vector3.DOWN * (HAVUZ_DERINLIGI + 0.1), "hucre", 0.12)
	_engel(Vector3(en, 0.4, boy), orta + Vector3.DOWN * (HAVUZ_DERINLIGI + 0.2))
	# Batı kenarından dibe inen basamaklar; çarpışması tek eğik düzlem.
	var uzun := 3.2
	var adet := 8
	for i in adet:
		var tepe := -HAVUZ_DERINLIGI * (i + 1.0) / (adet + 1.0)
		var kalin := HAVUZ_DERINLIGI + tepe
		_kutu(Vector3(uzun / adet, kalin, 2.6), Vector3(_havuz_alani.position.x + uzun * (i + 0.5) / adet, tepe - kalin / 2.0, orta.z), "tas", 0.1)
	_engel(Vector3(Vector2(uzun, HAVUZ_DERINLIGI).length(), 0.2, 2.6),
			Vector3(_havuz_alani.position.x + uzun / 2.0, -HAVUZ_DERINLIGI / 2.0 - 0.1, orta.z),
			Basis(Vector3.BACK, -atan2(HAVUZ_DERINLIGI, uzun)))


## Her çark suyu CARK_ETKISI kadar değiştirir. Su sınırların dışına taşarsa geri dolar ve gürültü
## nöbetçiyi çeker. Çözümler: yıldız, ay, güneş ya da güneş, ay, yıldız.
func _cark(x: int, z: int, no: String) -> void:
	var yer := konum(x, z)
	# Çark kareden geniştir; duvar dibindeyse duvarın içine girmesin diye biraz öne alınır.
	for yon: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if harf(x + yon.x, z + yon.y) == "#":
			yer -= Vector3(yon.x, 0.0, yon.y) * 0.3
	_cark_kaidesi(yer)
	_engel(Vector3(0.6, 1.4, 0.6), yer + Vector3.UP * 0.7)
	var cark := Node3D.new()
	cark.position = yer + Vector3.UP * 1.25
	add_child(cark)
	var yuzey := SurfaceTool.new()
	yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ahsap_cark(yuzey)
	yuzey.set_material(_boya)
	var gorsel := MeshInstance3D.new()
	gorsel.mesh = yuzey.commit()
	cark.add_child(gorsel)
	var ad := Label3D.new()
	ad.text = CARKLAR[no]
	ad.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ad.no_depth_test = true
	ad.font_size = 48
	ad.outline_size = 14
	ad.position = yer + Vector3.UP * 2.0
	add_child(ad)
	_eylem("E: %s çarkını çevir" % CARKLAR[no], yer, func(_o: Node3D) -> void: _cark_cevrildi(no, cark, ad))


## Çarkın ahşap ayağı: çapraz taban, kalın direk, destekler ve demir bilezik.
func _cark_kaidesi(yer: Vector3) -> void:
	for aci: float in [0.0, PI / 2.0]:
		_kutu(Vector3(0.8, 0.12, 0.2), yer + Vector3.UP * (0.06 + aci * 0.01), "tahta", 0.1, Basis(Vector3.UP, aci))
	_kutu(Vector3(0.26, 1.02, 0.26), yer + Vector3.UP * 0.55, "tahta", 0.05)
	for i in 4:
		var yon := Basis(Vector3.UP, PI / 2.0 * i)
		_kutu(Vector3(0.1, 0.42, 0.12), yer + yon * Vector3(0.21, 0.27, 0.0), "tahta", 0.15, yon * Basis(Vector3.BACK, 0.6))
	for y: float in [0.62, 1.0]:
		_kutu(Vector3(0.31, 0.08, 0.31), yer + Vector3.UP * y, "demir")
	_silindir(0.07, 0.2, yer + Vector3.UP * 1.13, "demir")


## Gemi dümeni gibi yatay çark: koyu halka, açık renk kollar, uçlarda tutamak, ortada pirinç göbek.
func _ahsap_cark(yuzey: SurfaceTool) -> void:
	var koyu := Color(0.42, 0.23, 0.1)
	var acik := Color(0.72, 0.46, 0.22)
	var pirinc := Color(0.85, 0.62, 0.25)
	var dilim := 16
	for i in dilim:
		var yon := Basis(Vector3.UP, TAU * (i + 0.5) / dilim)
		var ton := koyu if i % 2 else koyu.lightened(0.07)
		_kutu_ekle(yuzey, Vector3(0.13, 0.12, 0.215), Transform3D(yon, yon * Vector3(0.5, 0.0, 0.0)), ton)
	for i in 8:
		var yon := Basis(Vector3.UP, TAU * i / 8.0)
		_kutu_ekle(yuzey, Vector3(0.6, 0.08, 0.075), Transform3D(yon, yon * Vector3(0.36, 0.0, 0.0)), acik)
		_kutu_ekle(yuzey, Vector3(0.17, 0.1, 0.1), Transform3D(yon, yon * Vector3(0.72, 0.0, 0.0)), acik.lightened(0.12))
		_kutu_ekle(yuzey, Vector3(0.06, 0.03, 0.06), Transform3D(yon, yon * Vector3(0.5, 0.07, 0.0)), pirinc)
	# Aynı karenin döndürülmüşleri üst üste gelince yuvarlak göbek olur.
	for i in 3:
		var yon := Basis(Vector3.UP, PI / 6.0 * i)
		_kutu_ekle(yuzey, Vector3(0.25, 0.15 + i * 0.002, 0.25), Transform3D(yon, Vector3.ZERO), koyu)
		_kutu_ekle(yuzey, Vector3(0.14, 0.24 + i * 0.002, 0.14), Transform3D(yon, Vector3.ZERO), pirinc)


func _cark_cevrildi(no: String, cark: Node3D, ad: Label3D) -> void:
	if _su_bosaldi:
		return
	create_tween().tween_property(cark, "rotation:y", cark.rotation.y + PI, 0.6)
	ad.text = "%s  %+d" % [CARKLAR[no], CARK_ETKISI[no]]
	var yeni: int = _su_seviyesi + CARK_ETKISI[no]
	var tasti := yeni < 0 or yeni > SU_BASAMAK
	if tasti:
		_su_seviyesi = SU_BASAMAK
		Olaylar.ipucu.emit("Çark zorlandı, su gürültüyle geri doldu!")
		if _su_nobetcisi:
			_su_nobetcisi.gurultu(cark.global_position)
	else:
		_su_seviyesi = yeni
		Olaylar.ipucu.emit("Su %d basamakta." % _su_seviyesi)
	var seviye := -0.35 - (HAVUZ_DERINLIGI - 0.15) * (1.0 - float(_su_seviyesi) / SU_BASAMAK)
	if _su_seviyesi == 0:
		_su_bosaldi = true
		_su_engeli.set_deferred("disabled", true)
		var orta := _havuz_alani.get_center()
		var anahtar := _koy(ANAHTAR, Vector3(orta.x, -HAVUZ_DERINLIGI, orta.y))
		anahtar.yere_koy()
		_isik(Vector3(orta.x, 0.3, orta.y), Color(1.0, 0.85, 0.4), 1.6, 5.0)
		Olaylar.ipucu.emit("Su çekildi, dipte bir şey parlıyor!")
	_su_cubugu.goster(_su_seviyesi, tasti)
	create_tween().tween_property(_su_yuzeyi, "position:y", seviye, 1.5)


func _beyaz_duvar(x: int, z: int) -> void:
	var duvar := SirkeDuvari.new()
	duvar.position = konum(x + 0.5, z)
	duvar.kur(2.0, YUKSEKLIK.get(harf(x - 1, z), 1.5))
	add_child(duvar)


func _eylem(metin: String, yer: Vector3, is_: Callable) -> void:
	var eylem := Eylem.yap(metin, is_)
	eylem.position = yer
	add_child(eylem)


func _nobetcileri_koy() -> void:
	Nobetci.kilik = false
	var ilk := Nobetci.new()
	ilk.name = "IlkNobetci"
	ilk.bogulabilir = true
	ilk.guvenli_alan = Rect2(konum(0.5, 42.5).x, konum(0.5, 42.5).z, 8.0, 7.0)
	ilk.duraklar = [
		{"yer": konum(18, 30), "bekle": 5.0, "bak": Vector3.RIGHT},
		{"yer": konum(12, 31.5)},
		{"yer": konum(11.5, 46.5), "bekle": 7.0, "bak": Vector3.LEFT},
		{"yer": konum(12, 31.5)},
	]
	add_child(ilk)
	_su_nobetcisi = Nobetci.new()
	_su_nobetcisi.name = "SuNobetcisi"
	_su_nobetcisi.duraklar = [
		{"yer": konum(20.5, 12), "bekle": 3.0, "bak": Vector3.BACK},
		{"yer": konum(26, 12)},
		{"yer": konum(26, 23.5), "bekle": 1.5, "bak": Vector3.LEFT},
		{"yer": konum(12, 23.5)},
		{"yer": konum(12, 12), "bekle": 1.5, "bak": Vector3.RIGHT},
	]
	add_child(_su_nobetcisi)



func _masa(yer: Vector3) -> void:
	_model("table_long", yer, 1.0, PI / 2.0).scale = Vector3(0.55, 0.86, 0.6)
	for i: float in [-0.6, 0.6]:
		_model("stool", yer + Vector3(i, 0.0, 0.83), 0.65).scale.y = 0.85
	_engel(Vector3(2.4, 1.0, 1.7), yer + Vector3(0.0, 0.5, 0.25))
	_model("candle_triple", yer + Vector3(-0.35, 0.86, -0.2), 0.4)
	_isik(yer + Vector3(0.0, 1.9, 0.3), Color(1.0, 0.75, 0.4), 1.4, 4.0)
	_model("plate_food_a", yer + Vector3(-0.8, 0.86, 0.15), 0.4)
	_model("plate_food_b", yer + Vector3(0.8, 0.86, 0.15), 0.4, 0.8)
	_model("bottle_a_brown", yer + Vector3(0.3, 0.86, -0.25), 0.4)


func _zemin(x: int, z: int) -> void:
	var yer := konum(x, z)
	var hucre := x < hucre_sonu
	var renk := "hucre" if hucre else "tas"
	_kutu(Vector3(1.0, 0.3, 1.0), yer + Vector3.DOWN * 0.2, "harc")
	# Taşların kimi bütün, kimi ikiye bölünmüş; hep aynı kare görünmesin.
	var tur := _zar.randi_range(0, 3)
	var bol := _zar.randf_range(-0.15, 0.15)
	var taslar: Array[Rect2] = [Rect2(-0.5, -0.5, 1.0, 1.0)]
	if tur == 1:
		taslar = [Rect2(-0.5, -0.5, 0.5 + bol, 1.0), Rect2(bol, -0.5, 0.5 - bol, 1.0)]
	elif tur == 2:
		taslar = [Rect2(-0.5, -0.5, 1.0, 0.5 + bol), Rect2(-0.5, bol, 1.0, 0.5 - bol)]
	for t in taslar:
		if hucre and _zar.randf() < 0.12:
			continue
		var orta := t.get_center()
		_kutu(Vector3(t.size.x - 0.05, 0.1, t.size.y - 0.05), yer + Vector3(orta.x, -0.05 + _zar.randf_range(-0.03, 0.0), orta.y), renk, 0.12)


func _saman(yer: Vector3, adet: int) -> void:
	for i in adet:
		var sapma := Vector3(_zar.randf_range(-0.6, 0.6), 0.02, _zar.randf_range(-0.6, 0.6))
		_kutu(Vector3(0.4, 0.03, 0.04), yer + sapma, "saman", 0.15, Basis(Vector3.UP, _zar.randf_range(0.0, PI)))


func _mesale(x: int, z: int) -> void:
	var yon := Vector3.FORWARD
	for y: Vector2i in [Vector2i.LEFT, Vector2i.UP]:
		if harf(x + y.x, z + y.y) in "#+":
			yon = Vector3(y.x, 0.0, y.y)
			break
	_model("torch_mounted", konum(x, z) + yon * 0.42 + Vector3.UP * 1.2, 0.7, atan2(-yon.x, -yon.z))
	_alev_koy(konum(x, z) + yon * 0.18 + Vector3.UP * 1.78, 0.13)
	_isik(konum(x, z) - yon * 0.3 + Vector3.UP * 2.0, Color(1.0, 0.6, 0.27), 2.8, 7.5)


func _alev_koy(yer: Vector3, yaricap: float) -> void:
	var alev := SphereMesh.new()
	alev.radius = yaricap
	alev.height = yaricap * 3.4
	alev.radial_segments = 6
	alev.rings = 3
	alev.material = _alev
	_gorsel(alev, yer).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _kapi(x: int, z: int, tur: String) -> void:
	var dikey := harf(x, z + 1) == tur
	var yan := Vector3.BACK if dikey else Vector3.RIGHT
	var orta := konum(x, z) + yan * 0.5
	var aci := PI / 2.0 if dikey else 0.0
	# Kapı 1,5 metre, açıklık 2 metre: iki yanı taş söve, üstü lento.
	for yon: float in [-1.0, 1.0]:
		_kutu(Vector3(0.5, 2.6, 0.5), orta + yan * yon + Vector3.UP * 1.3, "duvar", 0.05)
		_engel(Vector3(0.5, 2.6, 0.5), orta + yan * yon + Vector3.UP * 1.3)
	_kutu(Vector3(0.5, 0.35, 2.5) if dikey else Vector3(2.5, 0.35, 0.5), orta + Vector3.UP * 2.6, "duvar", 0.05)
	if tur == "A":
		for i in 7:
			var a := PI * (i + 0.5) / 7.0
			var tas := orta + Vector3(cos(a) * 1.0, 2.2 + sin(a) * 0.85, 0.12)
			_kutu(Vector3(0.36, 0.5, 0.5), tas, "duvar", 0.12, Basis(Vector3.BACK, a - PI / 2.0))
		_kutu(Vector3(1.6, 0.6, 0.3), orta + Vector3(0.0, 2.5, 0.0), "harc")
		_koy(ANAHTARLI_KAPI, orta).rotation.y = aci
		return
	if tur in "DL":
		var kapi := _koy(KILITLI_KAPI, orta)
		kapi.zorluk = 2 if tur == "L" else 1
		kapi.rotation.y = aci
		kapi.get_node("Govde/Gorsel").mesh = null
		_parmaklik(kapi.get_node("Govde"))
		return
	var kanat := Node3D.new()
	kanat.position = orta + yan * (0.75 if dikey else -0.75)
	kanat.rotation.y = aci - (deg_to_rad(100.0) if tur == "O" else 0.0)
	add_child(kanat)
	_parmaklik(kanat)
	if tur == "X":
		_engel(Vector3(0.3, 2.4, 2.0) if dikey else Vector3(2.0, 2.4, 0.3), orta + Vector3.UP * 1.2)


## Demir parmaklık; menteşesi düğümün sıfır noktasında, eni +X yönünde.
func _parmaklik(ust: Node3D) -> void:
	var yuzey := SurfaceTool.new()
	yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		_kutu_ekle(yuzey, Vector3(0.07, 2.2, 0.07), Transform3D(Basis(), Vector3(0.05 + i * 0.28, 1.1, 0.0)), RENK.demir)
	for y: float in [0.12, 1.1, 2.1]:
		_kutu_ekle(yuzey, Vector3(1.5, 0.1, 0.1), Transform3D(Basis(), Vector3(0.75, y, 0.0)), RENK.demir)
	yuzey.set_material(_boya)
	var gorsel := MeshInstance3D.new()
	gorsel.mesh = yuzey.commit()
	ust.add_child(gorsel)


func _merdiven() -> void:
	var ust := -1
	var alt := -1
	var sol := 0
	for z in harita.size():
		if "^" in harita[z]:
			sol = harita[z].find("^")
			alt = z
			if ust < 0:
				ust = z
	if ust < 0:
		return
	var en: float = harita[ust].count("^")
	var boy := alt - ust + 1.0
	var orta := konum(sol + (en - 1.0) / 2.0, (ust + alt) / 2.0)
	var adet := 12
	for i in adet:
		var y := MERDIVEN_BOYU * (i + 1) / adet
		var geri := boy / 2.0 - boy / adet * (i + 0.5)
		_kutu(Vector3(en, y, boy / adet), orta + Vector3(0.0, y / 2.0, geri), "tas", 0.1)
	# Basamaklar görünüş; ayak takılmasın diye çarpışma tek eğik düzlem.
	_engel(Vector3(en, 0.2, Vector2(boy, MERDIVEN_BOYU).length()), orta + Vector3.UP * (MERDIVEN_BOYU / 2.0 - 0.1),
			Basis(Vector3.RIGHT, atan2(MERDIVEN_BOYU, boy)))
	$Bitis.position = orta + Vector3(0.0, MERDIVEN_BOYU, -boy / 2.0 + 1.0)
	_isik($Bitis.position + Vector3.UP * 1.5, Color(0.55, 0.72, 1.0), 2.5, 6.0)


## Zindanın etrafındaki kaya kütlesi: duvarların tepesinden dışarı doğru alçalan kırık yüzey.
func _kaya() -> void:
	var tepe := {}
	var g := KAYA_GENISLIGI
	for z in range(-g, harita.size() + g + 1):
		for x in range(-g, _en + g + 1):
			tepe[Vector2i(x, z)] = _kaya_noktasi(x, z)
	for z in range(-g, harita.size() + g):
		for x in range(-g, _en + g):
			if harf(x, z) != " ":
				continue
			var a: Vector3 = tepe[Vector2i(x, z)]
			var b: Vector3 = tepe[Vector2i(x + 1, z)]
			var c: Vector3 = tepe[Vector2i(x + 1, z + 1)]
			var d: Vector3 = tepe[Vector2i(x, z + 1)]
			if minf(minf(a.y, b.y), minf(c.y, d.y)) < -50.0:
				continue
			var yuzey := _parca((a + c) / 2.0)
			for u: Array in [[a, b, c], [a, c, d]]:
				var ton: Color = GORUNUM.genis_ton(_ton("kaya", 0.12), a)
				var n: Vector3 = (u[2] - u[0]).cross(u[1] - u[0]).normalized()
				for k: Vector3 in u:
					yuzey.set_color(ton.lerp(KARANLIK, clampf(-k.y / 1.6, 0.0, 1.0)))
					yuzey.set_normal(n)
					yuzey.add_vertex(k)


func _kaya_noktasi(x: int, z: int) -> Vector3:
	var uzaklik := 99.0
	var boy := 0.0
	for dz in range(-KAYA_GENISLIGI, KAYA_GENISLIGI):
		for dx in range(-KAYA_GENISLIGI, KAYA_GENISLIGI):
			var tur := harf(x + dx, z + dz)
			if tur == " ":
				continue
			var u := Vector2(dx + 0.5, dz + 0.5).length() - 0.7
			var h: float = YUKSEKLIK.get(tur, 0.0)
			if u < uzaklik - 0.01 or (u < uzaklik + 0.01 and h > boy):
				uzaklik = u
				boy = h
	var yer := konum(x - 0.5, z - 0.5)
	if uzaklik < 0.1:
		return yer + Vector3.UP * boy
	if uzaklik > 3.2:
		return Vector3(yer.x, -100.0, yer.z)
	yer += Vector3(_zar.randf_range(-0.3, 0.3), 0.0, _zar.randf_range(-0.3, 0.3))
	yer.y = boy + _zar.randf_range(-0.15, 0.3) if uzaklik < 1.7 else -1.8 + _zar.randf_range(-0.25, 0.25)
	return yer


## Çarpışmalar satır satır birleştirilir; görünmeyen kısım yüksek, duvarın üstüne çıkılmasın.
func _engelleri_kur() -> void:
	for z in harita.size():
		var x := 0
		while x < harita[z].length():
			var bas := x
			while harf(x, z) in YUKSEKLIK:
				x += 1
			if x > bas:
				_engel(Vector3(x - bas, CARPISMA_BOYU, 1.0), konum((bas + x - 1) / 2.0, z) + Vector3.UP * CARPISMA_BOYU / 2.0)
			else:
				x += 1
	# Zemin tek parça olmasın: havuzun yeri boş kalır.
	var sol := konum(-2.0, 0.0).x
	var sag := konum(_en + 2.0, 0.0).x
	var ust := konum(0.0, -2.0).z
	var alt := konum(0.0, harita.size() + 2.0).z
	var h := _havuz_alani
	for r: Rect2 in [Rect2(sol, ust, sag - sol, h.position.y - ust), Rect2(sol, h.end.y, sag - sol, alt - h.end.y),
			Rect2(sol, h.position.y, h.position.x - sol, h.size.y), Rect2(h.end.x, h.position.y, sag - h.end.x, h.size.y)]:
		if r.has_area():
			_engel(Vector3(r.size.x, 0.4, r.size.y), Vector3(r.get_center().x, -0.2, r.get_center().y))


func _koy(sahne: PackedScene, yer: Vector3) -> Node3D:
	var dugum: Node3D = sahne.instantiate()
	dugum.position = yer
	add_child(dugum)
	return dugum


## Hazır eşya modeli (gorsel/esya). Tabanı yer noktasına oturur.
func _model(ad: String, yer: Vector3, olcek := 1.0, donus := 0.0) -> Node3D:
	if ad not in _modeller:
		_modeller[ad] = load("res://gorsel/esya/%s.glb" % ad)
	var model := _koy(_modeller[ad], yer)
	# Malzeme kopyalar arasında ortaktır; renk zindanın sıcak, koyu tonuna çekilir.
	for parca: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in parca.mesh.get_surface_count():
			(parca.mesh.surface_get_material(i) as StandardMaterial3D).albedo_color = MODEL_TONU
	model.scale = Vector3.ONE * olcek
	model.rotation.y = donus
	return model


func _gorsel(sekil: Mesh, yer: Vector3) -> MeshInstance3D:
	var gorsel := MeshInstance3D.new()
	gorsel.mesh = sekil
	gorsel.position = yer
	add_child(gorsel)
	return gorsel


func _isik(yer: Vector3, renk: Color, guc: float, menzil: float) -> void:
	var isik := OmniLight3D.new()
	isik.light_color = renk
	isik.light_energy = guc
	isik.omni_range = menzil
	isik.position = yer
	add_child(isik)


func _engel(boyut: Vector3, yer: Vector3, yon := Basis()) -> CollisionShape3D:
	var sekil := BoxShape3D.new()
	sekil.size = boyut
	var engel := CollisionShape3D.new()
	engel.shape = sekil
	engel.transform = Transform3D(yon, yer)
	_govde.add_child(engel)
	return engel


func _egik(en_cok: float) -> Basis:
	return Basis.from_euler(Vector3(_zar.randf_range(-en_cok, en_cok), _zar.randf_range(-en_cok, en_cok), _zar.randf_range(-en_cok, en_cok)))


func _ton(renk: String, oynama: float) -> Color:
	var k := 1.0 + _zar.randf_range(-oynama, oynama)
	var r: Color = RENK[renk]
	return Color(r.r * k, r.g * k, r.b * k)


## Sabit parçalar bölge bölge tek modele işlenir. Hem tarayıcıda hafif kalır
## hem de her bölge en çok 8 ışık alır (Compatibility sınırı).
func _parca(yer: Vector3) -> SurfaceTool:
	var no := Vector2i(floori(yer.x / PARCA), floori(yer.z / PARCA))
	if no not in _parcalar:
		var yuzey := SurfaceTool.new()
		yuzey.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parcalar[no] = yuzey
	return _parcalar[no]


func _parcalari_bitir() -> void:
	for yuzey: SurfaceTool in _parcalar.values():
		yuzey.set_material(_boya)
		_gorsel(yuzey.commit(), Vector3.ZERO)
	_parcalar.clear()


func _kutu(boyut: Vector3, yer: Vector3, renk: String, oynama := 0.05, yon := Basis()) -> void:
	_kutu_ekle(_parca(yer), boyut, Transform3D(yon, yer), GORUNUM.genis_ton(_ton(renk, oynama), yer))


func _kutu_ekle(yuzey: SurfaceTool, boyut: Vector3, d: Transform3D, renk: Color) -> void:
	var y := boyut / 2.0
	for eksen in 3:
		for yon: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[eksen] = yon
			var u := Vector3.ZERO
			u[(eksen + 1) % 3] = 1.0
			var v := n.cross(u)
			var kose: Array[Vector3] = []
			for k: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
				kose.append(d * ((n + u * k.x + v * k.y) * y))
			_ucgen(yuzey, kose[0], kose[1], kose[2], renk)
			_ucgen(yuzey, kose[0], kose[2], kose[3], renk)


func _silindir(yaricap: float, boy: float, yer: Vector3, renk: String) -> void:
	var yuzey := _parca(yer)
	var ton: Color = GORUNUM.genis_ton(_ton(renk, 0.05), yer)
	var ust := Vector3.UP * boy / 2.0
	for i in 10:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 10.0) * yaricap
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 10.0) * yaricap
		_ucgen(yuzey, yer + ust, yer + b + ust, yer + a + ust, ton)
		_ucgen(yuzey, yer + a - ust, yer + a + ust, yer + b + ust, ton)
		_ucgen(yuzey, yer + a - ust, yer + b + ust, yer + b - ust, ton)


func _ucgen(yuzey: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, renk: Color) -> void:
	yuzey.set_color(renk)
	yuzey.set_normal((c - a).cross(b - a).normalized())
	yuzey.add_vertex(a)
	yuzey.add_vertex(b)
	yuzey.add_vertex(c)


func _bitise_girildi(govde: Node3D) -> void:
	if govde.is_in_group("oyuncu"):
		_bolum_sonu.call_deferred(govde)


func _bolum_sonu(oyuncu: CharacterBody3D) -> void:
	await preload("res://video/video.gd").oynat(self, "bolum1_sonu")
	_bolume_gec(oyuncu, "res://dunya/kale_ici/kale_ici.tscn")


## Kaybedip yeniden başlayınca oyun baştan değil, son girilen bölümün başından sürer:
## oraya girerken eldeki anahtarlar ve kılık geri verilir.
func _kalinan_yere_don() -> void:
	if son_bolum == "":
		Nobetci.kilik = false
		return
	_kalinan_yere_gec.call_deferred()


func _kalinan_yere_gec() -> void:
	var oyuncu: CharacterBody3D = get_tree().get_first_node_in_group("oyuncu")
	if not oyuncu:
		return
	for i in son_anahtar:
		Olaylar.anahtar_toplandi.emit()
	Nobetci.kilik = son_kilik
	if son_kilik and oyuncu.has_method("kilik_giy"):
		oyuncu.kilik_giy()
	_bolume_gec(oyuncu, son_bolum)


## Sonraki bölümü bu bölümün yerine koyar; kılık oyuncuyla gelir.
func _bolume_gec(oyuncu: CharacterBody3D, sahne: String) -> void:
	var ust := get_parent()
	if not ust:
		return
	if sahne != son_bolum:
		son_bolum = sahne
		son_anahtar = _eldeki_anahtar
		son_kilik = Nobetci.kilik
	var yeni: Node3D = load(sahne).instantiate()
	ust.remove_child(self)
	ust.add_child(yeni)
	oyuncu.global_position = Vector3.UP * 0.1
	oyuncu.velocity = Vector3.ZERO
	yeni.basla()
	queue_free()
