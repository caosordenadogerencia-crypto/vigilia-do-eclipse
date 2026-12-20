shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform bool is_knight;
uniform float cloth_flow = 0.35;
uniform float aura_power = 0.0;
uniform vec3 aura_tint : source_color = vec3(1.0, 0.78, 0.2);

varying vec3 aura_vpos;

void vertex(){
	aura_vpos = VERTEX;
	// Ondulacao sutil de seda nas bordas inferiores do casaco/capa e da pluma, mantendo o estilo desenhado.
	vec2 px = UV * vec2(2688., 1512.);
	float fabric = 0.0;
	if (is_knight) {
		if (px.x > 1250. && px.x < 1760. && px.y > 540.) {
			fabric = smoothstep(560., 1020., px.y);
		}
	} else {
		if (px.x > 1100. && px.x < 1590. && px.y > 760.) {
			fabric = smoothstep(780., 1210., px.y);
		}
	}
	if (fabric > 0.001) {
		float wave = sin(TIME * 7.2 + VERTEX.y * 9.5 + VERTEX.x * 6.0) * 0.014
			+ cos(TIME * 11.4 - VERTEX.y * 14.0 + VERTEX.z * 7.0) * 0.007;
		float billow = sin(TIME*4.35 + px.y*.013 + sin(px.x*.027+TIME*2.1))*.033;
		float curl = sin(px.x*.05 - TIME*5.7 + px.y*.019)*.016;
		VERTEX.z += (billow+curl+wave*.55)*fabric*cloth_flow;
		VERTEX.x += sin(TIME*3.75+px.y*.014)*.024*fabric*cloth_flow;
	}
}

void fragment(){
	vec3 color = texture(atlas, UV, -0.75).rgb;
	// Exclui o fundo quase branco da prancha nas bordas da projeção.
	vec2 pixel = UV * vec2(2688.,1512.);
	bool knight = is_knight;
	bool margin = color.b > color.r * .965 && color.r > .50 && color.g > .50;
	if (!knight && pixel.x>330. && pixel.x<545. && pixel.y>762. && pixel.y<985.) margin=false;
	if (knight && abs(pixel.x-479.)<31. && abs(pixel.y-450.)<9.) {
		margin=false;
		if (color.g>.42) color=vec3(1.45,1.50,1.6);
	}
	if (!knight && pixel.y<595. && pixel.y>480. && pixel.x>500. && pixel.x<570.) margin=false;
	if (margin && pixel.x < 2160.) {
		color = knight ? vec3(.14,.063,.10) : vec3(.19,.14,.13);
		if (!knight && pixel.y < 444.) color=vec3(.78,.58,.34);
		if (knight && pixel.y < 430.) color=vec3(.44,.08,.11);
		if (!knight && pixel.y > 744. && pixel.x > 1130. && pixel.x < 1570.) color=vec3(.54,.09,.07);
	}
	if (knight && pixel.x>2160. && margin) color=vec3(.44,.09,.13);
	if (!knight && pixel.x>2160. && pixel.y<870. && margin) color=vec3(.63,.46,.25);
	
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 2.6);
	float key = dot(normalize(NORMAL),normalize(vec3(.45,.76,.5)));
	float fill = max(0.0, dot(normalize(NORMAL), normalize(vec3(-.55, .25, -.6))));
	vec3 final_col = color * (0.88 + 0.24 * key + 0.08 * fill) + rim * (knight ? vec3(.14, .055, .075) : vec3(.12, .11, .14));
	if (aura_power > 0.01) {
		float aura_rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.9);
		float flicker = 0.65 + 0.35 * sin(TIME * 11.0 + aura_vpos.y * 14.0 + aura_vpos.x * 9.0);
		float flame_wave = 0.55 + 0.45 * cos(TIME * 16.5 - aura_vpos.y * 22.0 + aura_vpos.z * 11.0);
		final_col += aura_tint * (aura_rim * 1.45 * flicker + 0.14 * flame_wave) * aura_power;
	}
	bool cape = pixel.x>1150. && pixel.x<1790. && pixel.y>(knight ? 515. : 720.);
	float red = smoothstep(.035,.21,color.r-color.g*1.18);
	float gold = smoothstep(.015,.16,color.g-color.b)*smoothstep(.05,.31,color.g)*smoothstep(.22,.48,color.g/max(.001,color.r));
	float mask = knight ? red : gold;
	if(cape || (!knight && pixel.y<465.) || (knight && pixel.y<340.)) mask=0.;
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ROUGHNESS=mix(.92,.31,mask);
	METALLIC=mask*.55;
	ALBEDO=color;
	EMISSION=final_col-color*.32;
}

void light(){
	float m=clamp((.92-ROUGHNESS)/.61,0.,1.);
	float band=smoothstep(-.13,.28,dot(NORMAL,LIGHT));
	vec3 flux=ATTENUATION*LIGHT_COLOR/3.14159;
	vec3 energy=flux/(1.+flux*.84);
	float glint=pow(max(0.,dot(NORMAL,normalize(VIEW+LIGHT))),42.);
	DIFFUSE_LIGHT+=ALBEDO*energy*(.055+.45*band);
	SPECULAR_LIGHT+=energy*glint*m*mix(vec3(.88,.54,.29),ALBEDO,.4)*1.3;
}
