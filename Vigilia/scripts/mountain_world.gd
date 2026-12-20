extends Node3D
const Opt=preload("res://scripts/options.gd")

# Cenario monumental de subida ao Templo chines ao por do sol (Forward+ Vulkan — Refinamento #1).
# Corredor matematicamente limpo (zero rocha invadindo escada/ponte/portal),
# vale aberto ao por do sol, cantaria limpa com corrimao continuo, cachoeira sem cortes
# e Carpa Espiritual gigante em ceu aberto emitindo pulso ecoante tipo golfinho.

var lamps:Array[OmniLight3D]=[]
var blocks:Array[Transform3D]=[]
var rng := RandomNumberGenerator.new()
var noise_tex := NoiseTexture2D.new()
var rock_mat := ShaderMaterial.new()
var stone_mat := ShaderMaterial.new()
var water_mat := ShaderMaterial.new()
var mist_mat := ShaderMaterial.new()
var pine_mat := ShaderMaterial.new()
var blossom_mat := ShaderMaterial.new()
var koi_mat := ShaderMaterial.new()

var wood_batches := {}
var pine_xforms: Array[Transform3D] = []
var blossom_xforms: Array[Transform3D] = []
var petals_mm := MultiMesh.new()
var petal_seeds: Array[Vector4] = []
var corridor_pts: Array[Vector4] = [] # xyz = ponto do caminho, w = raio livre

var koi := Node3D.new()
var koi_light := OmniLight3D.new()
var koi_pos := Vector3(18.0, 11.0, 12.0)
var koi_pulse_timer := 3.0
var koi_pulse_age := -1.0
var koi_call_wav: AudioStream
var mix := preload("res://scripts/sound_stage.gd").new()
var gate_light:=OmniLight3D.new()
var gate_pos := Vector3(0.0, 23.2, -46.0)
var gate_portal_mat: ShaderMaterial

var t := 0.0
var hero_progress := 0.0

func sample_path(u: float) -> Vector3:
	var s := clampf(u, 0.0, 1.0)
	var z := lerpf(44.0, -46.0, s)
	var x := -5.8 * sin(s * PI * 1.15) - 2.4 * sin(s * PI * 2.35) * (1.0 - s)
	if s > 0.85:
		x = lerpf(x, 0.0, smoothstep(0.85, 0.96, s))
	var y := 0.0
	if s < 0.16:
		y = lerpf(0.0, 2.4, smoothstep(0.0, 0.16, s))
	elif s < 0.46:
		y = lerpf(2.4, 10.6, (s - 0.16) / 0.30)
	elif s < 0.60:
		y = lerpf(10.6, 11.4, smoothstep(0.46, 0.60, s))
	elif s < 0.74:
		var b := (s - 0.60) / 0.14
		y = lerpf(11.4, 14.6, b) + sin(b * PI) * 1.15
	elif s < 0.93:
		y = lerpf(14.6, 23.0, (s - 0.74) / 0.19)
	else:
		y = lerpf(23.0, 23.2, (s - 0.93) / 0.07)
	return Vector3(x, y, z)

func path_tangent(u: float) -> Vector3:
	var a := sample_path(maxf(0.0, u - 0.004))
	var b := sample_path(minf(1.0, u + 0.004))
	return (b - a).normalized()

const PATH_STEPS:=170
# Os pés usam a altura da malha visível. A cápsula mantém a rampa lisa.
func tread_height(pos:Vector3,ramp:float,arc:float)->float:
	var u:=clampf((44.-pos.z)/90.,0.,1.)
	for i in 2:
		var axis:=path_tangent(u)
		axis.y=0.
		axis=axis.normalized()
		u=clampf(u+(pos-sample_path(u)).dot(axis)*absf(axis.z)/90.,0.,1.)
	var next:=float(floori(u*PATH_STEPS)+1)/PATH_STEPS
	if (next>.08 and next<.46) or (next>.74 and next<.925):
		var step:=sample_path(next-1./PATH_STEPS).y
		return lerpf(step,ramp,smoothstep(.02,.63,arc))
	return ramp

func path_width(u: float) -> float:
	if u < 0.07:
		return 3.4
	if u > 0.47 and u < 0.59:
		return lerpf(2.5, 4.4, sin(clampf((u - 0.47) / 0.12, 0.0, 1.0) * PI))
	if u > 0.92:
		return 4.6
	return 2.4

func _ready():
	rng.seed = 2026
	_precompute_corridor()
	_setup_materials()
	_setup_environment()
	_build_path_and_stairs()
	_build_mountains()
	_build_waterfall()
	_build_architecture()
	_build_lower_valley()
	_build_trees_and_leaves()
	_build_spirit_koi()
	_setup_audio()
	_flush_wood(self)
	_flush_stone()

func _precompute_corridor():
	corridor_pts.clear()
	for i in 72:
		var u := float(i) / 71.0
		var p := sample_path(u)
		corridor_pts.append(Vector4(p.x, p.y, p.z, path_width(u) + 3.4))
	# Espaco livre extra para o Pavilhao principal, Cachoeira e Portal do Cume
	corridor_pts.append(Vector4(0.6, 10.7, -3.5, 6.2))
	corridor_pts.append(Vector4(13.5, 16.0, -28.0, 7.2))
	corridor_pts.append(Vector4(gate_pos.x, gate_pos.y, gate_pos.z, 9.5))

func _clear_corridor(pt: Vector3) -> Vector3:
	var out := pt
	for c in corridor_pts:
		var dx := out.x - c.x
		var dz := out.z - c.z
		var dist2 := dx * dx + dz * dz
		var rad := c.w
		if dist2 < rad * rad and out.y > c.y - 1.3:
			var dist := sqrt(maxf(dist2, 0.0001))
			var t_push := 1.0 - smoothstep(rad * 0.45, rad, dist)
			# Rebaixa suavemente a rocha abaixo da escada/ponte para formar base natural sem invadir o caminho!
			var target_y := c.y - 1.35 - t_push * 1.4
			if out.y > target_y:
				out.y = lerpf(out.y, target_y, clampf(t_push * 1.25, 0.0, 1.0))
	return out

