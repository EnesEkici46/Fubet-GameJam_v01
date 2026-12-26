class_name KarakterCanlandirici
extends Node
## Karakter modellerini (gorsel/karakter) hazır animasyonlarla (gorsel/animasyon, Mixamo) oynatır.
## Mixamo iskeleti bizim iskelete açılışta bir kez uyarlanır; sonuç model başına saklanır.
## Kullanım: modelin (FBX) çocuğu olarak ekle; sahibi her karede `hiz` değerini (metre/saniye) yazsın.
## Tek seferlik hareket için `oynat("ad")`. Yeni animasyon: FBX'i gorsel/animasyon'a koy, ANIMASYONLAR'a ekle.

## Karakterin o anki hızı. Sahibi günceller.
var hiz := 0.0
## Boş değilse karakter bu hareketin son karesinde başlar ve orada kalır (yerde yatan nöbetçi gibi).
var baslangic := ""
## Sıfırdan büyükse hareket saniyede bu kadar kez güncellenir. Modeller ağır (yüz bin köşeden çok);
## her karede yeniden hesaplamak web'de hızı düşürüyor, uzaktaki nöbetçide fark görünmüyor.
var kare_hizi := 0.0
var _birikim := 0.0

## ad -> {dosya, dongu}. "bekle", "yuru" ve "kos" hıza göre kendiliğinden seçilir.
const ANIMASYONLAR := {
	"bekle": {"dosya": "res://gorsel/animasyon/bekle.fbx", "dongu": true},
	"yuru": {"dosya": "res://gorsel/animasyon/yurume.fbx", "dongu": true},
	"kos": {"dosya": "res://gorsel/animasyon/kos.fbx", "dongu": true},
	"firlat": {"dosya": "res://gorsel/animasyon/firlat.fbx", "dongu": false},
	"yigil": {"dosya": "res://gorsel/animasyon/yigil.fbx", "dongu": false},
}
## Mixamo kemiği -> bizim kemik.
const ESLEME := {
	"Hips": "pelvis", "Spine": "spine_01", "Spine1": "spine_03", "Spine2": "spine_05", "Neck": "neck_01", "Head": "head",
	"LeftShoulder": "clavicle_l", "LeftArm": "upperarm_l", "LeftForeArm": "lowerarm_l", "LeftHand": "hand_l",
	"RightShoulder": "clavicle_r", "RightArm": "upperarm_r", "RightForeArm": "lowerarm_r", "RightHand": "hand_r",
	"LeftUpLeg": "thigh_l", "LeftLeg": "calf_l", "LeftFoot": "foot_l", "LeftToeBase": "ball_l",
	"RightUpLeg": "thigh_r", "RightLeg": "calf_r", "RightFoot": "foot_r", "RightToeBase": "ball_r",
}
## Dinlenme duruşu T duruşuna çevrilecek uzuvlar: kemik -> [yönü veren çocuk kemik, T duruşundaki yön].
## İskelet uzayı: X karakterin solu, Z yukarı, -Y ön.
const UZUVLAR := {
	"upperarm_l": ["lowerarm_l", Vector3.RIGHT], "lowerarm_l": ["hand_l", Vector3.RIGHT],
	"upperarm_r": ["lowerarm_r", Vector3.LEFT], "lowerarm_r": ["hand_r", Vector3.LEFT],
	"thigh_l": ["calf_l", Vector3.FORWARD], "thigh_r": ["calf_r", Vector3.FORWARD],
	"calf_l": ["foot_l", Vector3.FORWARD], "calf_r": ["foot_r", Vector3.FORWARD],
}
const KARE := 1.0 / 30.0
## Kodla kurulan duruşlar: kemik -> [eksen, açı, sarsıntı payı, ...]. T duruşundan başlar.
## X etrafında artı açı öne eğer; Z etrafında eksi açı sol kolu öne getirir.
## Sıralı hareketler: [zaman, duruş] kareleri; aradaki açılar yumuşak geçer, sonda durur.
## Her karede aynı kemikler ve aynı eksen sırası yazılır.
## Kol için: BACK kolu öne savurur, UP (eksi) aşağı indirir, RIGHT öndeki kolu aşağı eğer.
const _KOL_ASAGI := [Vector3.BACK, 0.0, 0.0, Vector3.UP, -1.2, 0.0, Vector3.RIGHT, 0.0, 0.0]
const _KOL_UZAN := [Vector3.BACK, 1.45, 0.0, Vector3.UP, 0.0, 0.0, Vector3.RIGHT, 0.12, 0.0]
const _KOL_GOGUS := [Vector3.BACK, 1.0, 0.0, Vector3.UP, 0.0, 0.0, Vector3.RIGHT, 0.25, 0.0]
const _KOL_CEP := [Vector3.BACK, 0.15, 0.0, Vector3.UP, -1.0, 0.0, Vector3.RIGHT, 0.0, 0.0]
const _SOL_KOL := [Vector3.UP, 1.2, 0.0]
const DIK := {
	"thigh_l": [Vector3.RIGHT, 0.0, 0.0], "thigh_r": [Vector3.RIGHT, 0.0, 0.0],
	"calf_l": [Vector3.RIGHT, 0.0, 0.0], "calf_r": [Vector3.RIGHT, 0.0, 0.0],
	"foot_l": [Vector3.RIGHT, 0.0, 0.0], "foot_r": [Vector3.RIGHT, 0.0, 0.0],
	"spine_01": [Vector3.RIGHT, 0.0, 0.0], "spine_03": [Vector3.RIGHT, 0.0, 0.0],
	"head": [Vector3.RIGHT, 0.0, 0.0], "upperarm_l": _SOL_KOL, "upperarm_r": _KOL_ASAGI,
}
const YERE_UZAN := {
	"thigh_l": [Vector3.RIGHT, -1.05, 0.0], "thigh_r": [Vector3.RIGHT, -1.05, 0.0],
	"calf_l": [Vector3.RIGHT, 2.1, 0.0], "calf_r": [Vector3.RIGHT, 2.1, 0.0],
	"foot_l": [Vector3.RIGHT, -1.05, 0.0], "foot_r": [Vector3.RIGHT, -1.05, 0.0],
	"spine_01": [Vector3.RIGHT, 0.95, 0.0], "spine_03": [Vector3.RIGHT, 0.55, 0.0],
	"head": [Vector3.RIGHT, -0.25, 0.0], "upperarm_l": [Vector3.UP, 0.9, 0.0],
	"upperarm_r": [Vector3.BACK, 1.5, 0.0, Vector3.UP, 0.0, 0.0, Vector3.RIGHT, 0.07, 0.0],
}
const ELLE_SIRASI := {
	"yerden_al": [[0.0, DIK], [0.6, YERE_UZAN], [0.73, YERE_UZAN], [1.4, DIK]],
	# Duvardaki anahtara uzanır, alır, göğüs hizasına getirip bakar, cebine atar.
	"anahtar_al": [
		[0.0, {"upperarm_r": _KOL_ASAGI, "lowerarm_r": [Vector3.BACK, 0.0, 0.0], "head": [Vector3.RIGHT, 0.0, 0.0], "spine_01": [Vector3.RIGHT, 0.0, 0.0], "upperarm_l": _SOL_KOL}],
		[0.7, {"upperarm_r": _KOL_UZAN, "lowerarm_r": [Vector3.BACK, 0.1, 0.0], "head": [Vector3.RIGHT, 0.0, 0.0], "spine_01": [Vector3.RIGHT, 0.14, 0.0], "upperarm_l": _SOL_KOL}],
		[1.1, {"upperarm_r": _KOL_UZAN, "lowerarm_r": [Vector3.BACK, 0.1, 0.0], "head": [Vector3.RIGHT, 0.0, 0.0], "spine_01": [Vector3.RIGHT, 0.14, 0.0], "upperarm_l": _SOL_KOL}],
		[1.8, {"upperarm_r": _KOL_GOGUS, "lowerarm_r": [Vector3.BACK, 1.35, 0.0], "head": [Vector3.RIGHT, 0.4, 0.0], "spine_01": [Vector3.RIGHT, 0.04, 0.0], "upperarm_l": _SOL_KOL}],
		[2.7, {"upperarm_r": _KOL_GOGUS, "lowerarm_r": [Vector3.BACK, 1.25, 0.0], "head": [Vector3.RIGHT, 0.4, 0.0], "spine_01": [Vector3.RIGHT, 0.04, 0.0], "upperarm_l": _SOL_KOL}],
		[3.3, {"upperarm_r": _KOL_CEP, "lowerarm_r": [Vector3.BACK, 0.7, 0.0], "head": [Vector3.RIGHT, 0.15, 0.0], "spine_01": [Vector3.RIGHT, 0.0, 0.0], "upperarm_l": _SOL_KOL}],
		[3.8, {"upperarm_r": _KOL_ASAGI, "lowerarm_r": [Vector3.BACK, 0.0, 0.0], "head": [Vector3.RIGHT, 0.0, 0.0], "spine_01": [Vector3.RIGHT, 0.0, 0.0], "upperarm_l": _SOL_KOL}],
	],
}
const ELLE_SURESI := {"bakin": [2.6, 1.0]}
const ELLE := {
	# Anahtarı göğüs hizasında tutar, başını ve gövdesini önce bir yana sonra öbür yana çevirir.
	"bakin": {
		"spine_01": [Vector3.BACK, 0.0, 0.35],
		"head": [Vector3.BACK, 0.0, 0.85],
		"upperarm_r": [Vector3.BACK, 1.0, 0.0, Vector3.RIGHT, -0.2, 0.0],
		"lowerarm_r": [Vector3.BACK, 1.3, 0.0],
		"upperarm_l": [Vector3.UP, 1.2, 0.0],
	},
	# Boğan: öne eğilmiş, iki kol önde ve içe kıvrık, sıkıyor.
	"bog": {
		"spine_01": [Vector3.RIGHT, 0.22, 0.03],
		"upperarm_l": [Vector3.BACK, -1.25, 0.04, Vector3.RIGHT, -0.15, 0.0],
		"upperarm_r": [Vector3.BACK, 1.25, -0.04, Vector3.RIGHT, -0.15, 0.0],
		"lowerarm_l": [Vector3.BACK, -0.75, 0.06],
		"lowerarm_r": [Vector3.BACK, 0.75, -0.06],
		"thigh_l": [Vector3.RIGHT, -0.25, 0.0], "calf_l": [Vector3.RIGHT, 0.3, 0.0],
		"thigh_r": [Vector3.RIGHT, 0.2, 0.0],
	},
	# Boğulan: geriye kaykılmış, eller boğazında, dizler bükük, çırpınıyor.
	"bogul": {
		"spine_01": [Vector3.RIGHT, -0.18, 0.05, Vector3.UP, 0.0, 0.1],
		"head": [Vector3.RIGHT, -0.3, 0.06],
		"upperarm_l": [Vector3.BACK, -1.1, 0.08, Vector3.RIGHT, -0.3, 0.05],
		"upperarm_r": [Vector3.BACK, 1.1, -0.08, Vector3.RIGHT, -0.3, 0.05],
		"lowerarm_l": [Vector3.BACK, -2.0, 0.1],
		"lowerarm_r": [Vector3.BACK, 2.0, -0.1],
		"thigh_l": [Vector3.RIGHT, -0.2, 0.06], "calf_l": [Vector3.RIGHT, 0.4, 0.0],
		"thigh_r": [Vector3.RIGHT, -0.1, -0.06], "calf_r": [Vector3.RIGHT, 0.25, 0.0],
	},
}
# Mixamo uzayı (Y yukarı, +Z ön) -> bizim iskelet uzayı (Z yukarı, -Y ön).
const CEVIRME := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))

