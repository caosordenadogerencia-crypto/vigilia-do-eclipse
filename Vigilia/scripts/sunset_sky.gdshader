shader_type sky;

// Ceu luminoso e limpo de por do sol chines (Forward+ HDR) com horizonte dourado-rosado e nuvens pintadas.
uniform vec3 zenith_color : source_color = vec3(0.22, 0.34, 0.56);
uniform vec3 mid_color : source_color = vec3(0.68, 0.56, 0.68);
uniform vec3 horizon_color : source_color = vec3(1.0, 0.72, 0.46);
uniform vec3 glow_color : source_color = vec3(1.0, 0.86, 0.58);
uniform vec3 mist_below : source_color = vec3(0.56, 0.64, 0.74);
uniform vec3 sun_dir = vec3(0.48, 0.20, -0.85);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p = rot * p * 2.03 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sdir = normalize(sun_dir);
	float y = clamp(dir.y, -1.0, 1.0);

	// Gradiente limpo, arejado e luminoso: azul sereno -> rosa lavanda -> ouro damasco
	vec3 col = mix(horizon_color, mid_color, smoothstep(0.0, 0.34, max(y, 0.0)));
	col = mix(col, zenith_color, smoothstep(0.26, 0.86, max(y, 0.0)));
	col = mix(mist_below, col, smoothstep(-0.24, 0.03, y));

	// Halo amplo e disco solar refinado no horizonte
	float sdot = max(dot(dir, sdir), 0.0);
	float sun_haze = pow(sdot, 3.5) * 0.42 + pow(sdot, 18.0) * 0.72;
	float sun_disk = smoothstep(0.9978, 0.9994, sdot) * 4.5;
	col += glow_color * sun_haze + vec3(1.0, 0.96, 0.84) * sun_disk;

	// Nuvens delicadas de aquarela chinesa
	if (dir.y > 0.01) {
		vec2 cuv = dir.xz / (dir.y + 0.16) * 0.95;
		float c1 = fbm(cuv + vec2(TIME * 0.006, -TIME * 0.003));
		float c2 = fbm(cuv * 2.2 - vec2(TIME * 0.01, 0.0));
		float cloud = smoothstep(0.47, 0.79, c1 * 0.7 + c2 * 0.3);
		cloud *= smoothstep(0.01, 0.14, dir.y) * (1.0 - smoothstep(0.58, 0.92, dir.y));
		vec3 cloud_shadow = mix(vec3(0.52, 0.52, 0.66), vec3(0.84, 0.56, 0.58), pow(sdot, 1.4));
		vec3 cloud_lit = mix(vec3(1.0, 0.82, 0.64), vec3(1.18, 0.94, 0.72), pow(sdot, 2.5));
		float rim = smoothstep(0.32, 0.82, c2) * (0.45 + 0.55 * pow(sdot, 1.8));
		vec3 cloud_col = mix(cloud_shadow, cloud_lit, clamp(rim + pow(sdot, 3.0) * 0.5, 0.0, 1.0));
		col = mix(col, cloud_col, cloud * 0.68);
	}

	COLOR = col;
}
