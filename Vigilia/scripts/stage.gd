extends "res://scripts/spectacle.gd"
const Opt=preload("res://scripts/options.gd")

const TAU16 := TAU/16
var batches := {}

var rng := RandomNumberGenerator.new()

var sounds := {}
var t := 0.0

func polar(r: float, a: float, y: float = 0.0) -> Vector3:
	return Vector3(sin(a)*r,y,-cos(a)*r)

func surface(c: String, glow := 0.0):
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(c)
	mat.roughness = 0.92
	mat.metallic_specular = 0.06
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0:
		mat.emission_enabled = true
		mat.emission = Color(c)
		mat.emission_energy_multiplier = glow
	return mat

func polygon(c: String, a: Vector3,b: Vector3,d: Vector3,e: Vector3):
	if not batches.has(c):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[c] = st
	var st: SurfaceTool = batches[c]
	var normal := (b-a).cross(d-a).normalized()
	if normal.y < -0.92: normal = -normal
	for p in [a,d,b,a,e,d]:
		st.set_normal(normal)
		st.add_vertex(p)

func beam(c: String, a: Vector3,b: Vector3,r: float, end := -1.0,n := 7):
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.UP).normalized()
	var v := axis.cross(u)
	if end < 0: end = r
	for i in n:
		var p := u*cos(TAU*i/n)+v*sin(TAU*i/n)
		var q := u*cos(TAU*(i+1)/n)+v*sin(TAU*(i+1)/n)
		polygon(c,a+p*r,a+q*r,b+q*end,b+p*end)

func ring(r: float,w: float,c: String,h := 0.012):
	for i in 128:
		var a := TAU*i/128
		var b := TAU*(i+1)/128
		polygon(c,polar(r,a,h),polar(r,b,h),polar(r+w,b,h),polar(r+w,a,h))

var sky: Environment
var shards := Node3D.new()
var petals := MultiMesh.new()
var gate := Node3D.new()
var marker := MeshInstance3D.new()
var phase := 0.0
var awake := false
var koi := Node3D.new()
var fish_body:ShaderMaterial

var base_pos := []
const JADE := "6ef6ff"
const MOON := "ffda94"

func block(color: String,p: Vector3,sz: Vector3):
	var dx := Vector3.RIGHT*sz.x*.5
	var dy := Vector3.UP*sz.y*.5
	var dz := Vector3.BACK*sz.z*.5
	for i in 3:
		for s in [-1,1]:
			var c: Vector3 = p+dx*s
			var b: Vector3 = dy*s
			polygon(color,c-b-dz,c+b-dz,c+b+dz,c-b+dz)
		var temp := dx
		dx=dy
		dy=dz
		dz=temp

func flush(parent):
	for c in batches:
		var instance := MeshInstance3D.new()
		instance.mesh = batches[c].commit()
		if c in [JADE,MOON,"ff8054","ffb251","be7946","fba344","ffefc4","83b7ce"]:
			instance.material_override=surface(c,.58 if c in [JADE,MOON,"ff8054","ffb251"] else .11)
		else:
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://scripts/stone.gdshader")
			mat.set_shader_parameter("field",ruins.field)
			mat.set_shader_parameter("tint",Color(c))
			instance.material_override=mat
		parent.add_child(instance)
		if parent==self: preload("res://scripts/camera_guard.gd").obstacle(instance)
	batches.clear()

func court():
	add_child(ruins)
	ruins.build(self)
	for i in 72:
		var a := i*TAU/72
		var b := (i+1)*TAU/72
		polygon("233852",polar(9.87,a),polar(9.87,b),polar(9.87,b,-3),polar(9.87,a,-3))
		beam("947447",polar(9.87,a,-.23),polar(9.87,b,-.23),.07)
	beam("131e2a",Vector3.DOWN*7,Vector3.DOWN*.16,5.42,9.79,36)

