extends Node3D

var mix := preload("res://scripts/sound_stage.gd").new()
const GOLDEN:=Color("ffad32")
const ICE:=Color("43dbff")
const BLOOD:=Color("ff1939")
var ruins:=preload("res://scripts/ruins.gd").new()
var vapor:=ShaderMaterial.new()
var rain_cloud:Node3D
var sun_lamp:OmniLight3D
var audio_bank:Dictionary={}
var blast_age:=0.0
var edges:Dictionary={}
var last_clone_pos:Vector3=Vector3.ZERO
var clone_seq:=0
var active_clones:=0
var active_sparks:=0
var last_clone_time:Dictionary={}
const MAX_ACTIVE_CLONES:=10
const MAX_ACTIVE_SPARKS:=16

func halo(root:Node3D,p:Vector3,c:Color,size:float,brightness:float):
	var ball:=MeshInstance3D.new()
	root.add_child(ball)
	ball.position=p
	ball.mesh=QuadMesh.new()
	ball.mesh.size=Vector2.ONE*size
	ball.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/halo.gdshader")
	mat.set_shader_parameter("tint",c)
	mat.set_shader_parameter("strength",brightness)
	ball.material_override=mat
	return ball

func light_up(p:Vector3,c:Color,energy:float):
	if not is_instance_valid(sun_lamp):
		return
	sun_lamp.position=p+Vector3.UP*1.48
	sun_lamp.light_color=c
	sun_lamp.light_energy=energy
	blast_age=.38
	var b=halo(self,p+Vector3.UP*.94,c,5.7,.76)
	var tw=b.create_tween()
	tw.tween_method(func(x):
		if is_instance_valid(b) and b.material_override:
			b.material_override.set_shader_parameter("strength",x)
	,.76,0.,.27)
	tw.tween_callback(func():
		if is_instance_valid(b): b.queue_free()
	)

func fade(mesh:MeshInstance3D,life:float):
	var tw:=mesh.create_tween()
	tw.tween_interval(life*.19)
	tw.tween_method(func(x):
		if is_instance_valid(mesh) and mesh.material_override:
			mesh.material_override.set_shader_parameter("strength",x)
	,1.,0.,life*.81)
	tw.tween_callback(func():
		if is_instance_valid(mesh): mesh.queue_free()
	)

func ribbon(path:PackedVector3Array,w:float,c:Color,life:float,ground:=false):
	if path.size() < 2:
		return MeshInstance3D.new()
	var node:=MeshInstance3D.new()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=Vector3.ZERO
	var view:=Vector3.BACK
	var cam:=get_viewport().get_camera_3d()
	if cam: view=cam.global_basis.z
	for i in path.size():
		var diff_t:Vector3 = path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]
		var tangent:Vector3 = diff_t.normalized() if diff_t.length_squared() > 0.00001 else Vector3.FORWARD
		var cross_v:Vector3 = tangent.cross(Vector3.UP if ground else view)
		var side:Vector3 = (cross_v.normalized() if cross_v.length_squared() > 0.00001 else Vector3.RIGHT) * w
		if i>0:
			for pair in [[i-1,0],[i,0],[i,1],[i-1,0],[i,1],[i-1,1]]:
				var t1:=float(pair[0])/(path.size()-1)
				st.set_color(Color.WHITE)
				st.set_uv(Vector2(t1,pair[1]))
				st.add_vertex(path[pair[0]]+(prev if pair[0]==i-1 else side)*(2*pair[1]-1))
		prev=side
	node.mesh=st.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://scripts/fire.gdshader")
	mat.set_shader_parameter("tint",c)
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	fade(node,life)
	return node

func bolt(p:Vector3,q:Vector3,c:Color,w:float):
	var points:=PackedVector3Array([p])
	for i in range(1,18):
		var jitter:=Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))
		var point:=p.lerp(q,i/18.)+jitter*w*1.34
		points.append(point)
		if i%5==0:ribbon(PackedVector3Array([point,point+jitter*.33,point+jitter*.67+Vector3.UP*.23]),w*.28,c,.28)
	points.append(q)
	ribbon(points,w,c,.43)

