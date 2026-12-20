extends Node3D
const Opt=preload("res://scripts/options.gd")

const Fighter = preload("res://scenes/fighter.tscn")
@export var simple_models := false
var hero = Fighter.instantiate()
var enemy = Fighter.instantiate()
var camera := Camera3D.new()
var running := false
var pitch := .22
var slow := 0.0
var intro := 0.0
var closing := false

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree():
		close_game()

func close_game():
	if closing: return
	closing=true
	set_physics_process(false)
	set_process_unhandled_input(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	# Deixe o mixer terminar o último bloco do vento antes de liberar a cena.
	stage.stop_audio()
	await get_tree().create_timer(.13).timeout
	get_tree().quit()

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and e.keycode==KEY_F10 and paused:
		close_game()
	if e is InputEventMouseButton and e.pressed and not paused and finished == 0 and OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventMouseMotion and not paused and finished == 0:
		if not hero.locked: yaw -= Opt.sensitivity*e.relative.x*.004
		pitch = clampf(pitch+Opt.sensitivity*e.relative.y*.003,-.06,.92)
	if e is InputEventKey and e.pressed and e.keycode==KEY_F11:
		var full := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if e is InputEventKey and e.pressed and e.keycode==KEY_M:
		Opt.welcome=true
		stage.stop_audio()
		get_tree().change_scene_to_file("res://scenes/ascent.tscn")

var paused := false
var yaw := 0.0
var shake := 0.0
var recoil:=0.
var recoil_age:=1.
var side_impulse:=0.
var finish_slow:=0.
var punch := 0.0
var zoom_punch := 0.0
var roll_punch := 0.0
var horizontal:=false
var wide:=0.
var erupted:=false
var freeze := 0.0
var finished := 0.0
var cutscene_time := 0.0
var cutscene_total := 2.65
var judgment_cd := 6.0
var judgment_active := false
var judgment_t := 0.0
var judgment_qte_tried := false
var judgment_dodged := false
var judgment_slashed := false
var judgment_blink_cd := 0.0
var judgment_banner := ""
var judgment_banner_t := 0.0
var hud := preload("res://scripts/hud.gd").new()
var stage := preload("res://scripts/stage.gd").new()
var screen_fx := preload("res://scripts/screen_fx.gd").new()

func _ready():
	Opt.graphics(get_viewport())
	get_tree().auto_accept_quit=false
	add_child(camera)
	camera.fov = 51
	if not OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for actor in [hero,enemy]:
		add_child(actor)
		actor.setup(actor == enemy,simple_models)
		actor.event.connect(feedback.bind(actor))
	hero.target = enemy
	enemy.target = hero
	hero.position.z = 3.3
	enemy.position.z = -2.1
	build_stage()
	stage.mix.start_combat_music()
	frame(0)

func build_stage():
	add_child(stage)
	add_child(screen_fx)
	add_child(hud)
	hud.duel = self

func _screen_uv(world_pos: Vector3) -> Vector2:
	if not is_instance_valid(camera) or camera.is_position_behind(world_pos):
		return Vector2(0.5, 0.5)
	var vp := get_viewport().get_visible_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return Vector2(0.5, 0.5)
	return camera.unproject_position(world_pos) / vp

func feedback(kind: String, actor):
	if kind=="pivot":
		stage.dust_cloud(actor.position,.48)
		stage.sparks(actor.position+Vector3.UP*.08,stage.GOLDEN,17,2.1)
		return
	if kind=="swing":
		var large:bool = actor.boss or actor.action in ["finish","heavy","heavy2","heavy3","light6"]
		stage.mix.cue("blade" if large else "strike",.91 if actor.boss else 1.)
		if not actor.boss and actor.action in ["light","light2","finish","light4","light5","light6","heavy","heavy2","heavy3","dash_slash","phantom"]:
			if actor.combo % 2 == 1 or actor.action in ["finish","light6","heavy","heavy2","heavy3","phantom"]:
				stage.mix.play_voice("cha_light", randf_range(0.95, 1.06), -2.5)
		return
	if kind == "shatter":
		stage.effect("shatter", actor)
		slow = .34
		freeze = .085
		shake = .12
		punch = .95
		zoom_punch = .9
		screen_fx.pulse(_screen_uv(actor.position + Vector3.UP * 1.1), 1.15, 1.1)
		return
	if kind in ["step","block","parry"]:
		stage.contact(kind,actor)
		if kind=="parry":
			stage.mix.duck(.62)
			slow=.32
			freeze=.06
			punch=.75
			zoom_punch=.85
			roll_punch=.048
			screen_fx.pulse(_screen_uv(actor.position + Vector3.UP * 1.1), 0.9, 0.85)
		elif kind=="block": freeze=.037
	if kind == "golden_aura":
		stage.effect("golden_aura", actor)
		shake = 0.09
		zoom_punch = 0.65
		screen_fx.pulse(_screen_uv(actor.position + Vector3.UP * 1.1), 0.95, 0.85)
		return
	if kind in ["strike","impact","evade","windup","perfect","afterimage","lightning_clone","run_lightning"]:
		if kind=="strike" and actor.action in ["solar","rain","meteor","smash","eclipse","heavy","heavy2","heavy3","light6","phantom","igris_slash3"]:
			punch=1.0
			shake=.085
			if actor.action=="phantom":
				zoom_punch=.72
				roll_punch=-.042
				screen_fx.pulse(_screen_uv(actor.position + Vector3.UP * 1.0), 0.8, 0.7)
			elif actor.action=="light6":
				zoom_punch=.55
				screen_fx.pulse(_screen_uv(actor.position + Vector3.UP * 1.0), 0.72, 0.58)
			elif actor.action=="heavy":
				screen_fx.pulse(_screen_uv(actor.position + Vector3.UP * 1.0), 0.65 if actor.charged < 3 else 1.05, 0.55 if actor.charged < 3 else 0.95)
			elif actor.action=="heavy2":
				shake=.115
				zoom_punch=.75
				screen_fx.pulse(_screen_uv(actor.position + Vector3.UP * 1.0), 0.95, 0.85)
			elif actor.action=="heavy3":
				shake=.148
				zoom_punch=.98
				roll_punch=.045
				screen_fx.pulse(_screen_uv(actor.position + Vector3.UP * 1.0), 1.32, 1.22)
			elif actor.action in ["meteor","eclipse","rain"]:
				screen_fx.pulse(_screen_uv(actor.mark if actor.action in ["meteor","rain"] else actor.position), 1.05, 0.95)
		stage.effect(kind,actor)
	if kind == "perfect":
		slow = .26
		zoom_punch = .65
		roll_punch = .035
		screen_fx.pulse(_screen_uv(actor.position + Vector3.UP * 1.0), 0.72, 0.6)
	if kind == "impact":
		recoil_age=0.
		side_impulse=-1. if actor.target.action in ["light2","light5","heavy2","igris_slash2"] else 1.
		recoil=.15 if actor.target.action in ["smash","heavy3","finish","light6","phantom"] else .068
		if actor.hp==0:
			finish_slow=.39
			recoil=.24
			punch=1.
		shake = 0.092 if actor == hero else 0.046
		freeze = .094 if actor.target.action in ["finish","light6","heavy","heavy2","heavy3","smash","rain","meteor","solar","eclipse","phantom"] else .049
		# A pausa cresce com a massa e o tremor conserva o maior impulso do golpe.
		var move:String=actor.target.action
		if move in ["light6","heavy3","phantom"]:
			zoom_punch=1.
			roll_punch=-.052 if move=="phantom" else .052
		if move in ["light","light2","light4"]: freeze=.035
		elif move=="heavy": freeze=.068
		elif move=="heavy2": freeze=.083
		elif move in ["heavy3","smash"]: freeze=.095
		if freeze>.06: shake=.094 if move=="heavy" else (.115 if move=="heavy2" else (.135 if move=="heavy3" else .108))

func frame(dt: float):
	punch=move_toward(punch,0,dt*2.65)
	zoom_punch=move_toward(zoom_punch,0,dt*2.4)
	roll_punch=move_toward(roll_punch,0,dt*0.18)
	camera.fov=51.0+5.5*punch*punch-4.2*zoom_punch*zoom_punch
	var dir: Vector3 = enemy.position-hero.position
	var angle := atan2(-dir.x,-dir.z)
	if hero.locked: yaw = lerp_angle(yaw,angle,1.0-exp(-dt*9.0))
	var back := Vector3(sin(yaw),0,cos(yaw))
	var right := Vector3(back.z,0,-back.x)
	var center: Vector3 = hero.position + Vector3.UP*1.27
	var preparing:bool=enemy.action in ["eclipse","meteor","smash"] and enemy.clock<enemy.MOVES[enemy.action][1]
	wide=lerpf(wide,1.2 if preparing else 0.,1.-exp(-dt*(9. if preparing else 4.)))
	var dist := 4.18 + wide - 0.55 * zoom_punch
	camera.position = center + back*(dist*cos(pitch)) + right*1.27 + Vector3.UP*(dist*sin(pitch))
	camera.look_at(center + right*.48 - back*1.4 + Vector3.DOWN*.34)
	if absf(roll_punch) > 0.0005:
		camera.rotate_object_local(Vector3.BACK, roll_punch)
	stage.ruins.clear_view(camera.position,hero.position+Vector3.UP*1.19)
	if cutscene_time > 0.0:
		# Cutscene dramatica de corpo inteiro do Igris com olhos vermelhos e aura carmesim!
		var p_cut: float = 1.0 - clampf(cutscene_time / cutscene_total, 0.0, 1.0)
		var epos: Vector3 = enemy.position
		var fdir: Vector3 = -enemy.basis.z
		var fside: Vector3 = enemy.basis.x
		var cam_p: Vector3 = epos + fdir * lerpf(4.6, 3.65, smoothstep(0.0, 0.65, p_cut)) + fside * lerpf(0.65, -0.35, p_cut) + Vector3.UP * lerpf(0.95, 1.48, p_cut)
		var look_p: Vector3 = epos + Vector3.UP * lerpf(1.18, 1.52, p_cut)
		camera.position = preload("res://scripts/camera_guard.gd").resolve(camera,look_p,cam_p)
		camera.look_at(look_p, Vector3.UP)
		camera.fov = lerpf(48.0, 40.0, smoothstep(0.15, 0.85, p_cut))+8.*sin(PI*p_cut)
		if shake > 0.0:
			camera.position += Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0.0)
		shake = maxf(shake - 0.32 * dt, 0.0)
		return
	if judgment_active:
		# Camera cinematografica acompanhando a super-velocidade e o corte gigante do Igris!
		var mid: Vector3 = hero.position.lerp(enemy.position, 0.42) + Vector3.UP * 1.45
		var back_j := Vector3(sin(yaw), 0.0, cos(yaw))
		var right_j := Vector3(back_j.z, 0.0, -back_j.x)
		var dist_j := 6.8 if judgment_t < 1.45 else 8.4
		camera.position = mid + back_j * dist_j + right_j * (-2.1 if horizontal else 1.4) + Vector3.UP * (1.15 if horizontal else 2.35)
		camera.position=preload("res://scripts/camera_guard.gd").resolve(camera,mid,camera.position)
		camera.look_at(mid, Vector3.UP)
		camera.fov = 58.0 if judgment_t < 1.45 else 63.0
		if shake > 0.0:
			camera.position += Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0.0)
		shake = maxf(shake - 0.55 * dt, 0.0)
		return
	if not running:
		intro += dt
		var f := 1.0-smoothstep(.24,4.55,intro)
		camera.position = camera.position.lerp(Vector3(-8.3,10.8,15.4),f)
		camera.look_at((center + right*.48 - back*1.4 + Vector3.DOWN*.34).lerp(Vector3(0,1.42,-2.5),f))
	shake = maxf(shake-0.65*dt,0)
	if shake > 0:
		var wave:=exp(-recoil_age*14.)
		camera.position+=right*side_impulse*wave*sin(recoil_age*53.)*shake+Vector3.UP*shake*wave*cos(recoil_age*47.)*.65
	recoil_age+=dt
	var kick:=recoil*exp(-recoil_age*8.)*sin(19.*recoil_age)
	camera.position+=back*kick+right*kick*.47*side_impulse
	camera.rotate_object_local(Vector3.BACK,kick*.095*side_impulse)
	if running: camera.position=preload("res://scripts/camera_guard.gd").resolve(camera,center,camera.position)

