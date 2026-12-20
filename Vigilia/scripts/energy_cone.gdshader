shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

// Shader de energia em camadas (scrolling noise + erosao de alfa + Fresnel) para magias 3D.
uniform vec3 tint : source_color = vec3(1.0, 0.68, 0.2);
uniform float strength = 1.0;
uniform float speed = 3.2;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv1 = vec2(UV.x * 5.0 + TIME * 0.4, UV.y * 3.5 - TIME * speed);
	vec2 uv2 = vec2(UV.x * 9.0 - TIME * 0.7, UV.y * 6.0 - TIME * (speed * 1.45));
	float n = vnoise(uv1) * 0.65 + vnoise(uv2) * 0.35;
	float edge_fade = smoothstep(0.0, 0.18, UV.y) * (1.0 - smoothstep(0.72, 1.0, UV.y));
	float fresnel = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.6);
	float erode = smoothstep(0.26, 0.78, n * edge_fade + fresnel * 0.38);
	ALBEDO = mix(tint, vec3(1.0, 0.96, 0.88), smoothstep(0.55, 0.95, erode + fresnel * 0.4));
	ALPHA = clamp(erode * strength * 0.92, 0.0, 1.0);
}
