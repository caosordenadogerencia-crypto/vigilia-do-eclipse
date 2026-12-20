shader_type spatial;
render_mode cull_disabled;

// Rocha chinesa triplanar limpa e luminosa (azul-ardosia frio nas fendas + geada/neblina clara nos cumes e platos).
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 rock_dark : source_color = vec3(0.24, 0.32, 0.44);
uniform vec3 rock_mid : source_color = vec3(0.46, 0.54, 0.64);
uniform vec3 ledge_frost : source_color = vec3(0.86, 0.90, 0.95);
uniform vec3 warm_rim : source_color = vec3(0.95, 0.76, 0.62);

varying vec3 wpos;
varying vec3 wnorm;

float triplanar(vec3 p, vec3 n, float scale) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= max(w.x + w.y + w.z, 0.0001);
	float sx = texture(noise_tex, p.zy * scale).r;
	float sy = texture(noise_tex, p.xz * scale).r;
	float sz = texture(noise_tex, p.xy * scale).r;
	return sx * w.x + sy * w.y + sz * w.z;
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnorm);
	float macro = triplanar(wpos, n, 0.026);
	float strata = triplanar(vec3(wpos.x * 0.42, wpos.y * 1.65, wpos.z * 0.42), n, 0.075);
	float chisel = triplanar(wpos, n, 0.28);

	// Rocha esculpida com camadas claras e limpas (inspirada na referencia)
	vec3 base = mix(rock_dark, rock_mid, smoothstep(0.20, 0.78, macro * 0.62 + strata * 0.38));
	base *= 0.88 + 0.24 * chisel;

	// Geada/nevoa prateada nos topos e cristas dos penhascos (alto contraste limpo como na imagem!)
	float up_mask = smoothstep(0.34, 0.72, n.y + (macro - 0.48) * 0.34);
	float ridge = smoothstep(0.60, 0.88, strata) * 0.35;
	vec3 frost = mix(ledge_frost * 0.92, ledge_frost * 1.04, chisel);
	base = mix(base, frost, clamp(up_mask * 0.86 + ridge * 0.3, 0.0, 0.92));

	// Toque quente nas bordas voltadas para o sol poente
	float sun_face = clamp(dot(n, normalize(vec3(0.48, 0.20, -0.85))), 0.0, 1.0);
	base = mix(base, base * warm_rim * 1.15, sun_face * 0.24);

	float h = strata * 0.55 + chisel * 0.45;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 vn = normalize(NORMAL);
	vec3 u = cross(dy, vn);
	vec3 v = cross(vn, dx);
	float det = dot(dx, u);
	if (abs(det) > 0.000001) {
		NORMAL = normalize(abs(det) * vn - sign(det) * 0.018 * (dFdx(h) * u + dFdy(h) * v));
	}

	ALBEDO = base;
	ROUGHNESS = clamp(0.80 - up_mask * 0.16 + (0.5 - chisel) * 0.12, 0.42, 0.94);
	SPECULAR = 0.28;
}
