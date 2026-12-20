shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Shader de corte de espada carmesim rasgando o ar (Igris — Solo Leveling).
// Borda dianteira cortante branco-escarlate + estrias de vento e aura sangrenta atras.
uniform vec3 edge_color : source_color = vec3(1.0, 0.16, 0.26);
uniform vec3 core_color : source_color = vec3(1.0, 0.88, 0.78);
uniform float strength = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.2);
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

void fragment() {
	// UV.x = ao longo do arco crescente (0..1); UV.y = cauda (0) ate fio da lamina (1)
	float arc_fade = sin(UV.x * 3.14159265);
	arc_fade = pow(max(arc_fade, 0.0), 0.75);

	// Estrias de rasgo no ar em altissima velocidade
	float streaks = vnoise(vec2(UV.x * 16.0, UV.y * 5.0 - TIME * 14.0));
	float fine = vnoise(vec2(UV.x * 34.0 + TIME * 4.0, UV.y * 10.0 - TIME * 22.0));

	// Fio cortante afiado na frente + cauda carmesim dilacerada
	float razor = smoothstep(0.74, 0.96, UV.y) * (1.0 - smoothstep(0.96, 1.0, UV.y));
	float tail = smoothstep(0.08, 0.82, UV.y) * (0.45 + 0.55 * streaks) * (0.7 + 0.3 * fine);

	vec3 col = edge_color * (tail * 1.45 + razor * 1.2) + core_color * razor * 1.75;
	float alpha = clamp((tail * 0.72 + razor * 1.2) * arc_fade * strength, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = alpha;
}
