extends CanvasLayer
## Masalın sesi: babaanne ile kızın replikleri ve altyazısı. Autoload (`Hikaye`).
## Alanlar `Olaylar.replik.emit("ad")` ile sahne ister. Her sahne oyun boyunca bir kez çalar;
## sahneler üst üste binmez, sırayla söylenir. Açılış, anahtarlar ve kaybetme burada dinlenir.
## Ses dosyaları: ses/hikaye/<ad>.ogg

const KLASOR := "res://ses/hikaye/"
const BABAANNE_RENGI := Color(0.96, 0.88, 0.7)
const KIZ_RENGI := Color(1.0, 0.78, 0.82)
## İki replik arasındaki nefes payı (saniye).
const ARA := 0.25

## "acilis", "sirke_bitti" ve "bitis" oyunda istenmez: konuşmaları hikâye videolarının içinde (video/video.gd).
## Sahne adı -> sırayla söylenecek dosyalar. Sayı, o kadar saniye sessizlik demektir.
const SAHNELER := {
	# 1. bölüm (zindan)
	"acilis": ["a1_babaanne", "a2_babaanne", "a3_kiz", "a4_babaanne", "a5_kiz", "a6_babaanne", "a7_babaanne"],
	"istek": ["b1_kiz", "b2_babaanne", "b3_kiz", "b4_babaanne", "b5_kiz", "b6_babaanne", "b7_kiz"],
	"uc_anahtar": ["c1_babaanne"],
	"kont": ["c2_babaanne"],
	"sut_ic": ["c3_babaanne"],
	"duvar": ["c4_babaanne"],
	"ninni": ["c5a_kiz", "c5b_babaanne", "c5c_kiz"],
	"etti_bir": ["c6a_babaanne", "c6b_kiz", "c6c_babaanne"],
	"sirke_bitti": ["d1_kiz", "d2_babaanne", "d3_kiz"],
	# 2. bölüm (kale içi)
	"kedi_istegi": ["2a1_kiz", "2a2_babaanne", "2a3_kiz", "2a4_babaanne", "2a5_kiz", "2a6_babaanne"],
	"sut_var_mi": ["2b2a_kiz", "2b2b_babaanne"],
	"delik": ["2b5a_kiz", "2b5b_babaanne"],
	"ben_actim": ["2b6_kiz"],
	"kahya": ["2b7a_babaanne", "2b7b_kiz", "2b7c_babaanne"],
	"etti_iki": ["2b8a_babaanne", "2b8b_kiz"],
	"kedi_kaldi": ["2c1_kiz", "2c2_babaanne", "2c3_kiz", "2c4_babaanne", "2c5_kiz"],
	"can_caldi": ["2d1_kiz", "2d2_babaanne"],
	# 3. bölüm (surlar ve Fırat)
	"karissin": ["3a1_kiz", "3a2_babaanne", "3a3_kiz", "3a4_babaanne"],
	"tulum": ["3b1a_kiz", "3b1b_babaanne"],
	"etti_uc": ["3b2_babaanne"],
	"ben_olayim": ["3b4a_kiz", "3b4b_babaanne"],
	"bastan": ["3b6_kiz"],
	"soguk": ["3b7a_kiz", "3b7b_babaanne"],
	"bitis": ["3c1_kiz", "3c2_babaanne", 1.0, "3c3_babaanne", 2.0, "3c4_babaanne"],
	# Kaybedince
	"yakalandi": ["e1_kiz", "e2_babaanne"],
	"sure_bitti": ["e3_babaanne", "e4_kiz", "e5_babaanne"],
}
const BOLUM3 := ["karissin", "tulum", "etti_uc", "ben_olayim", "bastan", "soguk", "bitis"]
## Her kaybedişte yeniden söylenenler.
const TEKRARLI := ["yakalandi", "sure_bitti"]
## Oyuncu hızlıysa sırada beklerken yenisi gelince atlananlar. Ötekiler mutlaka söylenir.
const ATLANIR := ["kont", "sut_ic", "duvar", "delik", "ben_actim", "kahya", "can_caldi", "tulum", "soguk"]
## İstendikten bu kadar saniye sonra söylenenler (takılana ipucu, şapırtıdan sonraki söz).
const GECIKME := {"sut_ic": 75.0, "delik": 45.0, "soguk": 1.5}
## Gecikme dolduğunda sağdaki sahne çoktan geçtiyse soldaki hiç söylenmez.
const VAZGEC := {"sut_ic": "duvar", "delik": "ben_actim"}
const ANAHTAR_SOZU := {1: "etti_bir", 2: "etti_iki", 3: "etti_uc"}

