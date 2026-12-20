shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec3 tint : source_color = vec3(0.45, 0.92, 1.0);
uniform float opacity = 0.72;

void fragment() {
	float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.2);
	float core = 0.16 + 0.84 * fresnel;
	ALBEDO = mix(tint * 0.75, vec3(1.0, 0.96, 0.86), fresnel * 0.55);
	ALPHA = clamp(core * opacity, 0.0, 1.0);
}
