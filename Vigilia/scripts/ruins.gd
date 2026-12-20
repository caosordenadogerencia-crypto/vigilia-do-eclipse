extends Node3D
# A arena mantém uma superfície navegável. Só os destroços integram a gravidade.
const WIDTH=256
var mask := Image.create(WIDTH,WIDTH,false,Image.FORMAT_RGBA8)
var tex:ImageTexture
var stone:=ShaderMaterial.new()
var field:=NoiseTexture2D.new()
var cracks:=NoiseTexture2D.new()
var impact_color:=Color.WHITE
var glow:=0.0
var pieces: Array[Dictionary] = []
var flight: Array[Dictionary] = []
var chips:Array[Mesh]=[]
var broken:=0
var rng:=RandomNumberGenerator.new()
var stamp_count:=0
var floor_mesh:=MeshInstance3D.new()
var last_hit:=Vector3.ZERO

func build(stage):
	rng.seed=996
	var noise:=FastNoiseLite.new()
	noise.seed=912
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=.017
	noise.fractal_octaves=6
	noise.fractal_gain=.58
	var nsz := 256 if OS.has_feature("web") else 768
	field.width=nsz
	field.height=nsz
	field.seamless=true
	field.noise=noise
	var fracture:=FastNoiseLite.new()
	fracture.noise_type=FastNoiseLite.TYPE_CELLULAR
	fracture.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB
	fracture.frequency=.043
	fracture.fractal_type=FastNoiseLite.FRACTAL_NONE
	fracture.domain_warp_enabled=true
	fracture.domain_warp_amplitude=3.4
	fracture.domain_warp_frequency=.12
	cracks.width=nsz
	cracks.height=nsz
	cracks.seamless=true
	cracks.noise=fracture
	mask.fill(Color.BLACK)
	tex=ImageTexture.create_from_image(mask)
	stone.shader=preload("res://scripts/court.gdshader")
	stone.set_shader_parameter("patina",field)
	stone.set_shader_parameter("fault",cracks)
	stone.set_shader_parameter("damage",tex)
	stone.set_shader_parameter("pulse",Vector3(0,0,1))
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2.ONE*20
	var sub := 64 if OS.has_feature("web") else 144
	floor_mesh.mesh.subdivide_width=sub
	floor_mesh.mesh.subdivide_depth=sub
	floor_mesh.material_override=stone
	add_child(floor_mesh)
	for i in 6:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var high:=Vector3(.23,.59,.1)
		var low:=Vector3(-.19,-.56,0)
		var ring:Array[Vector3]=[]
		for k in 6:
			ring.append(stage.polar(rng.randf_range(.41,.81),TAU*k/6,rng.randf_range(-.22,.22)))
		for k in 6:
			for p in [high,ring[k],ring[k-1],low,ring[k-1],ring[k]]:
				st.add_vertex(p)
		st.generate_normals()
		var mesh:=st.commit()
		mesh.surface_set_material(0,stage.surface(["324358","435976","51617a","495165","192636","667994"][i]))
		chips.append(mesh)
	# Divisórias pré-fraturadas e lanternas, cada uma com sua própria posição.
	for i in 36:
		var a:=TAU*i/36
		if i in [0,1,35]: continue
		var p:Vector3=stage.polar(9.24,a)
		var obj:=Node3D.new()
		add_child(obj)
		obj.position=p
		obj.rotation.y=-a
		stage.block("263144",Vector3(0,.12,0),Vector3(1.61,.24,.54))
		stage.block("405674",Vector3(0,.3,0),Vector3(1.53,.24,.36))
		stage.block("899aa8",Vector3(0,.46,0),Vector3(1.59,.1,.47))
		stage.block("c59955",Vector3(0,.4,.19),Vector3(1.49,.026,.03))
		var tall:=i%3==0
		if tall:
			stage.block("304056",Vector3(0,.76,0),Vector3(.49,.91,.49))
			for y in [.71,1.16,1.64]:
				stage.block("7a8593",Vector3(0,y,0),Vector3(.66,.092,.66))
			stage.block("ffb251",Vector3(0,1.4,0),Vector3(.37,.46,.37))
			for x in [-.21,.21]:
				for z in [-.21,.21]:
					stage.block("261f32",Vector3(x,1.39,z),Vector3(.054,.49,.054))
			stage.beam("1b2a40",Vector3(0,1.68,0),Vector3(0,2.08,0),.66,.08,8)
			stage.beam("cc9b5e",Vector3(0,2.07,0),Vector3(0,2.32,0),.08,.001)
			stage.halo(obj,Vector3.UP*1.39,Color("ff9336"),1.83,.52)
		stage.flush(obj)
		pieces.append({"node":obj,"pos":p,"tall":tall,"down":false})

	# Pares de estelas na entrada do templo e nas laterais dos tambores.
	for sign_x in [-1,1]:
		for k in 2:
			var obelisk:=Node3D.new()
			add_child(obelisk)
			var p:=Vector3(sign_x*(1.86+k*5.23),0,-10.01)
			obelisk.position=p
			stage.block("253242",Vector3.UP*.36,Vector3(.94,.92,.97))
			stage.block("77869a",Vector3.UP*.86,Vector3(1.05,.16,1.05))
			stage.block("36495b",Vector3.UP*1.64,Vector3(.71,1.54,.65))
			for dx in [-.27,.27]:
				stage.block("ca9759",Vector3(dx,1.67,.335),Vector3(.026,1.42,.036))
			for h in [1.21,1.65,2.09]:
				stage.beam("ffda94",Vector3(0,h,.32),Vector3(0,h,.37),.129,.126,4)
			stage.block("556777",Vector3.UP*2.44,Vector3(.97,.21,.94))
			stage.beam("23324a",Vector3.UP*2.53,Vector3.UP*3.14,.71,.08,4)
			stage.flush(obelisk)
			pieces.append({"node":obelisk,"pos":p,"tall":true,"down":false,"monument":true})

