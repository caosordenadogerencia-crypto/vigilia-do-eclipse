extends RefCounted

var terrain:Node3D
var phase:=0.
var blend:=0.
var pace:=0.
var heading:=Vector3.FORWARD
var anchors:={}

var arm_dir:=Vector3(-.45,-.86,.17).normalized()
var fore_dir:=Vector3(-.27,-.88,-.29).normalized()
var lift:=0.
var dash_weight:=0.
var idle_weight:=0.
var idle_clock:=0.
var prev_speed:=0.
var brake_lean:=0.
var bank_angle:=0.
var prev_heading:=Vector3.FORWARD


func sprint_pose(a,sk:Skeleton3D,dt:float,vel:Vector3):
	var goal:=smoothstep(.35,4.2,vel.length()) if a.action=="run" else 0.
	dash_weight=move_toward(dash_weight,goal,dt*(5.6 if goal>0. else 9.5))
	if dash_weight<.001:return
	var wave:=sin(phase*TAU)
	var cross_wave:=cos(phase*TAU)
	var high_spd := smoothstep(8.0, 20.0, vel.length())
	var spine_pitch := (-.13 - .11 * high_spd) * dash_weight + brake_lean * 0.24
	var head_pitch := (.20 + .08 * high_spd) * dash_weight - brake_lean * 0.14
	for pair in [["Spine",spine_pitch],["Head",head_pitch]]:
		var idx:=sk.find_bone(pair[0])
		var extra:=Quaternion(Vector3.RIGHT,float(pair[1]))
		sk.set_bone_pose_rotation(idx,extra*sk.get_bone_pose_rotation(idx))
	# Pose aprovada do Codex: braco armado recolhido com ponta da lamina para fora e para tras.
	var arm:=Vector3(.42,-.66,.77+.13*wave)
	var fore:=Vector3(.34,-.67,.57-.12*wave)
	for chain in [["ArmR","ElbowR",arm],["ElbowR","HandR",fore],["ArmL","ElbowL",Vector3(-.42,-.73,.62-.42*wave)],["ElbowL","HandL",Vector3(-.28,-.65,.14-.54*wave)]]:
		var old:=(point(sk,chain[1])-point(sk,chain[0])).normalized()
		var dest:Vector3=chain[2]
		aim(sk,chain[0],chain[1],old.slerp(dest.normalized(),dash_weight))
	var h:=sk.find_bone("HandR")
	var grip:=sk.get_bone_global_pose(h)
	var blade:=sk.get_bone_global_pose(a.blade_id)
	var axis:=(-blade.basis.z).normalized()
	var target:=Vector3(.38+.042*cross_wave,-.34+.035*wave,1.).normalized()
	var rot:=Quaternion(axis,target)
	grip.basis=Basis(Quaternion.IDENTITY.slerp(rot,dash_weight))*grip.basis
	sk.set_bone_global_pose(h,grip)

