extends CharacterBody3D

signal event(kind: String)
const MOVES = {
	# duração, impacto, alcance, dano, meia abertura em graus
	"solar": [0.78, 0.32, 18.0, 26, 12],
	"rain": [1.06, 0.60, 2.65, 58, 180],
	"meteor": [1.18, 0.68, 2.42, 32, 180],
	"light": [0.46, 0.19, 2.12, 13, 67],
	"light2": [0.39, 0.16, 2.27, 15, 75],
	"finish": [0.59, 0.33, 2.49, 23, 90],
	"light4": [0.35, 0.14, 2.42, 16, 84],
	"light5": [0.42, 0.18, 2.65, 20, 108],
	"light6": [0.56, 0.26, 2.92, 30, 145],
	"heavy": [0.94, 0.53, 2.54, 34, 46],
	"heavy2": [0.76, 0.36, 2.95, 46, 78],
	"heavy3": [0.90, 0.44, 3.45, 62, 135],
	"phantom": [0.42, 0.15, 2.85, 28, 125],
	"dash_slash": [0.54, 0.24, 2.65, 18, 82],
	"eclipse": [1.15, 0.58, 3.16, 31, 180],
	"sweep": [0.84, 0.43, 2.75, 19, 75],
	"igris_slash2": [0.66, 0.31, 2.85, 18, 82],
	"igris_slash3": [0.78, 0.38, 3.05, 24, 92],
	"smash": [1.14, 0.62, 3.08, 35, 45],
	"slide": [0.76, 0.36, 3.05, 24, 70]
}
var boss := false
var locked := true
var combo := 0
var chain_time := 0.0
var heavy_combo := 0
var heavy_chain_time := 0.0
var focus := 0
var charged := 0
var perfect := 0.0
var solar_cd := 0.0
var rain_cd := 0.0
var mark := Vector3.ZERO
var meteor_wait := 4.5
var hp := 100
var maximum := 100
var action := "idle"
var clock := 0.0
var cooldown := 0.0
var heading := Vector3.FORWARD
var wait := 0.0
var count := 0
var player: AnimationPlayer
var rig: Skeleton3D
var blade_id := -1
var target: CharacterBody3D
var mannequin: Node3D
var last_clip := ""
var queued := ""
var expires := 0.0
var dodge_origin := Vector3.ZERO

const STEPS = ["walk","fr","right","br","back","bl","left","fl"]
const DRIVE = ["idle","walk","run","guard"]
var repel:=0.
var pressure:=0
var guard_window:=0.
var retaliation:=false
var pivot:=0.
var pivot_sign:=1.
var momentum := Vector3.ZERO
var parry_time := 0.0
var parry_lock := 0.0
var deflected := false
var guard_held := false
var polish := preload("res://scripts/motion_polish.gd").new()
var stride := 0.0
var step_key := "walk"
var dash_clip := ""
const HumanoidRig = preload("res://scripts/humanoid_rig.gd")
const AnimController = preload("res://scripts/anim_controller.gd")

var last_evade := 0
var step_phase := -1
var action_serial := 0
var cloth_sim := preload("res://scripts/cloth_sim.gd").new()
var anim_ctrl: Node
var humanoid_mode := false
var prev_yaw := 0.0
var counter_window := 0.0
var ghost_cd := 0.0
var run_spark_cd := 0.0
var last_run_bolt_pos := Vector3.ZERO
var golden_aura := false
var awakened := false
var eclipse_phase := 0.0
var posture := 0.0
var posture_max := 100.0
var posture_hold := 0.0
var staggered := 0.0
var skin_mats: Array[ShaderMaterial] = []

func setup(is_boss: bool, simple: bool):
	boss = is_boss
	maximum = 1650 if boss else 450
	hp = maximum
	if boss:
		$Collision.scale = Vector3.ONE * 1.25
		$Collision.position.y = 1.0
		rotation.y = PI
	change_skin(simple)

