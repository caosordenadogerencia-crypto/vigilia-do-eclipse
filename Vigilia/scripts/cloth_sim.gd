extends RefCounted

# Simulador de mola/inercia em tempo real para casaco, capa, pluma e inclinacao procedural.
var chains: Array[Dictionary] = []
var spine_id := -1
var chest_id := -1
var relative_air:=Vector3.ZERO
var time := 0.0
var burst := Vector3.ZERO
var lean_state := Vector2.ZERO
var is_boss := false

func bind(rig: Skeleton3D, boss: bool):
	chains.clear()
	relative_air=Vector3.ZERO
	spine_id = -1
	chest_id = -1
	burst = Vector3.ZERO
	lean_state = Vector2.ZERO
	is_boss = boss
	if not rig:
		return
	spine_id = rig.find_bone("Spine")
	chest_id = rig.find_bone("Chest")
	_add_chain(rig, ["Train", "Mid", "Hem", "HemTip"], 0.0, false)
	_add_chain(rig, ["TrainL", "MidL", "HemL", "TipL"], -1.0, false)
	_add_chain(rig, ["TrainR", "MidR", "HemR", "TipR"], 1.0, false)
	if boss:
		_add_chain(rig, ["Plume", "Plume2", "Plume3", "Tip"], 0.0, true)

func _add_chain(rig: Skeleton3D, names: Array[String], side: float, is_plume: bool):
	var nodes: Array[Dictionary] = []
	for i in names.size():
		var id := rig.find_bone(names[i])
		if id < 0:
			continue
		nodes.append({
			"id": id,
			"ang": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"stiff": (38.0 if is_plume else 32.0) - i * (6.0 if is_plume else 4.8),
			"damp": (5.4 if is_plume else 6.2) - i * 0.45,
			"gain": (0.48 if is_plume else 0.40) + i * (0.30 if is_plume else 0.26)
		})
	if not nodes.is_empty():
		chains.append({"nodes": nodes, "side": side, "plume": is_plume})

func impulse(vec: Vector3):
	burst = (burst + vec).limit_length(2.4)

