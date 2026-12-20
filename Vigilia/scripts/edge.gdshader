shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform vec3 tint:source_color;
varying float opacity;
void vertex(){opacity=COLOR.a;}
void fragment(){
	float rim=smoothstep(.76,.965,UV.y);
	float core=smoothstep(.91,.98,UV.y);
	ALBEDO=mix(tint,vec3(1.,.93,.81),core*.75);
	ALPHA=opacity*UV.x*UV.x*smoothstep(0.,.57,UV.y)*(.29+rim*.65)*(1.-smoothstep(.975,1.,UV.y));
}
