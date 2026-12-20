extends Node3D
const Opt=preload("res://scripts/options.gd")

# Cena contemplativa de entrada ao Templo: Cha sobe a montanha chinesa ao por do sol,
# acompanhada ao longe pela Carpa Espiritual ecoante, ate atravessar o Portal do Cume para o Duelo.

const Fighter = preload("res://scenes/fighter.tscn")
const WorldScript = preload("res://scripts/mountain_world.gd")

var world: Node3D
var hero: CharacterBody3D
var camera := Camera3D.new()
var hud_layer := CanvasLayer.new()
var hud_ctrl := Control.new()
var fade_rect := ColorRect.new()

var yaw := 0.16
var pitch := 0.18
var intro := 0.0
var travel_cam := 0.
var scenic_cam := false
var paused := false
var menu_open:=false
var transitioning := false
var arrival:Tween
var progress := 0.0
var title_alpha := 1.0
var run_trail_cd := 0.0
var last_trail_pos := Vector3.ZERO
var serif := SystemFont.new()
var sans := SystemFont.new()

func _ready():
	Opt.graphics(get_viewport())
	serif.font_names = PackedStringArray(["Georgia", "DejaVu Serif", "serif"])
	sans.font_names = PackedStringArray(["Segoe UI", "DejaVu Sans"])

	world = WorldScript.new()
	add_child(world)

	add_child(camera)
	camera.fov = 52.0
	camera.far = 380.0

	hero = Fighter.instantiate()
	add_child(hero)
	hero.setup(false, false)
	hero.polish.terrain=world
	hero.event.connect(func(kind:String):
		if kind=="step" and not transitioning: world.mix.foot(hero)
	)
	hero.locked = false
	var start_p: Vector3 = world.sample_path(0.025)
	hero.position = start_p + Vector3.UP * 0.08
	var start_t: Vector3 = world.path_tangent(0.025)
	hero.rotation.y = atan2(-start_t.x, -start_t.z)
	yaw = hero.rotation.y + 0.12

	# HUD minimalista poetica + fade dourado de transicao para o duelo
	add_child(hud_layer)
	hud_layer.layer = 10
	hud_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_ctrl.draw.connect(_draw_hud)
	hud_layer.add_child(hud_ctrl)

	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.color = Color(0.05, 0.04, 0.08, 1.0)
	hud_layer.add_child(fade_rect)
	arrival=create_tween()
	arrival.tween_property(fade_rect, "color:a", 0.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_update_camera(0.0)
	if Opt.welcome and DisplayServer.get_name()!="headless" and self==get_tree().current_scene:
		Opt.welcome=false
		menu_open=true
		hud_layer.hide()
		hero.hide()
		add_child(preload("res://scripts/title.gd").new())
	else:
		if not OS.has_feature("web"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e):
	if menu_open:return
	if transitioning:
		return
	if e is InputEventMouseButton and e.pressed and not paused and OS.has_feature("web"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if e is InputEventMouseMotion and not paused:
		yaw -= Opt.sensitivity*e.relative.x * 0.0036
		pitch = clampf(pitch + Opt.sensitivity*e.relative.y * 0.0028, -0.22, 0.72)
	if e is InputEventKey and e.pressed:
		if e.keycode == KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif e.keycode == KEY_C:
			scenic_cam = not scenic_cam
		elif e.keycode == KEY_Q:
			world.trigger_koi_pulse()
		elif e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER:
			_enter_temple()
		elif e.keycode == KEY_F10 and paused:
			world.stop_audio()
			get_tree().quit()

func _enter_temple():
	if transitioning:
		return
	transitioning = true
	hero.velocity=Vector3.ZERO
	hero.action="idle"
	if arrival: arrival.kill()
	world.mix.pass_music()
	fade_rect.color=Color(1.,.89,.67,fade_rect.color.a)
	var tw:=create_tween()
	tw.set_parallel(true)
	tw.tween_property(world.gate_light,"light_energy",115.,.54).set_trans(Tween.TRANS_SINE)
	tw.tween_property(fade_rect,"color",Color(1.,.975,.87,1.),.78).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_interval(.18)
	tw.chain().tween_callback(func(): get_tree().change_scene_to_file("res://scenes/duel.tscn"))

func _estimate_progress(pos: Vector3) -> float:
	var best_u := progress
	var best_d := INF
	var lo := maxf(0.0, progress - 0.14)
	var hi := minf(1.0, progress + 0.14)
	for i in 29:
		var u := lerpf(lo, hi, float(i) / 28.0)
		var sp: Vector3 = world.sample_path(u)
		var d := pos.distance_squared_to(sp)
		if d < best_d:
			best_d = d
			best_u = u
	return best_u

func _physics_process(dt: float):
	if menu_open:return
	if transitioning:
		hero.animate(dt,Vector3.ZERO)
		world.update_world(dt,progress)
		return
	if Input.is_action_just_pressed("pause_duel") and not transitioning:
		paused = not paused
		world.mix.pause(paused)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if paused:
		hud_ctrl.queue_redraw()
		return

	intro += dt
	title_alpha = clampf(1.0 - smoothstep(4.2, 7.2, intro), 0.0, 1.0)

	var axes := Input.get_vector("left", "right", "forward", "back")
	var wish := Vector3(axes.x, 0.0, axes.y).rotated(Vector3.UP, yaw)
	if wish.length_squared()>.01 or travel_cam>0.: travel_cam=minf(1.,travel_cam+dt*1.65)
	var sprint := wish.length_squared() > 0.01 and Input.is_action_pressed("run")
	var speed := 22.4 if sprint else 3.05

	var before := hero.position
	if wish.length_squared() > 0.001 and not transitioning:
		hero.action = "run" if sprint else "walk"
		hero.face(wish, dt * 11.0)
		var last:=Vector3(hero.velocity.x,0.,hero.velocity.z)
		hero.pivot=maxf(0.,hero.pivot-dt)
		if sprint and last.length()>8. and last.normalized().dot(wish)<-.79 and hero.pivot<=0.:
			hero.pivot=.18
			hero.pivot_sign=1. if last.cross(wish).y>=0. else -1.
			hero.cloth_sim.impulse(Vector3(hero.pivot_sign*.6,.4,.8))
			world.skid(hero.position)
		var horiz := wish * speed
		hero.velocity.x = lerpf(hero.velocity.x, horiz.x, 1.0 - exp(-dt * 12.0))
		hero.velocity.z = lerpf(hero.velocity.z, horiz.z, 1.0 - exp(-dt * 12.0))
	else:
		hero.pivot=0.
		hero.action = "idle"
		hero.velocity.x = lerpf(hero.velocity.x, 0.0, 1.0 - exp(-dt * 12.0))
		hero.velocity.z = lerpf(hero.velocity.z, 0.0, 1.0 - exp(-dt * 12.0))

	# Gravidade suave + snap continuo na rampa esculpida
	hero.velocity.y = -0.25 if hero.is_on_floor() else maxf(hero.velocity.y - 22.0 * dt, -18.0)
	hero.floor_max_angle = deg_to_rad(52.0)
	hero.floor_snap_length = 0.45
	hero.move_and_slide()
	# Plano do último degrau acessível na base. A escada inferior é cenográfica.
	var start:Vector3=world.sample_path(0.)
	var axis:Vector3=world.path_tangent(0.).slide(Vector3.UP).normalized()
	var along:float=(hero.position-start).dot(axis)
	if along<.52:
		hero.position+=axis*(.52-along)
		hero.velocity=hero.velocity.slide(axis)
	var gate_distance:float=hero.position.z-world.gate_pos.z
	world.gate_light.light_energy=7.2+32.*(1.-smoothstep(3.,10.,gate_distance))
	if gate_distance<3.35 and hero.position.y>21.:
		_enter_temple()
		return

	# Protecao caso caia fora dos limites: retorna suavemente ao caminho
	progress = _estimate_progress(hero.position)
	var ideal: Vector3 = world.sample_path(progress)
	if hero.position.y < ideal.y - 3.5:
		hero.position = ideal + Vector3.UP * 0.15
		hero.velocity = Vector3.ZERO

	var actual := (hero.position - before) / maxf(dt, 0.001)
	hero.eclipse_phase = 0.25 # brisa suave de montanha no casaco
	hero.animate(dt, Vector3(actual.x, 0.0, actual.z))
	run_trail_cd = maxf(0.0, run_trail_cd - dt)
	if hero.action == "run" and Vector2(actual.x, actual.z).length() > 5.5:
		if run_trail_cd <= 0.0:
			run_trail_cd = 0.068
			_spawn_run_lightning(hero.position)
	else:
		last_trail_pos = Vector3.ZERO

	world.update_world(dt, progress)
	_update_camera(dt)

	# Chegou ao Portal do Cume -> entra no Templo (Duelo contra Igris)!
	if not transitioning and hero.position.distance_to(world.gate_pos) < 3.6:
		_enter_temple()

	hud_ctrl.queue_redraw()

func _spawn_run_lightning(_pos: Vector3):
	if DisplayServer.get_name() == "headless" or not is_instance_valid(hero) or not is_instance_valid(hero.rig):
		return
	var parent_node: Node = hero.get_node_or_null("Visual")
	if not parent_node:
		return
	for geo in parent_node.find_children("*", "MeshInstance3D", true, false):
		if not geo is MeshInstance3D or geo.mesh == null or geo.skin == null:
			continue
		if geo.skeleton.is_empty() or geo.get_node_or_null(geo.skeleton) == null:
			continue
		var baked: ArrayMesh = geo.bake_mesh_from_current_skeleton_pose()
		if baked == null or baked.get_surface_count() == 0:
			continue
		var clone := MeshInstance3D.new()
		clone.mesh = baked
		clone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/lightning_clone.gdshader")
		mat.set_shader_parameter("electric_color", Color("ffd04a"))
		mat.set_shader_parameter("accent_color", Color("fff4b8"))
		mat.set_shader_parameter("opacity", 0.72)
		mat.set_shader_parameter("seed", randf() * 100.0)
		clone.material_override = mat
		add_child(clone)
		clone.global_transform = geo.global_transform
		var tw := clone.create_tween()
		tw.tween_method(func(x): mat.set_shader_parameter("opacity", x), 0.72, 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(clone.queue_free)

func _update_camera(dt: float):
	var back := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := Vector3(back.z, 0.0, -back.x)
	var dist := 6.6 if scenic_cam else 4.35
	var center := hero.position + Vector3.UP * (1.85 if scenic_cam else 1.42)
	var target_pos := center + back * (dist * cos(pitch)) + right * (0.95 if not scenic_cam else 1.65) + Vector3.UP * (dist * sin(pitch))
	var target_look := center - back * 4.5 + Vector3.UP * ((0.55 if scenic_cam else 0.15) - 2.85*maxf(0.,pitch-.18))
	if intro < 3.4:
		var f := (1.0 - smoothstep(0.0, 3.4, intro))*(1.-smoothstep(0.,1.,travel_cam))
		var open_pos := hero.position + Vector3(-5.5, 4.2, 8.8)
		var mid_p: Vector3 = world.sample_path(0.50)
		var open_look: Vector3 = mid_p + Vector3(4.5, 6.0, -6.0)
		target_pos = target_pos.lerp(open_pos, f)
		target_look = target_look.lerp(open_look, f*f)
	camera.position = target_pos if dt <= 0.0 else camera.position.lerp(target_pos, 1.0 - exp(-dt * 8.0))
	camera.position=preload("res://scripts/camera_guard.gd").resolve(camera,center,camera.position)
	camera.look_at(target_look, Vector3.UP)

func _label(pos: Vector2, txt: String, sz: int, col: Color, is_serif := false):
	var f: Font = serif if is_serif else sans
	var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	pos.x -= w * 0.5
	hud_ctrl.draw_string_outline(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 5, Color(0.04, 0.03, 0.06, col.a * 0.72))
	hud_ctrl.draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

func _draw_hud():
	if title_alpha > 0.01:
		_label(Vector2(640, 145), "C A M I N H O   D O   T E M P L O", 34, Color(1.0, 0.90, 0.68, title_alpha), true)
		_label(Vector2(640, 184), "V I G Í L I A   D O   E C L I P S E", 15, Color(0.95, 0.82, 0.65, title_alpha * 0.85), false)
	if paused:
		hud_ctrl.draw_rect(Rect2(0, 0, 1280, 720), Color(0.03, 0.02, 0.06, 0.58))
		_label(Vector2(640, 340), "PAUSA", 48, Color("f5ce89"), true)
		_label(Vector2(640, 433), world.mix.settings_line(), 18, Color("f5ce89"))
		_label(Vector2(640, 390), "P / Esc   Continuar     •     Enter   Ir ao Duelo     •     F10   Sair", 19, Color("fff2d8"))
	else:
		var prompt_a := 0.82
		_label(Vector2(640, 692), "WASD  Caminhar    •    Shift  Correr    •    Mouse  Observar    •    C  Câmera Panorâmica    •    Q  Chamar a Carpa    •    Enter  Entrar no Templo", 15, Color(1.0, 0.95, 0.86, prompt_a))
