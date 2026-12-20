extends RefCounted

# Ponte de carregamento para rigs humanoides reais (Blender / Mixamo / Cascadeur).
# Detecta automaticamente modelos em res://models/humanoid/ e bibliotecas de animacao em res://animations/.

const CLIP_MAP_PATH := "res://animations/clip_map.json"
const BLADE_BONE_CANDIDATES := [
	"Blade", "WeaponR", "weapon_r", "Sword",
	"RightHand", "mixamorig:RightHand", "Hand.R", "Hand_R", "hand_r", "HandR"
]

static func load_clip_map() -> Dictionary:
	if not FileAccess.file_exists(CLIP_MAP_PATH):
		return {}
	var txt := FileAccess.get_file_as_string(CLIP_MAP_PATH)
	var parsed = JSON.parse_string(txt)
	return parsed if parsed is Dictionary else {}

static func find_humanoid_model_path(boss: bool) -> String:
	var stem := "Igris_Humanoid" if boss else "Cha_Humanoid"
	for ext in [".tscn", ".glb", ".gltf"]:
		var p: String = "res://models/humanoid/" + stem + str(ext)
		if ResourceLoader.exists(p):
			return p
	return ""

static func apply_painted_material(model: Node, boss: bool) -> Array[ShaderMaterial]:
	var mats: Array[ShaderMaterial] = []
	var shader := preload("res://scripts/painted_humanoid.gdshader")
	for geo in model.find_children("*", "MeshInstance3D", true, false):
		if not geo is MeshInstance3D or geo.mesh == null:
			continue
		var surf_count: int = geo.mesh.get_surface_count()
		for s in surf_count:
			var src: Material = geo.get_active_material(s)
			var mat := ShaderMaterial.new()
			mat.shader = shader
			if src is BaseMaterial3D:
				mat.set_shader_parameter("has_tex", src.albedo_texture != null)
				if src.albedo_texture:
					mat.set_shader_parameter("albedo_tex", src.albedo_texture)
				mat.set_shader_parameter("tint", src.albedo_color)
			else:
				mat.set_shader_parameter("has_tex", false)
			mat.set_shader_parameter("rim_color", Color("ff4c5e") if boss else Color("f7d794"))
			geo.set_surface_override_material(s, mat)
			mats.append(mat)
	return mats

static func merge_external_animations(player: AnimationPlayer, boss: bool) -> int:
	if not player:
		return 0
	var folder := "res://animations/" + ("igris" if boss else "cha")
	var dir := DirAccess.open(folder)
	if not dir:
		return 0
	var added := 0
	var lib: AnimationLibrary
	if player.has_animation_library(""):
		lib = player.get_animation_library("")
	else:
		lib = AnimationLibrary.new()
		player.add_animation_library("", lib)

	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			var low := fname.to_lower()
			var full := folder + "/" + fname
			if low.ends_with(".res") or low.ends_with(".tres"):
				var res = load(full)
				if res is AnimationLibrary:
					for aname in res.get_animation_list():
						lib.add_animation(aname, res.get_animation(aname))
						added += 1
				elif res is Animation:
					lib.add_animation(fname.get_basename(), res)
					added += 1
			elif (low.ends_with(".glb") or low.ends_with(".gltf") or low.ends_with(".fbx")) and ResourceLoader.exists(full):
				var packed = load(full)
				if packed is PackedScene:
					var inst = packed.instantiate()
					var ext_player: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
					if ext_player:
						for aname in ext_player.get_animation_list():
							var target_name: String = fname.get_basename() if aname.to_lower() in ["mixamo_com", "take 001", "animation"] else String(aname)
							lib.add_animation(target_name, ext_player.get_animation(aname).duplicate())
							added += 1
					inst.free()
		fname = dir.get_next()
	dir.list_dir_end()
	return added

# Substitui as animacoes dos modelos originais pelo mocap convertido (tools/bake_mocap.gd).
static func apply_mocap(player: AnimationPlayer, boss: bool):
	var path := "res://animations/mocap/%s.res" % ("igris" if boss else "cha")
	if not ResourceLoader.exists(path):
		return
	var mocap: AnimationLibrary = load(path)
	var lib: AnimationLibrary = player.get_animation_library("")
	for clip in mocap.get_animation_list():
		if lib.has_animation(clip):
			lib.remove_animation(clip)
		var anim := mocap.get_animation(clip)
		if clip in ["guard_walk","guard_left","guard_right","guard_back"] and mocap.has_animation("guard"):
			anim = anim.duplicate(true)
			var gait := mocap.get_animation(clip.trim_prefix("guard_"))
			var guard := mocap.get_animation("guard")
			for t in anim.get_track_count():
				if anim.track_get_type(t)!=Animation.TYPE_ROTATION_3D: continue
				var path_t := anim.track_get_path(t)
				var bone := str(path_t).get_slice(":",1)
				if bone not in ["Spine","Chest","Head"]: continue
				var g := guard.find_track(path_t,Animation.TYPE_ROTATION_3D)
				var w := gait.find_track(path_t,Animation.TYPE_ROTATION_3D)
				if g<0 or w<0: continue
				var rest := gait.rotation_track_interpolate(w,0.)
				for k in anim.track_get_key_count(t):
					var time := anim.track_get_key_time(t,k)
					var guard_q := guard.rotation_track_interpolate(g,time/anim.length*guard.length)
					var sway := rest.inverse()*gait.rotation_track_interpolate(w,time)
					anim.track_set_key_value(t,k,guard_q*Quaternion.IDENTITY.slerp(sway,.22))
		lib.add_animation(clip, anim)

static func find_blade_bone(rig: Skeleton3D) -> int:
	if not rig:
		return -1
	for cand in BLADE_BONE_CANDIDATES:
		var id := rig.find_bone(cand)
		if id >= 0:
			return id
	for i in rig.get_bone_count():
		var bname := rig.get_bone_name(i).to_lower()
		if "righthand" in bname or "hand_r" in bname or "hand.r" in bname:
			return i
	return -1

static func ensure_sword_socket(rig: Skeleton3D, blade_id: int, boss: bool):
	if not rig or blade_id < 0:
		return
	var bname := rig.get_bone_name(blade_id)
	if bname == "Blade" or rig.find_child("AutoSwordSocket", true, false):
		return
	var socket := BoneAttachment3D.new()
	socket.name = "AutoSwordSocket"
	socket.bone_name = bname
	rig.add_child(socket)
	var blade := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.045, 0.018, 1.25 if boss else 1.05)
	blade.mesh = mesh
	blade.position = Vector3(0.0, 0.0, -(0.62 if boss else 0.52))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("b61e2e") if boss else Color("e8d6a8")
	mat.metallic = 0.65
	mat.roughness = 0.28
	blade.material_override = mat
	socket.add_child(blade)
