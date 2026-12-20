shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform vec3 tint:source_color;
uniform float strength=1.;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	float rad=length(UV-.5)*2.;
	ALBEDO=tint;
	ALPHA=strength*pow(max(0.,1.-rad),3.4);
}
