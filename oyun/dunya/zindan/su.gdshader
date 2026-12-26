shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// Sarnıç suyu: sahte gökyüzü yansıması, küçük dalgalar, dipte yüzen ışık ağı, kıyıda ıslak bant.

uniform vec2 yari_boyut = vec2(5.5, 6.0);
uniform vec2 orta = vec2(0.0);
uniform float dip = -1.6;
uniform float ag_gucu = 1.0;
uniform vec3 derin : source_color = vec3(0.05, 0.24, 0.32);
uniform vec3 sig : source_color = vec3(0.13, 0.42, 0.46);
uniform vec3 gok : source_color = vec3(0.5, 0.68, 0.82);
uniform vec3 ag_rengi : source_color = vec3(0.6, 0.95, 0.9);

varying vec3 dunya;

void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 rastgele(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// En yakın iki noktanın uzaklık farkı küçükse ince parlak çizgi.
float ag(vec2 p, float zaman) {
	vec2 hucre = floor(p);
	vec2 ic = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 k = vec2(float(x), float(y));
			vec2 nokta = 0.5 + 0.42 * sin(zaman + 6.2831 * rastgele(hucre + k));
			float d = length(k + nokta - ic);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return pow(clamp(1.0 - (d2 - d1) * 1.35, 0.0, 1.0), 7.0);
}

void fragment() {
	vec2 p = dunya.xz;
	float t = TIME;
	vec2 egim = vec2(0.0);
	egim += vec2(0.8, 0.6) * cos(dot(p, vec2(0.8, 0.6)) * 2.3 + t * 0.9);
	egim += vec2(-0.5, 0.86) * cos(dot(p, vec2(-0.5, 0.86)) * 3.7 - t * 1.1);
	egim += vec2(0.95, -0.3) * cos(dot(p, vec2(0.95, -0.3)) * 6.1 + t * 1.5) * 0.6;
	vec3 n = normalize(vec3(-egim.x * 0.05, 1.0, -egim.y * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// Bakış ışınını dibe indir: ağ yüzeyde değil dipte duruyormuş gibi kayar.
	vec3 bakis = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float derinlik = max(dunya.y - dip, 0.0);
	vec2 dipte = p - bakis.xz / max(bakis.y, 0.2) * derinlik * 0.75 + egim * 0.05 * derinlik;
	float a = ag(dipte * 0.95, t * 0.55);
	float b = ag(dipte * 1.7 + vec2(3.7, 1.3), t * 0.8);
	float isik = (a * 0.55 + b * 0.35 + a * b * 2.2) * ag_gucu;

	vec2 uzak = yari_boyut - abs(p - orta);
	float kiyi = min(uzak.x, uzak.y);
	float islak = 1.0 - smoothstep(0.15, 0.55 + egim.x * 0.06, kiyi);
	float doluluk = clamp(derinlik / 1.25, 0.0, 1.0);

	float yansima = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 renk = mix(sig, derin, doluluk * 0.75);
	renk = mix(renk, gok, clamp(yansima * 1.3, 0.0, 0.6));
	ALBEDO = renk * (1.0 - islak * 0.6);
	EMISSION = ag_rengi * isik * 0.38 * (1.0 - islak * 0.7);
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	ALPHA = clamp(mix(0.35, 0.78, doluluk) + islak * 0.12, 0.0, 0.92);
}