static var _kitapliklar := {}

var _oynatici: AnimationPlayer
var _tek_seferlik := ""
var _sonda_kal := false


func _ready() -> void:
	var model: Node = get_parent()
	var bulunan := model.find_children("*", "Skeleton3D", true, false)
	if bulunan.is_empty():
		set_process(false)
		return
	var iskelet: Skeleton3D = bulunan[0]
	var anahtar: String = model.scene_file_path
	if not _kitapliklar.has(anahtar):
		_kitapliklar[anahtar] = _kitaplik_kur(iskelet, str(model.get_path_to(iskelet)))
	_oynatici = AnimationPlayer.new()
	model.add_child.call_deferred(_oynatici)
	await _oynatici.ready
	_oynatici.add_animation_library("", _kitapliklar[anahtar])
	if kare_hizi > 0.0:
		_oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_birikim = randf() / kare_hizi
	_oynatici.animation_finished.connect(func(_ad: StringName) -> void:
		if not _sonda_kal:
			_tek_seferlik = "")
	if baslangic != "" and _oynatici.has_animation(baslangic):
		_tek_seferlik = baslangic
		_sonda_kal = true
		_oynatici.play(baslangic)
		_oynatici.seek(_oynatici.get_animation(baslangic).length, true)
		return
	_oynatici.play("bekle")
	_oynatici.seek(randf(), true)


