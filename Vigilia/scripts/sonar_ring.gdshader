shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

// Anel acustico delicado e luminoso (estilo onda de sonar de golfinho no vale).
uniform vec3 tint : source_color = vec3(0.42, 0.92, 1.0);
uniform float opacity = 0.55;

void fragment() {
	float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.2);
	float band = smoothstep(0.0, 0.42, UV.y) * (1.0 - smoothstep(0.58, 1.0, UV.y));
	ALBEDO = mix(tint, vec3(1.0, 0.90, 0.62), 0.35 + 0.35 * fresnel) * 1.15;
	ALPHA = clamp((0.28 + 0.72 * fresnel) * band * opacity, 0.0, 0.78);
}
