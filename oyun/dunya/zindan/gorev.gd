extends CanvasLayer
## Zindanda sağ üstte o an ne yapılacağını yazar. Görev, oyuncunun yerinden ve zindanın durumundan bulunur.
## 2. ve 3. bölümün görev yazısı kendi dosyalarındadır (kale_ici.gd, surlar.gd, firat.gd).

const GOREVLER: Array[String] = [
	"Hücreden çıkmanın yolunu bul\nSol tık: sirke at",
	"Koridordaki nöbetçiye arkadan yaklaş, E ile boğ",
	"Bayılan nöbetçinin kıyafetlerini al",
	"İkinci beyaz duvarı bul, sirkeyle erit",
	"Çarkları çevir, sarnıcın suyunu tam 0'a indir. İpucu hücre duvarında yazıyor",
	"Sarnıcın dibindeki anahtarı al",
	"Kapıyı aç, merdivenden yukarı çık",
]
## Oyuncunun hücresi: bu sütunun solu, bu satırın altı.
const HUCRE_SONU := 9
const HUCRE_BASI := 42

var _gorev := -1
var _anahtar := 0
var _yazi := GorevKagidi.new()


func _ready() -> void:
	visible = false
	Olaylar.oyun_basladi.connect(func() -> void: visible = true)
	Olaylar.oyun_bitti.connect(func(_kazandi: bool) -> void: visible = false)
	Olaylar.anahtar_alindi.connect(func(sayi: int) -> void: _anahtar = sayi)
	add_child(_yazi)


func _process(_delta: float) -> void:
	var oyuncu: Node3D = get_tree().get_first_node_in_group("oyuncu")
	if not visible or not oyuncu:
		return
	var yeni := maxi(_gorev, _bul(oyuncu.global_position))
	if yeni != _gorev:
		_gorev = yeni
		_yazi.text = "GÖREV\n" + GOREVLER[_gorev]


func _bul(yer: Vector3) -> int:
	var zindan := get_parent()
	if _anahtar > 0:
		return 6
	if zindan._su_bosaldi:
		return 5
	if yer.z < zindan.konum(0, zindan.sarnic_sonu).z - 0.6:
		return 4
	if Nobetci.kilik:
		return 3
	var ilk := zindan.get_node_or_null("IlkNobetci")
	if ilk and ilk._baygin:
		return 2
	var hucre: Vector3 = zindan.konum(HUCRE_SONU, HUCRE_BASI)
	return 0 if yer.x < hucre.x and yer.z > hucre.z else 1