func _setup_materials():
	var fn := FastNoiseLite.new()
	fn.seed = 409
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.022
	fn.fractal_octaves = 5
	fn.fractal_gain = 0.55
	var n_sz := 256 if OS.has_feature("web") else 512
	noise_tex.width = n_sz
	noise_tex.height = n_sz
	noise_tex.seamless = true
	noise_tex.noise = fn

	rock_mat.shader = preload("res://scripts/mountain_rock.gdshader")
	rock_mat.set_shader_parameter("noise_tex", noise_tex)

	stone_mat.shader = preload("res://scripts/carved_stone.gdshader")
	stone_mat.set_shader_parameter("noise_tex", noise_tex)

	water_mat.shader = preload("res://scripts/waterfall.gdshader")
	water_mat.set_shader_parameter("noise_tex", noise_tex)

	mist_mat.shader = preload("res://scripts/mist_plume.gdshader")
	mist_mat.set_shader_parameter("noise_tex", noise_tex)

	pine_mat.shader = preload("res://scripts/foliage_wind.gdshader")
	pine_mat.set_shader_parameter("is_pine", true)
	pine_mat.set_shader_parameter("color_shadow", Color("1b3935"))
	pine_mat.set_shader_parameter("color_lit", Color("3f6b56"))
	pine_mat.set_shader_parameter("color_rim", Color("f7cb92"))
	pine_mat.set_shader_parameter("wind_strength", 0.08)

	blossom_mat.shader = preload("res://scripts/foliage_wind.gdshader")
	blossom_mat.set_shader_parameter("is_pine", false)
	blossom_mat.set_shader_parameter("color_shadow", Color("964a67"))
	blossom_mat.set_shader_parameter("color_lit", Color("f6adc4"))
	blossom_mat.set_shader_parameter("color_rim", Color("ffead0"))
	blossom_mat.set_shader_parameter("wind_strength", 0.14)

	koi_mat.shader = preload("res://scripts/koi_pulse.gdshader")
	koi_mat.set_shader_parameter("field", noise_tex)

func _setup_environment():
	var world := WorldEnvironment.new()
	add_child(world)
	var env := Environment.new()
	world.environment = env

	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://scripts/sunset_sky.gdshader")
	var sun_dir := Vector3(0.48, 0.20, -0.85).normalized()
	sky_mat.set_shader_parameter("sun_dir", sun_dir)
	env.sky.sky_material = sky_mat

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.82
	env.ambient_light_color = Color("b2c8e2")
	env.ambient_light_energy = 0.96

	# Forward+ ACES luminoso e limpo (estilo arte pintada refinada, sem sombra escura lamacenta)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.14
	env.tonemap_white = 5.5
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.12

	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.44
	env.glow_strength = 0.82
	env.glow_bloom = 0.15
	env.glow_hdr_threshold = 0.96
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	var is_web := Opt.compatible() or Opt.quality==2
	env.ssao_enabled = not is_web
	env.ssao_radius = 1.35
	env.ssao_intensity = 1.35
	env.ssao_power = 1.3

	env.ssil_enabled = not is_web and Opt.quality==0
	env.ssil_radius = 4.6
	env.ssil_intensity = 0.92

	env.volumetric_fog_enabled = not is_web and Opt.quality==0
	env.volumetric_fog_density = 0.0046
	env.volumetric_fog_albedo = Color("ebd8dc")
	env.volumetric_fog_emission = Color("6e5d70")
	env.volumetric_fog_emission_energy = 0.28
	env.volumetric_fog_anisotropy = 0.72
	env.volumetric_fog_length = 175.0
	env.volumetric_fog_sky_affect = 0.42
	if is_web:
		env.fog_enabled = true
		env.fog_density = 0.0052
		env.fog_light_color = Color("d8b5c2")
		env.fog_light_energy = 0.92

	# Sol poente quente banhando diretamente as escadarias, pavilhao, cachoeira e cerejeiras
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(sun_dir * 60.0, Vector3.ZERO, Vector3.UP)
	sun.light_color = Color("ffc286")
	sun.light_energy = 2.65
	sun.light_volumetric_fog_energy = 1.85
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if is_web else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 145.0
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.1

	# Luz celeste fria de preenchimento (alto contraste artistico azul-prata vs ambar do sol)
	var fill := DirectionalLight3D.new()
	add_child(fill)
	fill.rotation_degrees = Vector3(-48, -142, 0)
	fill.light_color = Color("9cc8f2")
	fill.light_energy = 0.92
	fill.shadow_enabled = false

func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3):
	var n := (b - a).cross(c - a).normalized()
	for p in [a, c, b, a, d, c]:
		st.set_normal(n)
		st.add_vertex(p)

func _add_box_to_st(st: SurfaceTool, xf: Transform3D, sz: Vector3):
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var v := [
		xf * Vector3(-hx, -hy, -hz), xf * Vector3(hx, -hy, -hz),
		xf * Vector3(hx, hy, -hz), xf * Vector3(-hx, hy, -hz),
		xf * Vector3(-hx, -hy, hz), xf * Vector3(hx, -hy, hz),
		xf * Vector3(hx, hy, hz), xf * Vector3(-hx, hy, hz)
	]
	_add_quad(st, v[3], v[2], v[6], v[7])
	_add_quad(st, v[0], v[4], v[5], v[1])
	_add_quad(st, v[0], v[1], v[2], v[3])
	_add_quad(st, v[5], v[4], v[7], v[6])
	_add_quad(st, v[4], v[0], v[3], v[7])
	_add_quad(st, v[1], v[5], v[6], v[2])

# Extruda um corrimao/perfil inclinado continuo entre dois pontos (sem efeito escadinha!).
func _add_rail_seg(st: SurfaceTool, a: Vector3, b: Vector3, right: Vector3, half_w: float, y0: float, y1: float):
	var al0 := a - right * half_w + Vector3.UP * y0
	var ar0 := a + right * half_w + Vector3.UP * y0
	var al1 := a - right * half_w + Vector3.UP * y1
	var ar1 := a + right * half_w + Vector3.UP * y1
	var bl0 := b - right * half_w + Vector3.UP * y0
	var br0 := b + right * half_w + Vector3.UP * y0
	var bl1 := b - right * half_w + Vector3.UP * y1
	var br1 := b + right * half_w + Vector3.UP * y1
	_add_quad(st, al1, ar1, br1, bl1) # topo
	_add_quad(st, al0, bl0, br0, ar0) # base
	_add_quad(st, bl0, al0, al1, bl1) # esq
	_add_quad(st, ar0, br0, br1, ar1) # dir

func _wood_poly(c: String, a: Vector3, b: Vector3, d: Vector3, e: Vector3):
	if not wood_batches.has(c):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		wood_batches[c] = st
	var st: SurfaceTool = wood_batches[c]
	var n := (b - a).cross(d - a).normalized()
	for p in [a, d, b, a, e, d]:
		st.set_normal(n)
		st.add_vertex(p)

func _wood_box(c: String, xf: Transform3D, sz: Vector3):
	if not wood_batches.has(c):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		wood_batches[c] = st
	_add_box_to_st(wood_batches[c], xf, sz)