func imposing_idle(a, sk: Skeleton3D, dt: float):
	# Poses Idle imponentes e elegantes para Cha Hae-In e Igris (sai instantaneamente ao mover/atacar!).
	idle_clock += dt
	var want_idle := 1.0 if a.action == "idle" else 0.0
	idle_weight = move_toward(idle_weight, want_idle, dt * (5.5 if want_idle > 0.0 else 16.0))
	if idle_weight < 0.001:
		return
	var w := idle_weight
	var breath := sin(idle_clock * (2.1 if not a.boss else 1.55))
	var hips := sk.find_bone("Hips")
	var spine := sk.find_bone("Spine")
	var chest := sk.find_bone("Chest")
	var head := sk.find_bone("Head")
	if not a.boss:
		# Cha Hae-In: postura alta, confiante, elegante e sofisticada (ombros abertos, quadril sutil, braco esquerdo relaxado)
		if hips >= 0:
			sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3(0.0, 0.025 * w, 0.0))
			var hq := Quaternion.from_euler(Vector3(0.0, deg_to_rad(-8.0 * w), deg_to_rad(2.2 * w)))
			sk.set_bone_pose_rotation(hips, hq * sk.get_bone_pose_rotation(hips))
		if spine >= 0:
			var sq := Quaternion.from_euler(Vector3(deg_to_rad(5.5 * w), deg_to_rad(6.0 * w), deg_to_rad(-1.8 * w)))
			sk.set_bone_pose_rotation(spine, sq * sk.get_bone_pose_rotation(spine))
		if chest >= 0:
			var cq := Quaternion.from_euler(Vector3(deg_to_rad((5.0 + 1.4 * breath) * w), deg_to_rad(4.0 * w), 0.0))
			sk.set_bone_pose_rotation(chest, cq * sk.get_bone_pose_rotation(chest))
		if head >= 0:
			var hdq := Quaternion.from_euler(Vector3(deg_to_rad(-3.5 * w), deg_to_rad(-4.0 * w), 0.0))
			sk.set_bone_pose_rotation(head, hdq * sk.get_bone_pose_rotation(head))
		# Solta o braco esquerdo (tira pose de escudo invisivel) com graca ao lado do quadril
		var old_al := (point(sk, "ElbowL") - point(sk, "ArmL")).normalized()
		var old_el := (point(sk, "HandL") - point(sk, "ElbowL")).normalized()
		aim(sk, "ArmL", "ElbowL", old_al.slerp(Vector3(-0.22, -0.96, 0.14).normalized(), w * 0.85))
		aim(sk, "ElbowL", "HandL", old_el.slerp(Vector3(-0.10, -0.95, -0.26).normalized(), w * 0.85))
	else:
		# Igris: postura majestosa, ereta e imponente de Comandante Carmesim (NUNCA agachado/curvado!)
		if hips >= 0:
			sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3(0.0, 0.055 * w, 0.0))
		if spine >= 0:
			var sq := Quaternion.from_euler(Vector3(deg_to_rad(8.5 * w), deg_to_rad(-5.0 * w), 0.0))
			sk.set_bone_pose_rotation(spine, sq * sk.get_bone_pose_rotation(spine))
		if chest >= 0:
			var cq := Quaternion.from_euler(Vector3(deg_to_rad((7.5 + 1.6 * breath) * w), deg_to_rad(5.0 * w), 0.0))
			sk.set_bone_pose_rotation(chest, cq * sk.get_bone_pose_rotation(chest))
		if head >= 0:
			# Queixo levemente baixo encarando por baixo do visor — imponente e intimidador!
			var hdq := Quaternion.from_euler(Vector3(deg_to_rad(-9.0 * w), 0.0, 0.0))
			sk.set_bone_pose_rotation(head, hdq * sk.get_bone_pose_rotation(head))

func point(sk:Skeleton3D,n:String)->Vector3:
	return sk.get_bone_global_pose(sk.find_bone(n)).origin

func aim(sk:Skeleton3D,n:String,child:String,dir:Vector3):
	var idx:=sk.find_bone(n)
	var x:=sk.get_bone_global_pose(idx)
	var line:=(point(sk,child)-x.origin).normalized()
	x.basis=Basis(Quaternion(line,dir.normalized()))*x.basis.orthonormalized()
	sk.set_bone_global_pose(idx,x)

# A mao direita e a lamina conservam a curva de contato original.
func free_arm(a,sk:Skeleton3D,dt:float):
	var attack:bool=a.MOVES.has(a.action)
	var t:float=clampf(a.clock/a.MOVES[a.action][0],0.,1.) if attack else 0.
	var force:=sin(PI*t) if attack else 0.
	var wide:=1. if a.action in ["eclipse","sweep","igris_slash3","meteor","judgment"] else .65
	var guard:=1. if a.action in ["guard","block"] else 0.
	var running := 1.0 if a.action == "run" else 0.0
	var swing:=sin(phase*TAU)*blend
	var tip:=point(sk,"HandR")-point(sk,"ArmL")
	var open:=clampf(.54-tip.x,0.,.77)
	var upper:=Vector3(-.36-wide*force-open-.10*running,-.96+.53*force+.19*guard+.12*running,.16+force*.66-.42*swing-.4*guard+.24*running)
	var lower:=Vector3(-.18-.54*force-open-.06*running,-.92+.68*guard+.24*force+.10*running,-.24-.26*swing+.82*force-.61*guard+.14*running)
	if a.action=="hit": upper.z=.65
	if a.action=="death":
		upper=Vector3(-.62,-.08,.76)
		lower=Vector3(-.46,.03,.92)
	var k:=1.-exp(-dt*16.)
	arm_dir=arm_dir.lerp(upper.normalized(),k).normalized()
	fore_dir=fore_dir.lerp(lower.normalized(),k).normalized()
	aim(sk,"ArmL","ElbowL",arm_dir)
	aim(sk,"ElbowL","HandL",fore_dir)
	var hand_r:=point(sk,"HandR")
	var away:=point(sk,"HandL")-hand_r
	if away.length()<.39:
		var avoid:=(away+Vector3(-.06,0,.08)).normalized()*(.39-away.length())
		aim(sk,"ArmL","ElbowL",arm_dir+avoid*2.2)
		aim(sk,"ElbowL","HandL",fore_dir+avoid*1.5)
	var hand:=sk.find_bone("HandL")
	sk.set_bone_pose_rotation(hand,sk.get_bone_rest(hand).basis.get_rotation_quaternion()*Quaternion(Vector3.RIGHT,.13+.18*force))

