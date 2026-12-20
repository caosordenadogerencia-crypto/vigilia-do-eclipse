extends RefCounted

# Banco de audio com AudioStreamRandomizer nativo da Godot 4.
# Carrega automaticamente arquivos .ogg / .wav em res://audio/<categoria>/
# e faz fallback limpo para o stream sintetizado quando a pasta estiver vazia.

static func build_randomizer(kind: String, fallback: AudioStream, pitch_jitter := 1.09, vol_jitter := 1.8) -> AudioStream:
	var rand := AudioStreamRandomizer.new()
	rand.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	rand.random_pitch = pitch_jitter
	rand.random_volume_offset_db = vol_jitter

	var folder := "res://audio/" + kind
	var loaded := 0
	# ResourceLoader resolve também os remapeamentos .ogg.import do PCK.
	for fname in ResourceLoader.list_directory(folder):
		if fname.get_extension().to_lower() not in ["ogg","wav"]: continue
		var stream = load(folder + "/" + fname)
		if stream is AudioStream:
			rand.add_stream(-1,stream,1.0)
			loaded += 1
	if loaded == 0 and fallback != null:
		rand.add_stream(-1, fallback, 1.0)
	return rand if rand.streams_count > 0 else fallback
