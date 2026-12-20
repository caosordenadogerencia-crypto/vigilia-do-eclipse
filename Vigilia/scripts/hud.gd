extends Control

var duel
var serif := SystemFont.new()
var sans := SystemFont.new()
const GOLD := Color("f5ce89")
const PAPER := Color("fff2d8")
const INK := Color("0c0b14")

func _ready():
	serif.font_names = PackedStringArray(["Georgia","DejaVu Serif","serif"])
	sans.font_names = PackedStringArray(["Segoe UI","DejaVu Sans"])
	mouse_filter = MOUSE_FILTER_IGNORE

var delayed:={}
func _process(_dt):
	if duel and not duel.paused:
		for idx in [91,324]:
			var a=duel.hero if idx==91 else duel.enemy
			var pct:float=float(a.hp)/a.maximum
			if not delayed.has(idx):delayed[idx]=[pct,pct,0.,0.]
			var d:Array=delayed[idx]
			if pct<d[0]:
				d[2]=.45
				d[3]=.16
			d[0]=pct
			d[2]=maxf(0.,d[2]-_dt)
			d[3]=maxf(0.,d[3]-_dt)
			if d[2]<=0 or pct>d[1]:d[1]=move_toward(d[1],pct,_dt*.8)
	queue_redraw()

func label_at(pos:Vector2, value:String, n:int, c:Color, title:=false, centered:=true):
	var font: Font = serif if title else sans
	if centered: pos.x -= font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x/2
	draw_string_outline(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,n,5,Color(0.04,0.03,0.06,.72))
	draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func diamond(x,y,w,h,c):
	draw_colored_polygon(PackedVector2Array([Vector2(x-w,y),Vector2(x,y-h),Vector2(x+w,y),Vector2(x,y+h)]),c)

func bar(x,y,w,h,pct,c):
	var state:Array=delayed.get(x,[]) if h==10 else []
	if state:y+=sin(state[3]*105.)*state[3]*12.
	draw_rect(Rect2(x-3,y-3,w+6,h+6),INK)
	draw_rect(Rect2(x-2,y-2,w+4,h+4),Color("946e49"),false,1)
	if state:draw_rect(Rect2(x,y,w*state[1],h),Color("ffe2a7"))
	draw_rect(Rect2(x,y,w*pct,h),c)
	draw_rect(Rect2(x,y,w*pct,2),Color(1,1,.8,.3))
	for xx in [x-3,x+w+3]:
		diamond(xx,y+h/2.0,6,7,GOLD)
		diamond(xx,y+h/2.0,3,4,INK)

