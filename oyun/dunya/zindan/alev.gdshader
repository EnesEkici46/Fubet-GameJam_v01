shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// İçeriden yanan alev: sıcak çekirdek, koyu turuncu kenar. 1'in üstü parlamaya taşar.

uniform vec3 cekirdek : source_color = vec3(1.0, 0.85, 0.45);
uniform vec3 kenar : source_color = vec3(1.0, 0.36, 0.06);
uniform float guc = 2.8;

varying float titreme;

void vertex() {
	vec3 yer = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = TIME * 7.0 + yer.x * 3.1 + yer.z * 1.7;
	titreme = 1.0 + 0.1 * sin(t) + 0.07 * sin(t * 2.3);
	// Alev yukarı doğru incelir ve hafif sallanır.
	float ust = 1.0 - UV.y;
	VERTEX.xz *= mix(1.15, 0.65, ust);
	VERTEX.x += sin(t * 0.8) * 0.04 * ust;
	VERTEX.y *= titreme;
}

void fragment() {
	float ic = pow(clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(kenar * 1.1, cekirdek * guc, ic) * titreme;
}