const METIN := {
	"a1_babaanne": "Bir varmış, bir yokmuş. Harput'ta bir kale yapılıyormuş.",
	"a2_babaanne": "E derken su bitmiş. Kovayı bir çekmişler, bomboş.",
	"a3_kiz": "Aaa!",
	"a4_babaanne": "Ne yapsınlar, harca süt dökmüşler. Kova kova.",
	"a5_kiz": "Süt mü? Kale süt mü içmiş?",
	"a6_babaanne": "İçmiş ya. Adı da Süt Kalesi kalmış.",
	"a7_babaanne": "Kalenin en altında da bir sirkeci çırağı varmış.",
	"b1_kiz": "Babaanne, babaanne! Adı Sirke Adam olsun!",
	"b2_babaanne": "Ne adam?",
	"b3_kiz": "Sirke Adam!",
	"b4_babaanne": "Kızım, çocuk sirke satıyor, ne adamı?",
	"b5_kiz": "Ya olsun! Gücü de olsun!",
	"b6_babaanne": "Hay Allah... İyi, peki. Bunun elinden bir sirke çıkarmış, foş diye! Koca duvarı eritirmiş.",
	"b7_kiz": "Vay be!",
	"c1_babaanne": "Ama kapılar kilitli tabii. Horozlar ötmeden üç anahtar bulmalıymış.",
	"c2_babaanne": "Bu hücrede eskiden bir kont kalmış.",
	"c3_babaanne": "Sütünü iç kuzum, bak bekledi. Kesilecek şimdi.",
	"c4_babaanne": "Gördün mü, duvarın içindeki süt kesilmiş.",
	"c5a_kiz": "Adama ne yaptı?",
	"c5b_babaanne": "Şey... ninni söyledi. Uyudu adam.",
	"c5c_kiz": "Koca adam!",
	"c6a_babaanne": "Sarnıcın dibinden ne çıkmış?",
	"c6b_kiz": "Anahtar!",
	"c6c_babaanne": "Hah. Etti bir.",
	"d1_kiz": "A, bitti! Sirkesi bitti!",
	"d2_babaanne": "Bitti ya, bitti.",
	"d3_kiz": "E ama daha iki anahtar var.",
	"e1_kiz": "Hayır ya! Öyle bitmesin.",
	"e2_babaanne": "Dur dur... saklambaç oynuyorlarmış. Nerede kalmıştık?",
	"e3_babaanne": "Horozlar da ötmüş...",
	"e4_kiz": "Ama bulamadı ki daha!",
	"e5_babaanne": "E sen beni lafa tuttun.",
	"2a1_kiz": "Kedisi olsun!",
	"2a2_babaanne": "Dur kızım, kedi nereden çıktı?",
	"2a3_kiz": "Sirkesi bitti ya.",
	"2a4_babaanne": "Sirkenin yerine kedi, öyle mi?",
	"2a5_kiz": "Öyle!",
	"2a6_babaanne": "Kilerde bir tane varmış. Sütü içmiş diye kafese koymuşlar.",
	"2b2a_kiz": "Süt var mı, diyor.",
	"2b2b_babaanne": "Hâlâ mı süt?",
	"2b5a_kiz": "Kedi ne yapıyor?",
	"2b5b_babaanne": "Deliğe bakıyormuş.",
	"2b6_kiz": "Ben açtım, diyor!",
	"2b7a_babaanne": "Kâhya üç not yazmış, ikisi yalan.",
	"2b7b_kiz": "Niye?",
	"2b7c_babaanne": "Hırsız şaşırsın diye.",
	"2b8a_babaanne": "Etti iki.",
	"2b8b_kiz": "Bir tane kaldı!",
	"2c1_kiz": "Gelmiyor!",
	"2c2_babaanne": "Kedi bu, canı isterse gelir.",
	"2c3_kiz": "Süt kaldı, diyor.",
	"2c4_babaanne": "Bırak içsin.",
	"2c5_kiz": "E, tek başına kaldı şimdi.",
	"2d1_kiz": "Çan çaldı!",
	"2d2_babaanne": "Yemek çanıymış o, kızım.",
	"3a1_kiz": "Şimdi ortalık karışsın!",
	"3a2_babaanne": "Uykudan önce mi kızım?",
	"3a3_kiz": "Azıcık!",
	"3a4_babaanne": "Azıcık karışsın bakalım.",
	"3b1a_kiz": "O ne?",
	"3b1b_babaanne": "Tulum. Keçi derisinden.",
	"3b2_babaanne": "Etti üç.",
	"3b4a_kiz": "Şimdi Sirke Adam ben olayım!",
	"3b4b_babaanne": "Ol bakalım.",
	"3b6_kiz": "Olmadı, baştan!",
	"3b7a_kiz": "Soğuk!",
	"3b7b_babaanne": "Fırat bu, soğuk olur.",
	"3c1_kiz": "Geçtim mi?",
	"3c2_babaanne": "Geçtin ya.",
	"3c3_babaanne": "Kızım?",
	"3c4_babaanne": "Uyumuş. İyi geceler Sirke Adam.",
}

