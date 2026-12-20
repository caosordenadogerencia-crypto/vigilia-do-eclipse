extends CanvasLayer
const Opt=preload("res://scripts/options.gd")
const GOLD=Color("f4d69d")
var page:=VBoxContainer.new()
var settings:=VBoxContainer.new()
var screen:=Control.new()
var clock:=0.
var first:Button
var back:Button
var serif:=SystemFont.new()

func label(parent:Control,txt:String,sz:int,c:Color)->Label:
	var l:=Label.new()
	l.text=txt
	l.add_theme_color_override("font_color",c)
	l.add_theme_font_size_override("font_size",sz)
	parent.add_child(l)
	return l

func button(parent:Control,txt:String,cb:Callable)->Button:
	var b:=Button.new()
	b.text=txt
	b.alignment=HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size=Vector2(350,48)
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_color_override("font_color",Color("f5e8d3"))
	b.add_theme_color_override("font_hover_color",GOLD)
	for key in ["normal","hover","pressed","focus"]:
		var style:=StyleBoxFlat.new()
		style.bg_color=Color(.08,.115,.165,.73) if key=="normal" else Color(.36,.225,.13,.76)
		style.border_color=GOLD
		style.border_width_left=2
		style.content_margin_left=16
		if key=="focus":style.bg_color=Color(.9,.69,.35,.13)
		b.add_theme_stylebox_override(key,style)
	parent.add_child(b)
	b.pressed.connect(cb)
	return b

func row(txt:String)->HBoxContainer:
	var h:=HBoxContainer.new()
	h.custom_minimum_size.y=45
	settings.add_child(h)
	var title:=label(h,txt,16,Color("e2dfdc"))
	title.custom_minimum_size.x=172
	return h

func choice(txt:String,items:Array,idx:int,cb:Callable)->OptionButton:
	var b:=OptionButton.new()
	for item in items:b.add_item(item)
	b.selected=idx
	b.custom_minimum_size.x=195
	row(txt).add_child(b)
	b.item_selected.connect(cb)
	return b

func slider(txt:String,val:float,cb:Callable,limit:=100):
	var h:=row(txt)
	var bar:=HSlider.new()
	bar.max_value=limit
	bar.min_value=20 if limit>100 else 0
	bar.value=val*100.
	bar.custom_minimum_size.x=145
	h.add_child(bar)
	var number:=label(h,str(int(bar.value))+"%",15,GOLD)
	bar.value_changed.connect(func(x):number.text=str(int(x))+"%";cb.call(x*.01))

func apply():
	Opt.graphics(get_viewport())
	get_parent().world.mix.apply_volume()
	for child in get_parent().world.get_children():
		if child is WorldEnvironment:Opt.environment(child.environment)

func _ready():
	layer=30
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var veil:=TextureRect.new()
	var grad:=GradientTexture2D.new()
	grad.gradient=Gradient.new()
	grad.gradient.colors=PackedColorArray([Color("050c1afb"),Color("0a1426ed"),Color("09132b00")])
	grad.gradient.offsets=PackedFloat32Array([0.,.34,.76])
	veil.texture=grad
	veil.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	screen.add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for box in [page,settings]:
		screen.add_child(box)
		box.position=Vector2(74,132 if box==page else 72)
		box.add_theme_constant_override("separation",12)
	serif.font_names=PackedStringArray(["Georgia","DejaVu Serif","serif"])
	label(page,"◆     C A M I N H O    D O    T E M P L O",14,GOLD)
	var heading:=label(page,"Vigília do\nEclipse",70,Color("fff1d6"))
	heading.add_theme_font_override("font",serif)
	heading.custom_minimum_size.y=205
	first=button(page,"Iniciar jornada",begin.bind(false))
	button(page,"Duelo direto",begin.bind(true))
	button(page,"Configurações",toggle.bind(true))
	if not OS.has_feature("web"):button(page,"Sair",func():get_tree().quit())
	settings.hide()
	label(settings,"Configurações",34,GOLD).add_theme_font_override("font",serif)
	choice("Resolução 3D",["4K","1080p","720p"],Opt.resolution,func(i):Opt.resolution=i;apply())
	choice("Qualidade",["Ultra","Alto","Web leve"],Opt.quality,func(i):Opt.quality=i;apply())
	var upscale:=choice("FSR 2",["Desligado","Qualidade","Equilibrado"],Opt.scaler,func(i):Opt.scaler=i;apply())
	upscale.disabled=Opt.compatible()
	slider("Mouse",Opt.sensitivity,func(v):Opt.sensitivity=v,200)
	slider("Música",Opt.music,func(v):Opt.music=v;apply())
	slider("Efeitos",Opt.effects,func(v):Opt.effects=v;apply())
	slider("Vozes",Opt.voices,func(v):Opt.voices=v;apply())
	label(settings,"A resolução respeita o limite da tela.\nFSR 2 requer Vulkan e qualidade Ultra ou Alto.",14,GOLD)
	back=button(settings,"Voltar",toggle.bind(false))
	first.grab_focus()

func toggle(show_settings:bool):
	page.visible=not show_settings
	settings.visible=show_settings
	if show_settings:back.grab_focus()
	else:first.grab_focus()

func _input(e):
	if e.is_action_pressed("ui_cancel") and settings.visible:
		toggle(false)
		get_viewport().set_input_as_handled()

func begin(direct:bool):
	var game=get_parent()
	game.menu_open=false
	game.hud_layer.show()
	game.travel_cam=0.
	game.hero.show()
	game.intro=0.
	game._update_camera(0.)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if direct:game._enter_temple()
	queue_free()

func _process(dt):
	var game=get_parent()
	if not game.menu_open:return
	clock+=dt
	game.world.update_world(dt,.025)
	game.camera.position=Vector3(-5.8+sin(clock*.095)*2.,4.6+sin(clock*.14)*.42,50.)
	game.camera.look_at(Vector3(-11.,13.,-3.),Vector3.UP)