func _build_aura_vfx(is_crimson: bool):
	# 1. Brilho de energia colado direto na silhueta da armadura/roupa (sem cilindro/escudo!)
	var tint := Color("ff182e") if is_crimson else Color("ffc436")
	for sm in skin_mats:
		if sm.shader == preload("res://scripts/paint.gdshader"):
			sm.set_shader_parameter("aura_power", 1.05 if is_crimson else 0.95)
			sm.set_shader_parameter("aura_tint", tint)
	var existing := $Visual.get_node_or_null("AuraVFX")
	if existing:
		return
	var root_fx := Node3D.new()
	root_fx.name = "AuraVFX"
	$Visual.add_child(root_fx)

	# 2. Chamas de aura rentes ao corpo (exalando energia colada ao tronco/ombros/pernas)
	var wisps := CPUParticles3D.new()
	wisps.amount = 44 if is_crimson else 38
	wisps.lifetime = 0.62
	wisps.local_coords = false
	wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wisps.emission_box_extents = Vector3(0.24, 0.72, 0.18) if is_crimson else Vector3(0.18, 0.62, 0.14)
	wisps.position.y = 1.08 if is_crimson else 0.92
	wisps.direction = Vector3.UP
	wisps.spread = 16.0
	wisps.gravity = Vector3.UP * 2.2
	wisps.initial_velocity_min = 0.65
	wisps.initial_velocity_max = 1.65
	wisps.scale_amount_min = 0.35
	wisps.scale_amount_max = 0.85
	var wq := QuadMesh.new()
	wq.size = Vector2(0.36, 0.56)
	var wmat := ShaderMaterial.new()
	wmat.shader = preload("res://scripts/halo.gdshader")
	wmat.set_shader_parameter("tint", tint)
	wmat.set_shader_parameter("strength", 0.72 if is_crimson else 0.64)
	wq.material = wmat
	wisps.mesh = wq
	wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(wisps)

	# 3. Faiscas finas ascendentes coladas ao corpo
	var sparks_fx := CPUParticles3D.new()
	sparks_fx.amount = 28 if is_crimson else 24
	sparks_fx.lifetime = 0.78
	sparks_fx.local_coords = false
	sparks_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks_fx.emission_box_extents = Vector3(0.26, 0.70, 0.20) if is_crimson else Vector3(0.20, 0.60, 0.15)
	sparks_fx.position.y = 1.02 if is_crimson else 0.88
	sparks_fx.direction = Vector3.UP
	sparks_fx.spread = 20.0
	sparks_fx.gravity = Vector3.UP * 2.4
	sparks_fx.initial_velocity_min = 1.2
	sparks_fx.initial_velocity_max = 2.8
	sparks_fx.scale_amount_min = 0.025
	sparks_fx.scale_amount_max = 0.06
	var pm := BoxMesh.new()
	pm.size = Vector3(0.045, 0.26, 0.045)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.albedo_color = Color("ff3b4f") if is_crimson else Color("ffe27a")
	pm.material = pmat
	sparks_fx.mesh = pm
	sparks_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_fx.add_child(sparks_fx)

	# 4. Luz dinamica proxima ao corpo
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.25 if is_crimson else 1.0, 0.0)
	lamp.light_color = Color("ff1e38") if is_crimson else Color("ffcb47")
	lamp.light_energy = 4.6 if is_crimson else 3.4
	lamp.omni_range = 4.2 if is_crimson else 3.4
	root_fx.add_child(lamp)

func activate_golden_aura():
	if golden_aura or boss:
		return
	golden_aura = true
	focus = mini(3, focus + 1)
	_build_aura_vfx(false)
	event.emit("golden_aura")

func activate_crimson_awakening():
	if not boss:
		return
	_build_aura_vfx(true)
	# Energia vermelha como fogo saindo do visor do Igris (SEM duas bolas vermelhas!)
	if rig and rig.find_bone("Head") >= 0 and not rig.get_node_or_null("CrimsonEyes"):
		var att := BoneAttachment3D.new()
		att.name = "CrimsonEyes"
		att.bone_name = "Head"
		rig.add_child(att)
		var eye_fire := CPUParticles3D.new()
		eye_fire.amount = 34
		eye_fire.lifetime = 0.34
		eye_fire.local_coords = false
		eye_fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		eye_fire.emission_box_extents = Vector3(0.036, 0.008, 0.012)
		eye_fire.position = Vector3(0.0, 0.178, -0.132)
		eye_fire.direction = Vector3(0.0, 0.35, 1.0)
		eye_fire.spread = 22.0
		eye_fire.gravity = Vector3(0.0, 1.4, 0.0)
		eye_fire.initial_velocity_min = 0.45
		eye_fire.initial_velocity_max = 1.25
		eye_fire.scale_amount_min = 0.18
		eye_fire.scale_amount_max = 0.55
		var fq := QuadMesh.new()
		fq.size = Vector2(0.14, 0.16)
		var fmat := ShaderMaterial.new()
		fmat.shader = preload("res://scripts/halo.gdshader")
		fmat.set_shader_parameter("tint", Color("ff1628"))
		fmat.set_shader_parameter("strength", 1.35)
		fq.material = fmat
		eye_fire.mesh = fq
		eye_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		att.add_child(eye_fire)
		# Brilho fino incandescente dentro da fenda do visor
		var slit := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(0.088, 0.016)
		var smat := ShaderMaterial.new()
		smat.shader = preload("res://scripts/halo.gdshader")
		smat.set_shader_parameter("tint", Color("ff2838"))
		smat.set_shader_parameter("strength", 1.6)
		sq.material = smat
		slit.mesh = sq
		slit.position = Vector3(0.0, 0.178, -0.142)
		slit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		att.add_child(slit)
		var eye_light := OmniLight3D.new()
		eye_light.position = Vector3(0.0, 0.178, -0.22)
		eye_light.light_color = Color("ff1a2c")
		eye_light.light_energy = 3.2
		eye_light.omni_range = 2.2
		att.add_child(eye_light)