func _process(delta: float) -> void:
	if not _oynatici or not _oynatici.is_inside_tree():
		return
	if kare_hizi > 0.0:
		_birikim += delta
		if _birikim >= 1.0 / kare_hizi:
			_oynatici.advance(_birikim)
			_birikim = 0.0
	if _tek_seferlik != "":
		return
	var ad := "bekle"
	if hiz > 3.2 and _oynatici.has_animation("kos"):
		ad = "kos"
	elif hiz > 0.3:
		ad = "yuru"
	if _oynatici.current_animation != ad and _oynatici.has_animation(ad):
		_oynatici.play(ad, 0.2)
	_oynatici.speed_scale = {"yuru": clampf(hiz / 1.6, 0.6, 2.2), "kos": clampf(hiz / 4.5, 0.7, 1.6)}.get(ad, 1.0)


## Bir hareketi oynatır; bitene (ya da `birak()` çağrılana) kadar yürüme ve bekleme devreye girmez.
## `sonda_kal` doğruysa hareket bitince son karede kalır (yere yığılma gibi).
func oynat(ad: String, hizi := 1.0, sonda_kal := false) -> void:
	if not _oynatici or not _oynatici.has_animation(ad):
		return
	_tek_seferlik = ad
	_sonda_kal = sonda_kal
	_oynatici.speed_scale = hizi
	_oynatici.play(ad, 0.15)
	_oynatici.seek(0.0)