func roof(y:float,w:float,d:float,z:float):
	for sign_x in [-1,1]:
		for sign_z in [-1,1]:
			var prev: Array[Vector3] = []
			for i in 17:
				var u := float(i)/16
				var pts: Array[Vector3] = []
				for j in 8:
					var v:=j/7.0
					var p := Vector3(sign_x*(w-1.8+1.8*v)*u,y+1.56*(1-v)*(1-v)+.97*pow(u,5)*(.32+.68*v),z+sign_z*v*d)
					pts.append(p)
					if j>0:
						beam("486283",pts[j-1],p,.048,-1,5)
						if i>0: polygon("243858",prev[j-1],prev[j],p,pts[j-1])
				if i>0:
					beam("7693a2",prev[7],pts[7],.087)
					beam("722f3a",prev[7]-Vector3.UP*.18,pts[7]-Vector3.UP*.18,.123)
				prev=pts
			var tip:=Vector3(w*sign_x,y+.97,z+sign_z*d)
			beam("d1a86a",tip,tip+Vector3(sign_x*.39,.78,0),.14,.014)
	beam("557697",Vector3(-w+1.5,y+1.77,z),Vector3(w-1.5,y+1.77,z),.22)

func shrine():
	for i in 14:
		block("49617b",Vector3(0,i*.156-.12,-9.65-.49*i),Vector3(6.6,.26,.52))
		for s in [-1,1]:
			block("263d5b",Vector3(3.4*s,i*.156-.1,-9.65-.49*i),Vector3(.52,.6,.56))
			if i%4==0:
				var p:=Vector3(3.4*s,i*.156+.18,-9.65-.49*i)
				beam("344863",p,p+Vector3.UP,.25,.18,4)
				beam("8092a6",p+Vector3.UP,p+Vector3.UP*1.29,.31,.01,4)
	block("293d5c",Vector3(0,.48,-19.85),Vector3(14,3.1,8.2))
	block("566887",Vector3(0,2.02,-19.85),Vector3(14.4,.29,8.6))
	for i in 17:
		block("402431",Vector3(-5.6+i*.7,5.81,-17.6),Vector3(.15,.26,2.05))
	for i in 13:
		block("704234",Vector3(-1.5+i*.25,3.84,-18.11),Vector3(.236,3.23,.27))
		for y in [2.35,4.1,5.26]:
			block("231d2a",Vector3(-1.5+i*.25,y,-17.94),Vector3(.25,.113,.09))
	block("19253f",Vector3(0,4.28,-20.9),Vector3(10.9,4.32,5.5))
	for x in [-5.6,-3.7,-1.79,1.79,3.7,5.6]:
		var p:=Vector3(x,2.12,-16.79)
		beam("963f41",p,p+Vector3.UP*4.26,.208,.178,10)
		for y in [0,.31,3.8,4.1]:
			beam("b18952",p+Vector3.UP*y,p+Vector3.UP*(y+.13),.25)
		if absf(x)>2:
			for j in 5:
				block("be7946",Vector3(x-.48+j*.239,4.1,-18.05),Vector3(.17,2.42,.12))
		if absf(x)<2:
			var q:=p+Vector3(0,3.25,.38)
			halo(self,q+Vector3(0,.24,.21),Color("ff8428"),4.54,.95)
			var lamp:=OmniLight3D.new()
			lamp.position=q+Vector3(0,0,.53)
			lamp.light_color=Color("ff953e")
			lamp.light_energy=5.1
			lamp.omni_range=5.77
			add_child(lamp)
			beam("ff8054",q,q+Vector3.UP*.51,.23,.25,8)
			beam("4d2737",q+Vector3.UP*.51,q+Vector3.UP*.93,.058)
			beam(MOON,q,q+Vector3.DOWN*.26,.029)
	block("75323f",Vector3(0,6,-16.8),Vector3(13,.59,.6))
	block("bc9456",Vector3(0,6.07,-16.44),Vector3(12.9,.067,.06))
	block("322840",Vector3(0,5.95,-16.33),Vector3(2.6,.81,.1))
	for x in [-.64,0,.64]:
		beam(MOON,Vector3(x,5.96,-16.23),Vector3(x,5.96,-16.18),.235,-1,4)
	roof(6.38,7.84,4.25,-19.75)
	block("523345",Vector3(0,8.06,-19.97),Vector3(9,1.7,4))
	for x in 15:
		block("b7804d",Vector3(-4.2+x*.6,8.18,-17.93),Vector3(.12,.91,.1))
	roof(8.92,5.87,3.0,-19.78)
	for s in [-1,1]:
		var p:=Vector3(5.23*s,0,-11.96)
		block("243758",p+Vector3.DOWN*2.55,Vector3(3.6,5.1,6.68))
		block("455977",p+Vector3.DOWN*.15,Vector3(3.82,.3,6.82))
		block("30435b",p+Vector3.UP*.54,Vector3(2.1,1.16,1.71))
		block("58738a",p+Vector3.UP*1.15,Vector3(2.38,.19,1.84))
		p.y=2.35
		beam("742d41",p,p+Vector3.BACK*1.06,1.11,-1,32)
		for i in 32:
			var a:=i*TAU/32
			var b:=a+TAU/32
			var q:=p+Vector3.BACK*1.08
			var u:= Vector3(cos(a),sin(a),0)
			var v:= Vector3(cos(b),sin(b),0)
			polygon("354057",q,q+u,q+v,q)
			beam("edad60",q+u*1.08,q+v*1.08,.064)
			beam("8ebdda",q+u*.87,q+v*.87,.025)
			beam(MOON,q+u*.99,q+u*.99+Vector3.BACK*.06,.046)
			if i%4==0:
				beam("9fd5eb",q+u*.19,q+u*.71,.059,.031)
				beam("9fd5eb",q+u*.71,q+v*.56,.038)
		for k in 3:
			var lantern:=Vector3(s*(3.05+k*.09),.71+k*.69,-10.-2.13*k)
			beam("261d29",lantern-Vector3.UP*.6,lantern,.13)
			beam("ff8054",lantern,lantern+Vector3.UP*.29,.147,-1,8)
			beam("382338",lantern+Vector3.UP*.29,lantern+Vector3.UP*.49,.26,.02,6)
			halo(self,lantern+Vector3.UP*.16+Vector3.BACK*.22,Color("ff9634"),2.3,.85)
		var foot:=Vector3(s*8.5,-2,-11)
		beam("423445",foot,foot+Vector3.UP*8,.087)
		beam("cda473",foot+Vector3(-1.41,7.7,0),foot+Vector3(1.41,7.7,0),.085)
		for i in 16:
			var a:=foot+Vector3(s*.006*i*i,7.6-.307*i,.28*sin(i*.5))
			var b:=foot+Vector3(s*.006*(i+1)*(i+1),7.6-.307*(i+1),.28*sin((i+1)*.5))
			for side in [-1,1]:
				polygon("1c667c",a,a+Vector3.RIGHT*side*.94,b+Vector3.RIGHT*side*.94,b)
				beam("d2b179",a+Vector3.RIGHT*side*.84,b+Vector3.RIGHT*side*.84,.027)
				if i>2 and i<10:
					beam("eecc85",a+Vector3(side*.52*sin((i-3)*PI/7),0,.05),b+Vector3(side*.52*sin((i-2)*PI/7),0,.05),.05)
	for i in 10:
		var a:=PI/2+TAU*i/10
		var p:=polar(13.8,a,-4)
		if p.z < -9: continue
		beam("2d405b",p,p+Vector3.UP*5.33,.64,.39,4)
		beam("ffb251",p+Vector3.UP*5.33,p+Vector3.UP*5.89,.38,.38,4)
		beam("1c334f",p+Vector3.UP*5.89,p+Vector3.UP*6.51,.82,.06,4)

