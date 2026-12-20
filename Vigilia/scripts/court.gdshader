shader_type spatial;
render_mode cull_disabled;
uniform sampler2D patina: repeat_enable, filter_linear_mipmap;
uniform sampler2D fault: repeat_enable, filter_linear_mipmap;
uniform sampler2D damage: repeat_disable, filter_linear;
uniform vec3 pulse;
uniform vec3 flare;
uniform float power;
varying vec2 loc;
void vertex(){
	loc=VERTEX.xz;
	vec3 m=textureLod(damage,loc/20.+.5,0.).rgb;
	float f=textureLod(fault,loc*.106,0.).r;
	VERTEX.y-=m.r*(.019+.063*f);
}
float stripe(float x,float width){
	return 1.-smoothstep(width,width+max(fwidth(x),.0006),abs(x));
}
void fragment(){
	vec2 p=loc;
	float r=length(p);
	if(r>9.87) discard;
	vec3 m=texture(damage,p/20.+.5).rgb;
	float n=texture(patina,p*.083).r;
	float dust=texture(patina,p*.51).r;
	float grain=texture(patina,p*2.37).r;
	float g=texture(fault,p*.106+.009*dust).r;
	float crack=1.-smoothstep(.055,.142,g);
	float broken=smoothstep(.05,.83,m.r);
	float scar=crack*broken;
	float ring=floor(r-.67);
	float a=atan(p.y,p.x);
	float ring_count=16.+floor(ring)*4.;
	float radial=abs(fract(r-.67+.004*dust)-.5);
	float az=abs(fract((a/6.2831853+.5)*ring_count+floor(ring)*.5)-.5)*r*6.2831853/ring_count;
	float seam=min(.5-radial,.5*r*6.2831853/ring_count-az);
	float tile=fract(sin(dot(vec2(floor((a/6.2831853+.5)*ring_count+floor(ring)*.5),ring),vec2(38.582,6.29)))*5337.);
	vec3 c=mix(vec3(.113,.168,.246),vec3(.205,.289,.368),tile);
	float metal=0.;
	if(r<3.67){
		float d1=length(p-vec2(0.,-1.83));
		float d2=length(p-vec2(0.,1.83));
		float side=step(0.,p.x);
		if(d1<1.83)side=1.;
		if(d2<1.83)side=0.;
		if(min(d1,d2)<.57)side=1.-side;
		c=mix(vec3(.055,.091,.155),vec3(.382,.49,.55),side);
		seam=abs((p.x*p.y>0.?d2:d1)-1.83);
		seam=min(abs(min(d1,d2)-.57),abs((p.x<0.?d1:d2)-1.83));
		metal=stripe(seam,.014);
	}
	float joint=seam-.014+.013*(grain-.5);
	c*=mix(.21,1.,smoothstep(-.008,.019,joint));
	c+=.073*stripe(joint-.023,.006);
	if (r>7.76 && r<8.18){
		c=vec3(.075,.12,.16);
		metal+=stripe(abs(r-7.97)+.24*abs(sin(a*32.))-.174,.012);
	}
	metal=max(metal,max(stripe(r-3.65,.026),max(stripe(r-7.76,.022),stripe(r-8.16,.029))));
	metal=max(metal,stripe(r-4.66,.016));
	c=mix(c,vec3(.63,.46,.21),min(metal,1.));
	c*=.42+.68*n+.27*dust+.21*grain;
	c*=1.-.21*(1.-smoothstep(.0,.054,g))*smoothstep(.45,.75,n);
	c*=1.-broken*.45;
	c=mix(c,vec3(.018,.012,.021),scar);
	float h=n*.6+dust*.23+grain*.07-.33*scar-.23*stripe(joint,.018);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 normal=normalize(NORMAL);
	vec3 u=cross(dy,normal),v=cross(normal,dx);
	float det=dot(dx,u);
	NORMAL=normalize(abs(det)*normal-sign(det)*.022*(dFdx(h)*u+dFdy(h)*v));
	float gold_mask=clamp(metal,0.,1.);
	ALBEDO=c;
	METALLIC=gold_mask*0.88;
	ROUGHNESS=mix(clamp(.46+.36*dust-.28*n+scar*.44,.16,.92),0.18,gold_mask);
	SPECULAR=.62;
	float energy=power*(1.-smoothstep(.0,pulse.z,distance(p,pulse.xy)));
	EMISSION=flare*(.28*broken+1.75*scar)*energy+vec3(.14,.46,.62)*stripe(r-8.087,.009);
}
