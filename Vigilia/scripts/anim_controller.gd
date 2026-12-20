extends Node

# Controlador de animacao baseado em AnimationTree (AnimationNodeTransition + BlendSpace2D).
# Garante crossfade suave entre QUALQUER estado (sem travar em A-pose nem precisar de grafo manual de transicoes).
const LOCO_DIRS := {
	"walk": Vector2(0.0, 1.0),
	"back": Vector2(0.0, -1.0),
	"left": Vector2(-1.0, 0.0),
	"right": Vector2(1.0, 0.0),
	"fl": Vector2(-0.707, 0.707),
	"fr": Vector2(0.707, 0.707),
	"bl": Vector2(-0.707, -0.707),
	"br": Vector2(0.707, -0.707)
}

var tree: AnimationTree
var anim_player: AnimationPlayer
var is_humanoid := false
var use_root_motion := false
var resolved_clips: Dictionary = {}
var state_names: Array[String] = []
var current_state := ""
var last_serial := -1
var blend_vec := Vector2.ZERO
var active_ready := false

func setup(player: AnimationPlayer, rig: Skeleton3D, humanoid: bool, clip_map: Dictionary) -> bool:
	cleanup()
	anim_player = player
	is_humanoid = humanoid
	use_root_motion = humanoid and bool(clip_map.get("use_root_motion_on_humanoid", false))
	resolved_clips.clear()
	state_names.clear()
	if not anim_player or not rig:
		return false

	var avail := anim_player.get_animation_list()
	var aliases: Dictionary = clip_map.get("aliases", {})
	for logical in aliases:
		resolved_clips[String(logical)] = _find_clip(avail, aliases[logical], String(logical))

	var action_states: Array[String] = [
		"dodge", "dodge_left", "dodge_right", "dodge_back",
		"block", "hit", "death",
		"light", "light2", "finish", "light4", "light5", "light6",
		"heavy", "heavy2", "heavy3", "phantom", "dash_slash",
		"solar", "rain", "sweep", "igris_slash2", "igris_slash3", "smash", "eclipse", "meteor", "slide", "awaken"
	]
	for st in action_states:
		if resolved_clips.get(st, "") == "":
			resolved_clips[st] = _find_clip(avail, [st], st)

	for dir_key in LOCO_DIRS:
		var dk := String(dir_key)
		if resolved_clips.get(dk, "") == "":
			resolved_clips[dk] = _find_clip(avail, [dk], dk)
		var gkey := "guard_" + dk
		resolved_clips[gkey] = _find_clip(avail, [gkey, resolved_clips.get(dk, "")], gkey)

	for loop_key in ["idle", "guard", "run", "walk", "back", "left", "right", "fl", "fr", "bl", "br"]:
		var cname: String = resolved_clips.get(loop_key, "")
		if cname != "" and anim_player.has_animation(cname):
			anim_player.get_animation(cname).loop_mode = Animation.LOOP_LINEAR
	for dir_key in LOCO_DIRS:
		var gc: String = resolved_clips.get("guard_" + String(dir_key), "")
		if gc != "" and anim_player.has_animation(gc):
			anim_player.get_animation(gc).loop_mode = Animation.LOOP_LINEAR

	# Monta AnimationTree apontando explicitamente para o root_node do Skeleton3D!
	tree = AnimationTree.new()
	tree.name = "HumanoidAnimTree"
	add_child(tree)
	var target_root := anim_player.get_node_or_null(anim_player.root_node)
	if target_root:
		tree.root_node = tree.get_path_to(target_root)
	tree.anim_player = tree.get_path_to(anim_player)
	tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL

	var bt := AnimationNodeBlendTree.new()
	var trans := AnimationNodeTransition.new()
	trans.xfade_time = 0.085
	trans.allow_transition_to_self = true

	# 0: Locomocao continua (idle + 8 direcoes + corrida)
	var loco_bs := AnimationNodeBlendSpace2D.new()
	loco_bs.blend_mode = AnimationNodeBlendSpace2D.BLEND_MODE_INTERPOLATED
	loco_bs.min_space = Vector2(-1.2, -1.2)
	loco_bs.max_space = Vector2(1.2, 2.2)
	_add_bs_point(loco_bs, resolved_clips.get("idle", ""), Vector2.ZERO)
	for dir_key in LOCO_DIRS:
		if not is_humanoid and String(dir_key).length()==2: continue
		_add_bs_point(loco_bs, resolved_clips.get(String(dir_key), ""), LOCO_DIRS[dir_key])
	_add_bs_point(loco_bs, resolved_clips.get("run", ""), Vector2(0.0, 2.0))

	# 1: Guarda em movimento
	var guard_bs := AnimationNodeBlendSpace2D.new()
	guard_bs.blend_mode = AnimationNodeBlendSpace2D.BLEND_MODE_INTERPOLATED
	guard_bs.min_space = Vector2(-1.2, -1.2)
	guard_bs.max_space = Vector2(1.2, 1.2)
	_add_bs_point(guard_bs, resolved_clips.get("guard", ""), Vector2.ZERO)
	for dir_key in LOCO_DIRS:
		if not is_humanoid and String(dir_key).length()==2: continue
		_add_bs_point(guard_bs, resolved_clips.get("guard_" + String(dir_key), ""), LOCO_DIRS[dir_key])

	# Coleta todos os estados validos
	state_names.append("locomotion")
	state_names.append("guard_move")
	var valid_actions: Array[String] = []
	for st in action_states:
		var cname: String = resolved_clips.get(st, "")
		if cname != "" and anim_player.has_animation(cname):
			valid_actions.append(st)
			state_names.append(st)

	trans.input_count = state_names.size()
	for idx in state_names.size():
		trans.set_input_name(idx, state_names[idx])
		trans.set_input_reset(idx, idx >= 2)

	bt.add_node("trans", trans, Vector2(360, 80))
	bt.add_node("locomotion", loco_bs, Vector2(0, 0))
	bt.add_node("guard_move", guard_bs, Vector2(0, 140))
	bt.connect_node("trans", 0, "locomotion")
	bt.connect_node("trans", 1, "guard_move")

	for i in valid_actions.size():
		var st := valid_actions[i]
		var anode := AnimationNodeAnimation.new()
		anode.animation = resolved_clips[st]
		bt.add_node(st, anode, Vector2(0, 240 + i * 50))
		bt.connect_node("trans", i + 2, st)

	bt.connect_node("output", 0, "trans")

	if use_root_motion and target_root:
		var rm_bone: String = str(clip_map.get("root_motion_bone", "Hips"))
		if rig.find_bone(rm_bone) < 0:
			for cand in ["mixamorig:Hips", "hips", "Pelvis", "Root"]:
				if rig.find_bone(cand) >= 0:
					rm_bone = cand
					break
		if rig.find_bone(rm_bone) >= 0:
			var rel_skel := str(target_root.get_path_to(rig))
			tree.root_motion_track = NodePath(rel_skel + ":" + rm_bone)

	tree.tree_root = bt
	tree.active = true
	tree.set("parameters/trans/transition_request", "locomotion")
	tree.advance(0.0)
	current_state = "locomotion"
	last_serial = -1
	blend_vec = Vector2.ZERO
	active_ready = true
	return true

