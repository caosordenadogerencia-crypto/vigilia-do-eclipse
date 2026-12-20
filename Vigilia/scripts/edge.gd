extends MeshInstance3D
# Faixa curva suave em espaco de mundo seguindo a ponta da lamina (interpolacao Catmull-Rom).
const MAX_SAMPLES := 13
const SUBDIV := 3

var strip := ImmediateMesh.new()
var roots: Array[Vector3] = []
var tips: Array[Vector3] = []
var warm := false

func _ready():
	mesh = strip
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://scripts/edge.gdshader")
	material_override = glow

func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)

func sample(actor):
	var active: bool = actor.MOVES.has(actor.action) and actor.action not in ["meteor", "rain"]
	if active:
		var contact: float = actor.MOVES[actor.action][1]
		var start_t: float = contact * (0.24 if actor.action in ["phantom", "light2", "finish", "light4", "light5", "light6", "heavy2", "heavy3"] else 0.48)
		active = actor.clock > start_t and actor.clock < contact + 0.215
	if active and is_instance_valid(actor.rig) and actor.blade_id >= 0:
		if not warm:
			roots.clear()
			tips.clear()
			var c: Color = Color("ff242e") if actor.boss else (Color("56e8ff") if actor.action in ["phantom", "light6", "heavy2", "heavy3"] else Color("ffb43c"))
			material_override.set_shader_parameter("tint", c)
		var pose: Transform3D = actor.rig.global_transform * actor.rig.get_bone_global_pose(actor.blade_id)
		var length: float = 1.24 if actor.boss else (1.16 if actor.action in ["phantom", "light6", "heavy2", "heavy3"] else 0.98)
		roots.append(pose.origin - pose.basis.z * 0.24)
		tips.append(pose.origin - pose.basis.z * (0.24 + length))
		if roots.size() > MAX_SAMPLES:
			roots.pop_front()
			tips.pop_front()
		warm = true
	elif not roots.is_empty():
		roots.pop_front()
		tips.pop_front()
		warm = false
	else:
		return

	strip.clear_surfaces()
	var n := roots.size()
	if n < 2:
		return

	var smooth_r: Array[Vector3] = []
	var smooth_t: Array[Vector3] = []
	for i in n - 1:
		var i0 := maxi(0, i - 1)
		var i1 := i
		var i2 := i + 1
		var i3 := mini(n - 1, i + 2)
		var steps := SUBDIV if i < n - 2 else SUBDIV + 1
		for s in steps:
			var f := float(s) / float(SUBDIV)
			smooth_r.append(_catmull(roots[i0], roots[i1], roots[i2], roots[i3], f))
			smooth_t.append(_catmull(tips[i0], tips[i1], tips[i2], tips[i3], f))

	var total := smooth_r.size()
	if total < 2:
		return
	var fade_a := minf(1.0, float(n) * 0.16)
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in total:
		var u := float(i) / float(total - 1)
		strip.surface_set_uv(Vector2(u, 0.0))
		strip.surface_set_color(Color(1, 1, 1, fade_a))
		strip.surface_add_vertex(smooth_r[i])
		strip.surface_set_uv(Vector2(u, 1.0))
		strip.surface_set_color(Color(1, 1, 1, fade_a))
		strip.surface_add_vertex(smooth_t[i])
	strip.surface_end()
