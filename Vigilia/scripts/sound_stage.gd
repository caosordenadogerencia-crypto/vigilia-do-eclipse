extends Node
const Opt=preload("res://scripts/options.gd")

# Precarrega os bancos. Em combate nunca abre arquivos ou aloca uma voz nova.
const Bank = preload("res://scripts/audio_bank.gd")
const LIMIT := 14
const BUS := &"Templo"
const LEVEL := {
	"step":-15., "boot":-13., "evade":-6., "strike":-7., "blade":-6.,
	"impact":-2.5, "crush":-2., "block":-3., "parry":-1.8, "perfect":-4.,
	"shatter":-3.4, "charge":-13., "omen":-11., "phase":-7., "debris":-10.,
	"solar":-4., "phantom":-5., "bolt":-5., "storm":-5., "rupture":-4.,
	"meteor":-4., "smash":-4., "rain":-4., "eclipse":-4.,
	"koi":-6., "victory":-7., "defeat":-7.
}
static var volume := 80
static var air_enabled := true
var sounds := {}
var voice_banks := {}
var voices:Array[AudioStreamPlayer] = []
var priorities := PackedInt32Array()
var ambience := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var voice_player := AudioStreamPlayer.new()
var music_started := false
var is_mountain := false
var stopped := false
var duck_left:=0.
var reduction:=0.
var fade:=0.
func duck(seconds:float):
	duck_left=maxf(seconds,duck_left)

func pass_music():
	if not music.playing:return
	var tail:=music
	tail.reparent(get_tree().root)
	music=AudioStreamPlayer.new()
	add_child(music)
	var volume_start:=tail.volume_db
	var tw:=tail.create_tween()
	tw.tween_interval(.82)
	tw.tween_method(func(v):tail.volume_db=volume_start+linear_to_db(maxf(.0001,v)),1.,0.,1.)
	tw.tween_callback(tail.queue_free)

func _process(dt:float):
	if stopped or music.stream_paused or not music_started:return
	fade=minf(1.,fade+dt)
	duck_left=maxf(0.,duck_left-dt)
	reduction=move_toward(reduction,5. if duck_left>0 else 0.,dt*(44. if duck_left>0 else 14.))
	music.volume_db=(-10.5 if is_mountain else -9.)+linear_to_db(maxf(.0001,fade*Opt.music))-reduction if air_enabled else -80.

func setup(mountain := false):
	# A arena é suspensa na pausa, mas o controle do mixer continua disponível.
	process_mode = Node.PROCESS_MODE_ALWAYS
	is_mountain = mountain
	music_started = false
	if AudioServer.get_bus_index(BUS) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(idx, BUS)
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.6
		limiter.release = 0.14
		AudioServer.add_bus_effect(idx,limiter)
	apply_volume()
	for key in LEVEL:
		if mountain and key not in ["step","koi"]: continue
		if not mountain and key=="koi": continue
		var jitter := 1.015 if key in ["victory","defeat","parry","koi","perfect"] else 1.047
		sounds[key] = Bank.build_randomizer(key,null,jitter,0.72)
		if not sounds[key]: push_error("Som ausente em res://audio/"+key)
	for vkey in ["cha_light", "igris_roar"]:
		var vb := Bank.build_randomizer("voice/" + vkey, null, 1.03, 0.5)
		if vb:
			voice_banks[vkey] = vb
	for i in (4 if mountain else LIMIT):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voice.bus = BUS
		voices.append(voice)
		priorities.append(0)
	add_child(ambience)
	ambience.bus = BUS
	var air:AudioStreamOggVorbis = load("res://audio/%s/take_01.ogg" % ("summit" if mountain else "wind"))
	air.loop = true
	ambience.stream = air
	ambience.volume_db = -19.0 if mountain else -24.0
	add_child(music)
	music.bus = BUS
	var mpath := "res://audio/music/%s.ogg" % ("templo_aberto" if mountain else "arena_igris")
	if ResourceLoader.exists(mpath):
		var track: AudioStreamOggVorbis = load(mpath)
		if track:
			track.loop = true
			music.stream = track
			music.volume_db = -10.5 if mountain else -9.0
	add_child(voice_player)
	voice_player.bus = BUS
	if DisplayServer.get_name()!="headless":
		ambience.play()
		if mountain and music.stream:
			music.play()
			music_started = true
		apply_volume()

