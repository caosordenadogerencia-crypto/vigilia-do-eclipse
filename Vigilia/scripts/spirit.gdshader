shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D field:repeat_enable;
uniform float timer;
varying vec3 rest;
void vertex(){
	rest=VERTEX;
	float f=max(0.,-VERTEX.x*.12);
	VERTEX.z+=f*f*1.36*sin(2.45*timer+VERTEX.x*.71);
	VERTEX.y+=f*.25*sin(2.45*timer+VERTEX.x*.56);
}
void fragment(){
	float marbling=texture(field,rest.xy*.073+rest.z*.015).r;
	vec3 base=mix(vec3(.89,.95,.93),vec3(1.,.37,.076),smoothstep(.47,.49,marbling+.085*rest.y));
	base=mix(base,vec3(.15,.45,.68),smoothstep(.33,1.18,-rest.y)*.71);
	vec2 scales=UV*vec2(32.,28.);
	scales.y+=mod(floor(scales.x),2.)*.5;
	float rim=1.-abs(dot(NORMAL,VIEW));
	float line=smoothstep(.41,.50,length(fract(scales)-.5));
	if(UV.y>1.5){
		base=mix(vec3(1.,.48,.11),vec3(1.,.93,.64),.56+.43*cos(UV.x*88.));
		line=.0;
	}
	ALBEDO=base*(.92+.12*rest.y-.14*line)+.23*pow(rim,2.)*vec3(1.,.83,.38);
}