func solve(sk:Skeleton3D,side:String,goal:Vector3,weight:float,narrow:=false):
	var thigh:="Thigh"+side
	var knee:="Knee"+side
	var foot:="Foot"+side
	var hip:=point(sk,thigh)
	var mid:=point(sk,knee)
	var ankle:=point(sk,foot)
	var foot_id:=sk.find_bone(foot)
	var rot:=sk.get_bone_global_pose(foot_id).basis
	var top:=hip.distance_to(mid)
	var low:=mid.distance_to(ankle)
	var v:=ankle.lerp(goal,weight)-hip
	var d:=clampf(v.length(),absf(top-low)+.002,top+low-.001)
	var axis:=v.normalized()
	var knee_out := 0.015 if narrow else 0.095
	var pole:=Vector3(-knee_out if side=="L" else knee_out,0,-1)
	var bend:=(pole-axis*pole.dot(axis)).normalized()
	var u:=(top*top-low*low+d*d)/(2.*d)
	var joint:=hip+axis*u+bend*sqrt(maxf(0.,top*top-u*u))
	aim(sk,thigh,knee,joint-hip)
	aim(sk,knee,foot,hip+axis*d-joint)
	var fixed:=sk.get_bone_global_pose(foot_id)
	fixed.basis=rot.orthonormalized().slerp(sk.get_bone_global_rest(foot_id).basis.orthonormalized(),weight*.89)
	sk.set_bone_global_pose(foot_id,fixed)