func _physics_process(dt: float):
	if Input.is_action_just_pressed("reset"):
		get_tree().reload_current_scene()
		return
	if Input.is_action_just_pressed("pause_duel"):
		paused = not paused
		stage.mix.pause(paused)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if Input.is_action_just_pressed("lock") and not paused and cutscene_time<=0.:
		if judgment_active:
			if not judgment_qte_tried:
				judgment_qte_tried = true
				if judgment_t >= 0.50 and judgment_t <= 1.45:
					judgment_dodged = true
					judgment_banner = "DESVIO PERFEITO!"
					judgment_banner_t = 1.6
					hero.dodge_origin = hero.position
					var side_d := Vector3(cos(yaw), 0.0, -sin(yaw))
					for k in 4:
						hero.position = (hero.position + side_d * 0.92).limit_length(8.0)
						stage.spawn_lightning_clone(hero, 0.45, true)
					hero.focus = mini(3, hero.focus + 2)
					hero.counter_window = 1.45
					hero.perfect = 0.85
					stage.ring_wave(hero.dodge_origin, 2.4, stage.GOLDEN, 0.45)
					stage.mix.cue("perfect", 1.0, 2.5)
					screen_fx.pulse(Vector2(0.5, 0.5), 0.9, 0.75)
				else:
					judgment_banner = "CEDO DEMAIS..."
					judgment_banner_t = 1.1
		else:
			hero.locked = not hero.locked
	if Input.is_action_just_pressed("swap"):
		simple_models = not simple_models
		for actor in [hero,enemy]:
			actor.change_skin(simple_models)
	stage.process_mode=Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	if paused:
		return
	hero.visible = cutscene_time <= 0.0
	if cutscene_time > 0.0:
		cutscene_time = maxf(0.0, cutscene_time - dt)
		stage.awake = true
		enemy.eclipse_phase = 1.0
		enemy.clock+=dt
		enemy.animate(dt, Vector3.ZERO)
		if not erupted and enemy.clock>=1.13:
			erupted=true
			enemy.activate_crimson_awakening()
			stage.mix.play_voice("igris_roar",.92,3.,true)
			stage.ring_wave(enemy.position,4.4,stage.BLOOD,.85)
			stage.light_up(enemy.position,stage.BLOOD,14.)
			shake=.14
			screen_fx.pulse(Vector2(.5,.45),1.35,1.15)
		hero.animate(dt * 0.25, Vector3.ZERO)
		stage.track(enemy)
		if cutscene_time <= 0.0:
			enemy.start("idle")
			hero.visible = true
		frame(dt)
		return
	if judgment_banner_t > 0.0:
		judgment_banner_t = maxf(0.0, judgment_banner_t - dt)
	if judgment_active:
		judgment_t += dt
		judgment_blink_cd = maxf(0.0, judgment_blink_cd - dt)
		if judgment_t < 0.55 and judgment_blink_cd <= 0.0:
			# Super-velocidade: Igris pisca em volta da Cha deixando pos-imagens e cortes carmesim!
			judgment_blink_cd = 0.14
			stage.spawn_afterimage(enemy, 0.42)
			var ang_b := judgment_t * 14.0
			var hpos_b: Vector3 = hero.position
			var epos_b: Vector3 = enemy.position
			var blink_p: Vector3 = (hpos_b + Vector3(cos(ang_b), 0.0, sin(ang_b)) * 3.1).limit_length(7.8)
			stage.bolt(epos_b + Vector3.UP * 1.2, blink_p + Vector3.UP * 1.2, stage.BLOOD, 0.18)
			enemy.position = blink_p
			enemy.face(hero.position - enemy.position, TAU)
			enemy.start("slide")
			stage.mix.cue("blade", 1.25, 1.0)
		elif judgment_t >= 0.55 and not judgment_slashed and judgment_t < 1.45:
			# Tensao em camera lenta durante a janela unica do QTE [Q]
			enemy.face(hero.position - enemy.position, dt * 16.0)
			enemy.animate(dt * 0.28, Vector3.ZERO)
			hero.animate(dt * 0.25, Vector3.ZERO)
		elif judgment_t >= 1.45 and not judgment_slashed:
			judgment_slashed = true
			enemy.start("igris_slash3")
			var target_p: Vector3 = hero.dodge_origin if judgment_dodged else hero.position
			stage.giant_world_slash(enemy, target_p,horizontal)
			stage.mix.cue("eclipse", 0.55, 4.0)
			stage.mix.cue("crush", 0.65, 3.0)
			stage.mix.cue("debris", 0.85, 3.0)
			shake = 0.24
			screen_fx.pulse(Vector2(0.5, 0.5), 1.55, 1.45)
			if not judgment_dodged:
				# Nao desviou com Q na hora certa -> morre junto com a destruicao do cenario!
				hero.hp = 0
				hero.start("death")
				judgment_banner = "ANIQUILADA PELO CORTE CARMESIM"
				judgment_banner_t = 2.5
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				stage.mix.cue("defeat")
		else:
			enemy.animate(dt * 0.65, Vector3.ZERO)
			hero.animate(dt * 0.65, Vector3.ZERO)
		stage.track(enemy)
		stage.track(hero)
		frame(dt)
		if judgment_t >= 2.45:
			judgment_active = false
			judgment_cd = randf_range(12.,15.)
			if hero.hp > 0:
				enemy.start("idle")
		return
	if freeze > 0:
		hero.read_input()
		freeze = maxf(0.,freeze-dt)
		hero.suspended(dt)
		enemy.suspended(dt)
		frame(dt)
		return
	if finish_slow>0.:
		finish_slow=maxf(0.,finish_slow-dt)
		dt*=lerpf(1.,.29,smoothstep(0.,.22,finish_slow))
	elif slow>0:
		slow -= dt
		dt *= .34
	var axes := Input.get_vector("left","right","forward","back")
	var wish := Vector3(axes.x,0,axes.y).rotated(Vector3.UP,yaw)
	if Input.is_action_pressed("guard") or axes.length() > 0 or Input.is_action_just_pressed("solar") or Input.is_action_just_pressed("light") or Input.is_action_just_pressed("heavy") or Input.is_action_just_pressed("dodge"):
		if not running:
			running = true
			stage.mix.start_combat_music()
	var active: bool = running and hero.hp > 0 and enemy.hp > 0
	if active and enemy.awakened and DisplayServer.get_name() != "headless":
		judgment_cd -= dt
		if judgment_cd <= 0.0:
			judgment_active = true
			horizontal=not horizontal
			stage.mix.duck(2.45)
			judgment_t = 0.0
			judgment_qte_tried = false
			judgment_dodged = false
			judgment_slashed = false
			judgment_blink_cd = 0.0
			judgment_banner = ""
			stage.mix.cue("omen", 0.65, 3.0)
			stage.mix.play_voice("igris_roar", 1.05, 1.5, true)
			frame(dt)
			return
	if active and enemy.hp <= int(enemy.maximum * 0.5) and not enemy.awakened:
		enemy.awakened = true
		judgment_cd = 6.0
		if DisplayServer.get_name()=="headless":enemy.activate_crimson_awakening()
		stage.awake = true
		if DisplayServer.get_name() != "headless":
			cutscene_time = cutscene_total
			stage.mix.duck(cutscene_total)
			enemy.face(hero.position - enemy.position, TAU)
			enemy.start("awaken")
			erupted=false
			freeze=0.
			stage.mix.cue("phase", 0.62, 4.0)
			stage.mix.cue("eclipse", 0.58, 1.5)
			frame(dt)
			return
	hero.eclipse_phase = stage.phase
	enemy.eclipse_phase = stage.phase
	if active and try_clash(dt):return
	hero.tick(dt,wish,active)
	enemy.tick(dt,Vector3.ZERO,active and enemy.hp > 0)
	if hero.hp <= 0 or enemy.hp <= 0:
		if finished==0:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			stage.mix.cue("defeat" if hero.hp<=0 else "victory")
		finished += dt
	stage.warning(enemy,active)
	stage.track(hero)
	stage.track(enemy)
	frame(dt)