func ring_wave(p:Vector3,r:float,c:Color,life:float):
	var arc:=PackedVector3Array()
	for i in 83:
		var a:=TAU*i/78
		arc.append(Vector3(cos(a)*r,0,sin(a)*r))
	var node=ribbon(arc,.22,c,life,true)
	node.position=p+Vector3.UP*.115
	node.scale=Vector3.ONE*.21
	var tw:=node.create_tween()
	tw.tween_property(node,"scale",Vector3.ONE,life*.89).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func sparks(p:Vector3,c:Color,total:int,speed:float):
	if active_sparks >= MAX_ACTIVE_SPARKS:
		return
	active_sparks += 1
	var fx:=CPUParticles3D.new()
	add_child(fx)
	fx.tree_exited.connect(func(): active_sparks = maxi(0, active_sparks - 1))
	fx.position=p
	fx.one_shot=true
	fx.explosiveness=.98
	fx.amount=total
	fx.lifetime=.57
	fx.local_coords=false
	fx.direction=Vector3.UP
	fx.spread=93
	fx.gravity=Vector3.DOWN*11
	fx.initial_velocity_min=speed*.48
	fx.initial_velocity_max=speed*1.31
	fx.scale_amount_min=.33
	fx.scale_amount_max=1.32
	fx.particle_flag_align_y=true
	fx.mesh=BoxMesh.new()
	fx.mesh.size=Vector3(.016,.196,.016)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color=c.lightened(.26)
	fx.mesh.material=mat
	fx.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.finished.connect(fx.queue_free)
	fx.emitting=true

func dust_cloud(p:Vector3,w:float):
	for i in 7:
		var d:=Vector3.BACK.rotated(Vector3.UP,TAU*i/7+.1)
		var puff:=MeshInstance3D.new()
		puff.mesh=QuadMesh.new()
		puff.mesh.size=Vector2.ONE*(2.6*w)
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://scripts/dust.gdshader")
		mat.set_shader_parameter("field",ruins.field)
		puff.material_override=mat
		add_child(puff)
		puff.position=p+d*.31+Vector3.UP*.18
		var tw:=puff.create_tween().set_parallel()
		tw.tween_property(puff,"position",p+d*randf_range(1.1,2.7)*w+Vector3.UP*randf_range(.4,1.),.73).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(x):mat.set_shader_parameter("age",x),0.,1.,.74)
		tw.chain().tween_callback(puff.queue_free)

func energy_pillar(p: Vector3, radius: float, height: float, c: Color, life: float, rot_basis := Basis.IDENTITY, peak := 0.92):
	var node := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 1.15
	cyl.bottom_radius = radius * 0.72
	cyl.height = height
	cyl.radial_segments = 24
	cyl.rings = 4
	cyl.cap_top = false
	cyl.cap_bottom = false
	node.mesh = cyl
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/energy_cone.gdshader")
	mat.set_shader_parameter("tint", c)
	mat.set_shader_parameter("strength", peak)
	node.material_override = mat
	add_child(node)
	node.basis = rot_basis
	node.position = p
	var tw := node.create_tween().set_parallel()
	tw.tween_property(node, "scale", Vector3(1.35, 1.08, 1.35), life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(x): mat.set_shader_parameter("strength", x), peak, 0.0, life)
	tw.chain().tween_callback(node.queue_free)

