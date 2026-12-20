extends SceneTree

# Transfere o mocap do Mixamo (animations/cha e animations/igris) para os esqueletos
# originais de Cha.glb e Igris.glb e grava animations/mocap/<nome>.res.
# Uso: Godot_console.exe --headless --path . --script res://tools/bake_mocap.gd

const Fighter = preload("res://scripts/fighter.gd")
const FPS := 30.0

# osso do jogo: [osso Mixamo, filho no jogo, filho no Mixamo] (os filhos alinham a pose de descanso)
const MAP := {
	"Hips": ["Hips", "", ""], "Spine": ["Spine", "", ""], "Chest": ["Spine2", "", ""], "Head": ["Head", "", ""],
	"ArmR": ["RightArm", "ElbowR", "RightForeArm"], "ElbowR": ["RightForeArm", "HandR", "RightHand"], "HandR": ["RightHand", "", ""],
	"ArmL": ["LeftArm", "ElbowL", "LeftForeArm"], "ElbowL": ["LeftForeArm", "HandL", "LeftHand"], "HandL": ["LeftHand", "", ""],
	"ThighR": ["RightUpLeg", "KneeR", "RightLeg"], "KneeR": ["RightLeg", "FootR", "RightFoot"], "FootR": ["RightFoot", "", ""],
	"ThighL": ["LeftUpLeg", "KneeL", "LeftLeg"], "KneeL": ["LeftLeg", "FootL", "LeftFoot"], "FootL": ["LeftFoot", "", ""]
}
const LOWER := ["Hips", "ThighR", "KneeR", "FootR", "ThighL", "KneeL", "FootL"]

# golpe do jogo: lista de arquivos por prioridade (clipes Ninja/Katana/Esquiva ganham prioridade automaticamente se existirem na pasta).
const CHA := {
	"idle": ["sword and shield idle (3)"],
	"guard": ["katana guard", "sword and shield block idle"],
	"run": ["fast run"],
	"dodge": ["standing dive forward", "sprinting forward roll", "dodge forward"],
	"dodge_back": ["standing dodge backward", "dodge back", "backflip"],
	"dodge_left": ["standing dodge left", "dodge left"],
	"dodge_right": ["standing dodge right", "dodge right"],
	# Combo basico de 6 golpes velozes e diferenciados!
	"light": ["katana slash", "sword and shield slash"],
	"light2": ["katana slash (2)", "sword and shield slash (2)"],
	"finish": ["sword and shield slash (3)", "sword and shield attack"],
	"light4": ["sword and shield slash (5)", "sword and shield attack (2)"],
	"light5": ["great sword slash", "sword and shield attack"],
	"light6": ["great sword high spin attack", "katana spin"],
	# Combo forte de 3 golpes com Raio crescente!
	"heavy": ["sword and shield attack (3)", "katana jump attack"],
	"heavy2": ["great sword slash (2)", "sword and shield attack (2)"],
	"heavy3": ["sword and shield attack (4)", "great sword high spin attack"],
	"phantom": ["sword and shield slash (4)", "katana combo"],
	"dash_slash": ["sword and shield attack (2)", "katana dash"],
	"solar": ["sword and shield casting"],
	"rain": ["sword and shield casting (2)"],
	"block": ["sword and shield block (2)"],
	"hit": ["sword and shield impact (3)"],
	"death": ["sword and shield death"]
}
const IGRIS := {
	"awaken": ["great sword power up"],
	"idle": ["great sword idle (4)"], "guard": ["great sword blocking (2)"],
	"run": ["great sword run"],
	"sweep": ["great sword slash"],
	"igris_slash2": ["great sword slash (2)", "great sword attack"],
	"igris_slash3": ["great sword slash (3)", "great sword slash (4)"],
	"smash": ["great sword jump attack"],
	"eclipse": ["great sword high spin attack"],
	"slide": ["great sword slide attack"],
	"meteor": ["great sword slash (5)", "great sword attack"],
	"block": ["great sword impact (4)"], "hit": ["great sword impact (3)"], "death": ["two handed sword death"]
}

