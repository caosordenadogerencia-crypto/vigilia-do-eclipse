shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform vec3 tint : source_color;
uniform float strength=1.;
varying vec4 attr;
void vertex(){attr=COLOR;}
void fragment(){
	float w=abs(UV.y*2.-1.);
	float core=1.-smoothstep(.015,.115,w);
	float soft=pow(1.-w,3.);
	float tip=smoothstep(0.,.07,UV.x)*(1.-smoothstep(.87,1.,UV.x));
	ALBEDO=mix(tint,vec3(1.,.98,.89),core*.62);
	ALPHA=(.64*core+.83*soft+.14*(1.-w))*tip*strength*attr.a;
}
