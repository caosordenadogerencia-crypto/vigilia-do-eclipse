extends RefCounted
static var quality:=2 if OS.has_feature("web") else 0
static var resolution:=0
static var scaler:=0
static var sensitivity:=1.
static var music:=1.
static var effects:=1.
static var voices:=1.
static var welcome:=true

static func compatible()->bool:
	return OS.has_feature("web") or RenderingServer.get_current_rendering_method()!="forward_plus"

static func graphics(vp:Viewport):
	if DisplayServer.get_name()=="headless":return
	var dims:Vector2i=[Vector2i(3840,2160),Vector2i(1920,1080),Vector2i(1280,720)][resolution]
	var native:=vp.get_visible_rect().size
	if vp is Window:
		native=Vector2(vp.size)
	var factor:=minf(1.,minf(dims.x/maxf(1.,native.x),dims.y/maxf(1.,native.y)))
	if quality==2:factor=minf(factor,minf(1280./maxf(1.,native.x),720./maxf(1.,native.y)))
	var fsr:=scaler!=0 and not compatible() and quality<2
	if fsr:vp.use_taa=false
	vp.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2 if fsr else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale=clampf(factor*([1.,.667,.588][scaler] if fsr else 1.),.25,1.)
	if not compatible():vp.use_taa=quality==0 and not fsr
	vp.msaa_3d=Viewport.MSAA_2X if quality==0 and not fsr else Viewport.MSAA_DISABLED

static func environment(env:Environment):
	var advanced:=not compatible() and quality<2
	env.ssil_enabled=advanced and quality==0
	env.ssao_enabled=advanced
	env.volumetric_fog_enabled=advanced and quality==0
	env.fog_enabled=not advanced
	if not advanced:env.fog_density=.0052
