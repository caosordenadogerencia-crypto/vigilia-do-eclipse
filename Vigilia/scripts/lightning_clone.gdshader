shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Shader de Clone de Raio para a esquiva ultra-veloz da Cha Hae-In:
// silhueta 3D eletrificada com veias de relampago estalando pelo corpo!
uniform vec3 electric_color : source_color = vec3(1.0, 0.86, 0.32);
uniform vec3 accent_color : source_color = vec3(0.45, 0.92, 1.0);
uniform float opacity = 0.88;
uniform float seed = 0.0;

varying vec3 local_pos;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float zig(float y, float segs, float s) {
	float sy = y * segs;
	float i = floor(sy);
	float f = fract(sy);
	return mix(hash11(i + s) * 2.0 - 1.0, hash11(i + 1.0 + s) * 2.0 - 1.0, f);
}

void vertex() {
	local_pos = VERTEX;
	// Leve vibracao eletrica de alta frequencia na silhueta do clone
	float st = floor(TIME * 26.0) + seed;
	float jitter = (hash11(VERTEX.y * 19.0 + st) - 0.5) * 0.016;
	VERTEX += NORMAL * jitter;
}

void fragment() {
	float st = floor(TIME * 24.0) * 13.7 + seed;
	float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.9);

	// 2 veias de raio correndo pela silhueta 3D da Cha
	float y = local_pos.y * 1.4;
	float x = local_pos.x * 2.2 + local_pos.z * 1.4;
	float d1 = abs(x - zig(y, 8.0, st) * 0.35);
	float d2 = abs(x + 0.12 - zig(y + 0.4, 14.0, st + 5.1) * 0.42);
	float vein = exp(-d1 * 28.0) + exp(-d2 * 34.0) * 0.8;

	// Faixas eletricas horizontais rapidas (efeito flash de velocidade)
	float scan = smoothstep(0.65, 0.98, sin(local_pos.y * 38.0 - TIME * 42.0) * 0.5 + 0.5) * 0.25;

	vec3 base = mix(accent_color, electric_color, 0.58 + 0.42 * fresnel);
	vec3 col = base * (0.35 + fresnel * 1.25 + scan) + vec3(1.0, 0.98, 0.88) * vein * 1.65;
	float alpha = clamp((0.18 + fresnel * 0.82 + vein * 0.95 + scan) * opacity, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
}