var flip := Basis(Vector3.UP, PI)

func _initialize():
	if "--awaken-only" in OS.get_cmdline_user_args():
		var lib:AnimationLibrary=load("res://animations/mocap/igris.res")
		var model:Node=load("res://models/Igris.glb").instantiate()
		var sk:Skeleton3D=model.find_child("Skeleton3D",true,false)
		var src:=load_source("igris",IGRIS.awaken[0])
		var anim:=retarget(sk,src,[[0.,0.],[1.13,peak_time(src,.22,.78)],[2.65,src.anim.length]],lib.get_animation("idle"),lib.get_animation("idle"),false,"awaken",false)
		if lib.has_animation("awaken"):lib.remove_animation("awaken")
		lib.add_animation("awaken",anim)
		print("AWAKEN ",anim.length," save ",ResourceSaver.save(lib,"res://animations/mocap/igris.res",ResourceSaver.FLAG_COMPRESS))
		src.scene.free()
		model.free()
		quit()
		return
	DirAccess.make_dir_recursive_absolute("res://animations/mocap")
	bake("Cha", "cha", CHA, ["sword and shield walk", "sword and shield walk (2)", "sword and shield strafe", "sword and shield strafe (2)", "sword and shield strafe (3)", "sword and shield strafe (4)"], 3.15, 6.85)
	bake("Igris", "igris", IGRIS, ["great sword walk", "great sword walk (2)", "great sword strafe", "great sword strafe (2)", "great sword strafe (3)", "great sword strafe (4)"], 2.75, 6.4)
	quit()

func load_source(folder: String, file: String) -> Dictionary:
	var path := "res://animations/%s/%s.fbx" % [folder, file]
	if not ResourceLoader.exists(path):
		push_warning("sem arquivo: " + path)
		return {}
	var scene: Node = load(path).instantiate()
	var sk: Skeleton3D = scene.find_child("Skeleton3D", true, false)
	var ap: AnimationPlayer = scene.find_child("AnimationPlayer", true, false)
	var anim: Animation = ap.get_animation(ap.get_animation_list()[0])
	# Transformacao do esqueleto ate a raiz da cena (pacotes Z-up trazem um no Armature girado).
	var xf := Transform3D.IDENTITY
	var node: Node = sk
	while node != scene:
		xf = (node as Node3D).transform * xf
		node = node.get_parent()
	var tracks := {}
	for t in anim.get_track_count():
		var bone := str(anim.track_get_path(t)).get_slice(":", 1)
		var id := sk.find_bone(bone)
		if id < 0: continue
		if not tracks.has(id): tracks[id] = {}
		tracks[id][anim.track_get_type(t)] = t
	return {"scene": scene, "sk": sk, "anim": anim, "xf": xf, "tracks": tracks}

func src_id(src: Dictionary, bone: String) -> int:
	return src.sk.find_bone("mixamorig_" + bone)

# Pose global (no espaco da cena) de um osso da fonte no instante t.
func src_pose(src: Dictionary, id: int, t: float) -> Transform3D:
	var sk: Skeleton3D = src.sk
	var chain := Transform3D.IDENTITY
	var i := id
	while i >= 0:
		var local: Transform3D = sk.get_bone_rest(i)
		var tr: Dictionary = src.tracks.get(i, {})
		var pos := local.origin
		var rot := local.basis.get_rotation_quaternion()
		if tr.has(Animation.TYPE_POSITION_3D): pos = src.anim.position_track_interpolate(tr[Animation.TYPE_POSITION_3D], t)
		if tr.has(Animation.TYPE_ROTATION_3D): rot = src.anim.rotation_track_interpolate(tr[Animation.TYPE_ROTATION_3D], t)
		chain = Transform3D(Basis(rot).scaled(local.basis.get_scale()), pos) * chain
		i = sk.get_bone_parent(i)
	return src.xf * chain

func src_rest(src: Dictionary, id: int) -> Transform3D:
	return src.xf * src.sk.get_bone_global_rest(id)