func birak() -> void:
	_tek_seferlik = ""
	_sonda_kal = false


static func _kitaplik_kur(iskelet: Skeleton3D, yol: String) -> AnimationLibrary:
	var kitaplik := AnimationLibrary.new()
	# Hedef iskelet: dinlenme duruşunu T duruşuna çeviren düzeltmeyle birlikte.
	var adet := iskelet.get_bone_count()
	var dinlenme: Array[Basis] = []
	var duzeltme: Array[Basis] = []
	for i in adet:
		dinlenme.append(iskelet.get_bone_global_rest(i).basis.orthonormalized())
		duzeltme.append(Basis())
	for ad: String in UZUVLAR:
		var no := iskelet.find_bone(ad)
		var cocuk := iskelet.find_bone(UZUVLAR[ad][0])
		if no < 0 or cocuk < 0:
			continue
		var yon := (iskelet.get_bone_global_rest(cocuk).origin - iskelet.get_bone_global_rest(no).origin).normalized()
		duzeltme[no] = Basis(Quaternion(yon, UZUVLAR[ad][1]))
	for cift: Array in [["hand_l", "lowerarm_l"], ["hand_r", "lowerarm_r"], ["foot_l", "calf_l"], ["foot_r", "calf_r"]]:
		if iskelet.find_bone(cift[0]) >= 0 and iskelet.find_bone(cift[1]) >= 0:
			duzeltme[iskelet.find_bone(cift[0])] = duzeltme[iskelet.find_bone(cift[1])]
	var pelvis := iskelet.find_bone("pelvis")
	for ad: String in ANIMASYONLAR:
		if not ResourceLoader.exists(ANIMASYONLAR[ad].dosya):
			continue
		var kaynak: Node = load(ANIMASYONLAR[ad].dosya).instantiate()
		var k_iskelet: Skeleton3D = kaynak.find_children("*", "Skeleton3D", true, false)[0]
		var k_oynatici: AnimationPlayer = kaynak.find_children("*", "AnimationPlayer", true, false)[0]
		# Mixamo dosyasında asıl hareket "mixamo_com" adındadır; "Take 001" boş T duruşudur.
		var k_adlar := k_oynatici.get_animation_list()
		var k_anim := k_oynatici.get_animation("mixamo_com" if "mixamo_com" in k_adlar else k_adlar[0])
		# hedef kemik no -> kaynak kemik no
		var esler := {}
		for k_ad: String in ESLEME:
			var k_no := k_iskelet.find_bone("mixamorig_" + k_ad)
			var h_no := iskelet.find_bone(ESLEME[k_ad])
			if k_no >= 0 and h_no >= 0:
				esler[h_no] = k_no
		var k_kalca := k_iskelet.find_bone("mixamorig_Hips")
		var olcek := iskelet.get_bone_global_rest(pelvis).origin.z / k_iskelet.get_bone_global_rest(k_kalca).origin.y
		var anim := Animation.new()
		anim.length = k_anim.length
		anim.loop_mode = Animation.LOOP_LINEAR if ANIMASYONLAR[ad].dongu else Animation.LOOP_NONE
		var izler := {}
		for h_no: int in esler:
			var iz := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(iz, "%s:%s" % [yol, iskelet.get_bone_name(h_no)])
			izler[h_no] = iz
		var yer_izi := anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(yer_izi, "%s:pelvis" % yol)
		var t := 0.0
		while t <= k_anim.length + 0.001:
			# Kaynak iskeletin o andaki genel duruşu elle hesaplanır (sahne dışında iskelet güncellenmez).
			var k_yerel := {}
			var k_kalca_yeri := k_iskelet.get_bone_rest(k_kalca).origin
			for iz in k_anim.get_track_count():
				var k_no := k_iskelet.find_bone(str(k_anim.track_get_path(iz)).get_slice(":", 1))
				if k_no < 0:
					continue
				if k_anim.track_get_type(iz) == Animation.TYPE_ROTATION_3D:
					k_yerel[k_no] = Basis(k_anim.rotation_track_interpolate(iz, t))
				elif k_anim.track_get_type(iz) == Animation.TYPE_POSITION_3D and k_no == k_kalca:
					k_kalca_yeri = k_anim.position_track_interpolate(iz, t)
			var k_genel: Array[Basis] = []
			for i in k_iskelet.get_bone_count():
				var yerel: Basis = k_yerel.get(i, k_iskelet.get_bone_rest(i).basis.orthonormalized())
				var k_ust := k_iskelet.get_bone_parent(i)
				k_genel.append(k_genel[k_ust] * yerel if k_ust >= 0 else yerel)
			var genel: Array[Basis] = []
			for i in adet:
				var ust := iskelet.get_bone_parent(i)
				var ust_genel := genel[ust] if ust >= 0 else Basis()
				if esler.has(i):
					var k_no: int = esler[i]
					var fark := k_genel[k_no] * k_iskelet.get_bone_global_rest(k_no).basis.orthonormalized().inverse()
					genel.append(CEVIRME * fark * CEVIRME.inverse() * duzeltme[i] * dinlenme[i])
					anim.rotation_track_insert_key(izler[i], t, (ust_genel.inverse() * genel[i]).get_rotation_quaternion())
				else:
					genel.append(ust_genel * iskelet.get_bone_rest(i).basis.orthonormalized())
			var kayma := k_kalca_yeri - k_iskelet.get_bone_rest(k_kalca).origin
			if ANIMASYONLAR[ad].dongu:
				# Döngülü harekette karakter yerinde kalsın; yalnız yukarı aşağı oynasın.
				kayma = Vector3(0.0, kayma.y, 0.0)
			anim.position_track_insert_key(yer_izi, t, iskelet.get_bone_rest(pelvis).origin
					+ iskelet.get_bone_global_rest(iskelet.get_bone_parent(pelvis)).basis.inverse() * (CEVIRME * kayma * olcek))
			t += KARE
		kaynak.free()
		kitaplik.add_animation(ad, anim)
	# Hazır dosyası olmayan hareketler kodla kurulur.
	for ad: String in ELLE.keys() + ELLE_SIRASI.keys():
		kitaplik.add_animation(ad, _elle_kur(iskelet, yol, dinlenme, duzeltme, ad))
	return kitaplik


