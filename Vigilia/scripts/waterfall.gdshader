shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;

// Cachoeira monumental animada com veios turquesa, espuma branca e reflexo dourado do por do sol.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 water_deep : source_color = vec3(0.20, 0.52, 0.68);
uniform vec3 water_foam : source_color = vec3(0.92, 0.96, 1.0);
uniform vec3 sunset_sheen : source_color = vec3(1.0, 0.74, 0.46);
uniform float speed = 0.58;

void vertex() {
	float sway = sin(TIME * 2.4 + VERTEX.y * 0.25 + VERTEX.x * 0.4) * 0.14;
	VERTEX.z += sway * smoothstep(0.0, 1.0, UV.y);
}

void fragment() {
	vec2 uv1 = vec2(UV.x * 3.2, UV.y * 2.4 - TIME * speed);
	vec2 uv2 = vec2(UV.x * 6.5 + 0.37, UV.y * 4.8 - TIME * (speed * 1.42));
	float n1 = texture(noise_tex, uv1).r;
	float n2 = texture(noise_tex, uv2).r;
	float streak = n1 * 0.6 + n2 * 0.4;

	// Bordas suaves nas laterais, topo espumoso e base dissolvendo na nevoa
	float side_fade = smoothstep(0.0, 0.18, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x));
	float top_foam = 1.0 - smoothstep(0.0, 0.14, UV.y);
	float bot_mist = smoothstep(0.78, 1.0, UV.y);
	float foam = smoothstep(0.54, 0.80, streak + top_foam * 0.38 + bot_mist * 0.32);

	float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.2);
	vec3 col = mix(water_deep, water_foam, foam);
	col = mix(col, sunset_sheen, fresnel * 0.48 + foam * 0.16);

	ALBEDO = col;
	EMISSION = col * (0.28 + foam * 0.45 + fresnel * 0.35);
	ALPHA = clamp((0.42 + streak * 0.48 + foam * 0.25) * side_fade * (1.0 - smoothstep(0.90, 1.0, UV.y)), 0.0, 0.92);
	ROUGHNESS = 0.22;
}
