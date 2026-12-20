extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var arena = load("res://scenes/duel.tscn").instantiate()
	root.add_child(arena)
	current_scene = arena
	await physics_frame
	var a = arena.hero
	var b = arena.enemy
	assert(InputMap.action_has_event("run",key_event(KEY_SHIFT)))
	assert(not arena.running)
	Input.action_press("forward")
	await physics_frame
	await physics_frame
	assert(a.action == "walk")
	Input.action_press("run")
	await physics_frame
	assert(a.action == "run")
	Input.action_release("run")
	Input.action_release("forward")
	a.position = Vector3(0,0,1.6)
	b.position = Vector3.ZERO
	b.wait = 5
	Input.action_press("light")
	await physics_frame
	Input.action_release("light")
	for i in 38: await physics_frame
	assert(b.hp == b.maximum-13)
	Input.action_press("heavy")
	await physics_frame
	Input.action_release("heavy")
	for i in 66: await physics_frame
	assert(b.hp == b.maximum-57)
	Input.action_press("dodge")
	await physics_frame
	Input.action_release("dodge")
	await physics_frame
	assert(a.action == "dodge")
	a.damage(10)
	assert(a.hp == a.maximum)
	for i in 40: await physics_frame
	a.damage(10)
	assert(a.hp == a.maximum - 10)
	b.damage(b.maximum)
	assert(b.hp == 0)
	for i in 95: await physics_frame
	assert(arena.finished > 0.8)
	# O driver de áudio usa o relógio real, mesmo com --fixed-fps.
	for i in 22:
		OS.delay_msec(45)
		await process_frame
	print("OK: walk, run, light, heavy, dodge, hit, death. Simple = ",arena.simple_models)
	quit()

func key_event(k):
	var e := InputEventKey.new()
	e.physical_keycode = k
	return e