func _wood_beam(c: String, a: Vector3, b: Vector3, r0: float, r1 := -1.0, segs := 8):
	var axis := (b - a)
	if axis.length_squared() < 0.0001:
		return
	axis = axis.normalized()
	var u := axis.cross(Vector3.FORWARD if absf(axis.z) < 0.9 else Vector3.UP).normalized()
	var v := axis.cross(u)
	if r1 < 0.0:
		r1 = r0
	for i in segs:
		var ang0 := TAU * i / segs
		var ang1 := TAU * (i + 1) / segs
		var p := u * cos(ang0) + v * sin(ang0)
		var q := u * cos(ang1) + v * sin(ang1)
		_wood_poly(c, a + p * r0, a + q * r0, b + q * r1, b + p * r1)

func _flush_wood(parent: Node3D):
	for c in wood_batches:
		var mi := MeshInstance3D.new()
		mi.mesh = wood_batches[c].commit()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(c)
		mat.roughness = 0.72
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if c in ["ffba62", "ffe09a", "ff9944", "6cf0ff"]:
			mat.emission_enabled = true
			mat.emission = Color(c)
			mat.emission_energy_multiplier = 2.6
			mat.roughness = 0.30
		elif c in ["d8ae66", "b88e4c"]:
			mat.metallic = 0.48
			mat.roughness = 0.34
		mi.material_override = mat
		parent.add_child(mi)
		preload("res://scripts/camera_guard.gd").obstacle(mi)
	wood_batches.clear()

func _build_path_and_stairs():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_faces := PackedVector3Array()

	var steps := PATH_STEPS
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_dl := Vector3.ZERO
	var prev_dr := Vector3.ZERO

	for i in steps + 1:
		var u := float(i) / float(steps)
		var p := sample_path(u)
		var tang := path_tangent(u)
		var flat_t := Vector3(tang.x, 0.0, tang.z).normalized()
		var right := flat_t.cross(Vector3.UP).normalized()
		var w := path_width(u)

		var l := p - right * w
		var r := p + right * w
		var depth := 5.5 if (u > 0.60 and u < 0.74) else 10.5
		var dl := l + Vector3.DOWN * depth
		var dr := r + Vector3.DOWN * depth

		if i > 0:
			# Colisao continua suave + guard-rail lateral invisivel
			col_faces.append_array([prev_l, r, prev_r, prev_l, l, r])
			var wl0 := prev_l + Vector3.UP * 2.2
			var wl1 := l + Vector3.UP * 2.2
			var wr0 := prev_r + Vector3.UP * 2.2
			var wr1 := r + Vector3.UP * 2.2
			col_faces.append_array([prev_l, wl0, wl1, prev_l, wl1, l])
			col_faces.append_array([prev_r, r, wr1, prev_r, wr1, wr0])

			# Piso continuo suave em patamares/pontes (zero listras zebra!) e degraus esculpidos nas escadas
			var is_stair := (u > 0.08 and u < 0.46) or (u > 0.74 and u < 0.925)
			if is_stair:
				var tread_l := Vector3(l.x, prev_l.y, l.z)
				var tread_r := Vector3(r.x, prev_r.y, r.z)
				# Espelho vertical + piso horizontal limpo do degrau
				_add_quad(st, prev_l, prev_r, tread_r, tread_l)
				_add_quad(st, tread_l, tread_r, r, l)
			else:
				_add_quad(st, prev_l, prev_r, r, l)

			# Paredes laterais de cantaria sob a escada/ponte
			if not (u > 0.62 and u < 0.72):
				_add_quad(st, prev_l, l, dl, prev_dl)
				_add_quad(st, r, prev_r, prev_dr, dr)
			else:
				var arch_d := 1.4
				_add_quad(st, prev_l, l, l + Vector3.DOWN * arch_d, prev_l + Vector3.DOWN * arch_d)
				_add_quad(st, r, prev_r, prev_r + Vector3.DOWN * arch_d, r + Vector3.DOWN * arch_d)
				_add_quad(st, prev_l + Vector3.DOWN * arch_d, l + Vector3.DOWN * arch_d, r + Vector3.DOWN * arch_d, prev_r + Vector3.DOWN * arch_d)

			# Balaustrada chinesa continua (acompanhando a rampa suavemente!)
			for side: float in [-1.0, 1.0]:
				var skip_pav: bool = side > 0.0 and u > 0.485 and u < 0.575
				if skip_pav:
					continue
				var edge0: Vector3 = (prev_r if side > 0.0 else prev_l) - right * (side * 0.14)
				var edge1: Vector3 = (r if side > 0.0 else l) - right * (side * 0.14)
				_add_rail_seg(st, edge0, edge1, right, 0.16, -0.05, 0.24) # rodape
				_add_rail_seg(st, edge0, edge1, right, 0.09, 0.24, 0.68)  # painel central
				_add_rail_seg(st, edge0, edge1, right, 0.15, 0.68, 0.84)  # corrimao superior continuo

				if i % 6 == 0:
					var post_p: Vector3 = edge1
					var p_xf := Transform3D(Basis(right, Vector3.UP, -flat_t), post_p)
					_repeat_stone(Transform3D(p_xf.basis, post_p + Vector3.UP * 0.56), Vector3(0.32, 1.12, 0.32))
					_repeat_stone(Transform3D(p_xf.basis, post_p + Vector3.UP * 1.18), Vector3(0.40, 0.10, 0.40))
					_repeat_stone(Transform3D(p_xf.basis, post_p + Vector3.UP * 1.30), Vector3(0.20, 0.16, 0.20))

				if i % 18 == 6:
					_build_stone_lantern(st, edge1 + right * (side * 0.36), i % 36 == 6)

		prev_l = l
		prev_r = r
		prev_dl = dl
		prev_dr = dr

	var path_mesh := MeshInstance3D.new()
	path_mesh.mesh = st.commit()
	path_mesh.material_override = stone_mat
	add_child(path_mesh)
	preload("res://scripts/camera_guard.gd").obstacle(path_mesh)

	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(col_faces)
	col.shape = shape
	body.add_child(col)
	add_child(body)

func _build_stone_lantern(st: SurfaceTool, pos: Vector3, with_light: bool):
	var xf := Transform3D(Basis.IDENTITY, pos)
	_repeat_stone(Transform3D(xf.basis, pos + Vector3.UP * 0.52), Vector3(0.38, 1.04, 0.38))
	_repeat_stone(Transform3D(xf.basis, pos + Vector3.UP * 1.10), Vector3(0.56, 0.12, 0.56))
	_repeat_stone(Transform3D(xf.basis, pos + Vector3.UP * 1.62), Vector3(0.72, 0.14, 0.72))
	_repeat_stone(Transform3D(xf.basis, pos + Vector3.UP * 1.80), Vector3(0.40, 0.20, 0.40))
	_wood_box("ffba62", Transform3D(Basis.IDENTITY, pos + Vector3.UP * 1.36), Vector3(0.28, 0.38, 0.28))
	if with_light:
		var lamp := OmniLight3D.new()
		lamp.position = pos + Vector3.UP * 1.48
		lamp.light_color = Color("ffae58")
		lamp.light_energy = 2.4
		lamp.omni_range = 8.5
		lamps.append(lamp)
		add_child(lamp)

