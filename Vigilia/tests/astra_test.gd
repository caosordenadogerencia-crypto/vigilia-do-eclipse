extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var d=load("res://scenes/duel.tscn").instantiate()
	root.add_child(d)
	current_scene=d
	d.set_physics_process(false)
	await physics_frame
	var a=d.hero
	var b=d.enemy
	a.position=Vector3(0,0,1.7)
	b.position=Vector3.ZERO
	a.rotation.y=0.
	b.rotation.y=PI
	a.start("light")
	b.start("sweep")
	a.clock=a.MOVES.light[1]-.01
	b.clock=b.MOVES.sweep[1]-.02
	assert(d.try_clash(.0167))
	assert(a.hp==450 and b.hp==1650 and a.action=="block" and b.action=="block")
	var saved:float=b.clock
	var cloth:float=b.cloth_sim.time
	d._physics_process(.016)
	assert(b.clock==saved and b.cloth_sim.time>cloth)
	print("OK choque sem dano e pausa local")
	d.freeze=0.
	a.repel=0.
	b.repel=0.
	for i in 3:
		a.start("light")
		b.start("guard")
		b.damage(14)
	assert(b.action=="dodge" and b.retaliation)
	for i in 23:
		await physics_frame
		b.tick(1./60.,Vector3.ZERO,true)
	assert(b.action=="slide")
	print("OK resposta a tres bloqueios")
	assert(b.player.has_animation("awaken"))
	b.start("awaken")
	for i in 74:
		b.clock=i/60.
		b.animate(1./60.)
	assert(b.anim_ctrl.current_state=="awaken")
	assert(d.stage.mix.sounds.has("parry"))
	d.stage.mix.duck(.55)
	assert(d.stage.mix.duck_left>.5)
	print("OK despertar e reducao musical")
	var prop:=MeshInstance3D.new()
	prop.mesh=BoxMesh.new()
	prop.position=Vector3(0.,1.25,3.)
	d.add_child(prop)
	preload("res://scripts/camera_guard.gd").obstacle(prop)
	await physics_frame
	var resolved:=preload("res://scripts/camera_guard.gd").resolve(d.camera,Vector3(0.,1.25,0.),Vector3(0.,1.25,5.))
	assert(resolved.z<2.5 and resolved.z>1.9)
	print("OK camera obstruida")
	quit()