# Instante de maior velocidade da mao da espada = impacto do golpe.
func peak_time(src: Dictionary, min_frac := 0.12, max_frac := 0.88) -> float:
	var hand := src_id(src, "RightHand")
	var hips := src_id(src, "Hips")
	var best := 0.0
	var start_t: float = maxf(1.0 / FPS, src.anim.length * min_frac)
	var end_t: float = maxf(start_t + 1.0 / FPS, src.anim.length * max_frac)
	var best_t: float = (start_t + end_t) * 0.5
	var step := 1.0 / FPS
	var t := start_t
	while t <= end_t:
		var a := src_pose(src, hand, t - step).origin - src_pose(src, hips, t - step).origin
		var b := src_pose(src, hand, t).origin - src_pose(src, hips, t).origin
		if a.distance_to(b) > best:
			best = a.distance_to(b)
			best_t = t
		t += step
	return best_t

func drift(src: Dictionary) -> Vector3:
	var hips := src_id(src, "Hips")
	return flip * (src_pose(src, hips, src.anim.length).origin - src_pose(src, hips, 0.0).origin)

# keys: lista de [tempo_saida, tempo_fonte] com curva nao-linear estilo sakuga anime!
# Em ataques: antecipacao comprimida -> aceleracao relampago no golpe -> hold/follow-through expressivo.
func warp(keys: Array, t: float, style := "linear") -> float:
	for i in range(1, keys.size()):
		if t <= keys[i][0]:
			var u := clampf(inverse_lerp(keys[i - 1][0], keys[i][0], t), 0.0, 1.0)
			if style == "anime_attack" and keys.size() == 3:
				if i == 1:
					# Antecipacao tensa seguida de explosao subita no impacto!
					u = pow(u, 1.48)
				else:
					# Follow-through rapido com breve sustentacao estilizada da pose final
					u = 1.0 - pow(1.0 - u, 1.92)
			elif style == "anime_dodge":
				# Impulso explosivo na saida da esquiva + aterrissagem firme
				u = 1.0 - pow(1.0 - u, 1.55)
			return lerpf(keys[i - 1][1], keys[i][1], u)
	return keys[-1][1]

# Refinamentos aditivos estilo combate anime (silhueta mais agressiva, limpeza do braco de escudo e velocidade Solo Leveling).
func anime_refine(bone: String, local: Quaternion, f: float, clip: String, is_cha: bool) -> Quaternion:
	var env := sin(f * PI)
	if not is_cha:
		# Igris Solo Leveling: postura agressiva inclinada e giro cortante nos golpes de espada
		if clip == "run":
			if bone == "Spine":
				return (local * Quaternion.from_euler(Vector3(deg_to_rad(-8.0), 0.0, 0.0))).normalized()
			elif bone == "Chest":
				return (local * Quaternion.from_euler(Vector3(deg_to_rad(-6.0), 0.0, 0.0))).normalized()
		elif Fighter.MOVES.has(clip):
			var sign_i := -1.0 if clip in ["igris_slash2", "eclipse"] else 1.0
			if bone == "Spine":
				return (local * Quaternion.from_euler(Vector3(deg_to_rad(-11.0 * env), deg_to_rad(14.0 * sign_i * env), 0.0))).normalized()
			elif bone == "Chest":
				return (local * Quaternion.from_euler(Vector3(deg_to_rad(-9.0 * env), deg_to_rad(16.0 * sign_i * env), 0.0))).normalized()
		return local
	if clip == "run":
		# Corrida ninja/anime inclinada para frente com a espada recuada atras do quadril
		if bone == "Spine":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-9.0), 0.0, 0.0))).normalized()
		elif bone == "Chest":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-8.0), deg_to_rad(5.0), 0.0))).normalized()
		elif bone == "Head":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(14.0), 0.0, 0.0))).normalized()
		elif bone == "ArmR":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-34.0), deg_to_rad(-16.0), deg_to_rad(14.0)))).normalized()
		elif bone == "ElbowR":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-18.0), 0.0, 0.0))).normalized()
		elif bone == "Blade":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-22.0), deg_to_rad(-38.0), 0.0))).normalized()
	elif clip.begins_with("dodge"):
		if bone == "Spine":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-14.0 * env), 0.0, 0.0))).normalized()
		elif bone == "ArmR":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-24.0 * env), deg_to_rad(-18.0 * env), deg_to_rad(16.0 * env)))).normalized()
	elif Fighter.MOVES.has(clip) and clip not in ["solar", "rain"]:
		var is_heavy := clip in ["heavy", "heavy2", "heavy3", "light6"]
		var boost := 1.35 if is_heavy else 1.0
		var twist_sign := -1.0 if clip in ["light2", "light5", "heavy2"] else 1.0
		if bone == "Spine":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-10.0 * env * boost), deg_to_rad(14.0 * twist_sign * env * boost), 0.0))).normalized()
		elif bone == "Chest":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-8.0 * env * boost), deg_to_rad(18.0 * twist_sign * env * boost), deg_to_rad(6.0 * twist_sign * env)))).normalized()
		elif bone == "ArmL":
			# Relaxa a pose de "escudo invisivel" do pacote Mixamo em um contrapeso elegante de espadachim anime!
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-18.0 * env), deg_to_rad(-14.0), deg_to_rad(-22.0 * (0.4 + 0.6 * env))))).normalized()
		elif bone == "ElbowL":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(-24.0), 0.0, 0.0))).normalized()
		elif bone == "Blade":
			return (local * Quaternion.from_euler(Vector3(deg_to_rad(10.0 * env), deg_to_rad(16.0 * twist_sign * env), 0.0))).normalized()
	return local

