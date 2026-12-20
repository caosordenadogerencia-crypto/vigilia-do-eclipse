shader_type spatial;
render_mode cull_disabled;

// Shader de estilo desenhado / cel-shaded suave para modelos humanoides externos (Blender / Mixamo).
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform bool has_tex = true;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec3 rim_color : source_color = vec3(0.95, 0.84, 0.62);
uniform float rim_strength = 0.28;
uniform float ink_edge = 0.22;

void fragment() {
	vec3 base = has_tex ? texture(albedo_tex, UV).rgb : vec3(0.72, 0.72, 0.76);
	base *= tint.rgb;
	float ndotv = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float rim = pow(1.0 - ndotv, 2.8) * rim_strength;
	float outline = smoothstep(0.14, 0.34, ndotv);
	ALBEDO = mix(base * (1.0 - ink_edge), base, outline);
	EMISSION = rim_color * rim * 0.45;
	ROUGHNESS = 0.82;
	SPECULAR = 0.22;
}
