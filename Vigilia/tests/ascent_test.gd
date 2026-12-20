extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n: int):
	for i in n:
		await physics_frame

func run():
	var scene = load("res://scenes/ascent.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await frames(6)
	assert(scene.world != null and scene.hero != null)
	assert(scene.world.koi != null and scene.world.koi_call_wav != null)
	var start_z: float = scene.hero.position.z
	Input.action_press("forward")
	await frames(25)
	Input.action_release("forward")
	assert(scene.hero.position.z < start_z - 0.5)
	scene.world.trigger_koi_pulse()
	await frames(6)
	assert(scene.world.koi_pulse_age > 0.0)
	print("OK subida ao templo: caminhada na escadaria, Carpa Espiritual e pulso ecoante")
	quit()