## Sıralı harekette o andaki duruş: iki komşu karenin açıları yumuşak geçişle karıştırılır.
static func _sira_durusu(kareler: Array, t: float) -> Dictionary:
	var no := 0
	while no < kareler.size() - 2 and t > kareler[no + 1][0]:
		no += 1
	var a: Dictionary = kareler[no][1]
	var b: Dictionary = kareler[no + 1][1]
	var oran := smoothstep(kareler[no][0], kareler[no + 1][0], t)
	var sonuc := {}
	for kemik: String in a:
		var acilar: Array = (a[kemik] as Array).duplicate()
		for k in range(1, acilar.size(), 3):
			acilar[k] = lerpf(a[kemik][k], b[kemik][k], oran)
		sonuc[kemik] = acilar
	return sonuc


## Elle yazılmış bir duruşu, hafif sarsıntılı döngülü harekete çevirir. Her kemiğin dönüşü iskelet
## uzayında ve üst kemiğin dönüşünün üstüne verilir (T duruşundan başlar).
static func _elle_kur(iskelet: Skeleton3D, yol: String, dinlenme: Array[Basis], duzeltme: Array[Basis], ad: String) -> Animation:
	var sirali := ELLE_SIRASI.has(ad)
	var durus: Dictionary = {} if sirali else ELLE[ad]
	var anim := Animation.new()
	# [süre, süre içindeki salınım sayısı]; yazılmamışsa kısa ve hızlı sarsıntı.
	var olcu: Array = ELLE_SURESI.get(ad, [0.6, 2.0])
	anim.length = ELLE_SIRASI[ad][-1][0] if sirali else olcu[0]
	anim.loop_mode = Animation.LOOP_NONE if sirali else Animation.LOOP_LINEAR
	var hedefler := {}
	for h_ad: String in ESLEME.values():
		var no := iskelet.find_bone(h_ad)
		if no >= 0:
			hedefler[no] = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(hedefler[no], "%s:%s" % [yol, h_ad])
	var t := 0.0
	while t <= anim.length + 0.001:
		var sarsinti := 0.0 if sirali else sin(t / anim.length * TAU * olcu[1])
		if sirali:
			durus = _sira_durusu(ELLE_SIRASI[ad], t)
		var birikim: Array[Basis] = []
		var genel: Array[Basis] = []
		for i in iskelet.get_bone_count():
			var ust := iskelet.get_bone_parent(i)
			var ust_birikim := birikim[ust] if ust >= 0 else Basis()
			var ust_genel := genel[ust] if ust >= 0 else Basis()
			if hedefler.has(i):
				var donus := Basis()
				var kemik_adi := iskelet.get_bone_name(i)
				if durus.has(kemik_adi):
					var acilar: Array = durus[kemik_adi]
					# [eksen, açı, sarsıntı payı] üçlüleri sırayla uygulanır.
					for k in range(0, acilar.size(), 3):
						donus = Basis(acilar[k], acilar[k + 1] + sarsinti * acilar[k + 2]) * donus
				birikim.append(ust_birikim * donus)
				genel.append(birikim[i] * duzeltme[i] * dinlenme[i])
				anim.rotation_track_insert_key(hedefler[i], t, (ust_genel.inverse() * genel[i]).get_rotation_quaternion())
			else:
				birikim.append(ust_birikim)
				genel.append(ust_genel * iskelet.get_bone_rest(i).basis.orthonormalized())
		t += KARE
	return anim
