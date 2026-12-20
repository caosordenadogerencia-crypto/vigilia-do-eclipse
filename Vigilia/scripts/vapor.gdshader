shader_type spatial;
render_mode unshaded,cull_disabled,blend_mix,depth_draw_never, fog_disabled;
uniform sampler2D field: repeat_enable, filter_linear_mipmap;
uniform float phase;
uniform float timer;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=pos.xz;
	float n=texture(field,p*.032+vec2(timer*.008,pos.y*.11)).r;
	float m=texture(field,p*.013+vec2(.0,timer*.003)).r;
	float f=clamp((n+m-.59)*.7,0.,.63);
	ALBEDO=mix(vec3(.32,.57,.78),vec3(.66,.26,.48),phase)*(.6+f);
	ALPHA=f*smoothstep(8.2,14.,length(p));
}
