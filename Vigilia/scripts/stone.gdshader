shader_type spatial;
render_mode cull_disabled;
uniform sampler2D field: repeat_enable, filter_linear_mipmap;
uniform vec3 tint:source_color;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){
	vec2 coord=pos.xz+pos.y*vec2(.21,1.1);
	float n=texture(field,coord*.14).r;
	float grain=texture(field,coord*1.26).r;
	float h=texture(field,coord*.047+vec2(.23,.3)).r;
	float bump=n*.55+grain*.28+h*.17;
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 nrm=normalize(NORMAL);
	vec3 u=cross(dy,nrm),v=cross(nrm,dx);
	float det=dot(dx,u);
	NORMAL=normalize(abs(det)*nrm-sign(det)*.016*(dFdx(bump)*u+dFdy(bump)*v));
	float top_wear=smoothstep(0.55,0.95,NORMAL.y)*0.12;
	ALBEDO=tint*(.36+.74*n+.26*grain+.22*h)+vec3(top_wear);
	ROUGHNESS=clamp(.44+.36*n-.12*grain,.22,.92);
	SPECULAR=.38;
}