func change_skin(simple: bool):
	fabric_pose.clear()
	polish=preload("res://scripts/motion_polish.gd").new()
	for child in $Visual.get_children():
		$Visual.remove_child(child)
		child.queue_free()
	player = null
	rig = null
	blade_id = -1
	mannequin = null
	last_clip = ""
	humanoid_mode = false
	skin_mats.clear()
	if is_instance_valid(anim_ctrl):
		anim_ctrl.cleanup()
	else:
		anim_ctrl = AnimController.new()
		anim_ctrl.name = "AnimController"
		add_child(anim_ctrl)

	var humanoid_path := "" if simple else HumanoidRig.find_humanoid_model_path(boss)
	var path := humanoid_path if humanoid_path != "" else ("res://models/" + ("Igris" if boss else "Cha") + ".glb")
	if not simple and ResourceLoader.exists(path):
		var model = load(path).instantiate()
		$Visual.add_child(model)
		humanoid_mode = humanoid_path != ""
		if humanoid_mode:
			skin_mats = HumanoidRig.apply_painted_material(model, boss)
		else:
			for geo in model.find_children("*","MeshInstance3D",true,false):
				var source = geo.mesh.surface_get_material(0)
				if source is BaseMaterial3D and source.albedo_texture:
					var skin := ShaderMaterial.new()
					skin.shader = preload("res://scripts/paint.gdshader")
					skin.set_shader_parameter("atlas",source.albedo_texture)
					skin.set_shader_parameter("is_knight",boss)
					geo.material_override = skin
					skin_mats.append(skin)
		player = model.find_child("AnimationPlayer",true,false)
		if not player and humanoid_mode:
			player = AnimationPlayer.new()
			player.name = "AnimationPlayer"
			model.add_child(player)
		rig = model.find_child("Skeleton3D",true,false)
		if player and humanoid_mode:
			HumanoidRig.merge_external_animations(player, boss)
		elif player:
			HumanoidRig.apply_mocap(player, boss)
		if rig:
			for geo in model.find_children("*", "MeshInstance3D", true, false):
				var mi := geo as MeshInstance3D
				if mi and mi.skin and mi.get_node_or_null(mi.skeleton) != rig:
					mi.skeleton = mi.get_path_to(rig)
			blade_id = HumanoidRig.find_blade_bone(rig) if humanoid_mode else rig.find_bone("Blade")
			if humanoid_mode:
				HumanoidRig.ensure_sword_socket(rig, blade_id, boss)
			cloth_sim.bind(rig, boss)
		if player:
			player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			for clip in player.get_animation_list():
				if clip in STEPS or clip in ["idle","guard","run"] or clip.begins_with("guard_"):
					player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			anim_ctrl.setup(player, rig, humanoid_mode, HumanoidRig.load_clip_map())
		return
	mannequin = Node3D.new()
	$Visual.add_child(mannequin)
	var body := MeshInstance3D.new()
	body.mesh = CapsuleMesh.new()
	body.mesh.radius = 0.3
	body.mesh.height = 1.65
	body.position.y = 0.825
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("bd2944") if boss else Color("ffda87")
	body.material_override = mat
	mannequin.add_child(body)
	var sword := MeshInstance3D.new()
	sword.mesh = BoxMesh.new()
	sword.mesh.size = Vector3(0.08,0.12,1.25)
	sword.position = Vector3(0.3,0.9,-0.62)
	mannequin.add_child(sword)
	if boss:
		mannequin.scale *= 1.25

func face(dir: Vector3, step: float):
	if dir.length_squared() > 0.001:
		rotation.y = rotate_toward(rotation.y,atan2(-dir.x,-dir.z),step)

func can_cast(move: String) -> bool:
	if move=="solar": return solar_cd<=0
	if move=="rain": return rain_cd<=0 and focus>=2
	return true

func read_input():
	for move in ["light","heavy","solar","rain","dodge"]:
		if Input.is_action_just_pressed(move) and can_cast(move):
			queued = move
			expires = .26

func cast(move: String):
	if move=="light" and not boss and counter_window > 0.0:
		counter_window = 0.0
		charged = 0
		combo = 0
		heavy_combo = 0
		start("phantom")
		return
	if move=="light":
		charged = 0
		heavy_combo = 0
		var dist := position.distance_to(target.position) if is_instance_valid(target) else 0.0
		if not boss and combo == 0 and dist > 2.65 and dist <= 4.65 and player and player.has_animation("dash_slash"):
			combo = 1
			chain_time = .98
			start("dash_slash")
			return
		combo = combo % 6 + 1
		chain_time = .98
		var seq := ["light", "light2", "finish", "light4", "light5", "light6"]
		var chosen: String = seq[combo - 1]
		if player and not player.has_animation(chosen):
			chosen = ["light", "light2", "finish"][(combo - 1) % 3]
		start(chosen)
	elif move == "heavy":
		counter_window = 0.0
		charged = focus
		focus = 0
		combo = 0
		heavy_combo = heavy_combo % 3 + 1
		heavy_chain_time = 1.45
		var hseq := ["heavy", "heavy2", "heavy3"]
		var hchosen: String = hseq[heavy_combo - 1]
		if player and not player.has_animation(hchosen):
			hchosen = "heavy"
		start(hchosen)
	else:
		counter_window = 0.0
		charged = 0
		heavy_combo = 0
		if move=="solar": solar_cd=5.0
		if move=="rain":
			rain_cd=7.0
			focus-=2
		combo=0
		start(move)

func start(move: String):
	if move=="dodge":
		dodge_origin=position
		var local := basis.inverse()*heading
		if absf(local.x) > absf(local.z):
			dash_clip="dodge_right" if local.x>0 else "dodge_left"
		else:
			dash_clip="dodge" if local.z<0 else "dodge_back"
		cloth_sim.impulse(Vector3(-local.x * 1.4, 0.5, 1.35))
		ghost_cd = 0.0
		event.emit("evade")
	action = move
	action_serial += 1
	clock = 0
	queued = ""
	if MOVES.has(move):
		mark = target.position
		if move in ["phantom", "finish", "light4", "light5", "light6", "heavy", "heavy2", "heavy3", "eclipse", "solar"]:
			cloth_sim.impulse(Vector3(0.75 if move in ["finish", "light6", "heavy2"] else -0.65, 0.72, 1.3))
			ghost_cd = 0.0
		event.emit("windup")

