extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n: int):
	for i in n:
		await physics_frame

func tap(action: String):
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame

func run():
	var game = load("res://scenes/duel.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await frames(4)
	var a = game.hero
	var b = game.enemy

	# 1. Verifica cadeias de 4 ossos de roupa/capa/pluma e fisica ativa
	assert(a.rig.find_bone("TrainL") >= 0 and a.rig.find_bone("TipL") >= 0)
	assert(a.rig.find_bone("TrainR") >= 0 and a.rig.find_bone("TipR") >= 0)
	assert(b.rig.find_bone("Plume3") >= 0 and b.rig.find_bone("Tip") >= 0)
	assert(a.player.has_animation("phantom"))
	assert(a.cloth_sim.chains.size() == 3)
	assert(b.cloth_sim.chains.size() == 4)

	a.position = Vector3(0, 0, 2.0)
	b.position = Vector3.ZERO
	b.wait = 12
	Input.action_press("forward")
	Input.action_press("run")
	await frames(16)
	var coat_ang: Vector3 = a.cloth_sim.chains[1].nodes[2].ang
	assert(coat_ang.length() > 0.05)
	Input.action_release("run")
	Input.action_release("forward")
	print("OK rig 4-ossos e fisica spring de casaco/capa/pluma")

	# 2. Verifica cancelamento fluido de ataque leve em guarda/aparo
	await frames(12)
	a.position = Vector3(0, 0, 1.9)
	await tap("light")
	assert(a.action == "light")
	Input.action_press("guard")
	await frames(2)
	assert(a.action == "guard" and a.parry_time > 0.0)
	Input.action_release("guard")
	print("OK cancelamento instantaneo de ataque para guarda/aparo")

	# 3. Verifica Corte Fantasma (phantom) apos Aparo Perfeito
	await frames(36)
	b.start("sweep")
	b.clock = b.MOVES["sweep"][1] - 0.09
	Input.action_press("guard")
	await frames(10)
	assert(a.deflected and a.counter_window > 0.0)
	Input.action_release("guard")
	var hp_before: int = b.hp
	var focus_before: int = a.focus
	await tap("light")
	assert(a.action == "phantom")
	await frames(32)
	assert(b.hp == hp_before - 28)
	assert(a.focus == mini(3, focus_before + 1))
	print("OK Passo Fantasma / Corte Fantasma pos-aparo")
	quit()