func _build_peak(st: SurfaceTool, center: Vector3, rx: float, rz: float, height: float, seed_id: int, craggy := 1.0, clear_path := true):
	var r_rng := RandomNumberGenerator.new()
	r_rng.seed = seed_id
	var segs := 36
	var rings := 24
	var lean_x := r_rng.randf_range(-0.12, 0.12)
	var lean_z := r_rng.randf_range(-0.10, 0.10)
	var phase1 := r_rng.randf() * TAU
	var phase2 := r_rng.randf() * TAU
	var grid: Array = []

	for j in rings + 1:
		var v := float(j) / float(rings)
		var row: Array[Vector3] = []
		var profile := pow(1.0 - pow(v, 2.3), 0.56)
		if j == rings:
			profile = 0.03
		for i in segs:
			var ang := TAU * float(i) / float(segs)
			var flute := 1.0 + craggy * (0.19 * sin(ang * 3.0 + phase1) + 0.12 * cos(ang * 5.0 + v * 3.0 + phase2) + 0.06 * sin(ang * 8.0 - v * 5.0))
			var ledge := 1.0 + 0.08 * sin(v * PI * 6.5 + phase1) * (1.0 - v * 0.4)
			var px := cos(ang) * rx * profile * flute * ledge + height * v * lean_x
			var pz := sin(ang) * rz * profile * flute * ledge + height * v * lean_z
			var py := v * height + craggy * 1.2 * sin(ang * 4.0 + phase2) * sin(v * PI)
			var wp := center + Vector3(px, py, pz)
			if clear_path:
				wp = _clear_corridor(wp)
			row.append(wp)
		grid.append(row)

	for j in rings:
		for i in segs:
			var ni := (i + 1) % segs
			_add_quad(st, grid[j][i], grid[j][ni], grid[j + 1][ni], grid[j + 1][i])

func _build_mountains():
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Penhascos gemeos da Cachoeira posicionados limpos a direita/fundo do mirante (sem invadir a escadaria!)
	_build_peak(st, Vector3(6.5, -14.0, -34.0), 9.5, 9.0, 52.0, 101, 1.05, true)
	_build_peak(st, Vector3(26.5, -16.0, -28.0), 12.5, 11.5, 58.0, 102, 1.15, true)
	_build_peak(st, Vector3(16.5, -18.0, -44.0), 14.0, 10.0, 54.0, 103, 0.85, true)

	# Encostas a ESQUERDA sustentando a escada (mais recuadas no inicio para o sol poente banhar toda a subida!)
	_build_peak(st, Vector3(-26.0, -16.0, 24.0), 12.5, 13.5, 25.0, 201, 0.95, true)
	_build_peak(st, Vector3(-25.0, -14.0, -2.0), 13.0, 14.0, 40.0, 202, 1.0, true)
	_build_peak(st, Vector3(-21.0, -12.0, -30.0), 14.0, 13.0, 48.0, 205, 1.05, true)
	# Pico de sustentacao solido sob o Templo distante (limpo do Portal do Cume!)
	_build_peak(st, Vector3(20.0, -14.0, -58.0), 17.5, 14.0, 56.5, 208, 0.85, true)
	# Plataformas de rocha SOB a ponte e o cume
	_build_peak(st, Vector3(4.5, -24.0, 10.0), 10.0, 9.0, 29.0, 203, 0.85, true)
	_build_peak(st, Vector3(0.0, -16.0, -54.0), 20.0, 14.0, 38.0, 206, 0.65, true)

	# Cordilheira chinesa distante recortada no horizonte dourado do por do sol (deixando o sol visivel!)
	var distant := [
		[Vector3(-82, -32, -88), 26, 22, 88, 301],
		[Vector3(-38, -32, -118), 28, 24, 96, 302],
		[Vector3(10, -36, -138), 30, 24, 92, 303],
		[Vector3(78, -34, -122), 26, 22, 82, 304],
		[Vector3(114, -30, -72), 26, 22, 88, 305],
		[Vector3(98, -28, -8), 24, 22, 76, 306],
		[Vector3(-88, -28, -34), 24, 22, 82, 307],
		[Vector3(-72, -28, 34), 24, 22, 68, 308],
		[Vector3(86, -30, 52), 24, 22, 66, 309]
	]
	for d in distant:
		_build_peak(st, d[0], d[1], d[2], d[3], d[4], 1.25, false)

	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = rock_mat
	add_child(m)
	preload("res://scripts/camera_guard.gd").obstacle(m)

func _build_waterfall():
	# Cachoeira limpa entre os picos gemeos (x=15.5, z=-29.5 — totalmente livre de intersecao de rocha!)
	var layers := [
		[Vector3(15.5, 16.5, -29.8), Vector2(11.5, 42.0), -0.36, 0.56],
		[Vector3(15.1, 15.8, -29.0), Vector2(8.6, 40.0), -0.36, 0.72],
		[Vector3(19.2, 14.5, -27.5), Vector2(4.0, 35.0), -0.48, 0.64]
	]
	for l in layers:
		var wf := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = l[1]
		plane.subdivide_width = 14
		plane.subdivide_depth = 22
		plane.orientation = PlaneMesh.FACE_Z
		wf.mesh = plane
		wf.position = l[0]
		wf.rotation.y = l[2]
		wf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wm := water_mat.duplicate() as ShaderMaterial
		wm.set_shader_parameter("speed", l[3])
		wf.material_override = wm
		add_child(wf)

	# Spray de nevoa na base da cachoeira + mar de nuvens luminoso no vale aberto abaixo
	for i in 20:
		var p := MeshInstance3D.new()
		var q := QuadMesh.new()
		var is_spray := i < 9
		q.size = Vector2.ONE * (rng.randf_range(12.0, 20.0) if is_spray else rng.randf_range(34.0, 58.0))
		p.mesh = q
		if is_spray:
			p.position = Vector3(15.5 + rng.randf_range(-5.5, 5.5), rng.randf_range(-2.0, 5.0), -26.5 + rng.randf_range(-3.0, 3.0))
		else:
			p.position = Vector3(rng.randf_range(6.0, 62.0), rng.randf_range(-10.0, -2.5), rng.randf_range(-56.0, 36.0))
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mm := mist_mat.duplicate() as ShaderMaterial
		mm.set_shader_parameter("opacity", 0.32 if is_spray else 0.26)
		mm.set_shader_parameter("speed", 0.08 if is_spray else 0.022)
		p.material_override = mm
		add_child(p)