func retarget(tsk: Skeleton3D, src: Dictionary, keys: Array, base: Animation, idle: Animation, keep_drift: bool, clip_name := "", is_cha := false) -> Animation:
	var out := Animation.new()
	var length: float = keys[-1][0]
	out.length = length
	var warp_style := "linear"
	if Fighter.MOVES.has(clip_name) and clip_name not in ["solar", "rain"]:
		warp_style = "anime_attack"
	elif clip_name.begins_with("dodge"):
		warp_style = "anime_dodge"
	var rot_tracks := {}
	var align := {}
	for i in tsk.get_bone_count():
		var bone := tsk.get_bone_name(i)
		var rt := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(rt, "Skeleton3D:" + bone)
		rot_tracks[i] = rt
		var a := Quaternion.IDENTITY
		if MAP.has(bone) and MAP[bone][1] != "":
			var tdir := (tsk.get_bone_global_rest(tsk.find_bone(MAP[bone][1])).origin - tsk.get_bone_global_rest(i).origin).normalized()
			var sdir := (flip * (src_rest(src, src_id(src, MAP[bone][2])).origin - src_rest(src, src_id(src, MAP[bone][0])).origin)).normalized()
			a = Quaternion(tdir, sdir)
		elif bone.begins_with("Hand"):
			a = align.get(tsk.get_bone_parent(i), Quaternion.IDENTITY)
		align[i] = a
	var hips := tsk.find_bone("Hips")
	var pos_track := out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(pos_track, "Skeleton3D:Hips")
	var ships := src_id(src, "Hips")
	var rest_pos := src_rest(src, ships).origin
	var ratio: float = tsk.get_bone_global_rest(hips).origin.y / rest_pos.y
	var first := src_pose(src, ships, keys[0][1]).origin
	var last := src_pose(src, ships, keys[-1][1]).origin
	var frames := maxi(2, ceili(length * 60.0))
	for f in frames + 1:
		var frac := float(f) / float(frames)
		var time := length * frac
		var st := warp(keys, time, warp_style)
		var globals := {}
		var delta_hand := Quaternion.IDENTITY
		for i in tsk.get_bone_count():
			var bone := tsk.get_bone_name(i)
			var parent := tsk.get_bone_parent(i)
			var pg: Quaternion = globals.get(parent, Quaternion.IDENTITY)
			var local := tsk.get_bone_rest(i).basis.get_rotation_quaternion()
			var trest := tsk.get_bone_global_rest(i).basis.get_rotation_quaternion()
			if MAP.has(bone):
				var sid := src_id(src, MAP[bone][0])
				var sdelta := src_pose(src, sid, st).basis.orthonormalized() * src_rest(src, sid).basis.orthonormalized().inverse()
				var delta := (flip * sdelta * flip.inverse()).get_rotation_quaternion()
				if bone == "HandR": delta_hand = delta
				local = (pg.inverse() * delta * align[i] * trest).normalized()
			elif bone == "Blade":
				local = (pg.inverse() * delta_hand * trest).normalized()
			else:
				# Capa, pluma etc.: copia da animacao original para o simulador de tecido nao acumular.
				var from := base if base else idle
				var k := from.find_track("Skeleton3D:" + bone, Animation.TYPE_ROTATION_3D) if from else -1
				if k >= 0: local = from.rotation_track_interpolate(k, from.length * time / length)
			local = anime_refine(bone, local, frac, clip_name, is_cha)
			globals[i] = (pg * local).normalized()
			out.rotation_track_insert_key(rot_tracks[i], time, local)
		var p := src_pose(src, ships, st).origin
		var move := p - rest_pos
		if not keep_drift:
			var line := first.lerp(last, frac)
			move.x = p.x - line.x
			move.z = p.z - line.z
		var hip_pos := tsk.get_bone_global_rest(hips).origin + (flip * move) * ratio
		if is_cha and clip_name == "run":
			hip_pos.y -= 0.032 # Centro de gravidade baixo na corrida ninja/anime
		elif is_cha and clip_name.begins_with("dodge"):
			hip_pos.y -= 0.075 * sin(frac * PI)
		out.position_track_insert_key(pos_track, time, hip_pos)
	return out