var _sira: Array[String] = []
var _satirlar: Array = []
var _calindi := {}
var _konusuyor := false
## Her susturmada artar; eskiden kalan bekleyişler bununla anlaşılıp bırakılır.
var _nesil := 0
var _kalan_sure := 1.0
var _ses := AudioStreamPlayer.new()
var _yazi := Label.new()


func _ready() -> void:
	layer = 20
	_ses.volume_db = 3.0
	_ses.finished.connect(_replik_bitti)
	add_child(_ses)
	_yazi.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_yazi.offset_left = 140.0
	_yazi.offset_right = -140.0
	_yazi.offset_top = -200.0
	_yazi.offset_bottom = -122.0
	_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_yazi.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_yazi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_yazi.add_theme_font_size_override("font_size", 24)
	_yazi.add_theme_color_override("font_outline_color", Color.BLACK)
	_yazi.add_theme_constant_override("outline_size", 7)
	_yazi.visible = false
	add_child(_yazi)
	# Deneme kolaylığı: "-- bolum3" ile açılınca önceki bölümlerin masalı anlatılmaz.
	if "bolum3" in OS.get_cmdline_user_args():
		for ad: String in SAHNELER:
			if ad not in BOLUM3 and ad not in TEKRARLI:
				_calindi[ad] = true
	Olaylar.replik.connect(iste)
	Olaylar.oyun_basladi.connect(_oyun_basladi)
	Olaylar.oyun_bitti.connect(_oyun_bitti)
	Olaylar.sure_degisti.connect(func(kalan: float) -> void: _kalan_sure = kalan)
	Olaylar.anahtar_alindi.connect(func(sayi: int) -> void:
		if ANAHTAR_SOZU.has(sayi):
			iste(ANAHTAR_SOZU[sayi]))


## Babaanne ya da kız şu an konuşuyor mu? (Muhafız bağırışları bunu bekler.)
func konusuyor() -> bool:
	return _konusuyor


func iste(ad: String) -> void:
	if not SAHNELER.has(ad):
		push_warning("Hikaye: bilinmeyen sahne '%s'" % ad)
		return
	if _calindi.has(ad):
		return
	if GECIKME.has(ad):
		var nesil := _nesil
		await get_tree().create_timer(GECIKME[ad]).timeout
		if nesil != _nesil or _calindi.has(ad) or _calindi.has(VAZGEC.get(ad, "")):
			return
	if ad not in TEKRARLI:
		_calindi[ad] = true
	_sira.assign(_sira.filter(func(bekleyen: String) -> bool: return bekleyen not in ATLANIR))
	_sira.append(ad)
	if not _konusuyor:
		_sonraki()


func _sonraki() -> void:
	if _satirlar.is_empty():
		if _sira.is_empty():
			_konusuyor = false
			_yazi.visible = false
			return
		_satirlar = SAHNELER[_sira.pop_front()].duplicate()
	_konusuyor = true
	var satir: Variant = _satirlar.pop_front()
	if satir is float:
		_yazi.visible = false
		_bekle(satir)
		return
	var babaanne: bool = satir.ends_with("babaanne")
	_yazi.text = ("Babaanne: " if babaanne else "Kız: ") + METIN.get(satir, "")
	_yazi.add_theme_color_override("font_color", BABAANNE_RENGI if babaanne else KIZ_RENGI)
	_yazi.visible = true
	_ses.stream = load(KLASOR + satir + ".ogg")
	_ses.play()


func _replik_bitti() -> void:
	_bekle(ARA)


func _bekle(sure: float) -> void:
	var nesil := _nesil
	await get_tree().create_timer(sure).timeout
	if nesil == _nesil:
		_sonraki()


func _sus() -> void:
	_nesil += 1
	_sira.clear()
	_satirlar.clear()
	_ses.stop()
	_konusuyor = false
	_yazi.visible = false


## Masal oyunla başlar. Yeniden oynarken söylenmiş olanlar tekrarlanmaz.
func _oyun_basladi() -> void:
	_sus()
	_kalan_sure = 1.0
	for ad: String in ["istek", "uc_anahtar", "sut_ic"]:
		iste(ad)


func _oyun_bitti(kazandi: bool) -> void:
	_sus()
	if kazandi:
		return
	iste("sure_bitti" if _kalan_sure <= 0.0 else "yakalandi")