func start_combat_music():
	if stopped or music_started or DisplayServer.get_name() == "headless":
		return
	if music.stream:
		music.play()
		music_started = true
		apply_volume()

func play_voice(vkey: String, pitch := 1.0, gain := 0.0, echo := false):
	if stopped or DisplayServer.get_name() == "headless":
		return
	var vb = voice_banks.get(vkey)
	if not vb:
		return
	voice_player.stop()
	voice_player.stream = vb
	voice_player.pitch_scale = pitch
	voice_player.volume_db = -1.5 + gain + linear_to_db(maxf(.0001,Opt.voices))
	voice_player.play()
	if echo:
		var taps := [[0.28, -6.5, 0.94], [0.62, -12.0, 0.89], [1.05, -18.0, 0.84]]
		for tap in taps:
			var delay: float = tap[0]
			var db: float = tap[1]
			var ps: float = tap[2]
			get_tree().create_timer(delay).timeout.connect(func():
				if stopped or not is_inside_tree():
					return
				var e := AudioStreamPlayer.new()
				add_child(e)
				e.bus = BUS
				e.stream = vb
				e.pitch_scale = pitch * ps
				e.volume_db = -1.5 + gain + db + linear_to_db(maxf(.0001,Opt.voices))
				e.finished.connect(e.queue_free)
				e.play()
			)

func apply_volume():
	var idx := AudioServer.get_bus_index(BUS)
	AudioServer.set_bus_mute(idx,volume==0)
	AudioServer.set_bus_volume_db(idx,linear_to_db(maxi(1,volume)*.01))
	if ambience.stream: ambience.volume_db = (-19. if is_mountain else -24.)+linear_to_db(maxf(.0001,Opt.effects)) if air_enabled else -80.
	if music.stream: music.volume_db = (-10.5 if is_mountain else -9.0)+linear_to_db(maxf(.0001,fade*Opt.music))-reduction if air_enabled else -80.

func _unhandled_key_input(e:InputEvent):
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_F6: air_enabled = not air_enabled
			KEY_F7: volume = maxi(0,volume-10)
			KEY_F8: volume = mini(100,volume+10)
			_: return
		apply_volume()
		get_viewport().set_input_as_handled()

func settings_line() -> String:
	return "F6   Ambiente %s      •      F7 / F8   Volume %d%%" % ["ligado" if air_enabled else "desligado",volume]

func cue(key:String, pitch:=1.0, gain:=0.0):
	if stopped or not sounds.get(key) or DisplayServer.get_name()=="headless": return
	var rank := 3 if key in ["perfect","parry","shatter","victory","defeat","impact","crush"] else (1 if key in ["step","boot","debris","charge"] else 2)
	var slot := -1
	var weakest := rank
	for i in voices.size():
		if not voices[i].playing:
			slot = i
			break
		if priorities[i] < weakest:
			weakest = priorities[i]
			slot = i
	if slot < 0: return
	var voice := voices[slot]
	priorities[slot] = rank
	voice.stop()
	voice.stream = sounds[key]
	voice.pitch_scale = pitch
	voice.volume_db = LEVEL[key] + gain + linear_to_db(maxf(.0001,Opt.effects))
	voice.play()

func foot(actor):
	var distance_db := 0.
	if actor.boss and is_instance_valid(actor.target):
		distance_db = -clampf((actor.position.distance_to(actor.target.position)-2.)*1.25,0.,10.)
	cue("boot" if actor.boss else "step", (1.055 if actor.action=="run" else 1.)*(.86 if is_mountain else 1.05), distance_db + (1.5 if actor.action=="run" else (-3.5 if actor.action=="guard" else 0.)))

	if is_mountain and not stopped and DisplayServer.get_name()!="headless":
		get_tree().create_timer(.122).timeout.connect(func():
			if is_instance_valid(ambience) and not stopped and not ambience.stream_paused:cue("step",.79,-14.))

func pause(value:bool):
	ambience.stream_paused = value
	music.stream_paused = value
	voice_player.stream_paused = value
	for v in voices: v.stream_paused = value

func stop():
	stopped = true
	ambience.stop()
	ambience.stream = null
	music.stop()
	music.stream = null
	voice_player.stop()
	voice_player.stream = null
	for v in voices:
		v.stop()
		v.stream = null