func add_posture(amount: float):
	if not boss or hp <= 0 or staggered > 0.0:
		return
	posture = minf(posture_max, posture + amount)
	posture_hold = 3.5
	if posture >= posture_max:
		posture = 0.0
		staggered = 1.65
		wait = 1.65
		start("hit")
		if is_instance_valid(target):
			target.counter_window = 1.65
		cloth_sim.impulse(Vector3(0.0, 1.2, -1.8))
		event.emit("shatter")

func defend(amount: int) -> bool:
	if action!="guard" or target.action not in ["light","light2","finish","light4","light5","light6","dash_slash","sweep","igris_slash2","igris_slash3","smash","slide"]:
		return false
	if -basis.z.dot((target.position-position).normalized())<.26:
		return false
	if parry_time>0 and not boss:
		deflected=true
		focus=mini(3,focus+1)
		perfect=.71
		counter_window = .85
		cloth_sim.impulse(Vector3(0.0, 0.9, 1.6))
		target.cloth_sim.impulse(Vector3(0.0, 0.8, -1.4))
		target.start("hit")
		target.wait=.63
		target.add_posture(38.0)
		event.emit("parry")
		return true
	if target.action=="smash":
		event.emit("shatter")
		return false
	if boss:
		pressure=pressure+1 if guard_window>0. else 1
		guard_window=.94
		wait=.55
		if pressure>=3:
			pressure=0
			retaliation=true
			heading=basis.x if position.dot(basis.x)<0 else -basis.x
			start("dodge")
			event.emit("block")
			return true
	hp=maxi(0,hp-ceili(amount*.22))
	cloth_sim.impulse(Vector3(0.0, 0.5, 1.0))
	start("block" if hp>0 else "death")
	event.emit("block")
	return true

func damage(amount: int):
	if hp <= 0:
		return
	if action == "dodge" and clock < 0.30:
		if not boss: reward_dodge()
		return
	if amount>0 and defend(amount): return
	if amount>0:
		pressure=0
		guard_window=0.
		retaliation=false
	if not boss:
		combo = 0
		chain_time = 0
		heavy_combo = 0
		heavy_chain_time = 0
		focus = maxi(0,focus-1)
	if amount <= 0:
		return
	hp = maxi(0,hp-amount)
	if not boss and hp > 0 and hp <= int(maximum * 0.5) and not golden_aura:
		activate_golden_aura()
	if hp == 0:
		start("death")
	elif not boss or (amount > 25 and not MOVES.has(action)):
		start("hit")
	event.emit("impact")

func reward_dodge():
	if clock <= .19 and perfect <= 0:
		deflected=false
		focus = mini(3,focus+1)
		perfect = .71
		counter_window = .85
		cooldown = .12
		cloth_sim.impulse(Vector3(0.0, 0.8, 1.8))
		event.emit("perfect")

