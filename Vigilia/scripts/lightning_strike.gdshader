shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Shader procedural de RAIOS reais (filamentos eletricos em zigue-zague + bifurcacoes + nucleo branco-dourado).
// Totalmente transparente entre os raios (sem cilindro azul solido!).
uniform vec3 arc_color : source_color = vec3(0.42, 0.88, 1.0);
uniform vec3 core_color : source_color = vec3(1.0, 0.96, 0.78);
uniform float strength = 1.0;
uniform float bolt_count = 5.0;
uniform float jaggedness = 0.085;
uniform float seed_offset = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float zig(float y, float segs, float seed) {
	float sy = y * segs;
	float i = floor(sy);
	float f = fract(sy);
	float a = hash11(i + seed) * 2.0 - 1.0;
	float b = hash11(i + 1.0 + seed) * 2.0 - 1.0;
	return mix(a, b, f);
}

void fragment() {
	// Strobe sakuga a ~22 FPS para cada raio estalar e bifurcar como relampago real de anime
	float frame_t = floor(TIME * 22.0) * 17.31 + seed_offset;
	float y = UV.y;
	float x = UV.x;

	float core_acc = 0.0;
	float glow_acc = 0.0;
	int count = clamp(int(bolt_count), 1, 12);

	for (int i = 0; i < 12; i++) {
		if (i >= count) break;
		float fi = float(i);
		float s = frame_t + fi * 41.7;
		float base_x = fract(fi / max(bolt_count, 1.0) + hash11(s) * 0.18);
		float amp = jaggedness * (0.45 + 0.55 * sin(y * 3.14159));
		float offset = zig(y, 9.0, s) * amp + zig(y, 23.0, s + 9.2) * (amp * 0.42);
		float bx = fract(base_x + offset);
		float d = abs(x - bx);
		d = min(d, 1.0 - d);

		// Nucleo fino cortante + corona eletrica
		float thickness = mix(1.25, 0.82, y);
		core_acc += exp(-d * (140.0 / thickness));
		glow_acc += exp(-d * (28.0 / thickness)) * 0.58;

		// Bifurcacao secundaria saindo do meio do raio principal
		float branch_start = 0.22 + hash11(s + 3.7) * 0.42;
		if (y > branch_start) {
			float by = (y - branch_start) / max(1.0 - branch_start, 0.05);
			float bdir = (hash11(s + 8.1) > 0.5 ? 1.0 : -1.0);
			float fx = fract(bx + bdir * by * (0.09 + 0.07 * hash11(s + 1.9)) + zig(y, 17.0, s + 15.0) * (amp * 0.5));
			float df = abs(x - fx);
			df = min(df, 1.0 - df);
			float bfade = smoothstep(0.0, 0.12, by) * (1.0 - smoothstep(0.55, 1.0, by));
			core_acc += exp(-df * 185.0) * 0.72 * bfade;
			glow_acc += exp(-df * 42.0) * 0.35 * bfade;
		}
	}

	// Descarga eletrica horizontal intensa perto do impacto no chao
	float ground_arc = smoothstep(0.82, 0.99, y) * (0.35 + 0.65 * abs(zig(x, 18.0, frame_t + 77.0)));
	float top_fade = smoothstep(0.0, 0.08, y);
	float bot_fade = 1.0 - smoothstep(0.96, 1.0, y);
	float env = top_fade * bot_fade;

	float core = clamp(core_acc * env, 0.0, 1.8);
	float glow = clamp((glow_acc + ground_arc * 0.45) * env, 0.0, 1.5);

	vec3 col = arc_color * glow * 1.35 + core_color * core * 2.1;
	float alpha = clamp((glow * 0.68 + core * 1.15) * strength, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha * (1.0 - 0.68 * smoothstep(0.77, 0.90, y));
}
