extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n: await physics_frame

func tap(action):
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame

func run():
	var arena = load("res://scenes/duel.tscn").instantiate()
	root.add_child(arena)
	current_scene=arena
	await frames(4)
	var a=arena.hero
	var b=arena.enemy
	for actor in [a,b]:
		assert(actor.player)
		assert(actor.player.has_animation("finish"))
		print(actor.player.get_animation_list())
	await tap("lock")
	assert(not a.locked)
	await tap("lock")
	assert(a.locked)
	await tap("swap")
	assert(a.mannequin!=null)
	await tap("swap")
	assert(a.player!=null)
	await tap("pause_duel")
	assert(arena.paused)
	await tap("pause_duel")
	assert(not arena.paused)
	print("OK camera, models and pause")
	a.position=Vector3(0,0,1.75)
	b.position=Vector3.ZERO
	b.wait=12
	for i in 3:
		await tap("light")
		assert(a.combo==i+1)
		while a.MOVES.has(a.action): await physics_frame
	assert(b.hp==b.maximum-51)
	assert(a.focus==3)
	await tap("heavy")
	await frames(74)
	assert(b.hp==b.maximum-115)
	assert(a.focus==0)
	print("OK combo, focus and charged strike")
	b.hp=int(b.maximum*0.45)
	b.wait=0
	await frames(12)
	assert(arena.stage.awake)
	assert(arena.stage.marker.visible)
	while b.clock < b.MOVES[b.action][1]-.12: await physics_frame
	await tap("dodge")
	await frames(10)
	assert(a.hp==a.maximum and a.perfect>0)
	print("OK perfect dodge and warning")
	a.hp=100
	await frames(1300)
	assert(a.hp==0 and arena.finished>0)
	print("OK defeat, AI")
	await tap("reset")
	await frames(10)
	assert(current_scene.hero.hp==current_scene.hero.maximum and not current_scene.running)
	print("OK restart")
	quit()
