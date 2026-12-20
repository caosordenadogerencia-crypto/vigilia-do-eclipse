extends SceneTree
var timeline := []

func _initialize():
	run.call_deferred()

func run():
	var game=load("res://scenes/duel.tscn").instantiate()
	root.add_child(game)
	current_scene=game
	game.set_physics_process(false)
	await physics_frame
	var mix=game.stage.mix
	assert(mix.sounds.size()==26)
	assert(mix.voices.size()==14 and mix.ambience.stream.loop)
	var total:=1
	for key in mix.sounds:
		var bank:AudioStreamRandomizer=mix.sounds[key]
		assert(bank and bank.streams_count>0)
		for i in bank.streams_count:
			var track=bank.get_stream(i)
			assert(track is AudioStreamOggVorbis and track.get_length()>.28)
			total+=1
	assert(total>=75)
	print("OK %d sons no duelo e 2 exclusivos da montanha" % total)
	var a=game.hero
	var b=game.enemy
	a.event.connect(func(k):timeline.append(k))
	b.event.connect(func(k):timeline.append(k))
	for near in [false,true]:
		timeline.clear()
		a.position=Vector3(0.,0.,1.8 if near else 6.)
		a.rotation.y=0
		b.position=Vector3.ZERO
		b.start("idle")
		a.start("light")
		for i in 16:
			await physics_frame
			a.tick(1./60.,Vector3.ZERO,true)
		assert(timeline.count("swing")==1 and timeline.count("strike")==1)
		assert(timeline.find("swing")<timeline.find("strike"))
		assert(timeline.count("impact")==(1 if near else 0))
	print("OK corte antecipado e contato apenas no acerto")
	b.start("idle")
	b.add_posture(100.)
	for i in 52:
		await physics_frame
		b.tick(1./60.,Vector3.ZERO,true)
	assert(b.staggered>.6 and b.action=="hit")
	for actor in [a,b]:
		var clip:Animation=actor.player.get_animation("guard_walk")
		var moving:=false
		for tr in clip.get_track_count():
			if str(clip.track_get_path(tr)).ends_with(":Chest"):
				var first:=clip.rotation_track_interpolate(tr,0.)
				for j in 10:
					if first.angle_to(clip.rotation_track_interpolate(tr,clip.length*j*.1))>.002: moving=true
		assert(moving)
	print("OK tronco em guarda e recuperação de postura")
	quit()