func update(a,sk:Skeleton3D,dt:float,vel:Vector3):
	var speed:=vel.length()
	var moving:bool=a.action in a.DRIVE and speed>.34
	var run:=smoothstep(3.35,8.5 if not a.boss else 5.8,speed)
	pace=lerpf(pace,run,1.-exp(-dt*18.))

	var accel_rate := (speed - prev_speed) / maxf(dt, 0.001)
	prev_speed = speed
	var want_brake := clampf(-accel_rate / 36.0, 0.0, 1.0) if speed > 1.2 else 0.0
	brake_lean = lerpf(brake_lean, want_brake, 1.0 - exp(-dt * 12.0))

	var size:=1.19 if a.boss else 1.
	var high_spd := smoothstep(9.0, 22.0, speed) if not a.boss else 0.0
	var cycle:=lerpf(1.12,1.62,smoothstep(.7,3.15,speed))*size+pace*(1.13 if a.boss else 3.2)
	var rate:=clampf(speed/cycle,.68,3.45 if not a.boss else 2.65)
	if moving:
		var new_h := vel.normalized()
		var turn_signed := prev_heading.cross(new_h).y / maxf(dt, 0.01)
		bank_angle = lerpf(bank_angle, clampf(turn_signed * (0.04 + 0.055 * pace), -0.24, 0.24), 1.0 - exp(-dt * 10.0))
		prev_heading = new_h
		heading = new_h
		phase=fposmod(phase+dt*rate,1.)
	else:
		bank_angle = lerpf(bank_angle, 0.0, 1.0 - exp(-dt * 10.0))

	imposing_idle(a, sk, dt)
	if a.boss:
		free_arm(a,sk,dt)
		if a.action=="awaken" and a.blade_id>=0:
			# Abre a silhueta do aço no ápice do rugido, conservando a mão livre.
			var w:=smoothstep(.26,1.13,a.clock)*(1.-smoothstep(1.54,2.55,a.clock))
			var upper:=(point(sk,"ElbowR")-point(sk,"ArmR")).normalized()
			aim(sk,"ArmR","ElbowR",upper.slerp(Vector3(.76,.35,-.56).normalized(),w*.8))
			var palm:=sk.find_bone("HandR")
			var h:=sk.get_bone_global_pose(palm)
			var blade:=(-sk.get_bone_global_pose(a.blade_id).basis.z).normalized()
			h.basis=Basis(Quaternion.IDENTITY.slerp(Quaternion(blade,Vector3(.58,.79,-.2).normalized()),w))*h.basis
			sk.set_bone_global_pose(palm,h)
	blend=move_toward(blend,1. if moving else 0.,dt*(9. if moving else 12.))
	if blend<=0.:
		anchors.clear()
		lift=0.
		return

	var use_anchors: bool = not (not a.boss and speed > 9.0)
	var stance:=lerpf(.44,.228 if a.boss else (.215 if high_spd < 0.3 else .175),pace)
	var max_span := (.44 if high_spd > 0.3 else (.29 if pace < 0.25 else .355)) if not a.boss else .335
	var span:=minf(max_span*size,speed*stance/(2.*rate))
	var goals:={}
	var sink:=0.
	for side in ["L","R"]:
		var p:=fposmod(phase+(.5 if side=="R" else 0.),1.)
		var q:=clampf((p-stance)/(1.-stance),0.,1.)
		# Arco suave e simetrico na caminhada da Cha (zero mancar!)
		var arc:=sin(PI*q)*(1.+.22*pace*cos(PI*q))
		# Caminhada sofisticada/catwalk da Cha: pes proximos ao eixo central (4.4 cm andando, 5.2 cm correndo)
		var base_half := lerpf(.044, .052, pace) if not a.boss else .105
		var x:=(-1. if side=="L" else 1.)*(base_half+(.048 if a.action=="guard" else 0.))*size
		var along:=span*(1.-2.*p/stance) if p<stance else span*(2.*smoothstep(0.,1.,q)-1.)
		along-=pace*(.072 if not a.boss else .10)*sin(TAU*q)*arc
		var pos:=sk.to_global(Vector3(x,0.,0.))+heading*along
		if use_anchors and p<stance and moving:
			if not anchors.has(side) or (anchors[side]-pos).slide(Vector3.UP).length()>.34*size:
				anchors[side]=pos
			pos=anchors[side]
		else: anchors.erase(side)
		if not is_instance_valid(a.target) and a.is_inside_tree():
			var ray:=PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.5,pos-Vector3.UP*.64,1,[a.get_rid()])
			var result:Dictionary=a.get_world_3d().direct_space_state.intersect_ray(ray)
			if not result.is_empty():
				pos.y=result.position.y
				if is_instance_valid(terrain):
					pos.y=terrain.tread_height(pos,pos.y,arc)
		# Elevacao suave do pe na caminhada da Cha (0.068 em vez de 0.118) = passo fino e elegante, zero mancar!
		var walk_lift := .068 if not a.boss else .105
		var foot_h := .092 + arc * (walk_lift + (.145 if not a.boss else .135) * pace)
		if high_spd > 0.25:
			foot_h += 0.04 * high_spd * sin(PI * q)
		var goal:=sk.to_local(pos)+Vector3.UP*size*foot_h
		goals[side]=goal
		var diff:=point(sk,"Thigh"+side)-goal
		var reach:=.766*size
		sink=maxf(sink,diff.y-sqrt(maxf(.1,reach*reach-diff.x*diff.x-diff.z*diff.z)))

	var step_wave := sin(phase * TAU)
	var step_cos := cos(phase * TAU)

	# Igris ereto e alto (SEM afundamento agachado!) — Cha com postura leve e simetrica
	var target_lift := minf(.26 if is_instance_valid(terrain) else (.06 if not a.boss else .04), sink)
	lift = lerpf(lift, target_lift, 1.0 - exp(-dt * 28.0))
	var hips:=sk.find_bone("Hips")
	var regal_raise := (0.045 if a.boss else 0.022 * (1.0 - pace)) * blend
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3.UP * (regal_raise - lift * blend))

	var spine_id := sk.find_bone("Spine")
	var chest_id := sk.find_bone("Chest")
	var head_id := sk.find_bone("Head")
	if not a.boss:
		# Caminhada sofisticada/sensual da Cha: balanco sutil e simetrico de quadril + tronco altivo + braco esquerdo leve
		var walk_w := blend * (1.0 - pace)
		var hip_q := Quaternion.from_euler(Vector3(0.0, deg_to_rad(4.6 * step_cos * walk_w), deg_to_rad(4.2 * step_wave * walk_w) + bank_angle * 0.5))
		sk.set_bone_pose_rotation(hips, hip_q * sk.get_bone_pose_rotation(hips))
		if spine_id >= 0:
			var sq := Quaternion.from_euler(Vector3(deg_to_rad(4.5 * walk_w), deg_to_rad(-2.5 * step_cos * walk_w), deg_to_rad(-2.2 * step_wave * walk_w)))
			sk.set_bone_pose_rotation(spine_id, sq * sk.get_bone_pose_rotation(spine_id))
		if chest_id >= 0:
			var cq := Quaternion.from_euler(Vector3(deg_to_rad(3.5 * walk_w) + brake_lean * 0.16, deg_to_rad(-4.8 * step_cos * walk_w), bank_angle * 0.45))
			sk.set_bone_pose_rotation(chest_id, cq * sk.get_bone_pose_rotation(chest_id))
		if walk_w > 0.05 and a.action == "walk":
			var old_al := (point(sk, "ElbowL") - point(sk, "ArmL")).normalized()
			var old_el := (point(sk, "HandL") - point(sk, "ElbowL")).normalized()
			aim(sk, "ArmL", "ElbowL", old_al.slerp(Vector3(-0.20, -0.95, 0.14 - 0.18 * step_wave).normalized(), walk_w * 0.78))
			aim(sk, "ElbowL", "HandL", old_el.slerp(Vector3(-0.10, -0.94, -0.18 - 0.22 * step_wave).normalized(), walk_w * 0.78))
	else:
		# Igris: postura ereta e imponente ao caminhar (SEM parecer agachado!), leve inclinacao firme so correndo
		var torso_pitch := deg_to_rad(lerpf(7.5, -5.5, pace) * blend)
		if spine_id >= 0:
			var sq := Quaternion.from_euler(Vector3(torso_pitch * 0.55, deg_to_rad(-3.2 * step_wave * blend), 0.0))
			sk.set_bone_pose_rotation(spine_id, sq * sk.get_bone_pose_rotation(spine_id))
		if chest_id >= 0:
			var cq := Quaternion.from_euler(Vector3(torso_pitch * 0.45, deg_to_rad(3.8 * step_wave * blend), 0.0))
			sk.set_bone_pose_rotation(chest_id, cq * sk.get_bone_pose_rotation(chest_id))
		if head_id >= 0:
			var hq := Quaternion.from_euler(Vector3(deg_to_rad(-5.5 * blend), 0.0, 0.0))
			sk.set_bone_pose_rotation(head_id, hq * sk.get_bone_pose_rotation(head_id))

	for side in goals: solve(sk,side,goals[side],blend,not a.boss)

var wrist:=0.
func finish_pose(a,sk:Skeleton3D,dt:float):
	if a.pivot>0. and a.action=="run":
		var lean:float=sin(PI*a.pivot/.18)
		var spine:=sk.find_bone("Spine")
		sk.set_bone_pose_rotation(spine,Quaternion.from_euler(Vector3(.22*lean,0.,a.pivot_sign*.28*lean))*sk.get_bone_pose_rotation(spine))
	wrist=move_toward(wrist,1. if a.action=="walk" else 0.,dt*8.)
	if wrist<.001 or a.action not in ["walk","idle"]:return
	var id:=sk.find_bone("HandR")
	var hand:=sk.get_bone_global_pose(id)
	var axis:=(-sk.get_bone_global_pose(a.blade_id).basis.z).normalized()
	var low:=Vector3(axis.x,-.43+.04*cos(phase*TAU),axis.z).normalized()
	var q:=Quaternion(axis,low)
	hand.basis=Basis(Quaternion.IDENTITY.slerp(q,wrist*minf(.86,.55/maxf(.001,q.get_angle()))))*hand.basis
	sk.set_bone_global_pose(id,hand)
