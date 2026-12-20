extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n: await physics_frame

func run():
	var game=load("res://scenes/duel.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	await frames(3)
	var a=game.hero
	var b=game.enemy
	for who in [a,b]:
		assert(who.last_clip=="idle")
		var sk=who.find_child("Skeleton3D",true,false)
		assert(sk!=null)
		var chest=sk.find_bone("Chest")
		var pose=sk.get_bone_pose_rotation(chest)
		await frames(19)
		assert(pose.angle_to(sk.get_bone_pose_rotation(chest))>.005)
		for clip in who.STEPS:
			assert(who.player.has_animation(clip) and who.player.has_animation("guard_"+clip))
		for clip in ["guard","dodge","dodge_left","dodge_right","dodge_back","block"]:
			assert(who.player.has_animation(clip))
	print("OK respiração e clipes nos dois esqueletos")
	a.position=Vector3(0,0,1.8)
	b.position=Vector3.ZERO
	b.wait=10
	Input.action_press("right")
	await frames(16)
	assert(a.last_clip=="right")
	var phase=a.stride
	Input.action_press("guard")
	await frames(1)
	assert(a.last_clip=="guard_right")
	assert(absf(a.stride-phase)<.05)
	Input.action_release("right")
	await frames(11)
	assert(a.last_clip=="guard")
	b.start("sweep")
	b.clock=b.MOVES["sweep"][1]-.0165
	await frames(2)
	assert(a.hp==a.maximum-5 and a.action=="block")
	Input.action_release("guard")
	await frames(43)
	b.start("sweep")
	b.clock=b.MOVES["sweep"][1]-.09
	Input.action_press("guard")
	await frames(10)
	assert(a.hp==a.maximum-5 and a.focus==1 and a.deflected and b.action=="hit")
	assert(game.slow>0)
	print("OK passo lateral, fase, bloqueio e aparo")
	await frames(63)
	b.start("smash")
	b.clock=b.MOVES["smash"][1]-.01
	await frames(2)
	assert(a.hp==a.maximum-40)
	Input.action_release("guard")
	await frames(35)
	Input.action_press("left")
	Input.action_press("dodge")
	await frames(2)
	assert(a.last_clip=="dodge_left")
	assert(a.get_node("Visual").transform==Transform3D.IDENTITY)
	Input.action_release("left")
	Input.action_release("dodge")
	await frames(34)
	b.position=Vector3.ZERO
	a.position=Vector3(0,0,1.8)
	b.count=2
	b.start("sweep")
	b.clock=b.MOVES["sweep"][0]-.01
	await frames(3)
	assert(b.last_clip=="guard")
	b.count=3
	b.start("smash")
	b.clock=b.MOVES["smash"][0]-.01
	await frames(3)
	assert(b.last_clip.begins_with("dodge_"))
	print("OK quebra de guarda, esquiva direcional e defesa de Igris")
	quit()
