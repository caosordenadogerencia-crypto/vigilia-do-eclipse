extends SceneTree

func _initialize():
	main.call_deferred()

func wait_frames(n:int):
	for i in n:await physics_frame

func tap(action:String):
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame

func main():
	var scene=load("res://scenes/duel.tscn").instantiate()
	root.add_child(scene)
	current_scene=scene
	await wait_frames(3)
	var a=scene.hero
	var b=scene.enemy
	var stage=scene.stage
	var court=stage.ruins
	b.wait=12
	assert(court.broken==0 and court.stamp_count==0)
	await tap("rain")
	assert(a.action=="idle" and a.focus==0)
	await tap("solar")
	assert(a.action=="solar")
	await wait_frames(58)
	assert(b.hp==b.maximum-26)
	assert(court.broken==2 and court.stamp_count>=12)
	var old_count=court.stamp_count
	await tap("solar")
	assert(a.action!="solar")
	assert(not a.can_cast("solar"))
	a.focus=2
	await tap("rain")
	assert(a.focus==0 and a.action=="rain" and stage.rain_cloud)
	await wait_frames(11)
	await tap("pause_duel")
	var stamp=a.clock
	var fragment=court.flight[0].node.position
	await wait_frames(15)
	assert(is_equal_approx(a.clock,stamp))
	assert(fragment==court.flight[0].node.position)
	await tap("pause_duel")
	await wait_frames(69)
	assert(a.rain_cd>0 and b.hp==b.maximum-84)
	assert(court.broken>=3 and court.stamp_count>old_count)
	print("OK E, F, custos, pausa, danos, estelas e recarga")
	b.start("meteor")
	await wait_frames(6)
	assert(stage.marker.visible and stage.marker.position.distance_to(b.mark)<.1)
	var before=a.hp
	a.position+=Vector3.RIGHT*3.6
	await wait_frames(90)
	assert(a.hp==before and court.last_hit.distance_to(b.mark)<.01)
	assert(not stage.marker.visible)
	b.start("meteor")
	await wait_frames(95)
	assert(a.hp==before-32)
	assert(court.flight.size()<=128)
	assert(court.broken>=4)
	print("OK alvo fixo, fuga, impacto, limite de fragmentos. Estruturas destruídas = ",court.broken)
	await tap("reset")
	await wait_frames(5)
	assert(current_scene.stage.ruins.broken==0)
	assert(current_scene.stage.ruins.stamp_count==0)
	assert(current_scene.hero.rain_cd==0)
	print("OK restauração do pátio")
	quit()
