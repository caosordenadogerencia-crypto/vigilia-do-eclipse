extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n: int):
	for i in n:
		await physics_frame

func tap(act: String):
	Input.action_press(act)
	await physics_frame
	Input.action_release(act)
	await physics_frame

func run():
	var game = load("res://scenes/duel.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(4)
	var a = game.hero
	var b = game.enemy
	b.wait = 40.0
	b.meteor_wait = 40.0

	# Verifica todas as animacoes novas baked no cha.res
	for clip in ["light", "light2", "finish", "light4", "light5", "light6", "heavy", "heavy2", "heavy3", "dodge", "dodge_back", "dodge_left", "dodge_right"]:
		assert(a.player.has_animation(clip))

	# Verifica que os ossos REALMENTE se movem (nunca congelados em A-pose / poste!)
	var arm_rest: Quaternion = a.rig.get_bone_pose_rotation(a.rig.find_bone("ArmR"))
	var ig_arm_rest: Quaternion = b.rig.get_bone_pose_rotation(b.rig.find_bone("ArmR"))
	b.start("sweep")
	await frames(24)
	assert(ig_arm_rest.angle_to(b.rig.get_bone_pose_rotation(b.rig.find_bone("ArmR"))) > 0.25)
	b.start("idle")
	b.wait = 40.0

	# 1. Testa o combo basico completo de 6 golpes diferenciados + movimento real do braco!
	a.position = Vector3(0, 0, 1.7)
	b.position = Vector3.ZERO
	b.hp = 345
	var expected_seq := ["light", "light2", "finish", "light4", "light5", "light6"]
	var max_arm_delta := 0.0
	for i in 6:
		a.position = Vector3(0, 0, 1.7)
		b.position = Vector3.ZERO
		await tap("light")
		assert(a.combo == i + 1)
		assert(a.action == expected_seq[i])
		while a.MOVES.has(a.action):
			max_arm_delta = maxf(max_arm_delta, arm_rest.angle_to(a.rig.get_bone_pose_rotation(a.rig.find_bone("ArmR"))))
			await physics_frame
	assert(max_arm_delta > 0.45)
	# Dano total dos 6 golpes: 13 + 15 + 23 + 16 + 20 + 30 = 117
	assert(b.hp == 345 - 117)
	print("OK combo basico de 6 golpes diferenciados com movimento real (arm_delta=", snappedf(max_arm_delta, 0.01), ")")

	# 2. Testa os 3 ataques fortes crescentes com Raio I -> II -> III!
	b.hp = 345
	a.focus = 0
	var expected_heavy := ["heavy", "heavy2", "heavy3"]
	for i in 3:
		a.position = Vector3(0, 0, 1.8)
		b.position = Vector3.ZERO
		b.staggered = 0.0
		a.counter_window = 0.0
		await tap("heavy")
		assert(a.heavy_combo == i + 1)
		assert(a.action == expected_heavy[i])
		while a.MOVES.has(a.action):
			await physics_frame
	# Dano total dos 3 fortes sem carga: 34 + 46 + 62 = 142
	assert(b.hp == 345 - 142)
	print("OK combo forte de 3 golpes com Raio crescente (34 -> 46 -> 62)")
	quit()