# Respiracao leve: o idle do mocap e quase imovel visto da camera do jogo.
func breathe(anim: Animation):
	var t := anim.find_track("Skeleton3D:Chest", Animation.TYPE_ROTATION_3D)
	for k in anim.track_get_key_count(t):
		var phase := TAU * anim.track_get_key_time(t, k) / anim.length
		var q: Quaternion = anim.track_get_key_value(t, k)
		anim.track_set_key_value(t, k, q * Quaternion(Vector3.RIGHT, cos(phase) * 0.018))

func bake(model_name: String, folder: String, clips: Dictionary, moves_files: Array, walk_pace: float, run_pace: float):
	var model: Node = load("res://models/%s.glb" % model_name).instantiate()
	var tsk: Skeleton3D = model.find_child("Skeleton3D", true, false)
	var ap: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	var orig := {}
	for n in ap.get_animation_list():
		orig[String(n)] = ap.get_animation(n)
	var idle: Animation = orig.get("idle")
	var lib := AnimationLibrary.new()
	var ratio_h: float = tsk.get_bone_global_rest(tsk.find_bone("Hips")).origin.y
	for clip in clips:
		var candidates: Array = clips[clip] if clips[clip] is Array else [clips[clip]]
		var src := {}
		for cand in candidates:
			var p := "res://animations/%s/%s.fbx" % [folder, str(cand)]
			if ResourceLoader.exists(p):
				src = load_source(folder, str(cand))
				break
		if src.is_empty(): continue
		var length: float = src.anim.length
		var keys := [[0.0, 0.0], [length, length]]
		if Fighter.MOVES.has(clip):
			var stats: Array = Fighter.MOVES[clip]
			if clip == "rain":
				var climax := clampf(peak_time(src, 0.35, 0.78), length * 0.42, length * 0.72)
				keys = [[0.0, 0.0], [stats[1], climax], [stats[0], length]]
				print(model_name, " ", clip, " (cast): climax ", snappedf(climax, 0.01), "s / ", snappedf(length, 0.01), "s -> ", stats[1], "s de ", stats[0], "s")
			else:
				var peak := peak_time(src)
				var a := maxf(0.0, peak - 0.75)
				var b := minf(length, peak + 0.85)
				keys = [[0.0, a], [stats[1], peak], [stats[0], b]]
				print(model_name, " ", clip, ": impacto da fonte ", snappedf(peak, 0.01), "s -> ", stats[1], "s de ", stats[0], "s")
		elif clip == "awaken":
			keys = [[0.,0.],[1.13,peak_time(src,.22,.78)],[2.65,length]]
		elif clip == "run":
			var natural: float = drift(src).length() * ratio_h / src_rest(src, src_id(src, "Hips")).origin.y / run_pace
			keys = [[0.0, 0.0], [clampf(natural, length * 0.6, length * 1.4), length]]
		elif clip.begins_with("dodge"):
			keys = [[0.0, 0.0], [0.33 if model_name == "Cha" else 0.36, minf(length, 0.85)]]
		elif clip == "block":
			keys = [[0.0, 0.0], [0.26, minf(length, 0.7)]]
		elif clip == "hit":
			keys = [[0.0, 0.0], [0.24, minf(length, 0.7)]]
		# Mantem drift so na morte (em golpes, Motion Warping + curva orbital do fighter.gd movem o corpo sem deslocar a capsula)
		var keep_rm: bool = (clip == "death")
		var anim := retarget(tsk, src, keys, orig.get(clip), idle, keep_rm, clip, model_name == "Cha")
		anim.loop_mode = Animation.LOOP_LINEAR if clip in ["idle", "guard", "run"] else Animation.LOOP_NONE
		if clip == "idle": breathe(anim)
		lib.add_animation(clip, anim)
		src.scene.free()

	# Caminhada: a direcao de cada arquivo vem do deslocamento do quadril.
	for file in moves_files:
		var src := load_source(folder, file)
		if src.is_empty(): continue
		var d := drift(src)
		if d.length() < 0.1:
			src.scene.free()
			continue
		var dir := ""
		if absf(d.z) >= absf(d.x): dir = "walk" if d.z < 0.0 else "back"
		else: dir = "right" if d.x > 0.0 else "left"
		if lib.has_animation(dir):
			src.scene.free()
			continue
		var length: float = src.anim.length
		var natural: float = d.length() * ratio_h / src_rest(src, src_id(src, "Hips")).origin.y / walk_pace
		var anim := retarget(tsk, src, [[0.0, 0.0], [clampf(natural, length * 0.6, length * 1.4), length]], orig.get(dir), idle, false)
		anim.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(dir, anim)
		print(model_name, " ", dir, " <- ", file)
		src.scene.free()
	for pair in [["fl", "walk"], ["fr", "walk"], ["bl", "back"], ["br", "back"]]:
		if lib.has_animation(pair[1]): lib.add_animation(pair[0], lib.get_animation(pair[1]).duplicate(true))

	# Guarda em movimento: pernas do passo + tronco da pose de bloqueio.
	for dir in ["walk", "back", "left", "right", "fl", "fr", "bl", "br"]:
		if not (lib.has_animation(dir) and lib.has_animation("guard")): continue
		var step: Animation = lib.get_animation(dir).duplicate(true)
		var guard := lib.get_animation("guard")
		for t in step.get_track_count():
			if step.track_get_type(t) != Animation.TYPE_ROTATION_3D: continue
			if str(step.track_get_path(t)).get_slice(":", 1) in LOWER: continue
			var g := guard.find_track(step.track_get_path(t), Animation.TYPE_ROTATION_3D)
			for k in step.track_get_key_count(t):
				step.track_set_key_value(t, k, guard.rotation_track_interpolate(g, 0.0))
		var guard_name: String = "guard_walk" if dir == "walk" else "guard_" + dir
		lib.add_animation(guard_name, step)

	var err := ResourceSaver.save(lib, "res://animations/mocap/%s.res" % folder, ResourceSaver.FLAG_COMPRESS)
	print(model_name, ": ", lib.get_animation_list().size(), " animacoes gravadas (erro ", err, ")")
	model.free()