func crag(p:Vector3,r:float,h:float):
	var prev := []
	var lean := rng.randf_range(-.17,.17)
	for j in 14:
		var row := []
		for i in 19:
			var a:=i*TAU/19
			var f:=j/13.0
			var q:=p+polar(r*(1.12-pow(f,3)*1.09)*rng.randf_range(.85,1.19),a,h*f+rng.randf_range(-.52,.52))+Vector3.RIGHT*h*f*lean
			row.append(q)
		if j>0:
			for i in 19:
				var c: String = ["162b46","243d55","253957","132946"][rng.randi()%4]
				if j>=10 and rng.randf()<.47: c="25535a"
				polygon(c,prev[i-1],prev[i],row[i],row[i-1])
		prev=row

func blossom(p:Vector3):
	var trunk:=p+Vector3(-.54,3.83,-.21)
	beam("352536",p,trunk,.43,.22,9)
	for i in 9:
		var a:=i*2.4
		var tip:=trunk+polar(rng.randf_range(1.5,3.52),a,rng.randf_range(.75,4.35))
		var elbow:=trunk.lerp(tip,.53)-Vector3.UP*.45
		beam("362232",trunk,elbow,.17,.089)
		beam("40283b",elbow,tip,.13,.042)
		for j in 9:
			var q:=tip+polar(rng.randf_range(.53,1.74),j*2.38,rng.randf_range(-.61,.69))
			beam("3e2436",tip,q,.054,.014,5)
			var w:=rng.randf_range(.52,1.21)
			for k in 58:
				var rad:=rng.randf_range(.04,1.)
				var leaf:=q+polar(w*rad,k*2.4,.66*w*rng.randf_range(-1,1)*(1.2-rad*.6))
				var u:=polar(rng.randf_range(.12,.32),k*1.27,rng.randf_range(-.14,.14))
				var v:=polar(rng.randf_range(.11,.34),k*1.27+1.57,rng.randf_range(.055,.22))
				var shade:=rng.randi_range(0,2)+(2 if leaf.y>q.y else 0)
				var pigment:String=["58263e","913854","bd4f71","eb87a3","ffbcc3"][shade]
				polygon(pigment,leaf-u,leaf-v*.85,leaf+u*.79,leaf+v)
				if k%2==0:
					polygon(pigment,leaf-u*.56,leaf-Vector3.UP*.23,leaf+u*.53,leaf+Vector3.UP*.172)

