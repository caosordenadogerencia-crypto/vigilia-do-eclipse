shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Shader de Aura Poderosa (Dourada da Cha Hae-In / Carmesim do Igris Desperto).
// Chamas energeticas ascendentes + Fresnel intenso nas bordas (transparencia no centro para manter o personagem nitido!).
uniform vec3 aura_color : source_color = vec3(1.0, 0.78, 0.18);
uniform vec3 core_color : source_color = vec3(1.0, 0.97, 0.82);
uniform float intensity = 1.0;
uniform float speed = 3.8;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

void vertex() {
	float n = sin(TIME * 6.5 + VERTEX.y * 8.0 + VERTEX.x * 5.0) * 0.025;
	VERTEX += NORMAL * n;
}

void fragment() {
	float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.9);
	float n1 = vnoise(vec2(UV.x * 9.0, UV.y * 5.0 + TIME * speed));
	float n2 = vnoise(vec2(UV.x * 17.0 - TIME * 1.4, UV.y * 9.0 + TIME * (speed * 1.65)));
	float tongues = n1 * 0.58 + n2 * 0.42;
	float vfade = smoothstep(0.0, 0.28, UV.y) * (1.0 - smoothstep(0.45, 0.96, UV.y + tongues * 0.28));
	float flames = smoothstep(0.36, 0.86, tongues * vfade + fresnel * 0.24 * vfade);
	float mask = (fresnel * 0.92 + 0.14) * flames;
	ALBEDO = mix(aura_color, core_color, smoothstep(0.42, 0.90, mask + fresnel * 0.3)) * 1.65;
	ALPHA = clamp(mask * intensity, 0.0, 0.88);
}
