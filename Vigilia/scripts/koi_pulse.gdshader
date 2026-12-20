shader_type spatial;
render_mode unshaded, cull_disabled;

// Carpa Espiritual gigante com ondulacao fluida e pulso luminoso tipo sonar de golfinho.
uniform sampler2D field : repeat_enable, filter_linear_mipmap;
uniform float timer = 0.0;
uniform float pulse_phase = -1.0; // 0..1 varrendo da cabeca a cauda
uniform float pulse_intensity = 0.0;

varying vec3 rest;

void vertex() {
	rest = VERTEX;
	float f = max(0.0, -VERTEX.x * 0.115);
	VERTEX.z += f * f * 1.48 * sin(2.15 * timer + VERTEX.x * 0.66);
	VERTEX.y += f * 0.28 * sin(2.15 * timer + VERTEX.x * 0.50);
}

void fragment() {
	float marbling = texture(field, rest.xy * 0.073 + rest.z * 0.015).r;
	vec3 base = mix(vec3(0.92, 0.96, 0.95), vec3(1.0, 0.40, 0.11), smoothstep(0.46, 0.49, marbling + 0.085 * rest.y));
	base = mix(base, vec3(0.16, 0.50, 0.74), smoothstep(0.33, 1.18, -rest.y) * 0.68);
	vec2 scales = UV * vec2(34.0, 28.0);
	scales.y += mod(floor(scales.x), 2.0) * 0.5;
	float rim = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float line = smoothstep(0.41, 0.50, length(fract(scales) - 0.5));
	if (UV.y > 1.5) {
		base = mix(vec3(1.0, 0.52, 0.14), vec3(1.0, 0.94, 0.68), 0.56 + 0.43 * cos(UV.x * 88.0));
		line = 0.0;
	}

	// Pulso luminoso tipo golfinho percorrendo o corpo da cabeca (UV.x=0) ate a cauda (UV.x=1)
	float wave = 0.0;
	if (pulse_intensity > 0.001) {
		float dist = abs(UV.x - pulse_phase);
		wave = exp(-dist * dist * 24.0) * pulse_intensity;
	}
	vec3 pulse_col = mix(vec3(0.38, 0.94, 1.0), vec3(1.0, 0.88, 0.52), 0.45);
	vec3 rim_glow = pow(rim, 2.2) * mix(vec3(1.0, 0.82, 0.44), pulse_col, clamp(pulse_intensity, 0.0, 1.0));
	ALBEDO = base * (0.94 + 0.12 * rest.y - 0.12 * line) + rim_glow * (0.38 + pulse_intensity * 1.1) + pulse_col * wave * 2.2;
}
