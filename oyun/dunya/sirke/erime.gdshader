shader_type spatial;
render_mode cull_disabled;
// Beyaz duvarın taşı. Sirkenin değdiği yerden (merkez) dışa doğru erir, kenarı sirke rengi yanar.

uniform mat4 ters; // dünyadan duvarın kendi uzayına
uniform vec2 merkez = vec2(0.0, 0.9);
uniform float yari = 0.6; // geçidin yarı genişliği (metre)
uniform float erime = 0.0; // 0 sağlam, 1 geçit açık
uniform float kor = 0.0; // eriyen kenarın parlaklığı
uniform vec3 sirke : source_color = vec3(0.6, 0.85, 0.15);

varying vec3 yer;
varying float ton;

float rasgele(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5);
}

float gurultu(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(rasgele(i), rasgele(i + vec2(1.0, 0.0)), f.x),
			mix(rasgele(i + vec2(0.0, 1.0)), rasgele(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	yer = (ters * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 orta = (ters * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	ton = mix(0.68, 0.88, rasgele(floor(orta.xy * 10.0)));
}

void fragment() {
	// Önce küçük bir delik, sonra aşağı ve yukarı uzayan geçit.
	float en = max(yari * erime, 0.001);
	float boy = max(4.5 * erime * erime, 0.001);
	vec2 fark = yer.xy - merkez;
	float kenar = (length(fark / vec2(en, boy)) - 1.0) * en;
	// Aşağı akan pürüz: kenar düz kesik değil, damla damla olsun.
	kenar += (gurultu(vec2(yer.x * 9.0 + yer.z * 4.0, yer.y * 3.0 + erime * 5.0)) - 0.5) * 0.14 * min(erime * 4.0, 1.0);
	if (erime > 0.0 && kenar < 0.0) {
		discard;
	}
	float islak = erime > 0.0 ? smoothstep(0.16, 0.0, kenar) : 0.0;
	// Zindan taşının kireçli, biraz soluk hâli; benekler komşu duvarların dokusuna uysun.
	float benek = gurultu(yer.xy * 7.0 + yer.z * 5.0) * 0.6 + gurultu(yer.xy * 19.0 + yer.z * 13.0) * 0.4;
	vec3 tas = vec3(0.84, 0.73, 0.59) * ton * mix(0.72, 1.12, benek);
	ALBEDO = mix(tas, mix(tas, sirke, mix(0.15, 0.55, kor)), islak);
	ROUGHNESS = mix(0.9, 0.25, islak);
	// Sağlamken üstünden ağır ağır sirke yeşili bir ışıltı geçer.
	float isilti = pow(0.5 + 0.5 * sin(yer.x * 1.6 + yer.y * 1.2 - TIME * 1.7), 6.0) * (1.0 - min(erime * 4.0, 1.0));
	EMISSION = sirke * (isilti * 0.07 + islak * kor * 1.6);
	if (!FRONT_FACING) {
		// Eriyen taşın içi: boş kutu değil, ıslak dolu taş gibi görünsün.
		ALBEDO = mix(tas * 0.8, sirke, mix(0.1, 0.35, kor));
		EMISSION += ALBEDO * 0.25;
	}
}