func landscape():
	for i in 31:
		var a:=TAU*i/31+.26
		crag(polar(rng.randf_range(31,56),a,-19),rng.randf_range(4,9),rng.randf_range(24,54))
	for i in 18:
		var a:=TAU*i/18+.13
		if absf(wrapf(a,-PI,PI))<.44: continue
		var p:=polar(19.4,a,-13)
		crag(p,4.8,14.18 if i%2==0 else rng.randf_range(11.3,14.8))
		if i%2==0: blossom(p+Vector3.UP*12.6)
	blossom(Vector3(-11.4,-.92,-10.75))
	blossom(Vector3(11.9,-1,-10.1))
	vapor.shader=preload("res://scripts/vapor.gdshader")
	vapor.set_shader_parameter("field",ruins.field)
	for i in 6:
		var mist:=MeshInstance3D.new()
		mist.mesh=PlaneMesh.new()
		mist.mesh.size=Vector2(145,145)
		mist.position.y=.36-i*1.27
		mist.material_override=vapor
		mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mist)

func spirit():
	add_child(koi)
	var fish:=MeshInstance3D.new()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array=[]
	for i in 53:
		var f:=i/52.
		var cross_section: Array[Vector3]=[]
		var width:float=pow(maxf(.0001,sin(PI*pow(f,.73))),.57)*(1.49-.89*f)+.106*f
		for j in 28:
			var a:=TAU*j/28
			var p:=Vector3(-f*8.25,sin(a)*width+.09*sin(f*PI*2.),cos(a)*width*.74)
			cross_section.append(p)
			if i>0:
				for pair in [[i-1,j-1],[i-1,j],[i,j],[i-1,j-1],[i,j],[i,j-1]]:
					var k:int=posmod(pair[1],28)
					var q:Vector3=(cross_section if pair[0]==i else rings[i-1])[k] if k<cross_section.size() or pair[0]!=i else Vector3(-f*8.25,sin(TAU*k/28)*width+.09*sin(f*PI*2.),cos(TAU*k/28)*width*.74)
					st.set_uv(Vector2(pair[0]/52.,(pair[1]+1)/28.))
					st.set_normal(Vector3(.34-pair[0]/67.,sin(TAU*k/28),cos(TAU*k/28)).normalized())
					st.add_vertex(q)
		rings.append(cross_section)
	fish.mesh=st.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/spirit.gdshader")
	mat.set_shader_parameter("field",ruins.field)
	fish.material_override=mat
	fish.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	koi.add_child(fish)
	fish_body=mat
	for sign_z in [-1,1]:
		var eye:=Vector3(-.96,.17,.69*sign_z)
		beam("17253f",eye,eye+Vector3.BACK*sign_z*.19,.125,-1,12)
		beam(MOON,eye+Vector3.UP*.035,eye+Vector3.UP*.035+Vector3.BACK*sign_z*.22,.046,-1,9)
		var last:=Vector3(-.2,-.13,.34*sign_z)
		for j in 19:
			var f:=j/18.
			var p:=Vector3(-.2-2.4*f,-.13-.67*sin(PI*f),(.34+1.08*pow(f,.62))*sign_z)
			beam(MOON,last,p,.026*(1.-f)+.006,.006,5)
			last=p
	flush(koi)
	var fins:=MeshInstance3D.new()
	var fan:=SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.,1.]:
		for part in 3:
			var old_a:=Vector3.ZERO
			var old_b:=Vector3.ZERO
			for j in 24:
				var f:=j/23.
				var a:=Vector3(-7.99-.25*f,s*.18*f,0)
				var b:=Vector3(-9.48-1.92*pow(f,2.),s*(.04+1.87*f),.33*sin(4.*f))
				if part==1:
					a=Vector3(-2.34-f,-.23,.57*s)
					b=Vector3(-2.77-2.5*f,-.76-.4*sin(PI*f),s*(.72+1.28*sin(PI*f*.73)))
				if part==2:
					a=Vector3(-2.03-3.9*f,.56,.06*s)
					b=Vector3(-2.25-4.12*f,.57+1.13*pow(sin(PI*f),.7),.17*s)
				if j>0:
					for v in [old_a,old_b,a,old_b,b,a]:
						fan.set_uv(Vector2(f,2.))
						fan.set_normal(Vector3.UP)
						fan.add_vertex(v)
				old_a=a
				old_b=b
	fins.mesh=fan.commit()
	fins.material_override=mat
	fins.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	koi.add_child(fins)

	add_child(gate)
	gate.position=Vector3(0,9,-29)
	for i in 100:
		var a:=TAU*i/100
		var b:=TAU*(i+1)/100
		var u:=Vector3(cos(a),sin(a),0)
		var v:=Vector3(cos(b),sin(b),0)
		beam(MOON,u*6.27,v*6.27,.062)
		beam("eca66c",u*5.92,v*5.92,.039)
		beam(MOON,u*6.5,u*(7.03 if i%5==0 else 6.67),.055,.011)
	flush(gate)
	add_child(shards)
	for i in 27:
		var rock:=Node3D.new()
		shards.add_child(rock)
		var p:=polar(rng.randf_range(14.8,17.2),TAU*i/27,rng.randf_range(1,6))
		base_pos.append(p)
		var radius:=rng.randf_range(.25,1.18)
		beam("1c334f",Vector3.DOWN*radius*1.73,Vector3.ZERO,.04,radius,5)
		beam("567897",Vector3.ZERO,Vector3.UP*radius*.59,radius,.36,5)
		beam(JADE,Vector3.UP*radius*.15,Vector3.UP*radius*.21,radius*.93,radius*.91,5)
		flush(rock)

