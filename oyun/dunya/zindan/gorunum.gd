extends RefCounted
## Zindanın görünüm ayarları. Bir şey bozuk ya da yavaş görünürse yalnız ilgili anahtarı false yap.

const DOKU := true
const GENIS_TON := true
const GOLGE := true
const KABARTMA := true
const ALEV_CEKIRDEGI := true
## Kapalıysa su düz boya olur, ışık ağı da görünmez.
const SU_YANSIMASI := true
const SU_ISIK_AGI := true
const SIS := true
const PARLAMA := true

const SU_SHADER := preload("res://dunya/zindan/su.gdshader")
const ALEV_SHADER := preload("res://dunya/zindan/alev.gdshader")

static var _ton_gurultusu: FastNoiseLite


## Taşların ortak malzemesi: dikişsiz gürültü dokusu ve aynı gürültüden kabartma.
static func tas(boya: StandardMaterial3D) -> void:
	if not (DOKU or KABARTMA):
		return
	boya.uv1_triplanar = true
	boya.uv1_scale = Vector3.ONE * 0.4
	boya.uv1_triplanar_sharpness = 4.0
	if DOKU:
		var gecis := Gradient.new()
		gecis.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		gecis.colors = PackedColorArray([Color(0.72, 0.7, 0.68), Color(0.86, 0.85, 0.84), Color(0.92, 0.91, 0.9), Color.WHITE])
		var doku := _gurultu_dokusu()
		doku.color_ramp = gecis
		boya.albedo_texture = doku
		# Dokunun kararttığı kadar geri aç: ortalama renk eskisi gibi kalsın.
		boya.albedo_color = Color(0.97, 0.97, 0.97)
	if KABARTMA:
		var kabartma := _gurultu_dokusu()
		kabartma.as_normal_map = true
		kabartma.bump_strength = 5.0
		boya.normal_enabled = true
		boya.normal_texture = kabartma
		boya.normal_scale = 0.8


static func _gurultu_dokusu() -> NoiseTexture2D:
	var gurultu := FastNoiseLite.new()
	gurultu.seed = 1122
	gurultu.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	gurultu.frequency = 0.018
	gurultu.fractal_octaves = 5
	gurultu.fractal_gain = 0.6
	var doku := NoiseTexture2D.new()
	doku.width = 256
	doku.height = 256
	doku.seamless = true
	doku.noise = gurultu
	return doku


## Geniş alanlarda yavaş ton farkı. Köşe rengine işlenir, ekran kartına yükü yok.
static func genis_ton(renk: Color, yer: Vector3) -> Color:
	if not GENIS_TON:
		return renk
	if not _ton_gurultusu:
		_ton_gurultusu = FastNoiseLite.new()
		_ton_gurultusu.seed = 7
		_ton_gurultusu.frequency = 0.09
	var k := 1.0 + clampf(_ton_gurultusu.get_noise_3dv(yer) * 0.35, -0.18, 0.18)
	return Color(renk.r * k, renk.g * k, renk.b * k)


static func ortam(dugum: WorldEnvironment, ay: DirectionalLight3D) -> void:
	var o := dugum.environment
	if GOLGE:
		ay.light_energy = 0.5
		o.ambient_light_energy = 0.42
		ay.shadow_enabled = true
		ay.shadow_opacity = 0.85
		ay.shadow_blur = 1.5
		ay.shadow_bias = 0.06
		ay.shadow_normal_bias = 1.5
		ay.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		# Kamera 40 metre geride durur; mesafe onu da kapsamalı.
		ay.directional_shadow_max_distance = 75.0
		ay.directional_shadow_fade_start = 0.95
	if SIS:
		# Ortografik kamerada derinlik sisi her yeri eşit boyar; yalnız yükseklik sisi var.
		o.fog_enabled = true
		o.fog_light_color = Color(0.07, 0.13, 0.19)
		o.fog_density = 0.0
		o.fog_sky_affect = 0.0
		o.fog_height = -0.5
		o.fog_height_density = 0.3
	if PARLAMA:
		o.glow_enabled = true
		o.glow_intensity = 5.0
		o.glow_strength = 1.6
		o.glow_bloom = 0.0
		o.glow_hdr_threshold = 1.1
		o.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE


static func alev() -> Material:
	if ALEV_CEKIRDEGI:
		var parlak := ShaderMaterial.new()
		parlak.shader = ALEV_SHADER
		return parlak
	var duz := StandardMaterial3D.new()
	duz.albedo_color = Color(1.0, 0.7, 0.25)
	duz.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return duz


static func su(boyut: Vector2, orta: Vector3, dip: float) -> Material:
	if SU_YANSIMASI:
		var dalgali := ShaderMaterial.new()
		dalgali.shader = SU_SHADER
		# Su yarı saydam; nöbetçinin görüş alanı onun üstüne çizilsin.
		dalgali.render_priority = -1
		dalgali.set_shader_parameter("yari_boyut", boyut / 2.0)
		dalgali.set_shader_parameter("orta", Vector2(orta.x, orta.z))
		dalgali.set_shader_parameter("dip", dip)
		dalgali.set_shader_parameter("ag_gucu", 1.0 if SU_ISIK_AGI else 0.0)
		return dalgali
	var duz := StandardMaterial3D.new()
	duz.albedo_color = Color(0.1, 0.33, 0.4)
	duz.roughness = 0.15
	return duz
