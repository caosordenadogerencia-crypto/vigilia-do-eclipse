shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never, fog_disabled;
uniform sampler2D field:repeat_enable;
uniform float age;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float n=texture(field,UV*.32+age*.14).r;
	float d=length(UV-.5);
	ALBEDO=mix(vec3(.22,.22,.31),vec3(.63,.60,.53),n);
	ALPHA=smoothstep(.0,.52,(.51-d)*1.6+n*.39-.26)*.46*(1.-age);
}