func _build_curved_roof(center: Vector3, w: float, d: float, h: float, yaw := 0.0):
	var rot := Basis(Vector3.UP, yaw)
	var roof_st := SurfaceTool.new()
	roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var prev: Array[Vector3] = []
			for i in 17:
				var u := float(i) / 16.0
				var row: Array[Vector3] = []
				for j in 9:
					var v := float(j) / 8.0
					var lp := Vector3(
						sx * (w - 0.7 + 0.7 * v) * u,
						h * (1.0 - v) * (1.0 - v) + 0.62 * pow(u, 4.0) * (0.35 + 0.65 * v),
						sz * v * d
					)
					var wp := center + rot * lp
					row.append(wp)
					if j > 0 and i > 0:
						for p in [prev[j - 1], wp, prev[j], prev[j - 1], row[j - 1], wp]:
							roof_st.add_vertex(p)
				if i > 0:
					_wood_beam("8ca4b8", prev[8], row[8], 0.055, 0.055, 5)
					_wood_beam("822e38", prev[8] + Vector3.DOWN * 0.10, row[8] + Vector3.DOWN * 0.10, 0.08, 0.08, 5)
				prev = row
			var tip := center + rot * Vector3(w * sx, 0.62, sz * d)
			_wood_beam("d8ae66", tip, tip + rot * Vector3(sx * 0.34, 0.56, sz * 0.18), 0.08, 0.014, 5)
	roof_st.index()
	roof_st.generate_normals()
	var roof_mi := MeshInstance3D.new()
	roof_mi.mesh = roof_st.commit()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color("324660")
	rmat.roughness = 0.62
	rmat.metallic = 0.08
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	roof_mi.material_override = rmat
	add_child(roof_mi)
	preload("res://scripts/camera_guard.gd").obstacle(roof_mi)
	_wood_beam("627c96", center + rot * Vector3(-w + 0.8, h + 0.12, 0.0), center + rot * Vector3(w - 0.8, h + 0.12, 0.0), 0.13, 0.13, 6)

func _build_pavilion(pos: Vector3, scale_f := 1.0, yaw := 0.0, stilts := 0.0):
	var rot := Basis(Vector3.UP, yaw)
	_wood_box("5a6e84", Transform3D(rot, pos + Vector3.DOWN * 0.24 * scale_f), Vector3(4.8, 0.52, 4.8) * scale_f)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var corner: Vector3 = pos + rot * (Vector3(sx * 1.78, 0.0, sz * 1.78) * scale_f)
			_wood_beam("96353c", corner, corner + Vector3.UP * (3.4 * scale_f), 0.125 * scale_f, 0.11 * scale_f, 8)
			_wood_beam("d8ae66", corner, corner + Vector3.UP * (0.28 * scale_f), 0.175 * scale_f, 0.155 * scale_f, 8)
			_wood_beam("d8ae66", corner + Vector3.UP * (3.1 * scale_f), corner + Vector3.UP * (3.32 * scale_f), 0.16 * scale_f, 0.16 * scale_f, 8)
			if stilts > 0.0:
				_wood_beam("423138", corner, corner + Vector3.DOWN * stilts, 0.14 * scale_f, 0.12 * scale_f, 6)
	# Guarda-corpo chines decorativo nos 3 lados externos do pavilhao
	for side_z: float in [-1.0, 1.0]:
		_wood_box("7c2d36", Transform3D(rot, pos + rot * (Vector3(0.0, 0.72, side_z * 1.78) * scale_f)), Vector3(3.4, 0.10, 0.12) * scale_f)
		_wood_box("692530", Transform3D(rot, pos + rot * (Vector3(0.0, 0.36, side_z * 1.78) * scale_f)), Vector3(3.4, 0.08, 0.08) * scale_f)
	_wood_box("7c2d36", Transform3D(rot, pos + rot * (Vector3(1.78, 0.72, 0.0) * scale_f)), Vector3(0.12, 0.10, 3.4) * scale_f)

	# Vigas superiores trabalhadas + telhado duplo curvo + lanterna dourada
	_wood_box("742b35", Transform3D(rot, pos + Vector3.UP * (3.32 * scale_f)), Vector3(4.1, 0.28, 4.1) * scale_f)
	_wood_box("d8ae66", Transform3D(rot, pos + Vector3.UP * (3.16 * scale_f)), Vector3(4.2, 0.07, 4.2) * scale_f)
	_build_curved_roof(pos + Vector3.UP * (3.45 * scale_f), 3.45 * scale_f, 3.45 * scale_f, 1.28 * scale_f, yaw)
	_build_curved_roof(pos + Vector3.UP * (4.78 * scale_f), 2.15 * scale_f, 2.15 * scale_f, 0.96 * scale_f, yaw)
	_wood_beam("ffba62", pos + Vector3.UP * (2.35 * scale_f), pos + Vector3.UP * (2.88 * scale_f), 0.20 * scale_f, 0.22 * scale_f, 8)
	_wood_beam("d8ae66", pos + Vector3.UP * (2.88 * scale_f), pos + Vector3.UP * (3.30 * scale_f), 0.03 * scale_f, 0.03 * scale_f, 5)
	var lamp := OmniLight3D.new()
	lamp.position = pos + Vector3.UP * (2.4 * scale_f)
	lamp.light_color = Color("ffb05a")
	lamp.light_energy = 4.0 * scale_f
	lamp.omni_range = 12.5 * scale_f
	add_child(lamp)

