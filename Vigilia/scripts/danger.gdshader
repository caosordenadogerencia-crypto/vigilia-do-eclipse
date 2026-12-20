shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float progress;
uniform float limit;
uniform float dist;
uniform bool strong;
void fragment(){
	vec2 p=(UV-.5)*6.4;
	float r=length(p);
	float a=-p.y/max(.001,r);
	if(r>dist || a<limit) discard;
	float border=1.-smoothstep(.04,.064,min(dist-r,(a-limit)*r));
	float wave=1.-smoothstep(.02,.084,abs(r-progress*dist));
	vec3 c=strong?vec3(1.,.055,.27):vec3(1.,.29,.035);
	ALBEDO=mix(c,vec3(1.,.91,.5),wave*.75+border*.31);
	ALPHA=min(1.,.24+progress*.28+border*.48+wave*.5);
}