func _ready():
	rng.seed=141
	var world:=WorldEnvironment.new()
	add_child(world)
	sky=Environment.new()
	world.environment=sky
	sky.background_mode=Environment.BG_SKY
	sky.sky=Sky.new()
	var sky_mat:=ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color("070c26")
	sky_mat.sky_horizon_color=Color("3a5e8f")
	sky_mat.ground_horizon_color=Color("4b6c94")
	sky_mat.ground_bottom_color=Color("15243d")
	sky_mat.sky_curve=.18
	sky.sky.sky_material=sky_mat
	sky.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	sky.ambient_light_sky_contribution=0.58
	sky.ambient_light_color=Color("9bbdff")
	sky.ambient_light_energy=.48
	var is_web := Opt.compatible() or Opt.quality==2
	# Pos-processamento cinematografico (Forward+ completo no Desktop; WebGL2 leve e nitido no itch.io!)
	sky.tonemap_mode=Environment.TONE_MAPPER_ACES
	sky.tonemap_exposure=1.08
	sky.tonemap_white=5.5
	sky.glow_enabled=true
	sky.glow_normalized=true
	sky.glow_intensity=0.45 if is_web else 0.52
	sky.glow_strength=0.82 if is_web else 0.88
	sky.glow_bloom=0.14 if is_web else 0.16
	sky.glow_hdr_threshold=0.92
	sky.glow_blend_mode=Environment.GLOW_BLEND_MODE_SOFTLIGHT
	sky.ssao_enabled=not is_web
	sky.ssao_radius=1.15
	sky.ssao_intensity=1.45
	sky.ssao_power=1.25
	sky.ssil_enabled=not is_web and Opt.quality==0
	sky.ssil_radius=3.6
	sky.ssil_intensity=0.72
	sky.adjustment_enabled=true
	sky.adjustment_brightness=1.02
	sky.adjustment_contrast=1.08
	sky.adjustment_saturation=1.12
	sky.fog_enabled=true
	sky.fog_density=.017 if is_web else .014
	sky.fog_light_color=Color("23476b")
	sky.fog_light_energy=.95
	sky.volumetric_fog_enabled=not is_web and Opt.quality==0
	sky.volumetric_fog_density=0.0062
	sky.volumetric_fog_albedo=Color("7b9ec9")
	sky.volumetric_fog_emission=Color("1d3254")
	sky.volumetric_fog_emission_energy=0.35
	sky.volumetric_fog_anisotropy=0.68
	sky.volumetric_fog_length=64.0
	sky.volumetric_fog_sky_affect=0.35
	for data in [[Vector3(-46,36,0),"ffe4b5",1.22],[Vector3(-34,163,0),"86c0ff",.52]]:
		var sun:=DirectionalLight3D.new()
		add_child(sun)
		sun.rotation_degrees=data[0]
		sun.light_color=Color(data[1])
		sun.light_energy=data[2]
		sun.light_volumetric_fog_energy=1.5 if data[1]=="ffe4b5" else 0.7
		sun.shadow_enabled=data[1]=="ffe4b5"
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if is_web else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance=42.0
		sun.shadow_bias=0.03
		sun.shadow_normal_bias=1.0
	sun_lamp=OmniLight3D.new()
	sun_lamp.light_energy=0
	sun_lamp.omni_range=6.83
	add_child(sun_lamp)
	court()
	shrine()
	landscape()
	flush(self)
	spirit()
	add_child(marker)
	marker.mesh=PlaneMesh.new()
	marker.mesh.size=Vector2(6.4,6.4)
	marker.visible=false
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://scripts/danger.gdshader")
	marker.material_override=paint
	var motes:=MultiMeshInstance3D.new()
	add_child(motes)
	petals.transform_format=MultiMesh.TRANSFORM_3D
	petals.mesh=BoxMesh.new()
	petals.mesh.size=Vector3(.031,.006,.051)
	petals.mesh.material=surface("ffafbb",.18)
	petals.instance_count=225
	motes.multimesh=petals
	setup_audio()
	sounds = audio_bank
	_process(0)