func _build_architecture():
	# 1. Pavilhao contemplativo no mirante (com vista direta para a Cachoeira, Por do Sol e Carpa!)
	_build_pavilion(Vector3(0.7, 10.85, -3.5), 1.05, -0.22, 6.0)

	# 2. Dois pavilhoes chineses suspensos na parede do penhasco a direita da cachoeira
	_build_pavilion(Vector3(25.5, 19.0, -19.0), 1.12, -1.15, 11.0)
	_build_pavilion(Vector3(24.0, 29.5, -26.5), 0.96, -0.95, 9.0)

	# 3. Complexo do Templo distante assentado firmemente no pico sobre a cachoeira
	var top_p := Vector3(20.0, 41.0, -58.0)
	_wood_box("4e627a", Transform3D(Basis.IDENTITY, top_p + Vector3.DOWN * 3.5), Vector3(14.5, 8.0, 9.0))
	_wood_box("78313c", Transform3D(Basis.IDENTITY, top_p + Vector3.UP * 2.2), Vector3(13.5, 4.4, 7.0))
	_build_curved_roof(top_p + Vector3.UP * 4.5, 9.6, 5.2, 2.2, 0.06)
	_wood_box("5e313e", Transform3D(Basis.IDENTITY, top_p + Vector3.UP * 7.2), Vector3(8.5, 2.4, 4.6))
	_build_curved_roof(top_p + Vector3.UP * 8.5, 6.5, 3.6, 1.7, 0.06)

	# 4. Grande Portal Paifang no Cume (entrada iluminada para o Duelo do Eclipse!)
	var gp := gate_pos
	for sx: float in [-1.0, 1.0]:
		var px: Vector3 = gp + Vector3(sx * 3.3, 0.0, 0.0)
		_wood_beam("96343c", px, px + Vector3.UP * 6.4, 0.27, 0.23, 10)
		_wood_beam("d8ae66", px, px + Vector3.UP * 0.48, 0.35, 0.31, 10)
		var px2: Vector3 = gp + Vector3(sx * 5.2, 0.0, 0.0)
		_wood_beam("862e36", px2, px2 + Vector3.UP * 4.8, 0.21, 0.18, 8)
		var br: Vector3 = gp + Vector3(sx * 4.1, 0.0, 2.4)
		_wood_beam("4a5c72", br, br + Vector3.UP * 1.1, 0.36, 0.26, 6)
		_wood_beam("ffba62", br + Vector3.UP * 1.1, br + Vector3.UP * 1.55, 0.30, 0.10, 8)
	_wood_box("7e2e3a", Transform3D(Basis.IDENTITY, gp + Vector3.UP * 5.7), Vector3(11.4, 0.70, 0.65))
	_wood_box("d8ae66", Transform3D(Basis.IDENTITY, gp + Vector3.UP * 5.72), Vector3(11.2, 0.12, 0.72))
	_build_curved_roof(gp + Vector3.UP * 6.2, 6.3, 2.1, 1.55, 0.0)
	_build_curved_roof(gp + Vector3.UP * 8.0, 4.2, 1.5, 1.15, 0.0)

	var portal := MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(6.0, 5.4)
	portal.mesh = pq
	portal.position = gp + Vector3.UP * 2.75
	portal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate_portal_mat = ShaderMaterial.new()
	gate_portal_mat.shader = preload("res://scripts/sonar_ring.gdshader")
	gate_portal_mat.set_shader_parameter("tint", Color("ffd682"))
	gate_portal_mat.set_shader_parameter("opacity", 0.42)
	portal.material_override = gate_portal_mat
	add_child(portal)

	var glamp := gate_light
	glamp.position = gp + Vector3(0.0, 3.2, 2.0)
	glamp.light_color = Color("ffc672")
	glamp.light_energy = 7.2
	glamp.omni_range = 18.0
	add_child(glamp)

func _build_chinese_tree(pos: Vector3, is_blossom: bool, sc := 1.0):
	var bark := "52363c" if is_blossom else "42343a"
	var lean := Vector3(rng.randf_range(-0.9, 0.9), 0.0, rng.randf_range(-0.8, 0.8)) * sc
	var mid := pos + Vector3(lean.x * 0.45, 2.1 * sc, lean.z * 0.45)
	var crown := pos + Vector3(lean.x, 3.9 * sc, lean.z)
	# Tronco ancorado fundo (-3.2m) para nunca flutuar em encostas!
	_wood_beam(bark, pos + Vector3.DOWN * 3.2, mid, 0.34 * sc, 0.22 * sc, 8)
	_wood_beam(bark, mid, crown, 0.22 * sc, 0.14 * sc, 7)

	var branches := 8 if is_blossom else 7
	for i in branches:
		var ang := TAU * float(i) / float(branches) + rng.randf_range(-0.32, 0.32)
		var reach := rng.randf_range(1.7, 3.2) * sc
		var lift := rng.randf_range(0.5, 2.2) * sc if is_blossom else rng.randf_range(-0.2, 1.5) * sc
		var elbow := crown + Vector3(cos(ang) * reach * 0.52, lift * 0.45, sin(ang) * reach * 0.52)
		var tip := crown + Vector3(cos(ang) * reach, lift, sin(ang) * reach)
		_wood_beam(bark, crown, elbow, 0.12 * sc, 0.07 * sc, 6)
		_wood_beam(bark, elbow, tip, 0.07 * sc, 0.03 * sc, 5)

		# Folhagem mais fina e delicada (mais clusters menores = visual de pintura refinada!)
		var count := 54 if is_blossom else 48
		for k in count:
			var rad := rng.randf_range(0.12, 1.25 if is_blossom else 1.45) * sc
			var a2 := rng.randf() * TAU
			var dy := rng.randf_range(-0.42, 0.62) * sc if is_blossom else rng.randf_range(-0.18, 0.28) * sc
			var lp := tip + Vector3(cos(a2) * rad, dy, sin(a2) * rad)
			var card_s := rng.randf_range(0.42, 0.76) * sc
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.55, 0.55)) * Basis.from_scale(Vector3.ONE * card_s)
			if is_blossom:
				blossom_xforms.append(Transform3D(b, lp))
			else:
				pine_xforms.append(Transform3D(b, lp))

