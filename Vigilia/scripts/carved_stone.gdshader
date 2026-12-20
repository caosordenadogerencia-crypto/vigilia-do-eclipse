shader_type spatial;
render_mode cull_disabled;

// Cantaria chinesa refinada e harmoniosa (sem contraste zebra duro entre espelho e piso dos degraus).
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 stone_base : source_color = vec3(0.66, 0.71, 0.78);
uniform vec3 stone_dark : source_color = vec3(0.46, 0.52, 0.61);
uniform vec3 frost_top : source_color = vec3(0.88, 0.91, 0.95);
uniform float frost_amount = 0.44;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnorm);
	float big = texture(noise_tex, wpos.xz * 0.12 + wpos.y * 0.08).r;
	float fine = texture(noise_tex, wpos.xz * 0.72 + wpos.y * 0.55).r;

	vec2 grid = fract(wpos.xz * 0.58 + vec2(floor(wpos.y * 2.0) * 0.37, 0.0));
	float seam = min(min(grid.x, 1.0 - grid.x), min(grid.y, 1.0 - grid.y));
	float joint = smoothstep(0.012, 0.048, seam);

	vec3 col = mix(stone_dark, stone_base, 0.44 + 0.56 * big);
	col *= mix(0.82, 1.02, joint);
	col *= 0.92 + 0.16 * fine;

	float top = smoothstep(0.56, 0.86, n.y + (big - 0.5) * 0.22);
	col = mix(col, frost_top * (0.94 + 0.08 * fine), top * frost_amount);

	float h = big * 0.4 + fine * 0.35 + joint * 0.25;
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 vn = normalize(NORMAL);
	vec3 u = cross(dy, vn);
	vec3 v = cross(vn, dx);
	float det = dot(dx, u);
	if (abs(det) > 0.000001) {
		NORMAL = normalize(abs(det) * vn - sign(det) * 0.009 * (dFdx(h) * u + dFdy(h) * v));
	}

	ALBEDO = col;
	ROUGHNESS = clamp(0.74 - top * 0.16 + (1.0 - joint) * 0.10, 0.40, 0.92);
	SPECULAR = 0.32;
}