func cleanup():
	active_ready = false
	current_state = ""
	last_serial = -1
	state_names.clear()
	if is_instance_valid(tree):
		tree.active = false
		tree.queue_free()
	tree = null

func _add_bs_point(bs: AnimationNodeBlendSpace2D, clip_name: String, pos: Vector2):
	if clip_name == "" or not anim_player.has_animation(clip_name):
		return
	var node := AnimationNodeAnimation.new()
	node.animation = clip_name
	bs.add_blend_point(node, pos)

func _find_clip(avail: PackedStringArray, candidates: Array, fallback_name: String) -> String:
	for c in candidates:
		var cs := str(c)
		if cs in avail:
			return cs
		var low := cs.to_lower()
		for a in avail:
			if a.to_lower() == low or a.to_lower().ends_with("/" + low):
				return a
	if fallback_name in avail:
		return fallback_name
	return ""

func step_humanoid(dt: float, action: String, dash_clip: String, local_vel: Vector3, max_walk: float, max_run: float, serial := 0) -> Vector3:
	if not active_ready or not is_instance_valid(tree):
		return Vector3.ZERO
	var target_state := "locomotion"
	if action == "guard":
		target_state = "guard_move"
	elif action == "dodge":
		target_state = dash_clip if dash_clip in state_names else ("dodge" if "dodge" in state_names else "locomotion")
	elif action not in ["idle", "walk", "run"]:
		if action in state_names:
			target_state = action

	if current_state != target_state or (target_state not in ["locomotion", "guard_move"] and serial != last_serial):
		tree.set("parameters/trans/transition_request", target_state)
		current_state = target_state
		last_serial = serial

	var desired := Vector2.ZERO
	if action == "run":
		var spd := clampf(Vector2(local_vel.x, -local_vel.z).length() / maxf(max_run, 0.1), 0.15, 1.0)
		desired = Vector2(0.0, 1.0 + spd)
	elif action in ["walk", "guard"]:
		var flat := Vector2(local_vel.x, -local_vel.z)
		var norm := clampf(flat.length() / maxf(max_walk, 0.1), 0.0, 1.0)
		if flat.length_squared() > 0.001:
			# As diagonais antigas duplicavam frente/trás. Mescla passada e deslocamento lateral.
			desired = flat.normalized() * norm if is_humanoid else flat * norm / (absf(flat.x) + absf(flat.y))
	blend_vec = blend_vec.lerp(desired, 1.0 - exp(-dt * 14.0))
	tree.set("parameters/locomotion/blend_position", blend_vec)
	tree.set("parameters/guard_move/blend_position", blend_vec.limit_length(1.0))

	tree.advance(dt)
	if use_root_motion:
		return tree.get_root_motion_position()
	return Vector3.ZERO