func imprint(p:Vector3,r:float,energy:float):
	var x:=int((p.x/20+.5)*WIDTH)
	var z:=int((p.z/20+.5)*WIDTH)
	var w:=ceili(r*WIDTH/20)
	for i in range(maxi(0,x-w),mini(WIDTH,x+w+1)):
		for j in range(maxi(0,z-w),mini(WIDTH,z+w+1)):
			var d:=Vector2(i-x,j-z).length()/w
			if d>1:continue
			var old:=mask.get_pixel(i,j).r
			var v:=minf(1.0,old+energy*(1.0-smoothstep(.26,1,d))*rng.randf_range(.79,1.12))
			mask.set_pixel(i,j,Color(v,0,0,1))
	stamp_count+=1

func debris(p:Vector3,count:int,force:float,large:bool):
	for i in count:
		if flight.size()>=128:
			flight.pop_front().node.queue_free()
		var obj:=MeshInstance3D.new()
		obj.mesh=chips[rng.randi()%6]
		add_child(obj)
		var dir:=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)
		var w:=rng.randf_range(.09,.37) if large else rng.randf_range(.044,.18)
		obj.scale=Vector3(w*1.5,w*.72,w)
		obj.position=p+dir*rng.randf_range(.12,.49)+Vector3.UP*rng.randf_range(.1,.37)
		var speed:Vector3=dir*rng.randf_range(.35,1.0)*force+Vector3.UP*rng.randf_range(.51,1.32)*force
		if large: speed+=p.normalized()*1.57
		flight.append({"node":obj,"v":speed,"spin":dir*randf_range(3.1,9.0),"life":rng.randf_range(2.1,4.5),"h":w*.34})

func collapse(item:Dictionary):
	if item.down:return
	item.down=true
	item.node.visible=false
	broken+=1
	var p:Vector3=item.pos
	if item.has("monument"):
		debris(p+Vector3.UP*2.2,17,5.67,true)
		get_parent().sparks(p+Vector3.UP*1.62,impact_color,57,7.)
		get_parent().dust_cloud(p+Vector3.UP*1.11,1.9)
	debris(p+Vector3.UP*(.8 if item.tall else .22),12 if item.tall else 7,4.2,true)
	get_parent().sparks(p+Vector3.UP*.48,impact_color,26,5.6)
	get_parent().dust_cloud(p,.86)

func strike(p:Vector3,r:float,c:Color,dir:=Vector3.ZERO,kind:=""):
	impact_color=c
	glow=1.0
	last_hit=p
	imprint(p,r,1.15)
	var ray:=kind in ["solar","heavy","smash"]
	var radial:=kind in ["rain","meteor","eclipse","rupture"]
	if ray:
		for i in range(1,38):
			var at:=p+dir*i*.56
			if at.length()>9.86 or (kind!="solar" and i>9):break
			imprint(at,.47 if kind=="solar" else .71,.72)
			if i%3==0:debris(at,3,3.7,false)
	tex.update(mask)
	stone.set_shader_parameter("pulse",Vector3(p.x,p.z,12.0 if ray else r*1.25))
	stone.set_shader_parameter("flare",Vector3(c.r,c.g,c.b))
	stone.set_shader_parameter("power",1.)
	debris(p,19 if radial else 11,5.4 if radial else 4.2,false)
	var nearest:Dictionary={}
	var score:=INF
	for item in pieces:
		if item.down:continue
		var delta:Vector3=item.pos-p
		var dist:=delta.length()
		var along:=delta.dot(dir)
		var lateral:float=absf(delta.cross(dir).y)
		if dist<r+.6 or (ray and along>0 and (kind=="solar" or along<5.7) and lateral<(2.36 if item.has("monument") else 1.32)):
			collapse(item)
		elif radial:
			var cost:=dist+.65*lateral-2.3*along/maxf(1,dist)
			if cost<score:
				nearest=item
				score=cost
	if radial and not nearest.is_empty() and (kind!="meteor" or score<10):
		get_parent().bolt(p+Vector3.UP*.2,nearest.pos+Vector3.UP*.46,c,.23)
		collapse(nearest)

func clear_view(cam:Vector3,aim:Vector3):
	var line:=aim-cam
	for item in pieces:
		if item.down or not item.tall:continue
		var point:Vector3=item.pos+Vector3.UP*1.38
		var f:=clampf((point-cam).dot(line)/maxf(.01,line.length_squared()),0.,1.)
		item.node.visible=point.distance_to(cam+line*f)>.98

func update_world(dt:float):
	if glow>0:
		glow=maxf(0,glow-dt*.72)
		stone.set_shader_parameter("power",glow)
	for i in range(flight.size()-1,-1,-1):
		var d:Dictionary=flight[i]
		var obj:MeshInstance3D=d.node
		d.life-=dt
		if d.life<=0 or obj.position.y< -7:
			obj.queue_free()
			flight.remove_at(i)
			continue
		d.v.y-=16.0*dt
		obj.position+=d.v*dt
		obj.rotation+=d.spin*dt
		if obj.position.y<d.h and Vector2(obj.position.x,obj.position.z).length()<9.73:
			obj.position.y=d.h
			d.v.y=absf(d.v.y)*.31
			d.v*=Vector3(.56,1,.56)
			d.spin*=.41
		if d.life<.45:obj.scale*=exp(-dt*9.)