func warning(enemy,active):
	if enemy.hp<=enemy.maximum*.5 and not awake:
		awake=true
		t=4.73
		play_power("phase",1.)
	marker.visible=active and enemy.MOVES.has(enemy.action) and enemy.clock<enemy.MOVES[enemy.action][1]
	if not marker.visible: return
	var stats:Array=enemy.MOVES[enemy.action]
	marker.transform=enemy.transform
	if enemy.action=="meteor":marker.position=enemy.mark
	marker.position.y=.049
	var mat:ShaderMaterial=marker.material_override
	mat.set_shader_parameter("dist",stats[2])
	mat.set_shader_parameter("limit",cos(deg_to_rad(stats[4])))
	mat.set_shader_parameter("progress",enemy.clock/stats[1])
	mat.set_shader_parameter("strong",enemy.action in ["smash","eclipse","meteor"])

func _process(dt):
	t+=dt
	ruins.update_world(dt)
	vapor.set_shader_parameter("phase",phase)
	vapor.set_shader_parameter("timer",t)
	if blast_age>0:
		blast_age=maxf(0,blast_age-dt)
		sun_lamp.light_energy*=exp(-12.*dt)
		if blast_age==0:sun_lamp.light_energy=0
	phase=move_toward(phase,1.0 if awake else 0.0,dt*.55)
	sky.fog_light_color=Color("23476b").lerp(Color("6c244c"),phase)
	sky.volumetric_fog_albedo=Color("7b9ec9").lerp(Color("c95a72"),phase)
	sky.volumetric_fog_emission=Color("1d3254").lerp(Color("5c1428"),phase)
	gate.rotate_z(dt*(.023+phase*.24))
	gate.position.y=8.9+phase*2.8
	for i in shards.get_child_count():
		var rock:=shards.get_child(i) as Node3D
		rock.position=base_pos[i]+Vector3.UP*(-12*(1-phase)+sin(t*1.6+i)*.72)
		rock.rotation=Vector3(.23*sin(t+i),t*.3+i,.34*cos(i+t))
	var angle:=t*.194-.36
	koi.position=polar(12.94,angle,6.29+sin(t*.86)*.84+phase*.36)
	koi.rotation.y=-angle
	koi.scale=Vector3.ONE*(.67+phase*.14)
	koi.rotation.z=sin(t*.83)*.16
	fish_body.set_shader_parameter("timer",t)
	for i in petals.instance_count:
		var p:=polar(fmod(i*31.21,15),i*12.017+.049*t,6.6-fmod(i*18.47+t*.64,6.8))
		petals.set_instance_transform(i,Transform3D(Basis(Vector3.RIGHT,t*2+i),p))