func update(dt: float, rig: Skeleton3D, actor_basis: Basis, world_vel: Vector3, yaw_vel: float, action: String, eclipse_phase: float = 0.0):
	if not rig or dt <= 0.0:
		return
	var step := minf(dt, 0.033)
	relative_air=relative_air.lerp(actor_basis.inverse()*world_vel,1.-exp(-step*7.))
	time += step*(1.+minf(relative_air.length(),8.)*.10)
	burst *= exp(-step * 8.5)

	var lv: Vector3 = relative_air
	var fwd := -lv.z
	var lat := lv.x
	var spin := clampf(yaw_vel, -14.0, 14.0)
	var wind_mul := 1.0 + 1.15 * eclipse_phase
	var action_flare := 0.28 if action in ["dodge", "phantom", "finish", "eclipse", "solar"] else 0.0

	for chain in chains:
		var side: float = chain.side
		var is_plume: bool = chain.plume
		var nodes: Array = chain.nodes
		var prev_ang := Vector3.ZERO
		for i in nodes.size():
			var n: Dictionary = nodes[i]
			var gain: float = n.gain
			var wave_phase := time * (3.4 if is_plume else 2.75) - i * 0.78 + side * 0.65
			var gust_phase := time * (6.1 if is_plume else 4.9) - i * 1.15 - side * 0.45
			var wind_x := (sin(wave_phase) * 0.055 + sin(gust_phase) * 0.025) * wind_mul
			var wind_y := (cos(wave_phase * 0.85) * 0.045 + sin(gust_phase * 0.7) * 0.02) * wind_mul
			var wind_z := (sin(wave_phase * 1.1 + 1.2) * 0.048) * wind_mul

			var pitch_t := -clampf(fwd * (0.105 if is_plume else 0.072), -0.28, 0.48)
			pitch_t -= absf(spin) * (0.032 if is_plume else 0.028) + action_flare * 0.58
			# Queda natural por gravidade nas pontas inferiores cria curva em S fluida (em vez de tabua reta).
			var droop := (0.085 if not is_plume else 0.045) * float(i) * float(i) * 0.38
			pitch_t += droop + wind_x - burst.z * 0.42 - absf(burst.y) * 0.22

			var yaw_t := clampf(-lat * 0.075 - spin * 0.055, -0.68, 0.68) + wind_y + burst.x * 0.35
			var roll_t := clampf(lat * 0.095 + spin * 0.042, -0.65, 0.65) + wind_z
			if side != 0.0:
				# Abas laterais abrem centrifugamente em giros, corridas e golpes.
				var centrifugal := absf(spin) * 0.035 + maxf(0.0, fwd) * 0.032 + action_flare * 0.55 + burst.length() * 0.22
				roll_t += side * centrifugal
				yaw_t += side * centrifugal * 0.45

			# Propagacao suave da onda vinda do osso pai.
			var target := Vector3(pitch_t, yaw_t, roll_t) * gain + prev_ang * 0.22
			var ang: Vector3 = n.ang
			var vel: Vector3 = n.vel
			if not is_plume:
				var travel:=time*3.45-i*1.28+side*.54
				var gust:=.055+minf(absf(fwd)*.012,.091)
				target.x+=sin(travel)*gust*(.45+i*.28)
				target.z+=cos(travel*.84+side)*gust*.54
				target.y+=sin(travel*.73)*gust*.61
				target.x*=.88 if i<2 else .58
			var stiff: float = n.stiff*(2.8 if not is_plume else 1.45)
			var damp: float = n.damp*(1.95 if not is_plume else 1.35)
			var acc: Vector3 = stiff * (target - ang) - damp * vel
			vel += acc * step
			ang += vel * step
			ang.x = clampf(ang.x, -0.92, 0.38)
			ang.y = clampf(ang.y, -0.78, 0.78)
			ang.z = clampf(ang.z, -0.78, 0.78)
			if side!=0. and not is_plume and i<2:
				var leg:=rig.find_bone("ThighL" if side<0 else "ThighR")
				if leg>=0:
					var knee_dir:=rig.get_bone_global_pose(leg).basis*Vector3.DOWN
					var safe:float=-.035-.27*maxf(0.,knee_dir.z)-.09*absf(spin)/14.
					if ang.x>safe:
						ang.x=safe
						vel.x=minf(vel.x,0.)
			n.ang = ang
			n.vel = vel
			prev_ang = ang

			var base_rot: Quaternion = rig.get_bone_pose_rotation(n.id)
			if not is_plume:
				var rest:=rig.get_bone_rest(n.id).basis.get_rotation_quaternion()
				base_rot=rest.slerp(base_rot,.25)
			var delta_rot := Quaternion.from_euler(ang)
			rig.set_bone_pose_rotation(n.id, (base_rot * delta_rot).normalized())

	# Inclinacao procedural sutil do tronco (banking) ao correr e curvar.
	if action=="suspended":return
	var target_lean := Vector2.ZERO
	if action in ["walk", "run", "guard"] and world_vel.length_squared() > 0.25:
		target_lean.x = clampf(fwd * 0.022, -0.06, 0.11)
		target_lean.y = clampf(-spin * 0.028 - lat * 0.025, -0.14, 0.14)
	lean_state = lean_state.lerp(target_lean, 1.0 - exp(-step * 10.0))
	if lean_state.length_squared() > 0.00001:
		var spine_delta := Quaternion.from_euler(Vector3(-lean_state.x * 0.55, 0.0, lean_state.y * 0.55))
		var chest_delta := Quaternion.from_euler(Vector3(-lean_state.x * 0.45, 0.0, lean_state.y * 0.45))
		if spine_id >= 0:
			rig.set_bone_pose_rotation(spine_id, (rig.get_bone_pose_rotation(spine_id) * spine_delta).normalized())
		if chest_id >= 0:
			rig.set_bone_pose_rotation(chest_id, (rig.get_bone_pose_rotation(chest_id) * chest_delta).normalized())
