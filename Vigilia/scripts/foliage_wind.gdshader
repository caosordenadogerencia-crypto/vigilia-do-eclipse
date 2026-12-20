shader_type spatial;
render_mode cull_disabled;

// Folhagem pictorica chinesa: modo agulhas finas de pinheiro (is_pine=true) e buques de cerejeira (is_pine=false).
uniform bool is_pine = false;
uniform vec3 color_shadow : source_color = vec3(0.20, 0.36, 0.32);
uniform vec3 color_lit : source_color = vec3(0.46, 0.66, 0.50);
uniform vec3 color_rim : source_color = vec3(1.0, 0.84, 0.62);
uniform float wind_strength = 0.11;

varying vec3 wpos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.8 + wp.x * 0.38 + wp.z * 0.31) + 0.45 * cos(TIME * 3.1 + wp.y * 0.65);
	VERTEX.x += gust * wind_strength * UV.y;
	VERTEX.z += gust * wind_strength * 0.6 * UV.y;
	wpos = wp;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float angle = atan(p.y, p.x);
	float d = length(p);
	float rim = 0.0;

	if (is_pine) {
		// Leques finos de agulhas de pinheiro chines (sem formato de trevo cartunesco!)
		float needles = 0.62 + 0.28 * abs(sin(angle * 11.0 + wpos.x * 3.1)) + 0.10 * sin(angle * 23.0 - wpos.z * 2.7);
		float fan = d / max(needles, 0.01);
		if (fan > 1.0 || p.y < -0.58) {
			discard;
		}
		rim = smoothstep(0.68, 0.98, fan) * (0.35 + 0.65 * UV.y);
	} else {
		// Buque delicado de flores de cerejeira (5 sub-petalas macias)
		float d1 = length(p - vec2(0.0, 0.28)) * 1.65;
		float d2 = length(p - vec2(-0.34, 0.04)) * 1.70;
		float d3 = length(p - vec2(0.34, 0.04)) * 1.70;
		float d4 = length(p - vec2(-0.22, -0.30)) * 1.75;
		float d5 = length(p - vec2(0.22, -0.30)) * 1.75;
		float md = min(min(min(d1, d2), min(d3, d4)), d5);
		if (md > 0.78 + 0.08 * sin(angle * 9.0 + wpos.x)) {
			discard;
		}
		rim = smoothstep(0.50, 0.80, md) * UV.y;
	}

	float grad = clamp(0.34 + 0.66 * UV.y + 0.16 * (1.0 - d), 0.0, 1.0);
	vec3 col = mix(color_shadow, color_lit, grad);
	col = mix(col, color_rim, rim * (is_pine ? 0.22 : 0.36));

	ALBEDO = col;
	BACKLIGHT = color_rim * (is_pine ? 0.38 : 0.72);
	ROUGHNESS = 0.78;
	SPECULAR = 0.10;
}