# Os dois relógios são consultados antes do primeiro tick para evitar vantagem por ordem.
func try_clash(dt:float)->bool:
	if hero.action not in ["light","light2","light4","light5","finish","light6","dash_slash","heavy","heavy2","heavy3"]:return false
	if enemy.action not in ["sweep","igris_slash2","igris_slash3","slide","smash"]:return false
	var gap:Vector3=enemy.position-hero.position
	if gap.length()>minf(2.38,minf(hero.MOVES[hero.action][2],enemy.MOVES[enemy.action][2])):return false
	if (-hero.basis.z).dot(gap.normalized())<.52 or enemy.basis.z.dot(gap.normalized())<.52:return false
	var h:float=hero.MOVES[hero.action][1]-hero.clock
	var b:float=enemy.MOVES[enemy.action][1]-enemy.clock
	if minf(h,b)<=0. or minf(h,b)>dt or absf(h-b)>.045:return false
	for actor in [hero,enemy]:
		actor.start("block")
		actor.repel=.19
		actor.momentum=Vector3.ZERO
		actor.cloth_sim.impulse(Vector3(.4,.4,.8))
	var at:Vector3=hero.position.lerp(enemy.position,.5)+Vector3.UP*1.28
	stage.sparks(at,Color("fff5ce"),48,5.8)
	stage.light_up(at,stage.GOLDEN,4.)
	stage.mix.cue("parry",1.13)
	freeze=.075
	zoom_punch=.76
	screen_fx.pulse(_screen_uv(at),.82,.6)
	return true
