shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 shock_center = vec2(0.5, 0.5);
uniform float shock_radius = 0.0;
uniform float shock_strength = 0.0;
uniform float aberration = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 aspect = vec2(SCREEN_PIXEL_SIZE.y / max(SCREEN_PIXEL_SIZE.x, 0.0001), 1.0);
	vec2 delta = (uv - shock_center) * aspect;
	float dist = length(delta);
	vec2 dir = dist > 0.0001 ? delta / dist : vec2(0.0);

	// Onda de choque radial (Screen Shockwave)
	float ring = 0.0;
	if (shock_strength > 0.001) {
		float thickness = 0.075;
		ring = (1.0 - smoothstep(0.0, thickness, abs(dist - shock_radius))) * shock_strength;
		uv -= (dir / aspect) * ring * 0.032;
	}

	// Aberracao cromatica rapida no impacto / aparo / quebra de postura
	float ca = aberration * 0.0075 + ring * 0.006;
	if (ca > 0.0002) {
		vec2 shift = (uv - vec2(0.5)) * ca;
		float r = texture(screen_tex, uv + shift).r;
		float g = texture(screen_tex, uv).g;
		float b = texture(screen_tex, uv - shift).b;
		COLOR = vec4(r, g, b, 1.0);
	} else {
		COLOR = texture(screen_tex, uv);
	}
}