func shield_shatter(p: Vector3, c: Color):
	ring_wave(p, 2.45, c, 0.44)
	ring_wave(p, 1.65, c.lightened(0.45), 0.30)
	sparks(p + Vector3.UP * 1.1, c, 54, 7.2)
	light_up(p, c, 7.5)
	for i in 14:
		var shard := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(randf_range(0.08, 0.20), randf_range(0.14, 0.32), 0.03)
		shard.mesh = prism
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = c.lightened(0.35)
		shard.material_override = mat
		add_child(shard)
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 14.0 + randf_range(-0.2, 0.2))
		shard.position = p + Vector3.UP * randf_range(0.7, 1.5) + dir * 0.32
		shard.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		var dst := shard.position + dir * randf_range(1.6, 3.2) + Vector3.UP * randf_range(-0.4, 1.3)
		var tw := shard.create_tween().set_parallel()
		tw.tween_property(shard, "position", dst, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(shard, "rotation", shard.rotation + Vector3(4.5, 5.2, 3.8), 0.46)
		tw.tween_property(shard, "scale", Vector3.ONE * 0.05, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(shard.queue_free)

func lightning_column(p: Vector3, radius: float, height: float, arc_c: Color, core_c: Color, bolt_count: float, life: float, jaggedness := 0.085):
	var node := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 1.18
	cyl.bottom_radius = radius * 0.86
	cyl.height = height
	cyl.radial_segments = 28
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	node.mesh = cyl
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/lightning_strike.gdshader")
	mat.set_shader_parameter("arc_color", arc_c)
	mat.set_shader_parameter("core_color", core_c)
	mat.set_shader_parameter("bolt_count", bolt_count)
	mat.set_shader_parameter("jaggedness", jaggedness)
	mat.set_shader_parameter("seed_offset", randf() * 100.0)
	mat.set_shader_parameter("strength", 1.15)
	node.material_override = mat
	add_child(node)
	node.position = p
	node.rotation.y = randf() * TAU
	var tw := node.create_tween().set_parallel()
	tw.tween_property(node, "scale", Vector3(1.18, 1.04, 1.18), life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(x): mat.set_shader_parameter("strength", x), 1.15, 0.0, life)
	tw.chain().tween_callback(node.queue_free)

func giant_world_slash(actor, target_pos: Vector3,horizontal:=false):
	# Corte gigante de espada carmesim rasgando TODO o cenario e destruindo o patio!
	var center: Vector3 = Vector3(target_pos.x, 0.0, target_pos.z).limit_length(7.2)
	var actor_pos: Vector3 = actor.position
	var actor_fwd: Vector3 = -actor.basis.z
	var slash_dir: Vector3 = center - actor_pos
	slash_dir.y = 0.0
	slash_dir = slash_dir.normalized() if slash_dir.length_squared() > 0.01 else actor_fwd
	var side: Vector3 = slash_dir.cross(Vector3.UP).normalized()

	# Risco gigante de corte de espada rasgando o ar de ponta a ponta da arena (22 metros!)
	var p0: Vector3 = center - slash_dir * 10.5 - side * 5.2 + Vector3.UP * 0.35
	var p1: Vector3 = center + slash_dir * 11.5 + side * 5.6 + Vector3.UP * 6.8
	if horizontal:
		p0=center-side*12.+Vector3.UP*1.26
		p1=center+side*12.+Vector3.UP*1.26
	var scar := PackedVector3Array()
	for i in 28:
		var f := float(i) / 27.0
		var arc_y := sin(f * PI) * (.12 if horizontal else 1.4)
		scar.append(p0.lerp(p1, f) + Vector3.UP * arc_y)
	ribbon(scar, 1.35, BLOOD, 1.15)
	ribbon(scar, 0.42, Color("fff0e6"), 0.85)

	# Segundo risco cruzado gigante + ondas crescentes monumentais rasgando o ar
	var q0: Vector3 = center - slash_dir * 9.5 + side * 5.4 + Vector3.UP * 5.6
	var q1: Vector3 = center + slash_dir * 10.5 - side * 5.2 + Vector3.UP * 0.35
	ribbon(PackedVector3Array([q0, center + Vector3.UP * 2.4, q1]), 0.95, BLOOD, 0.95)
	air_rend_wave(actor_pos + Vector3.UP * 1.4, slash_dir, 4.8, deg_to_rad(28.0), 14.0, 0.55)
	air_rend_wave(actor_pos + Vector3.UP * 1.4, slash_dir, 4.4, deg_to_rad(-28.0), 13.5, 0.58)
	air_rend_wave(actor_pos + Vector3.UP * 1.2, slash_dir, 5.2, 0.0, 15.0, 0.62)

	# Destruicao massiva do cenario ao longo da linha do corte gigante!
	for k in range(-2, 3):
		var hit_p: Vector3 = (center + slash_dir * (float(k) * 3.1) + side * (float(k) * 1.3)).limit_length(9.1)
		ruins.strike(hit_p, 3.8, BLOOD, slash_dir, "meteor")
		sparks(hit_p + Vector3.UP * 0.8, BLOOD, 44, 10.5)
		bolt(hit_p + Vector3.UP * 0.2, hit_p + Vector3.UP * randf_range(3.5, 7.5) + side * randf_range(-2.0, 2.0), BLOOD, 0.26)
	ring_wave(center, 6.2, BLOOD, 0.72)
	ring_wave(center, 8.8, Color("ff7a4a"), 0.95)
	dust_cloud(center, 2.2)
	light_up(center, BLOOD, 18.0)

func air_rend_wave(origin: Vector3, dir: Vector3, radius: float, roll_angle: float, travel_dist: float, life := 0.34):
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	else:
		flat_dir = flat_dir.normalized()
	var node := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 28
	var span := deg_to_rad(138.0)
	var depth := radius * 0.72
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := (u0 - 0.5) * span
		var a1 := (u1 - 0.5) * span
		var f0 := Vector3(sin(a0) * radius, 0.0, -cos(a0) * radius)
		var f1 := Vector3(sin(a1) * radius, 0.0, -cos(a1) * radius)
		var b0 := f0 + Vector3(0.0, 0.0, depth * (0.45 + 0.55 * sin(u0 * PI)))
		var b1 := f1 + Vector3(0.0, 0.0, depth * (0.45 + 0.55 * sin(u1 * PI)))
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(b0)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(f0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(f1)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(b0)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(f1)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(b1)
	node.mesh = st.commit()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/air_slash.gdshader")
	mat.set_shader_parameter("edge_color", BLOOD)
	mat.set_shader_parameter("core_color", Color("ffdcd2"))
	mat.set_shader_parameter("strength", 1.25)
	node.material_override = mat
	add_child(node)
	node.position = origin
	node.basis = Basis.looking_at(flat_dir, Vector3.UP) * Basis(Vector3.FORWARD, roll_angle)
	var dst := origin + flat_dir * travel_dist
	var tw := node.create_tween().set_parallel()
	tw.tween_property(node, "position", dst, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector3(1.38, 1.0, 1.22), life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(x): mat.set_shader_parameter("strength", x), 1.25, 0.0, life)
	tw.chain().tween_callback(node.queue_free)

func spawn_run_lightning(actor):
	# Clones dourados de raio ficando para tras na corrida (sem linha saindo do quadril!)
	spawn_lightning_clone(actor, 0.24, false)

func spawn_lightning_clone(actor, life := 0.34, with_bolt := true):
	if DisplayServer.get_name() == "headless":
		return
	if active_clones >= MAX_ACTIVE_CLONES:
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		return
	var now_s: float = Time.get_ticks_msec() * 0.001
	var actor_key: int = actor.get_instance_id()
	if now_s - float(last_clone_time.get(actor_key, -1.0)) < 0.055:
		return
	last_clone_time[actor_key] = now_s
	var parent_node: Node = actor.get_node_or_null("Visual")
	if not parent_node:
		return
	clone_seq += 1
	if with_bolt:
		var cur_p: Vector3 = actor.position + Vector3.UP * 0.95
		if last_clone_pos.distance_to(cur_p) > 0.28 and last_clone_pos.distance_to(cur_p) < 5.5:
			bolt(last_clone_pos, cur_p, GOLDEN.lerp(ICE, 0.45), 0.095)
		last_clone_pos = cur_p
	sparks(actor.position + Vector3.UP * 0.45, GOLDEN.lightened(0.2), 6 if not with_bolt else 10, 3.8)
	for geo in parent_node.find_children("*", "MeshInstance3D", true, false):
		if active_clones >= MAX_ACTIVE_CLONES:
			break
		if not geo is MeshInstance3D or geo.mesh == null or geo.skin == null:
			continue
		if geo.skeleton.is_empty() or geo.get_node_or_null(geo.skeleton) == null:
			continue
		var baked: ArrayMesh = geo.bake_mesh_from_current_skeleton_pose()
		if baked == null or baked.get_surface_count() == 0:
			continue
		active_clones += 1
		var clone := MeshInstance3D.new()
		clone.mesh = baked
		clone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/lightning_clone.gdshader")
		mat.set_shader_parameter("electric_color", GOLDEN.lightened(0.15))
		mat.set_shader_parameter("accent_color", ICE)
		mat.set_shader_parameter("opacity", 0.92)
		mat.set_shader_parameter("seed", float(clone_seq) * 7.3)
		clone.material_override = mat
		clone.tree_exited.connect(func(): active_clones = maxi(0, active_clones - 1))
		add_child(clone)
		clone.global_transform = geo.global_transform
		var tw := clone.create_tween()
		tw.tween_method(func(x):
			if is_instance_valid(clone) and is_instance_valid(mat):
				mat.set_shader_parameter("opacity", x)
		, 0.92, 0.0, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			if is_instance_valid(clone): clone.queue_free()
		)

func spawn_afterimage(actor, life := 0.28):
	if DisplayServer.get_name() == "headless":
		return
	if active_clones >= MAX_ACTIVE_CLONES:
		return
	if not is_instance_valid(actor) or not is_instance_valid(actor.rig):
		return
	var now_s: float = Time.get_ticks_msec() * 0.001
	var actor_key: int = actor.get_instance_id()
	if now_s - float(last_clone_time.get(actor_key, -1.0)) < 0.060:
		return
	last_clone_time[actor_key] = now_s
	var tint: Color = BLOOD if actor.boss else (ICE if actor.action in ["phantom", "dodge"] and actor.counter_window > 0.0 else GOLDEN)
	if actor.action == "phantom":
		tint = ICE.lerp(GOLDEN, 0.35)
	var parent_node: Node = actor.get_node_or_null("Visual")
	if not parent_node:
		return
	for geo in parent_node.find_children("*", "MeshInstance3D", true, false):
		if active_clones >= MAX_ACTIVE_CLONES:
			break
		if not geo is MeshInstance3D or geo.mesh == null or geo.skin == null:
			continue
		if geo.skeleton.is_empty() or geo.get_node_or_null(geo.skeleton) == null:
			continue
		var baked: ArrayMesh = geo.bake_mesh_from_current_skeleton_pose()
		if baked == null or baked.get_surface_count() == 0:
			continue
		active_clones += 1
		var ghost := MeshInstance3D.new()
		ghost.mesh = baked
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/ghost.gdshader")
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("opacity", 0.68)
		ghost.material_override = mat
		ghost.tree_exited.connect(func(): active_clones = maxi(0, active_clones - 1))
		add_child(ghost)
		ghost.global_transform = geo.global_transform
		var tw := ghost.create_tween()
		tw.tween_method(func(x):
			if is_instance_valid(ghost) and is_instance_valid(mat):
				mat.set_shader_parameter("opacity", x)
		, 0.68, 0.0, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			if is_instance_valid(ghost): ghost.queue_free()
		)

func blade_arc(actor):
	var strong:bool=actor.action in ["heavy","heavy2","heavy3","smash","finish","light5","light6","solar","phantom"]
	var c:=BLOOD if actor.boss else (ICE if actor.action in ["phantom","light4","light6","heavy2","heavy3"] else GOLDEN)
	var path:=PackedVector3Array()
	var p:Vector3=actor.position+Vector3.UP*.99
	var radius:=2.36 if actor.boss else (2.45 if actor.action in ["light6","heavy2","heavy3"] else (2.25 if actor.action in ["phantom","finish","light5"] else 1.88))
	var slope:float=1.16 if actor.action in ["heavy","smash","solar"] else (-.52 if actor.action in ["light2","light5","heavy2"] else (.18 if actor.action in ["finish","light6"] else .25))
	if actor.action in ["phantom","light4"]: slope = -0.24
	var full_spin:bool = actor.action in ["finish", "light5", "light6", "phantom", "light2", "heavy2", "heavy3"] and not actor.boss
	var pts := 53 if actor.action in ["light6", "heavy3"] else (49 if full_spin else 33)
	var span := 0.125 if actor.action in ["light6", "heavy3"] else (0.118 if full_spin else 0.095)
	for i in pts:
		var a:float=(i - (pts - 1) * 0.5) * span
		var rise := (float(i) / float(pts - 1) - 0.5) * (0.72 if actor.action in ["light2", "light5"] else 0.0)
		var q:=Vector3(sin(a), rise, -cos(a))*radius
		path.append(p+actor.basis*q.rotated(Vector3.FORWARD,slope))
	ribbon(path,.31 if strong else .18,c,.44 if full_spin else .35)
	for i in path.size():path[i]=path[i].lerp(p,.095)
	ribbon(path,.058,c.lightened(.58),.30)

func prepare(actor):
	if actor.action=="rain":
		if is_instance_valid(rain_cloud): rain_cloud.queue_free()
		rain_cloud=Node3D.new()
		add_child(rain_cloud)
		rain_cloud.position=actor.mark
		ring_wave(actor.mark,2.62,ICE,.62)
		for i in 9:
			var sword:=Node3D.new()
			rain_cloud.add_child(sword)
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/9)
			sword.position=dir*1.75+Vector3.UP*(2.74+.44*sin(4*i))
			sword.rotation.y=-TAU*i/9
			sword.rotation.z=-.32
			for data in [[Vector3(.085,1.56,.07),.92,ICE],[Vector3(.54,.07,.13),1.68,GOLDEN],[Vector3(.081,.47,.08),1.89,GOLDEN]]:
				var part:=MeshInstance3D.new()
				sword.add_child(part)
				if data[1]==.92:
					var edge:=CylinderMesh.new()
					edge.top_radius=.077
					edge.bottom_radius=.001
					edge.height=1.68
					edge.radial_segments=4
					part.mesh=edge
				else:
					part.mesh=BoxMesh.new()
					part.mesh.size=data[0]
				part.position.y=data[1]
				var mat:=StandardMaterial3D.new()
				mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.albedo_color=data[2].lightened(.26)
				part.mesh.material=mat
			halo(sword,Vector3.UP*.9,ICE,1.82,.89)
	elif actor.action=="meteor":
		# Habilidade Solo Leveling do Igris: Dash Carmesim + Cortes que Rasgam o Ar (sem meteoro caindo!)
		ring_wave(actor.mark, 2.38, BLOOD, 0.52)
		sparks(actor.position + Vector3.UP * 1.15, BLOOD, 28, 5.2)
		light_up(actor.position, BLOOD, 5.4)
		play_power("omen",.86)
	elif actor.boss and actor.action in ["slide", "igris_slash3"]:
		sparks(actor.position + Vector3.UP * 1.0, BLOOD, 18, 4.6)

func track(actor):
	if not edges.has(actor.boss):
		edges[actor.boss]=preload("res://scripts/edge.gd").new()
		add_child(edges[actor.boss])
	edges[actor.boss].sample(actor)
	if not actor.boss and is_instance_valid(rain_cloud):
		if actor.action!="rain" or actor.clock>=.60:
			rain_cloud.queue_free()
			rain_cloud=null
		else:
			var f:float=actor.clock/.60
			rain_cloud.position.y=-2.94*pow(f,4.)
			rain_cloud.rotation.y=f*.54

func unleash(actor):
	var move:String=actor.action
	var d:Vector3=-actor.basis.z
	var p:Vector3=actor.position+d*1.63
	var c:=BLOOD if actor.boss else GOLDEN
	if move not in ["meteor","rain","eclipse"]: blade_arc(actor)
	if move=="solar":
		var source:Vector3=actor.position+d*.32
		var end:=source+d*18.
		for i in range(1,40):
			if (source+d*i*.5).length()>9.7:
				end=source+d*i*.5
				break
		for j in [-1,1]:
			var line:=PackedVector3Array()
			for i in 42:
				var f:=i/41.
				line.append(source.lerp(end,f)+Vector3.UP*(.91+.36*sin(f*8+j))+actor.basis.x*j*(.26+.32*sin(7*f)))
			ribbon(line,.43,GOLDEN,.62)
		bolt(source+Vector3.UP,end+Vector3.UP*.46,GOLDEN,.17)
		ribbon(PackedVector3Array([source+Vector3.UP*.17,end+Vector3.UP*.17]),.62,GOLDEN,.58,true)
		var beam_len := source.distance_to(end)
		var beam_mid := source.lerp(end, 0.5) + Vector3.UP * 0.85
		var beam_basis := Basis.looking_at(d, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
		energy_pillar(beam_mid, 0.58, beam_len, GOLDEN, 0.48, beam_basis)
		for i in range(1,6):sparks(source.lerp(end,i/6.),GOLDEN,14,5.4)
		ruins.strike(source,1.13,c,d,move)
		light_up(p,c,6.4)
		play_power("solar",1.)
	elif move in ["rain","meteor","smash","heavy","heavy2","heavy3","eclipse"]:
		if move in ["meteor","rain"]: p=actor.mark
		if move=="eclipse": p=actor.position
		p=p.limit_length(9.09)
		if move in ["rain", "heavy2", "heavy3"]: c=ICE
		var ult:bool=move=="heavy" and actor.charged==3
		if move == "heavy" and not actor.boss:
			# RAIO I: Shader de Raio real (filamentos dourado-eletrico + 2 raios 3D + anel de descarga)
			var bolt_c := GOLDEN.lerp(ICE, 0.35)
			lightning_column(p + Vector3.UP * 5.6, 0.62, 11.4, bolt_c, Color("fff9dc"), 3.0, 0.42, 0.11)
			bolt(p + Vector3.UP * 11.8, p, bolt_c, 0.22)
			bolt(p + Vector3.UP * 10.5 + actor.basis.x * 0.55, p + actor.basis.x * 0.25, ICE, 0.15)
			if ult:
				lightning_column(p + Vector3.UP * 5.8, 1.45, 11.8, ICE, Color("fff9dc"), 7.0, 0.52, 0.12)
				for i in 8:
					var rad := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0)
					bolt(p + Vector3.UP * 0.22, p + rad * 2.6 + Vector3.UP * randf_range(0.14, 1.47), ICE, 0.18)
			ruins.strike(p, 2.6 if ult else 1.7, bolt_c, d, "rupture" if ult else "heavy")
			ring_wave(p, 2.6 if ult else 1.85, bolt_c, 0.44)
			sparks(p + Vector3.UP * 0.35, bolt_c, 74, 7.2)
			dust_cloud(p, 0.92)
			light_up(p, bolt_c, 8.2)
			play_power("rupture" if ult else "bolt",1.)
		elif move == "heavy2":
			# RAIO II (Mais Forte): 2 camadas de Shader de Raios + 4 raios 3D ramificados + onda dupla!
			var bolt_c2 := GOLDEN.lerp(ICE, 0.55)
			lightning_column(p + Vector3.UP * 6.0, 0.83, 12.2, ICE, Color("fffbe0"), 6.0, 0.50, 0.12)
			lightning_column(p + Vector3.UP * 6.2, 0.38, 12.6, GOLDEN, Color("ffffff"), 4.0, 0.44, 0.09)
			for i in 4:
				var off := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + 0.35) * (0.0 if i == 0 else 1.15)
				bolt(p + off + Vector3.UP * 13.5, p + off, bolt_c2, 0.27)
			ruins.strike(p, 2.55, bolt_c2, d, "rupture")
			ring_wave(p, 2.45, bolt_c2, 0.45)
			ring_wave(p, 3.35, GOLDEN, 0.60)
			sparks(p + Vector3.UP * 0.4, bolt_c2, 102, 8.6)
			dust_cloud(p, 1.2)
			light_up(p, bolt_c2, 10.2)
			play_power("storm",1.)
		elif move == "heavy3":
			# RAIO III (Tempestade Maxima): 3 camadas de Shader de Raios (zero cilindro solido!) + 8 raios 3D + 3 ondas!
			lightning_column(p + Vector3.UP * 6.4, 1.42, 13.0, ICE, Color("fffbe0"), 6.0, 0.48, 0.10)
			lightning_column(p + Vector3.UP * 6.5, 0.82, 13.4, GOLDEN.lerp(ICE, 0.35), Color("ffffff"), 4.0, 0.39, 0.09)
			lightning_column(p + Vector3.UP * 6.6, 0.32, 13.8, GOLDEN, Color("ffffff"), 3.5, 0.32, 0.07)
			bolt(p + Vector3.UP * 15.5, p, GOLDEN, 0.36)
			for i in 7:
				var off := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 7.0) * 1.95
				bolt(p + off + Vector3.UP * 14.5, p + off, ICE, 0.29)
				bolt(p + Vector3.UP * 0.4, p + off * 1.7 + Vector3.UP * randf_range(0.5, 2.3), GOLDEN, 0.22)
			ruins.strike(p, 3.45, ICE, d, "rupture")
			ring_wave(p, 2.6, GOLDEN, 0.42)
			ring_wave(p, 3.7, ICE, 0.58)
			ring_wave(p, 4.7, GOLDEN.lerp(ICE, 0.5), 0.76)
			sparks(p + Vector3.UP * 0.5, GOLDEN.lerp(ICE, 0.5), 140, 10.2)
			dust_cloud(p, 1.6)
			light_up(p, ICE, 12.8)
			play_power("rupture",.92)
		elif move == "meteor":
			# IGRIS — Cortes de Espada Carmesim Rasgando o Ar (triplo corte em X + rasgo horizontal atravessando o alvo!)
			var actor_pos: Vector3 = actor.position
			var slash_dir: Vector3 = p - actor_pos
			slash_dir.y = 0.0
			slash_dir = slash_dir.normalized() if slash_dir.length_squared() > 0.01 else d
			var launch: Vector3 = actor_pos + Vector3.UP * 1.15 + slash_dir * 0.35
			var dist_m: float = maxf(2.6, actor_pos.distance_to(p) + 2.4)
			air_rend_wave(launch, slash_dir, 2.35, deg_to_rad(36.0), dist_m, 0.32)
			air_rend_wave(launch, slash_dir, 2.35, deg_to_rad(-36.0), dist_m, 0.34)
			air_rend_wave(launch + Vector3.UP * 0.15, slash_dir, 2.75, 0.0, dist_m + 1.2, 0.38)
			# Fendas carmesim cortando o ar diretamente sobre o ponto alvo
			var side: Vector3 = slash_dir.cross(Vector3.UP).normalized()
			ribbon(PackedVector3Array([p - side * 2.5 + Vector3.UP * 0.25, p + side * 2.5 + Vector3.UP * 2.15]), 0.34, BLOOD, 0.44)
			ribbon(PackedVector3Array([p + side * 2.5 + Vector3.UP * 0.25, p - side * 2.5 + Vector3.UP * 2.15]), 0.34, BLOOD, 0.44)
			for i in 4:
				var rad := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0 + 0.4)
				bolt(p + Vector3.UP * 0.2, p + rad * 2.4 + Vector3.UP * randf_range(0.6, 2.2), BLOOD, 0.20)
			ruins.strike(p, 2.6, BLOOD, slash_dir, "meteor")
			ring_wave(p, 2.6, BLOOD, 0.46)
			ring_wave(p, 3.4, Color("ff7a4a"), 0.62)
			sparks(p + Vector3.UP * 0.6, BLOOD, 92, 8.4)
			dust_cloud(p, 1.15)
			light_up(p, BLOOD, 9.2)
			play_power("meteor",1.)
		else:
			var r:float=3.16 if move=="eclipse" else (2.6 if move in ["rain"] or ult else 1.57)
			if move in ["rain","smash"] or ult:
				for i in (7 if move=="rain" else 3):
					var q:=p+Vector3.RIGHT.rotated(Vector3.UP,TAU*i/7)*(.27 if move!="rain" else 1.12)
					bolt(q,q+Vector3.UP*randf_range(4.,8.)+d*.85,c,.13 if move=="rain" else .23)
			if move=="eclipse":
				# Ciclone Carmesim do Igris: 4 ondas de corte rasgando o ar em 360 graus!
				for i in 4:
					var dir_e := d.rotated(Vector3.UP, TAU * i / 4.0)
					air_rend_wave(actor.position + Vector3.UP * 1.1, dir_e, 2.25, deg_to_rad(14.0 if i % 2 == 0 else -14.0), 4.2, 0.34)
				for i in 8:
					var rad:=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/8)
					bolt(p+Vector3.UP*.22,p+rad*r+Vector3.UP*randf_range(.14,1.47),BLOOD,.18)
			elif ult:
				for i in 8:
					var rad:=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/8)
					bolt(p+Vector3.UP*.22,p+rad*r+Vector3.UP*randf_range(.14,1.47),ICE,.18)
			if move=="rain":
				energy_pillar(p + Vector3.UP * 2.4, 2.25, 4.8, ICE, 0.62)
				energy_pillar(p + Vector3.UP * 1.9, 1.25, 3.8, GOLDEN, 0.48)
			elif move=="smash":
				air_rend_wave(actor.position + Vector3.UP * 1.15, d, 2.1, deg_to_rad(88.0), 4.2, 0.30)
			ruins.strike(p,r,c,d,"rupture" if ult else move)
			ring_wave(p,r,c,.48)
			ring_wave(p,r*1.28,c,.67)
			sparks(p+Vector3.UP*.3,c,83,7.)
			dust_cloud(p,1.07)
			light_up(p,c,8.1)
			play_power(move,1.)
	elif move=="phantom":
		ring_wave(p, 2.05, ICE, .36)
		sparks(p+Vector3.UP*.55, ICE, 46, 6.4)
		bolt(actor.position+Vector3.UP*.85, p+Vector3.UP*.65, ICE, .14)
		light_up(p, ICE, 5.2)
		ruins.strike(p, 1.25, ICE, d, "finish")
		play_power("phantom",1.)
	elif move=="light6":
		ring_wave(p, 2.25, ICE, .40)
		ring_wave(p, 1.55, GOLDEN, .28)
		sparks(p+Vector3.UP*.6, GOLDEN, 58, 7.0)
		light_up(p, GOLDEN, 5.8)
		ruins.strike(p, 1.4, GOLDEN, d, "finish")
		play_power("phantom",.83)
	elif move in ["finish", "light5"]:
		ring_wave(p,1.55,GOLDEN,.32)
		ruins.strike(p,1.,c,d,"finish")
	elif actor.boss and move in ["slide", "igris_slash2", "igris_slash3"]:
		# Ondas de corte carmesim rasgando o ar nos combos velozes do Igris!
		var roll_a := deg_to_rad(18.0) if move == "slide" else (deg_to_rad(-28.0) if move == "igris_slash2" else deg_to_rad(32.0))
		air_rend_wave(actor.position + Vector3.UP * 1.1, d, 2.15 if move == "igris_slash3" else 1.85, roll_a, 4.4 if move == "igris_slash3" else 3.4, 0.28)
		if move == "igris_slash3":
			air_rend_wave(actor.position + Vector3.UP * 1.1, d, 2.05, deg_to_rad(-32.0), 4.2, 0.30)
			ring_wave(p, 1.85, BLOOD, 0.34)
			ruins.strike(p, 1.2, BLOOD, d, "finish")
		sparks(p + Vector3.UP * 0.7, BLOOD, 32, 6.2)

func _exit_tree():
	stop_audio()

func stop_audio():
	if is_instance_valid(mix): mix.stop()

func setup_audio():
	add_child(mix)
	mix.setup()
	audio_bank = mix.sounds

func play_power(kind:String,speed:float):
	mix.cue(kind,speed)
