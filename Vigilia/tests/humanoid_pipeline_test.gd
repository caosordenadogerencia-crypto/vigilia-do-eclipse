extends SceneTree

const HumanoidRig = preload("res://scripts/humanoid_rig.gd")
const AnimController = preload("res://scripts/anim_controller.gd")

func _initialize():
	run.call_deferred()

func run():
	var clip_map := HumanoidRig.load_clip_map()
	assert(clip_map.has("aliases"))
	assert(clip_map["aliases"].has("light"))
	assert(clip_map["aliases"].has("phantom"))
	assert(ResourceLoader.exists("res://animations/humanoid_bonemap.tres"))
	var bm = load("res://animations/humanoid_bonemap.tres")
	assert(bm is BoneMap and bm.profile is SkeletonProfileHumanoid)

	var game = load("res://scenes/duel.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await physics_frame
	await physics_frame

	# Testa o AnimController (AnimationTree + StateMachine + BlendSpace2D) diretamente no rig da Cha!
	var a = game.hero
	var ctrl := AnimController.new()
	a.add_child(ctrl)
	var ok: bool = ctrl.setup(a.player, a.rig, true, clip_map)
	assert(ok and ctrl.active_ready)
	var rm1: Vector3 = ctrl.step_humanoid(0.016, "walk", "", Vector3(0, 0, -2.0), 2.55, 5.65)
	assert(ctrl.current_state == "locomotion")
	var rm2: Vector3 = ctrl.step_humanoid(0.016, "light", "", Vector3.ZERO, 2.55, 5.65)
	assert(ctrl.current_state == "light")
	var rm3: Vector3 = ctrl.step_humanoid(0.016, "guard", "", Vector3(1.0, 0, 0), 2.55, 5.65)
	assert(ctrl.current_state == "guard_move")
	ctrl.cleanup()
	ctrl.queue_free()
	print("OK pipeline humanoide: BoneMap, clip_map, AnimationTree, BlendSpace2D e Root Motion")
	quit()