func tick(dt: float, wish: Vector3, active: bool):
	clock += dt
	guard_window=maxf(0.,guard_window-dt)
	pivot=maxf(0.,pivot-dt)
	parry_time-=dt
	parry_lock-=dt
	solar_cd=maxf(0,solar_cd-dt)
	rain_cd=maxf(0,rain_cd-dt)
	if active: meteor_wait-=dt
	cooldown = maxf(0,cooldown-dt)
	wait -= dt
	chain_time -= dt
	heavy_chain_time -= dt
	perfect -= dt
	counter_window = maxf(0.0, counter_window - dt)
	ghost_cd = maxf(0.0, ghost_cd - dt)
	run_spark_cd = maxf(0.0, run_spark_cd - dt)
	staggered = maxf(0.0, staggered - dt)
	if boss and posture > 0.0:
		posture_hold = maxf(0.0, posture_hold - dt)
		if posture_hold <= 0.0 and staggered <= 0.0:
			posture = maxf(0.0, posture - dt * 11.0)
	if chain_time <= 0:
		combo = 0
	if heavy_chain_time <= 0:
		heavy_combo = 0
	expires -= dt
	if expires <= 0:
		queued = ""
	var diff := target.position-position
	var distance := diff.length()
	var aim := diff.normalized()
	velocity = Vector3.ZERO
	var held := active and not boss and Input.is_action_pressed("guard")
	var can_parry_cancel := action in DRIVE or (not boss and action in ["light", "light2", "finish", "light4", "light5", "light6", "heavy", "heavy2", "heavy3", "phantom", "dash_slash"])
	if held and not guard_held and parry_lock<=0 and can_parry_cancel:
		parry_time=.16
		parry_lock=.51
		if action not in DRIVE:
			start("guard")
	guard_held=held
	if active and not boss and hp > 0:
		read_input()
	if MOVES.has(action):
		var stats: Array = MOVES[action]
		var t: float = stats[1]
		# Antecipação acompanha o relógio real do golpe e desaparece se cancelado.
		var air_time := maxf(.012,t-(.156 if boss or action in ["finish","heavy","heavy2","heavy3","light6"] else .108))
		if active and clock >= air_time and clock-dt < air_time and action not in ["solar","rain","eclipse","meteor"]:
			event.emit("swing")
		if clock < t*(.58 if boss else .84):
			face(diff,dt*(14.0 if boss else 27.0))
		var dir := -basis.z
		var right_v := basis.x
		# Motion Warping: ajusta a aproximacao no windup para conectar limpo no alvo sem deslizar no vazio.
		if not boss and action in ["light", "light2", "finish", "light4", "light5", "light6", "heavy", "heavy2", "heavy3", "dash_slash", "phantom"] and clock < t * 0.78 and distance > 1.55 and distance < 4.8:
			var ideal_gap := 1.48 if action != "phantom" else 1.35
			var needed := maxf(0.0, distance - ideal_gap)
			var warp_cap := 8.8 if action in ["phantom", "dash_slash", "light4"] else 5.2
			velocity = aim * minf(needed / maxf(t - clock, 0.08), warp_cap)
		if not boss and action == "phantom" and clock < t + 0.11:
			var rush := smoothstep(0.0, 0.035, clock) * (1.0 - smoothstep(t, t + 0.12, clock))
			var curve := cos(clampf(clock / (t + 0.11), 0.0, 1.0) * PI)
			velocity = (dir * 8.2 + right_v * (4.6 * curve)) * rush
			if ghost_cd <= 0.0:
				ghost_cd = 0.055
				event.emit("afterimage")
		elif not boss and action == "dash_slash" and clock < t + 0.08:
			var rush := smoothstep(0.0, 0.05, clock) * (1.0 - smoothstep(t, t + 0.09, clock))
			velocity = aim * (7.4 * rush)
			if ghost_cd <= 0.0:
				ghost_cd = 0.075
				event.emit("afterimage")
		elif boss and action == "slide" and clock > t - 0.30 and clock < t + 0.08:
			var s_env := smoothstep(t - 0.30, t - 0.12, clock) * (1.0 - smoothstep(t + 0.01, t + 0.08, clock))
			velocity = aim * (10.4 * s_env)
			if ghost_cd <= 0.0:
				ghost_cd = 0.052
				event.emit("afterimage")
		elif boss and action == "meteor" and clock > 0.14 and clock < t - 0.12:
			# Dash carmesim ultra-rapido do Igris antes dos cortes rasgando o ar!
			var to_mark := mark - position
			to_mark.y = 0.0
			if to_mark.length() > 2.35:
				velocity = to_mark.normalized() * minf((to_mark.length() - 2.0) * 3.8, 10.5)
			if ghost_cd <= 0.0:
				ghost_cd = 0.055
				event.emit("afterimage")
		elif boss and action in ["sweep", "igris_slash2", "igris_slash3", "eclipse"] and clock > t - 0.20 and clock < t + 0.08:
			var b_env := smoothstep(t - 0.20, t - 0.06, clock) * (1.0 - smoothstep(t + 0.01, t + 0.08, clock))
			var b_spd := 7.6 if action == "igris_slash3" else (6.4 if action == "igris_slash2" else 4.6)
			if action in ["sweep","eclipse"]:
				b_spd *= smoothstep(.95,1.46,distance)
			elif action=="igris_slash2":
				b_spd += 2.1*smoothstep(1.16,1.83,distance)*(1.-smoothstep(2.3,2.85,distance))
			velocity = aim * (b_spd * b_env)
			if action in ["igris_slash2", "igris_slash3", "eclipse"] and ghost_cd <= 0.0:
				ghost_cd = 0.055
				event.emit("afterimage")
		elif not boss and action not in ["solar","rain"] and clock > t-0.16 and clock < t+0.09:
			var env := smoothstep(t - 0.16, t - 0.04, clock) * (1.0 - smoothstep(t + 0.01, t + 0.09, clock))
			if action == "light":
				velocity = (dir * 3.2 + right_v * 2.4) * env
			elif action == "light2":
				velocity = (dir * 3.5 - right_v * 2.9) * env
			elif action == "finish":
				velocity = (dir * 4.2 + right_v * 2.2) * env
			elif action == "light4":
				velocity = (dir * 5.4 - right_v * 2.5) * env
			elif action == "light5":
				velocity = (dir * 4.4 + right_v * 3.4) * env
			elif action == "light6":
				velocity = (dir * 5.2 - right_v * 2.8) * env
			elif action in ["heavy", "heavy2", "heavy3"]:
				velocity = (dir * (5.0 if action == "heavy" else 5.8) + right_v * (1.1 if action != "heavy2" else -1.8)) * env
			if (action in ["light2", "finish", "light4", "light5", "light6", "heavy2", "heavy3"] or (action == "heavy" and charged == 3)) and ghost_cd <= 0.0:
				ghost_cd = 0.065
				event.emit("afterimage")
		if clock >= t and clock-dt < t:
			cloth_sim.impulse(Vector3(0.45 if action in ["light2", "light5", "heavy2"] else -0.45, 0.38, 1.0))
			if active: event.emit("strike")
			var inside:bool = distance <= stats[2] and dir.dot(aim) >= cos(deg_to_rad(stats[4]))
			if action in ["rain","meteor"]:
				inside=target.position.distance_to(mark)<=stats[2]
			if action=="solar":
				inside=diff.dot(dir)>=0 and diff.dot(dir)<=stats[2] and absf(diff.dot(basis.x))<=1.1
			if active and inside:
				var direct:bool=target.action not in ["guard","dodge"]
				var base_dmg: int = stats[3] + charged * 10
				if not boss and golden_aura:
					base_dmg = int(round(float(base_dmg) * 1.15))
				target.damage(base_dmg)
				if action=="hit":
					animate(dt)
					return
				if direct and not boss:
					if action in ["light","light2","finish","light4","light5","light6","phantom","dash_slash"]:
						focus = mini(3,focus+1)
					var p_dmg := 12.0
					if action in ["finish", "light5"]: p_dmg = 18.0
					elif action == "light6": p_dmg = 24.0
					elif action == "heavy": p_dmg = 24.0 + charged * 6.0
					elif action == "heavy2": p_dmg = 30.0 + charged * 6.0
					elif action == "heavy3": p_dmg = 38.0 + charged * 8.0
					elif action == "phantom": p_dmg = 26.0
					elif action in ["solar", "rain"]: p_dmg = 20.0
					target.add_posture(p_dmg)
			elif boss and target.action == "dodge" and target.clock < .19:
				var before: Vector3 = target.dodge_origin - position
				var threatened:bool=before.length()<=stats[2] and dir.dot(before.normalized())>=cos(deg_to_rad(stats[4]))
				if action=="meteor": threatened=target.dodge_origin.distance_to(mark)<=stats[2]
				if threatened:
					target.reward_dodge()
		if not boss and queued=="dodge" and cooldown<=0 and (clock < t*.42 or clock>t+.025):
			heading = wish if wish.length()>0 else -aim
			cooldown = .62
			start("dodge")
		elif not boss and queued in ["light","heavy","solar","rain"] and can_cast(queued) and (
			(action in ["light","light2","finish","light4","light5","light6","phantom","dash_slash"] and clock >= (t + .10 if action in ["light","light2","finish","light4","light5","dash_slash"] else stats[0] - .095))
			or (action in ["heavy","heavy2"] and queued == "heavy" and clock >= t + .18)
		):
			cast(queued)
		elif boss and active and action == "slide" and clock >= t + 0.13 and distance < 3.85 and player and player.has_animation("igris_slash2"):
			# Igris encadeia Dash Carmesim direto em corte rapido!
			start("igris_slash2")
		elif boss and active and action == "sweep" and clock >= t + 0.16 and count % 2 == 1 and distance < 3.6 and player and player.has_animation("igris_slash2"):
			# Igris encadeia combo veloz estilo Solo Leveling!
			start("igris_slash2")
		elif boss and active and action == "igris_slash2" and clock >= t + 0.15 and hp <= maximum * 0.78 and distance < 3.7 and player and player.has_animation("igris_slash3"):
			start("igris_slash3")
		elif clock >= stats[0]:
			var melee_end := action in ["sweep","smash","eclipse","igris_slash2","igris_slash3"]
			start("idle")
			wait = 0.26 if hp > maximum*0.45 else 0.14
			if boss and melee_end and count%2==0:
				wait=.52
				action="guard"
			elif boss and melee_end and count%3==0 and count>last_evade and distance<3.5:
				last_evade=count
				heading=basis.x if position.dot(basis.x)<0 else -basis.x
				start("dodge")
	elif action == "dodge":
		if not boss:
			# Dash ultra-veloz de Raio da Cha Hae-In deixando clones eletricos!
			var drive_c := smoothstep(.0,.035,clock)*(1.0-smoothstep(.16,.31,clock))
			velocity = heading * drive_c * 16.4
			if clock > 0.02 and clock < 0.24 and ghost_cd <= 0.0:
				ghost_cd = 0.058
				event.emit("lightning_clone")
			if counter_window > 0.0 and queued == "light" and clock > 0.08:
				cast("light")
			elif clock >= 0.33:
				start("idle")
		else:
			var drive_b := smoothstep(.0,.05,clock)*(1.0-smoothstep(.18,.34,clock))
			velocity = heading * drive_b * 10.6
			if clock > 0.03 and clock < 0.24 and ghost_cd <= 0.0:
				ghost_cd = 0.055
				event.emit("afterimage")
			if clock >= 0.36:
				if retaliation and active:
					retaliation=false
					face(diff,TAU)
					start("slide")
				else:start("idle")
	elif action=="block":
		velocity=-aim*1.8*(1.0-smoothstep(.0,.24,clock))
		if repel>0.:
			velocity=-aim*4.2*smoothstep(0.,.19,repel)
			repel=maxf(0.,repel-dt)
		if clock>=.26:start("guard" if boss and guard_window>0. and wait>0. else "idle")
	elif action == "hit":
		velocity = -aim * 1.6*(1.0-smoothstep(.08,.24,clock))
		if clock >= 0.24 and staggered<=0:
			start("idle")
	elif action != "death" and active:
		var sprint := not boss and not held and wish.length_squared()>.01 and Input.is_action_pressed("run")
		if boss or held or (locked and not sprint):
			face(diff,dt*(9.0 if boss else 16.0))
		elif wish.length_squared()>.01:
			face(wish,dt*18.0)
		var previous:=action
		action = "idle"
		if boss:
			if meteor_wait<=0 and wait<=0:
				meteor_wait=4.8 if hp<=maximum*.5 else 6.4
				start("meteor")
			elif previous=="guard" and wait>0:
				action="guard"
			elif wait<=0 and distance>2.85 and distance<5.35 and player and player.has_animation("slide") and (hp<=maximum*.5 or count%2==1):
				count += 1
				start("slide")
			elif distance > 2.18:
				action = "run" if distance>(3.25 if previous=="run" else 4.15) else "walk"
				velocity = aim * (6.4 if action=="run" else (2.75 if hp > 108 else 3.25))
			elif wait <= 0:
				count += 1
				if hp<=maximum*.5 and count%3==2:
					start("eclipse")
				else:
					start("smash" if count%3 == 0 else "sweep")
		elif queued == "dodge" and cooldown <= 0:
			heading = wish if wish.length() > 0 else -aim
			cooldown = 0.62
			start("dodge")
		elif queued in ["light","heavy","solar","rain"] and can_cast(queued):
			cast(queued)
		elif held or wish.length_squared()>.001:
			action="guard" if held else ("run" if sprint else "walk")
			var lateral:=absf(wish.dot(basis.x)) if locked or held else 0.0
			var pace:=1.38 if held else 3.15
			var run_spd := 24.0 if not boss else 6.4
			velocity=wish*(run_spd if sprint else pace*(1.0-.22*lateral))
	elif hp > 0:
		action = "idle"
	if not boss and action == "run" and velocity.length() > 5.0:
		if run_spark_cd <= 0.0:
			run_spark_cd = 0.115
			event.emit("run_lightning")
	else:
		last_run_bolt_pos = Vector3.ZERO
	if action in DRIVE and active:
		var is_run := action == "run"
		if is_run and not boss and pivot<=0. and momentum.length()>8. and momentum.normalized().dot(wish)<-.79:
			pivot=.18
			pivot_sign=1. if momentum.cross(wish).y>=0. else -1.
			event.emit("pivot")
		var slowing := velocity.length_squared() < momentum.length_squared()
		var accel := (22.0 if slowing else 17.5) if is_run else (30.0 if slowing else 24.0)
		if pivot>0.:accel=184.
		momentum=momentum.move_toward(velocity,dt*accel)
		velocity=momentum
	else:
		momentum=Vector3.ZERO
	var before_move:=position
	velocity *= dt*Engine.physics_ticks_per_second
	move_and_slide()
	position = position.limit_length(8.1)
	var actual:Vector3=(position-before_move)/maxf(dt,.0001)
	animate(dt,actual)

