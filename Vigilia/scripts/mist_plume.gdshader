shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;

// Nevoa luminosa de vale e spray da cachoeira (tom claro, arejado e banhado pelo por do sol).
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 mist_cool : source_color = vec3(0.76, 0.85, 0.94);
uniform vec3 mist_warm : source_color = vec3(1.0, 0.80, 0.62);
uniform float opacity = 0.34;
uniform float speed = 0.05;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		MODEL_MATRIX[3]
	);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float radial = 1.0 - smoothstep(0.12, 0.96, length(p));
	float n1 = texture(noise_tex, UV * 1.3 + vec2(TIME * speed, -TIME * speed * 0.55)).r;
	float n2 = texture(noise_tex, UV * 2.4 - vec2(TIME * speed * 0.75, TIME * speed * 0.35)).r;
	float cloud = smoothstep(0.24, 0.80, n1 * 0.6 + n2 * 0.4);
	vec3 col = mix(mist_cool, mist_warm, smoothstep(0.18, 0.88, UV.y * 0.65 + n1 * 0.45));
	ALBEDO = col;
	ALPHA = clamp(radial * cloud * opacity, 0.0, 0.82);
}