func effect(kind,actor):
	if kind=="shatter":
		shield_shatter(actor.position, GOLDEN if actor.boss else BLOOD)
		play_power("shatter", 1.0 if actor.boss else 0.78)
		return
	if kind=="afterimage":
		spawn_afterimage(actor)
		return
	if kind=="lightning_clone":
		spawn_lightning_clone(actor, 0.34)
		return
	if kind=="run_lightning":
		spawn_run_lightning(actor)
		return
	if kind=="golden_aura":
		ring_wave(actor.position, 3.4, GOLDEN, 0.65)
		ring_wave(actor.position, 2.2, Color("fff6c2"), 0.42)
		sparks(actor.position + Vector3.UP * 1.0, GOLDEN, 64, 7.5)
		light_up(actor.position, GOLDEN, 10.5)
		mix.cue("rupture", 1.18, 1.0)
		return
	if kind=="windup":
		if actor.boss and actor.action!="meteor":
			mix.cue("omen",.84 if actor.action in ["smash","eclipse"] else 1.05)
		elif actor.action in ["heavy","heavy2","heavy3","solar","rain"]:
			mix.cue("charge",.88 if actor.action=="rain" else 1.)
		prepare(actor)
		return
	if kind=="perfect":
		mix.cue("perfect")
		spawn_lightning_clone(actor, 0.42)
		ring_wave(actor.dodge_origin,1.55,ICE,.57)
		sparks(actor.position+Vector3.UP*.47,ICE,34,3.8)
		return
	if kind=="strike":
		var was_broken:int = ruins.broken
		unleash(actor)
		if ruins.broken > was_broken: mix.cue("debris")
	elif kind=="impact":
		var attack:String = actor.target.action
		var strong:bool = attack in ["heavy","heavy2","heavy3","finish","light6","igris_slash3","smash","eclipse","meteor","rain"]
		mix.cue("crush" if strong else "impact",1. if actor.boss else .87)
		sparks(actor.position+Vector3.UP*1.2,GOLDEN if actor.boss else BLOOD,33,5.37)
	elif kind=="evade":
		if not actor.boss:
			last_clone_pos = actor.position + Vector3.UP * 0.95
			spawn_lightning_clone(actor, 0.36)
			ring_wave(actor.position, 1.15, GOLDEN.lerp(ICE, 0.4), 0.26)
			light_up(actor.position, GOLDEN.lerp(ICE, 0.4), 4.6)

		else:
			spawn_afterimage(actor, 0.26)
			dust_cloud(actor.position,.38)
		mix.cue("evade",.81 if actor.boss else 1.)

func contact(kind:String,actor):
	if kind!="step":
		var point:Vector3=actor.position-actor.basis.z*.69+Vector3.UP*(1.32 if actor.boss else 1.12)
		var bright:=kind=="parry"
		sparks(point,ICE if bright else GOLDEN,42 if bright else 15,5.5)
		if bright:
			ring_wave(actor.position,1.9,ICE,.36)
			light_up(point,ICE,3.)
	if kind=="step": mix.foot(actor)
	else: mix.cue(kind,.89 if actor.boss else 1.)
