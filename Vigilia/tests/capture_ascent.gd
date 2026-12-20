extends SceneTree

var out_dir := "C:/Users/dougl/.gemini/antigravity/brain/9bc21747-cd8b-4363-9cb5-c2403092a34b/scratch/ascent_v1"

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
	var scene = load("res://scenes/ascent.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	await step_frames(8)
	scene.fade_rect.color.a = 0.0
	scene.intro = 10.0
	scene.title_alpha = 0.0

	# 1. Vista inicial heroica (estilo imagem de referencia!)
	scene.hero.position = scene.world.sample_path(0.08) + Vector3.UP * 0.08
	scene.progress = 0.08
	scene.yaw = -0.18
	scene.pitch = 0.06
	scene.scenic_cam = true
	await step_frames(10)
	await snap("01_vista_inicial")

	# 2. Cha subindo a escadaria curva
	scene.scenic_cam = false
	scene.hero.position = scene.world.sample_path(0.28) + Vector3.UP * 0.08
	scene.progress = 0.28
	scene.yaw = -0.22
	scene.pitch = 0.14
	Input.action_press("forward")
	await step_frames(22)
	await snap("02_subida_escada")
	Input.action_release("forward")

	# 3. Mirante do Pavilhao + Cachoeira + Santuarios no penhasco
	scene.hero.position = scene.world.sample_path(0.51) + Vector3.UP * 0.08
	scene.progress = 0.51
	scene.yaw = -0.68
	scene.pitch = 0.04
	scene.scenic_cam = true
	await step_frames(16)
	await snap("03_mirante_pavilhao")

	# 4. Carpa Espiritual emitindo pulso luminoso tipo golfinho no vale aberto do por do sol
	scene.world.trigger_koi_pulse()
	await step_frames(22)
	var kdir: Vector3 = scene.world.koi.position - scene.hero.position
	scene.yaw = atan2(-kdir.x, -kdir.z)
	scene.pitch = -0.14
	await step_frames(18)
	await snap("04_carpa_pulso")

	# 5. Ponte da Lua e cerejeiras
	scene.hero.position = scene.world.sample_path(0.67) + Vector3.UP * 0.08
	scene.progress = 0.67
	scene.yaw = 0.12
	scene.pitch = 0.10
	scene.scenic_cam = false
	await step_frames(14)
	await snap("05_ponte_lua")

	# 6. Portal Paifang no cume do Templo
	scene.hero.position = scene.world.sample_path(0.88) + Vector3.UP * 0.08
	scene.progress = 0.88
	scene.yaw = 0.0
	scene.pitch = 0.06
	scene.scenic_cam = true
	await step_frames(14)
	await snap("06_portal_cume")

	print("ASCENT_CAPTURE_DONE")
	quit()