func _build_trees_and_leaves():
	# Arvores emoldurando a vista sem nunca tampar a camera inicial nem flutuar!
	var trees := [
		[Vector3(-9.2, 1.2, 34.0), false, 1.15],
		[Vector3(5.6, 1.2, 33.0), true, 1.02],
		[Vector3(-11.4, 4.4, 20.0), true, 1.22],
		[Vector3(3.4, 4.6, 17.5), false, 1.05],
		[Vector3(-12.2, 8.2, 6.0), true, 1.28],
		[Vector3(-10.2, 10.6, -4.5), true, 1.32], # Cerejeira heroica no mirante
		[Vector3(-10.6, 12.2, -16.5), false, 1.22],
		[Vector3(3.6, 13.4, -20.5), true, 1.05],
		[Vector3(-8.4, 17.2, -28.0), true, 1.24],
		[Vector3(6.2, 17.6, -30.5), false, 1.12],
		[Vector3(-8.2, 21.8, -40.0), true, 1.24],
		[Vector3(8.0, 22.0, -41.0), true, 1.24],
		[Vector3(10.5, 32.5, -31.5), false, 1.28], # Pinheiro chines no topo da cachoeira!
		[Vector3(22.5, 16.5, -15.5), false, 1.08]
	]
	for tr in trees:
		_build_chinese_tree(tr[0], tr[1], tr[2])

	for pair in [[pine_xforms, pine_mat], [blossom_xforms, blossom_mat]]:
		var list: Array = pair[0]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var quad := QuadMesh.new()
		quad.size = Vector2(1.0, 1.0)
		mm.mesh = quad
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = pair[1]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mmi)

	# 1.200 folhas e petalas iluminadas caindo suavemente
	petals_mm.transform_format = MultiMesh.TRANSFORM_3D
	petals_mm.use_colors = true
	var leaf_mesh := QuadMesh.new()
	leaf_mesh.size = Vector2(0.09, 0.14)
	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_mat.roughness = 0.62
	leaf_mat.emission_enabled = true
	leaf_mat.emission = Color("ffc8a4")
	leaf_mat.emission_energy_multiplier = 0.32
	leaf_mesh.material = leaf_mat
	petals_mm.mesh = leaf_mesh
	petals_mm.instance_count = 1200
	petal_seeds.clear()
	for i in 1200:
		var u := rng.randf()
		var base_p := sample_path(u)
		petal_seeds.append(Vector4(
			base_p.x + rng.randf_range(-16.0, 20.0),
			base_p.y + rng.randf_range(0.5, 15.0),
			base_p.z + rng.randf_range(-10.0, 10.0),
			rng.randf() * TAU
		))
		var col := Color("ffb6ca") if i % 3 != 0 else Color("ffd682")
		petals_mm.set_instance_color(i, col)
	var petals_node := MultiMeshInstance3D.new()
	petals_node.multimesh = petals_mm
	petals_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(petals_node)

func _build_spirit_koi():
	add_child(koi)
	var fish := MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in 53:
		var f := float(i) / 52.0
		var cross_section: Array[Vector3] = []
		var width: float = pow(maxf(0.0001, sin(PI * pow(f, 0.73))), 0.57) * (1.49 - 0.89 * f) + 0.106 * f
		for j in 28:
			var a := TAU * float(j) / 28.0
			var p := Vector3(-f * 8.25, sin(a) * width + 0.09 * sin(f * PI * 2.0), cos(a) * width * 0.74)
			cross_section.append(p)
			if i > 0:
				for pair in [[i - 1, j - 1], [i - 1, j], [i, j], [i - 1, j - 1], [i, j], [i, j - 1]]:
					var k: int = posmod(pair[1], 28)
					var q: Vector3 = (cross_section if pair[0] == i else rings[i - 1])[k] if k < cross_section.size() or pair[0] != i else Vector3(-f * 8.25, sin(TAU * k / 28.0) * width + 0.09 * sin(f * PI * 2.0), cos(TAU * k / 28.0) * width * 0.74)
					st.set_uv(Vector2(pair[0] / 52.0, (pair[1] + 1) / 28.0))
					st.set_normal(Vector3(0.34 - pair[0] / 67.0, sin(TAU * k / 28.0), cos(TAU * k / 28.0)).normalized())
					st.add_vertex(q)
		rings.append(cross_section)
	fish.mesh = st.commit()
	fish.material_override = koi_mat
	fish.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	koi.add_child(fish)

	var fins := MeshInstance3D.new()
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		for part in 3:
			var old_a := Vector3.ZERO
			var old_b := Vector3.ZERO
			for j in 24:
				var f := float(j) / 23.0
				var a := Vector3(-7.99 - 0.25 * f, s * 0.18 * f, 0.0)
				var b := Vector3(-9.48 - 2.35 * pow(f, 2.0), s * (0.04 + 2.15 * f), 0.38 * sin(4.0 * f))
				if part == 1:
					a = Vector3(-2.34 - f, -0.23, 0.57 * s)
					b = Vector3(-2.77 - 2.75 * f, -0.76 - 0.45 * sin(PI * f), s * (0.76 + 1.48 * sin(PI * f * 0.73)))
				if part == 2:
					a = Vector3(-2.03 - 3.9 * f, 0.56, 0.06 * s)
					b = Vector3(-2.25 - 4.12 * f, 0.57 + 1.25 * pow(sin(PI * f), 0.7), 0.17 * s)
				if j > 0:
					for vtx in [old_a, old_b, a, old_b, b, a]:
						fan.set_uv(Vector2(f, 2.0))
						fan.set_normal(Vector3.UP)
						fan.add_vertex(vtx)
				old_a = a
				old_b = b
	fins.mesh = fan.commit()
	fins.material_override = koi_mat
	fins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	koi.add_child(fins)

	koi.scale = Vector3.ONE * 1.48
	koi_light.light_color = Color("76f2ff")
	koi_light.light_energy = 2.4
	koi_light.omni_range = 32.0
	koi.add_child(koi_light)

func trigger_koi_pulse():
	koi_pulse_age = 0.0
	for idx in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		# Aneis acusticos finos e delicados (sem grossura solida tampando o ceu!)
		torus.inner_radius = 0.972
		torus.outer_radius = 1.0
		torus.rings = 48
		torus.ring_segments = 16
		ring.mesh = torus
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rmat := ShaderMaterial.new()
		rmat.shader = preload("res://scripts/sonar_ring.gdshader")
		rmat.set_shader_parameter("tint", Color("5eeeff") if idx != 1 else Color("ffd47a"))
		rmat.set_shader_parameter("opacity", 0.0)
		ring.material_override = rmat
		add_child(ring)
		ring.position = koi.position
		ring.rotation = Vector3(PI * 0.5 + idx * 0.12, koi.rotation.y, 0.0)
		ring.scale = Vector3.ONE * 1.6
		var delay := idx * 0.28
		var tw := ring.create_tween()
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.set_parallel(true)
		tw.tween_property(ring, "scale", Vector3.ONE * (22.0 + idx * 5.0), 2.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(x): rmat.set_shader_parameter("opacity", sin(x * PI) * 0.52), 0.0, 1.0, 2.5)
		tw.chain().tween_callback(ring.queue_free)

	mix.cue("koi")

func _setup_audio():
	add_child(mix)
	mix.setup(true)
	koi_call_wav = mix.sounds["koi"]

func stop_audio():
	mix.stop()