func _draw():
	if not duel: return
	if duel.cutscene_time > 0.0:
		draw_rect(Rect2(0, 0, 1280, 88), Color(0.02, 0.01, 0.04, 0.94))
		draw_rect(Rect2(0, 632, 1280, 88), Color(0.02, 0.01, 0.04, 0.94))
		label_at(Vector2(640, 678), "I G R I S   D E S P E R T O U   •   C O M A N D A N T E   C A R M E S I M", 22, Color("ff4d5e"), true)
		return
	var a = duel.hero
	var b = duel.enemy
	for i in 90:
		var col := Color(.023,.017,.046,.67*pow(1-i/90.0,2))
		draw_rect(Rect2(0,i,1280,1),col)
		draw_rect(Rect2(0,719-i,1280,1),col)
	diamond(55,50,21,30,GOLD)
	diamond(55,50,19,28,INK)
	diamond(55,50,9,20,GOLD)
	diamond(55,48,7,14,INK)
	diamond(55,48,3,8,Color("a6efff"))
	label_at(Vector2(89,39),"CHA HAE-IN",19,GOLD if a.golden_aura else PAPER,true,false)
	bar(91,51,242,10,float(a.hp)/float(a.maximum),Color("f7c443") if a.golden_aura else Color("dc4357"))
	bar(91,71,152,4,1-a.cooldown/.62,Color("64e7e1"))
	if a.golden_aura and duel.finished == 0:
		label_at(Vector2(91,95),"★  AURA DOURADA",14,Color("ffe078"),true,false)
	label_at(Vector2(1012,42),"V I G Í L I A    D O    E C L I P S E",14,GOLD,false,false)
	label_at(Vector2(640,619),"I G R I S     ·     C A V A L E I R O   C A R M E S I M",18,PAPER,true)
	bar(324,635,632,10,float(b.hp)/b.maximum,Color("bd253b"))
	bar(416,653,448,5,clampf(b.posture/b.posture_max,0.0,1.0),Color("f6c252"))
	if b.posture>=b.posture_max*.85:label_at(Vector2(640,588),"POSTURA FRÁGIL",14,GOLD,true)
	if b.staggered > 0.0 and duel.finished == 0:
		label_at(Vector2(640,132),"POSTURA QUEBRADA",22,Color("ffdf7a"),true)
	for i in 3:
		diamond(270+i*22,74,9,10,INK)
		diamond(270+i*22,74,6,7,GOLD if i<a.focus else Color("504452"))
	label_at(Vector2(1114,69),"Q    "+("Mira travada" if a.locked else "Câmera livre"),16,PAPER)
	if duel.stage.awake and duel.finished==0:
		label_at(Vector2(640,51),"E C L I P S E    •    F A S E   I I",16,GOLD,true)
	if a.focus==3:
		label_at(Vector2(207,139),"K    Ruptura celeste",18,GOLD,true)
	if a.counter_window>0.0 and duel.finished==0:
		label_at(Vector2(640,196),"J / Clique    CORTE FANTASMA",19,Color("7ef6ff"),true)
	if a.perfect>0: label_at(Vector2(640,164),"APARO PERFEITO" if a.deflected else "ESQUIVA PERFEITA",22,GOLD,true)
	if a.action in ["guard","block"]:
		label_at(Vector2(157,109),"GUARDA",17,Color("91efff"))
	elif a.heavy_combo > 0:
		var h_labels := ["RAIO I", "RAIO II · TEMPESTADE", "RAIO III · JULGAMENTO"]
		var h_col := Color("7ef6ff") if a.heavy_combo >= 2 else GOLD
		label_at(Vector2(185,110), h_labels[clampi(a.heavy_combo - 1, 0, 2)], 17, h_col, true)
	elif a.combo>0:
		var c_col := Color("7ef6ff") if a.combo == 6 else (GOLD if a.combo >= 4 else PAPER)
		label_at(Vector2(150,110),"Sequência   × "+str(a.combo)+("/6" if a.combo >= 4 else ""),17,c_col)
	var solar_text := "Corte solar" if a.solar_cd<=0 else "%.1f s" % a.solar_cd
	var rain_text := "Chuva de espadas" if a.focus>=2 else "2 cargas"
	if a.rain_cd>0: rain_text="%.1f s" % a.rain_cd
	for i in 2:
		var hot:bool=a.can_cast("solar" if i==0 else "rain")
		var ink:=GOLD if i==0 else Color("89edff")
		if not hot: ink=Color("96a2bb")
		var x:=1004+i*127
		diamond(x,565,19,21,ink)
		diamond(x,565,17,19,INK)
		var cd:float=a.solar_cd/5. if i==0 else a.rain_cd/7.
		if cd>0.:draw_arc(Vector2(x,565),24.,-PI*.5,-PI*.5+TAU*(1.-clampf(cd,0.,1.)),40,ink,2.5,true)
		label_at(Vector2(x,571),"E" if i==0 else "F",17,ink,true)
		label_at(Vector2(x,609),solar_text if i==0 else rain_text,15,ink)
	if duel.simple_models:
		label_at(Vector2(640,55),"MANEQUINS    /    V",16,GOLD)
	if b.MOVES.has(b.action) and b.clock < b.MOVES[b.action][1] and not duel.camera.is_position_behind(b.position):
		var p: Vector2 = duel.camera.unproject_position(b.position+Vector3.UP*2.55)
		p.y = max(84,p.y)
		var f: float = b.clock/b.MOVES[b.action][1]
		diamond(p.x,p.y,14,21,INK)
		diamond(p.x,p.y,11,18,Color("ff5135") if f<.72 else PAPER)
		diamond(p.x,p.y,7,13,INK)
		draw_arc(p,25,-PI/2,-PI/2+TAU*f,40,Color("ffac51"),3,true)
		label_at(p+Vector2(0,5),"!",16,GOLD)
		if b.action=="meteor": label_at(Vector2(872,106),"CORTE CARMESIM   •   Saia do círculo",18,Color("ffb788"))
	if not duel.running:
		label_at(Vector2(780,525),"Pressione E para abrir o duelo com o Corte solar",18,PAPER)
	if duel.judgment_active and duel.judgment_t >= 0.42 and duel.judgment_t < 1.45 and not duel.judgment_dodged:
		var prog := clampf((duel.judgment_t - 0.50) / 0.95, 0.0, 1.0)
		var ring_r := lerpf(92.0, 34.0, prog)
		var qcol := Color("ffe27a") if duel.judgment_t >= 0.50 and not duel.judgment_qte_tried else Color("ff3b4f")
		draw_circle(Vector2(640, 330), 36.0, Color(0.04, 0.02, 0.06, 0.86))
		draw_arc(Vector2(640, 330), 36.0, 0.0, TAU, 48, qcol, 3.5, true)
		draw_arc(Vector2(640, 330), ring_r, 0.0, TAU, 56, Color("ff283c"), 4.5, true)
		label_at(Vector2(640, 342), "Q", 34, qcol, true)
		label_at(Vector2(640, 268), "APERTE  [ Q ]  NA HORA CERTA!", 22, Color("ffdf7a"), true)
		label_at(Vector2(640, 404), "1 CHANCE  •  CORTE GIGANTE CARMESIM", 16, Color("ff7a88"), false)
	if duel.judgment_banner_t > 0.0 and duel.judgment_banner != "":
		var bcol := Color("ffe27a") if duel.judgment_dodged else Color("ff3b4f")
		label_at(Vector2(640, 224), duel.judgment_banner, 26, bcol, true)
	if duel.paused or duel.finished > .68:
		draw_rect(Rect2(0,0,1280,720),Color(.02,.016,.05,.64))
		var title := "PAUSA" if duel.paused else ("VITÓRIA" if b.hp<=0 else "DERROTA")
		label_at(Vector2(640,345),title,53,GOLD,true)
		label_at(Vector2(640,393),"P   Continuar      •      Esc   Voltar      •      F10   Sair" if duel.paused else "R   Novo duelo",20,PAPER)
		if duel.paused:
			label_at(Vector2(640,432),duel.stage.mix.settings_line(),18,GOLD)
			label_at(Vector2(640,469),"G   Segure para bloquear ou toque no instante do corte para aparar",18,PAPER)
	label_at(Vector2(640,693),"WASD   Mover      •      Shift   Correr      •      Espaço   Esquivar      •      G   Guarda      •      J / K   Leve / Forte      •      Q   Mira      •      P   Pausa      •      R   Reiniciar",16,PAPER)
