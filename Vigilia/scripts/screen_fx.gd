extends CanvasLayer

var rect := ColorRect.new()
var mat := ShaderMaterial.new()
var shock_t := 1.0
var shock_power := 0.0
var chroma := 0.0

func _ready():
	layer = 5
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mat.shader = preload("res://scripts/screen_fx.gdshader")
	rect.material = mat
	add_child(rect)

func pulse(screen_uv := Vector2(0.5, 0.5), shock := 0.85, ca := 0.75):
	shock_t = 0.0
	shock_power = maxf(shock_power, shock)
	chroma = maxf(chroma, ca)
	mat.set_shader_parameter("shock_center", screen_uv.clamp(Vector2(0.1, 0.1), Vector2(0.9, 0.9)))

func _process(dt: float):
	if shock_t < 1.0:
		shock_t = minf(1.0, shock_t + dt * 3.1)
		var rad := lerpf(0.02, 0.78, shock_t)
		var strength := shock_power * (1.0 - shock_t) * (1.0 - shock_t)
		mat.set_shader_parameter("shock_radius", rad)
		mat.set_shader_parameter("shock_strength", strength)
		if shock_t >= 1.0:
			shock_power = 0.0
	else:
		mat.set_shader_parameter("shock_strength", 0.0)
	if chroma > 0.0:
		chroma = maxf(0.0, chroma - dt * 3.8)
	mat.set_shader_parameter("aberration", chroma)
