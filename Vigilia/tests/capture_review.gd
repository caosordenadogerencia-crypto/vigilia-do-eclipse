extends SceneTree

var out_dir := "C:/Users/dougl/.gemini/antigravity/brain/9bc21747-cd8b-4363-9cb5-c2403092a34b/scratch/review_poise"

func _initialize():
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	run.call_deferred()

func snap(name: String):
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out_dir + "/" + name + ".png")
	print("SAVED ", name)

func step_frames(n: int):
	for i in n:
		await physics_frame

func run():
	var game = load("res://scenes/duel.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await step_frames(6)
	game.running = true
	game.intro = 10.0
	var a = game.hero
	var b = game.enemy
	a.locked = false
	b.wait = 99.0
	b.meteor_wait = 99.0

	# 1. Poses Idle imponentes (Cha + Igris)
	a.position = Vector3(-0.7, 0, 2.2)
	b.position = Vector3(0.9, 0, 0.2)
	game.yaw = -0.35
	game.pitch = 0.12
	await step_frames(22)
	await snap("01_imposing_idles")

	# 2. Caminhada suave/sofisticada da Cha (sem mancar!)
	a.position = Vector3(-2.4, 0, 2.0)
	b.position = Vector3(0, 0, -5.0)
	game.yaw = -0.25
	game.pitch = 0.10
	Input.action_press("right")
	await step_frames(22)
	await snap("02_cha_graceful_walk")
	Input.action_release("right")
	await step_frames(10)

	# 3. Caminhada ereta e imponente do Igris (sem parecer agachado!)
	a.position = Vector3(0, 0, 3.2)
	b.position = Vector3(0, 0, -0.6)
	game.yaw = -0.55
	game.pitch = 0.12
	await step_frames(20)
	await snap("03_igris_regal_walk")

	print("CAPTURE_POISE_DONE")
	quit()
