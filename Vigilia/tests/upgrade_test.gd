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
	b.wait = 15.0
	b.meteor_wait = 15.0

	# Pacote 3: AudioStreamRandomizer + Foley em audio/shatter/
	assert(game.stage.sounds["strike"] is AudioStreamRandomizer)
	assert(game.stage.sounds["parry"] is AudioStreamRandomizer)
	var sh = game.stage.audio_bank["shatter"]
	assert(sh is AudioStreamRandomizer and sh.streams_count == 4)
	print("OK Pacote 3: AudioStreamRandomizer e Foley shatter (4 variacoes)")

	# Pacote 1: Ataque contextual dash_slash + Motion Warping
	assert(a.player.has_animation("dash_slash"))
	assert(b.player.has_animation("slide"))
	a.position = Vector3(0, 0, 3.5)
	b.position = Vector3.ZERO
	await tap("light")
	assert(a.action == "dash_slash")
	await frames(22)
	assert(a.position.distance_to(b.position) < 2.4)
	print("OK Pacote 1: dash_slash contextual + Motion Warping")

	# Pacote 1 + 2: Quebra de Postura + Screen Shockwave
	b.add_posture(100.0)
	await frames(2)
	assert(b.staggered > 1.0 and a.counter_window > 1.0)
	assert(game.screen_fx.shock_power > 0.5)
	print("OK Pacote 1+2: Quebra de Postura + Shield Shatter + Screen Shockwave")
	quit()