func update_world(dt: float, progress: float):
	t += dt
	hero_progress = clampf(progress, 0.0, 1.0)

	# Carpa Espiritual gigante nadando no vale aberto do por do sol, acompanhando a Cha ao longe!
	var anchor := sample_path(clampf(hero_progress + 0.14, 0.06, 0.94))
	var target_koi := Vector3(
		anchor.x + 28.0 + 7.0 * cos(t * 0.26),
		anchor.y + 12.0 + 3.0 * sin(t * 0.42),
		anchor.z - 8.0 + 8.5 * sin(t * 0.26)
	)
	var path_now:=sample_path(hero_progress)
	for lamp in lamps:
		lamp.light_energy=lerpf(.18,3.2,1.-smoothstep(3.,14.,path_now.distance_to(lamp.position)))
	if koi_pulse_age>=0.:
		target_koi=target_koi.lerp(path_now+Vector3(8.,4.,-9.),sin(clampf(koi_pulse_age/1.45,0.,1.)*PI))
	var prev_k := koi_pos
	koi_pos = koi_pos.lerp(target_koi, 1.0 - exp(-dt * 1.25))
	var move_dir := koi_pos - prev_k
	koi.position = koi_pos
	if move_dir.length_squared() > 0.00001:
		var flat_d := Vector3(move_dir.x, 0.0, move_dir.z)
		if flat_d.length_squared() > 0.00001:
			var yaw_t := atan2(-flat_d.z, flat_d.x)
			koi.rotation.y = lerp_angle(koi.rotation.y, yaw_t, 1.0 - exp(-dt * 3.0))
		koi.rotation.z = lerpf(koi.rotation.z, clampf(move_dir.y * 0.9, -0.26, 0.26), 1.0 - exp(-dt * 3.0))
	koi_mat.set_shader_parameter("timer", t)

	koi_pulse_timer -= dt
	if koi_pulse_timer <= 0.0:
		koi_pulse_timer = 6.8
		trigger_koi_pulse()
	if koi_pulse_age >= 0.0:
		koi_pulse_age += dt
		var pf := koi_pulse_age / 1.45
		if pf >= 1.0:
			koi_pulse_age = -1.0
			koi_mat.set_shader_parameter("pulse_intensity", 0.0)
			koi_light.light_energy = 2.4
		else:
			var glow := sin(pf * PI)
			koi_mat.set_shader_parameter("pulse_phase", pf)
			koi_mat.set_shader_parameter("pulse_intensity", glow * 1.55)
			koi_light.light_energy = 2.4 + glow * 16.0

	if gate_portal_mat:
		gate_portal_mat.set_shader_parameter("opacity", 0.34 + 0.14 * sin(t * 2.1))

	for i in petal_seeds.size():
		var sd: Vector4 = petal_seeds[i]
		var fall := fmod(t * 0.95 + sd.w * 3.0, 16.0)
		var px: float = sd.x + sin(t * 0.75 + sd.w) * 1.85 + t * 0.22 - floorf((t * 0.22) / 28.0) * 28.0
		var py := sd.y + 8.0 - fall
		var pz := sd.z + cos(t * 0.62 + sd.w * 1.3) * 1.45
		var b := Basis(Vector3(1, 0.4, 0.2).normalized(), t * 1.8 + sd.w)
		petals_mm.set_instance_transform(i, Transform3D(b, Vector3(px, py, pz)))

# Extensão puramente visual. As fundações descem até o fundo do vale.
func _build_lower_valley():
	var stone:=SurfaceTool.new()
	var rock:=SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	rock.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out:=-path_tangent(0.)
	out.y=0.
	out=out.normalized()
	var across:=Vector3.UP.cross(out)
	var frame:=Basis(across,Vector3.UP,out)
	var start:=sample_path(0.)
	for i in 104:
		var depth:float=(i+.5)*.59
		var h:float=-.19*float(i+1-floori(float(i)/18.)*3-mini(i%18,3))
		var at:=start+out*depth+Vector3.UP*h
		var width:=9.6 if i%18<4 else 6.8
		_add_box_to_st(stone,Transform3D(frame,at-Vector3.UP*1.4),Vector3(width,2.8,.61))
		for sign_x in [-1.,1.]:
			var edge:Vector3=at+across*sign_x*3.29
			if i%18>=4:
				_repeat_stone(Transform3D(frame,edge+Vector3.UP*.32),Vector3(.23,.68,.6))
			if i%6==0: _build_stone_lantern(stone,edge,false)
		if i%18==1:
			var offset:=1. if i%36==1 else -1.
			var base:=at+across*offset*7.15
			_build_pavilion(base,1.21,atan2(out.x,out.z),4.)
			_add_box_to_st(stone,Transform3D(frame,base-Vector3.UP*12.25),Vector3(6.35,24.,6.35))
		if i%9==0:
			_build_peak(rock,at-Vector3.UP*38.,6.9,7.5,36.6,820+i,.46,false)
	for i in 16:
		var sign_x:=1. if i%2==0 else -1.
		var at:=start+out*(11.+i*5.1)+across*sign_x*(21.+8.*sin(i*.86))
		_build_peak(rock,at-Vector3.UP*49.,10.+i%5,12.,51.+14.*sin(i*1.76)+i*.69,977+i,.9,false)
	_build_peak(rock,start-Vector3.UP*42.,9.,11.,40.,901,.35,false)
	for data in [[stone,stone_mat],[rock,rock_mat]]:
		var mesh:=MeshInstance3D.new()
		mesh.mesh=data[0].commit()
		mesh.material_override=data[1]
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh)

func _repeat_stone(xf:Transform3D,sz:Vector3):
	blocks.append(Transform3D(xf.basis.scaled_local(sz),xf.origin))

func _flush_stone():
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=BoxMesh.new()
	mm.instance_count=blocks.size()
	var body:=StaticBody3D.new()
	body.collision_layer=128
	body.collision_mask=0
	add_child(body)
	for i in blocks.size():
		var xf:=blocks[i]
		mm.set_instance_transform(i,xf)
		var col:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=xf.basis.get_scale().abs()
		col.shape=box
		col.transform=xf.orthonormalized()
		body.add_child(col)
	var batch:=MultiMeshInstance3D.new()
	batch.multimesh=mm
	batch.material_override=stone_mat
	add_child(batch)

func skid(pos:Vector3):
	for dust in [true,false]:
		var fx:=CPUParticles3D.new()
		var shape:=BoxMesh.new()
		shape.size=Vector3(.11,.055,.09) if dust else Vector3(.02,.062,.02)
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color=Color(.9,.8,.61,.28) if dust else Color(1.9,1.1,.16)
		shape.material=mat
		fx.mesh=shape
		fx.one_shot=true
		fx.explosiveness=.98
		fx.amount=12 if dust else 14
		fx.lifetime=.38
		fx.direction=Vector3.UP
		fx.spread=72.
		fx.gravity=Vector3.DOWN*(1. if dust else 8.)
		fx.initial_velocity_min=.6
		fx.initial_velocity_max=2.7
		fx.position=pos+Vector3.UP*.06
		fx.finished.connect(fx.queue_free)
		add_child(fx)
		fx.emitting=true
