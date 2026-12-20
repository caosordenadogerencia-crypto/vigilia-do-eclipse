extends SceneTree
func _initialize():run.call_deferred()
func run():
	var game=load("res://scenes/duel.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	game.set_physics_process(false)
	await physics_frame
	var b=game.enemy
	var sk:Skeleton3D=b.rig
	for key in ["idle","guard","walk","run","sweep","igris_slash2","igris_slash3","smash","eclipse","meteor","slide","hit","block","death"]:
		b.start(key)
		var closest:=10.
		var length:float=b.MOVES[key][0] if b.MOVES.has(key) else 1.
		for i in int(length*60.):
			b.clock=i/60.
			b.animate(1./60.,Vector3.BACK*(6.4 if key=="run" else 2.75) if key in ["walk","run"] else Vector3.ZERO)
			var l:=sk.get_bone_global_pose(sk.find_bone("HandL")).origin
			var r:=sk.get_bone_global_pose(sk.find_bone("HandR")).origin
			closest=minf(closest,r.distance_to(l))
		print(key," min ",snappedf(closest,.001))
		assert(closest>.20)
	print("OK Igris mantém a mão livre em 14 ações")
	quit()