# Correção de fase do mocap sem deslocar os avisos, as janelas de defesa ou o dano.
# Valores em segundos. A curva começa e termina sem alterar a velocidade.
const PHASE_SHIFT = {
	"light":-.007, "finish":-.016, "light4":-.016, "light5":.024, "light6":-.016,
	"heavy2":.049, "dash_slash":-.016, "sweep":.026, "smash":-.078,
	"igris_slash2":.032, "igris_slash3":.067, "slide":-.068
}

func phase_bias(time:float) -> float:
	var spec:Array=MOVES[action]
	var hit:float=spec[1]
	var envelope:=smoothstep(0.,hit,time) * (1.-smoothstep(hit,spec[0],time))
	return PHASE_SHIFT[action] * envelope

var fabric_pose:={}
func suspended(dt:float):
	if not rig:return
	for id in fabric_pose:rig.set_bone_pose_rotation(id,fabric_pose[id])
	cloth_sim.update(dt,rig,basis,Vector3.ZERO,0.,"suspended",eclipse_phase)

func animate(dt:=0.0,actual:=Vector3.ZERO):
	if mannequin:
		mannequin.rotation.y = sin(clock*7)*1.3 if MOVES.has(action) else 0.0
		mannequin.rotation.z = -1.55 if hp <= 0 else 0.0
	if not player: return
	if is_instance_valid(anim_ctrl) and anim_ctrl.active_ready:
		var lv := basis.inverse() * actual
		var max_w := 1.38 if action=="guard" else (2.75 if boss else 3.15)
		var max_r := 6.4 if boss else 24.0
		var pose_dt:=dt
		if not boss and action=="run" and not humanoid_mode and player.has_animation("run"):
			pose_dt*=player.get_animation("run").length*clampf(actual.length()/7.6,1.55,2.85)
		if not humanoid_mode and PHASE_SHIFT.has(action):
			pose_dt+=phase_bias(clock)-phase_bias(clock-dt)
		if boss and staggered>0 and action=="hit" and clock>.10:
			pose_dt*=.065 if staggered>.17 else .75
		var rm: Vector3 = anim_ctrl.step_humanoid(pose_dt, action, dash_clip, lv, max_w, max_r, action_serial)
		if rm.length_squared() > 0.000001 and MOVES.has(action):
			var world_rm := basis * Vector3(rm.x, 0.0, rm.z)
			position = (position + world_rm).limit_length(8.1)
		var yaw_v := angle_difference(prev_yaw, rotation.y) / maxf(dt, 0.001)
		prev_yaw = rotation.y
		if rig:
			if not humanoid_mode and action=="smash":
				# Baixa o punho durante o contato, no espaço do esqueleto.
				var palm:=rig.find_bone("HandR")
				if palm>=0:
					var grip:=rig.get_bone_global_pose(palm)
					var arc:=smoothstep(.38,.60,clock)*(1.-smoothstep(.65,.86,clock))
					grip.basis=Basis(Vector3.RIGHT,-.49*arc)*grip.basis
					rig.set_bone_global_pose(palm,grip)
			if not humanoid_mode and boss:
				if staggered>0. and action=="hit":
					# A queda do tórax acompanha o fôlego, mesmo quando outro golpe reinicia o recuo.
					var slump := smoothstep(0.,.27,1.65-staggered)*smoothstep(0.,.32,staggered)
					var breath := .025*sin(staggered*8.5)
					for bone in ["Chest","Head"]:
						var id:=rig.find_bone(bone)
						if id>=0:
							var tilt:float = (-.29+breath) if bone=="Chest" else -.18
							rig.set_bone_pose_rotation(id,Quaternion(Vector3.RIGHT,tilt*slump)*rig.get_bone_pose_rotation(id))
			if not humanoid_mode: polish.update(self,rig,dt,actual)
			for chain in cloth_sim.chains:
				for node in chain.nodes:fabric_pose[node.id]=rig.get_bone_pose_rotation(node.id)
			cloth_sim.update(dt, rig, basis, actual, yaw_v, action, eclipse_phase)
			if not humanoid_mode and not boss: polish.sprint_pose(self,rig,dt,actual)
			if not humanoid_mode and not boss:polish.finish_pose(self,rig,dt)
		var flow_h := clampf(0.32 + actual.length() * 0.14 + absf(yaw_v) * 0.06 + eclipse_phase * 0.35, 0.25, 1.45)
		for sm in skin_mats:
			if sm.shader == preload("res://scripts/paint.gdshader"):
				sm.set_shader_parameter("cloth_flow", flow_h)
		# Mantem last_clip e stride sincronizados com a direcao logica (passos + testes).
		var gait_h: bool = action in DRIVE and actual.length_squared() > 0.12
		if gait_h:
			var rel_h: Vector3 = basis.inverse() * actual.normalized()
			var ang_h := atan2(rel_h.x, -rel_h.z)
			var old_h := STEPS.find(step_key) * PI / 4.0
			if absf(angle_difference(old_h, ang_h)) > 0.47:
				step_key = STEPS[posmod(roundi(ang_h / (PI / 4.0)), 8)]
			last_clip = "run" if action == "run" else (("guard_" if action == "guard" else "") + step_key)
			var cycle_key:String = anim_ctrl.resolved_clips.get(last_clip,last_clip)
			var duration:float = player.get_animation(cycle_key).length if player.has_animation(cycle_key) else .84
			var step_rate := 1. / maxf(.38,duration)
			stride = fposmod(stride + dt * step_rate, 1.0) if humanoid_mode else polish.phase
			var part_h := floori(stride * 2.0)
			if step_phase != part_h:
				step_phase = part_h
				event.emit("step")
		else:
			step_phase = -1
			stride = 0.0
			last_clip = dash_clip if action == "dodge" else ("idle" if action in ["walk", "run"] else action)
		return
	var clip := dash_clip if action=="dodge" else action
	var gait:bool=action in DRIVE and actual.length_squared()>.12
	var speed:=1.0
	if gait:
		var rel:Vector3=basis.inverse()*actual.normalized()
		var angle:=atan2(rel.x,-rel.z)
		var old_angle:=STEPS.find(step_key)*PI/4.
		# Margem angular evita a alternância de dois passos na fronteira.
		if absf(angle_difference(old_angle,angle))>.47:
			step_key=STEPS[posmod(roundi(angle/(PI/4.)),8)]
		var pace:=1.15 if action=="guard" else (1.72 if boss else 2.55)
		pace*=1.0-.27*absf(rel.x)
		clip=("guard_" if action=="guard" else "")+step_key
		if action=="run":
			clip="run"
			pace=4.15 if boss else 5.65
		speed=clampf(actual.length()/pace,.35,1.32)
	elif action in ["walk","run"]:
		clip="idle"
	if not player.has_animation(clip): return
	var length:=player.get_animation(clip).length
	if MOVES.has(action): speed=length/MOVES[action][0]
	if last_clip!=clip:
		var blend:=.15 if action in DRIVE else (.11 if boss else .066)
		if action=="guard": blend=.105
		if action=="dodge": blend=.075
		if action in ["block","hit"]: blend=.046
		if last_clip=="": blend=0
		player.play(clip,blend)
		# Preserva a fase do pé de apoio ao mudar direção, velocidade ou guarda.
		if gait: player.seek(stride*length,true)
		elif clock>dt and action not in DRIVE: player.seek(minf(clock*speed,length),true)
		last_clip=clip
	player.advance(dt*speed)
	var yaw_vel := angle_difference(prev_yaw, rotation.y) / maxf(dt, 0.001)
	prev_yaw = rotation.y
	if rig:
		cloth_sim.update(dt, rig, basis, actual, yaw_vel, action, eclipse_phase)
	var flow := clampf(0.32 + actual.length() * 0.14 + absf(yaw_vel) * 0.06 + eclipse_phase * 0.35, 0.25, 1.45)
	for sm in skin_mats:
		sm.set_shader_parameter("cloth_flow", flow)
	if gait:
		stride=fposmod(player.current_animation_position/length,1.0)
		var part:=floori(stride*2)
		if step_phase!=part:
			step_phase=part
			event.emit("step")
	else:
		step_phase=-1
		stride=0.
